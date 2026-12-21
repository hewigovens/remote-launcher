import Darwin
import Foundation
import OSLog
import Observation
import SystemConfiguration

@MainActor @Observable
final class MachineDiscovery: NSObject, @preconcurrency NetServiceBrowserDelegate, @preconcurrency NetServiceDelegate {
    private struct Candidate {
        var service: NetService
        var info: NetService
        var modelIdentifier: String?
        var resolved: DiscoveredMac?
    }

    private let browser = NetServiceBrowser()
    private var candidates: [String: Candidate] = [:]
    private(set) var unavailable = false

    private var store: MachineStore?
    private let logger = Logger(subsystem: "dev.hewig.ScreenSharingLauncher", category: "discovery")

    func nearby(excluding saved: [Machine]) -> [Machine] {
        DiscoveredMac.nearby(
            candidates.values.compactMap(\.resolved), excluding: saved, localHosts: Self.localHosts()
        )
    }

    func start(store: MachineStore) {
        guard self.store == nil else { return }
        self.store = store
        browser.delegate = self
        browser.searchForServices(ofType: "_rfb._tcp.", inDomain: "local.")
    }

    func refresh() {
        for candidate in candidates.values {
            if candidate.service.addresses?.isEmpty != false {
                candidate.service.resolve(withTimeout: 5)
            } else {
                apply(candidate)
            }
        }
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber]) {
        unavailable = true
        logger.info("Bonjour discovery is unavailable; saved and manual icons remain available.")
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        let key = service.discoveryKey
        guard candidates[key] == nil else { return }
        let info = NetService(domain: service.domain, type: "_device-info._tcp.", name: service.name)
        candidates[key] = Candidate(service: service, info: info)
        service.delegate = self
        info.delegate = self
        service.resolve(withTimeout: 5)
        // _device-info advertises a TXT record without a connectable service.
        // Monitor it directly; resolving its SRV record would fail.
        info.startMonitoring()
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        let key = service.discoveryKey
        guard let candidate = candidates.removeValue(forKey: key) else { return }
        candidate.service.stop()
        candidate.info.stopMonitoring()
        // Keep the last known model for a saved Mac when it leaves the network.
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        guard let candidate = candidates.values.first(where: { $0.service === sender }) else { return }
        apply(candidate)
    }

    func netService(_ sender: NetService, didUpdateTXTRecord data: Data) {
        guard let key = candidates.first(where: { $0.value.info === sender })?.key,
              let value = NetService.dictionary(fromTXTRecord: data)["model"],
              let model = String(data: value, encoding: .utf8),
              !model.isEmpty, model.utf8.count <= 80,
              model.unicodeScalars.allSatisfy({ CharacterSet.alphanumerics.contains($0) || $0 == "," }) else { return }
        candidates[key]?.modelIdentifier = model
        if let candidate = candidates[key] { apply(candidate) }
    }

    private func apply(_ candidate: Candidate) {
        let service = candidate.service
        guard let discovered = DiscoveredMac(
            name: service.name, hostName: service.hostName,
            addresses: Set((service.addresses ?? []).compactMap(Self.numericHost)),
            port: service.port, modelIdentifier: candidate.modelIdentifier
        ) else { return }
        candidates[service.discoveryKey]?.resolved = discovered
        do {
            try store?.applyDiscovery(discovered)
        } catch {
            logger.error("Couldn’t save discovered Mac models: \(error.localizedDescription, privacy: .private)")
        }
    }

    // Read current interfaces so a network change doesn't leave stale exclusions.
    private static func localHosts() -> Set<String> {
        var hosts: Set<String> = ["localhost", "127.0.0.1", "::1"]
        if let name = SCDynamicStoreCopyLocalHostName(nil) as String? {
            hosts.insert(name.lowercased() + ".local")
        }
        var interfaces: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaces) == 0, let first = interfaces else { return hosts }
        defer { freeifaddrs(first) }
        for entry in sequence(first: first, next: { $0.pointee.ifa_next }) {
            guard let address = entry.pointee.ifa_addr,
                  address.pointee.sa_family == AF_INET || address.pointee.sa_family == AF_INET6 else { continue }
            let data = Data(bytes: address, count: Int(address.pointee.sa_len))
            if let host = numericHost(data) { hosts.insert(host) }
        }
        return hosts
    }

    private static func numericHost(_ data: Data) -> String? {
        data.withUnsafeBytes { bytes in
            guard let address = bytes.baseAddress?.assumingMemoryBound(to: sockaddr.self),
                  bytes.count >= MemoryLayout<sockaddr>.size,
                  (address.pointee.sa_family == AF_INET && bytes.count >= MemoryLayout<sockaddr_in>.size) ||
                  (address.pointee.sa_family == AF_INET6 && bytes.count >= MemoryLayout<sockaddr_in6>.size) else { return nil }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(address, socklen_t(bytes.count), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 else { return nil }
            return String(decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
        }
    }
}

private extension NetService {
    var discoveryKey: String { domain + type + name }
}
