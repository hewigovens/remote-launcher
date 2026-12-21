import Foundation
import Network

struct DiscoveredMac: Sendable {
    let machine: Machine
    private var hosts: Set<String>
    private let hasHostName: Bool

    init?(name: String, hostName: String?, addresses: Set<String>, port: Int, modelIdentifier: String? = nil) {
        let hostName = hostName?.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        guard let host = hostName ?? addresses.sorted().first,
              let machine = try? Machine(name: name, host: host, port: port, modelIdentifier: modelIdentifier).validated()
        else { return nil }
        self.machine = machine
        self.hosts = addresses.union([machine.normalizedHost])
        self.hasHostName = hostName != nil
    }

    static func nearby(_ services: [Self], excluding saved: [Machine], localHosts: Set<String> = []) -> [Machine] {
        // Prefer a stable Bonjour hostname over an address-only advertisement.
        let ordered = services.sorted {
            if $0.hasHostName != $1.hasHostName { return $0.hasHostName }
            return $0.machine.name.localizedStandardCompare($1.machine.name) == .orderedAscending
        }
        var unique: [Self] = []
        for var service in ordered {
            // A multi-address advertisement can join two previously separate groups.
            for index in unique.indices.reversed() where unique[index].machine.port == service.machine.port
                && !unique[index].hosts.isDisjoint(with: service.hosts) {
                var preferred = unique.remove(at: index)
                preferred.hosts.formUnion(service.hosts)
                service = preferred
            }
            unique.append(service)
        }
        return unique.filter { $0.hosts.isDisjoint(with: localHosts) && !saved.contains(where: $0.matches) }
            .map(\.machine)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func matches(_ machine: Machine) -> Bool {
        machine.port == self.machine.port && hosts.contains { host in
            if host.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")) == machine.normalizedHost {
                return true
            }
            if let saved = IPv6Address(machine.host), let discovered = IPv6Address(host) {
                return saved == discovered
            }
            return false
        }
    }
}
