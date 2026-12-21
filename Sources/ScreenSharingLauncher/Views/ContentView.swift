import AppKit
import SwiftUI

struct ContentView: View {
    @Environment(\.undoManager) private var undoManager
    let store: MachineStore
    @Bindable var connections: SessionCoordinator
    let discovery: MachineDiscovery
    @State private var selection: Machine.ID?
    @State private var search = ""
    @State private var searchField = NSSearchField()
    @State private var editor: Machine?
    @State private var errorMessage: String?

    private var selected: Machine? { filtered.first { $0.id == selection } }
    private var filtered: [Machine] {
        store.machines.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.host.localizedCaseInsensitiveContains(search) }
    }

    private var actions: LauncherActions {
        let machine = editor == nil ? selected : nil
        return LauncherActions(
            find: editor == nil ? { searchField.selectText(nil) } : nil,
            add: editor == nil && store.loadError == nil ? { add() } : nil,
            open: machine.flatMap { machine in
                connections.opening.contains(machine.endpointKey) ? nil : { open(machine) }
            },
            edit: machine.map { machine in { edit(machine) } },
            remove: machine.map { machine in { remove(machine) } },
            hasOpenWindow: machine.map(isOpen) ?? false
        )
    }

    private func isOpen(_ machine: Machine) -> Bool { connections.sessions[machine.endpointKey] != nil }
    private func isOpening(_ machine: Machine) -> Bool { connections.opening.contains(machine.endpointKey) }
    private func machine(for ids: Set<Machine.ID>) -> Machine? {
        ids.count == 1 ? store.machines.first { ids.contains($0.id) } : nil
    }

    private var windowCount: Int {
        store.machines.filter(isOpen).count
    }

    var body: some View {
        VStack(spacing: 0) {
            if let loadError = store.loadError {
                ContentUnavailableView {
                    Label("Couldn’t Load Macs", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(loadError)
                } actions: {
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([store.fileURL]) }
                }
            } else if store.machines.isEmpty {
                ContentUnavailableView {
                    Label("Your Macs, one click away", systemImage: "desktopcomputer")
                } description: {
                    Text("Add a Mac to open it with High Performance screen sharing.")
                } actions: {
                    Button("Add Mac", systemImage: "plus") { add() }.buttonStyle(.borderedProminent)
                }
            } else {
                List(selection: $selection) {
                    ForEach(filtered) { machine in
                        MachineRow(machine: machine, isSelected: selection == machine.id, isOpen: isOpen(machine), isOpening: isOpening(machine), open: {
                            selection = machine.id
                            open(machine)
                        }, edit: { edit(machine) }, remove: { remove(machine) })
                        .tag(machine.id)
                        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                    }
                }
                .listStyle(.inset)
                // A click selects; double-click or Return connects.
                .contextMenu(forSelectionType: Machine.ID.self) { ids in
                    if let machine = machine(for: ids) {
                        Button(isOpen(machine) ? "Show Window" : "Connect") { open(machine) }
                            .disabled(isOpening(machine))
                        Button("Edit Mac…") { edit(machine) }
                        Divider()
                        Button("Remove from List", role: .destructive) { remove(machine) }
                    } else if ids.isEmpty {
                        Button("Add Mac…") { add() }
                    }
                } primaryAction: { ids in
                    if let machine = machine(for: ids), !isOpening(machine) { open(machine) }
                }
                .overlay {
                    if filtered.isEmpty { ContentUnavailableView.search(text: search) }
                }
            }
            if !search.isEmpty || windowCount > 0 {
                Divider()
                HStack {
                    if !search.isEmpty {
                        Text("\(filtered.count) of ^[\(store.machines.count) Mac](inflect: true)")
                    }
                    Spacer()
                    if windowCount > 0 {
                        Text("^[\(windowCount) window](inflect: true) open")
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
                .padding(.horizontal, 20).padding(.vertical, 8)
            }
        }
        .frame(minWidth: 520, minHeight: 280)
        .focusedSceneValue(\.launcherActions, actions)
        .navigationTitle("Remote Launcher")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                MachineSearchField(field: searchField, text: $search)
                    .frame(minWidth: 150, idealWidth: 208, maxWidth: 320)
            }
            ToolbarItem(placement: .primaryAction) {
                Menu("Add Mac", systemImage: "plus") {
                    Button("Add Manually…") { add() }
                    Section("Nearby Macs") {
                        let nearby = discovery.nearby(excluding: store.machines)
                        if discovery.unavailable {
                            Text("Local network discovery unavailable")
                        } else if nearby.isEmpty {
                            Text("No new Macs found")
                        }
                        ForEach(nearby, id: \.endpointKey) { machine in
                            Button {
                                addNearby(machine)
                            } label: {
                                Label("\(machine.name) — \(machine.address)", systemImage: machine.kind.symbolName)
                            }
                        }
                    }
                }
                .menuIndicator(.hidden)
                .labelStyle(.iconOnly)
                .disabled(store.loadError != nil || editor != nil)
                .help("Add a Mac")
            }
        }
        .sheet(item: $editor) { machine in
            MachineEditor(machine: machine, isNew: !store.machines.contains { $0.id == machine.id }) { try store.save($0) }
        }
        .alert("Remote Launcher", isPresented: Binding(
            get: { errorMessage != nil || connections.errorMessage != nil },
            set: { if !$0 { errorMessage = nil; connections.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil; connections.errorMessage = nil }
        } message: { Text(errorMessage ?? connections.errorMessage ?? "") }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didTerminateApplicationNotification)) { _ in connections.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in connections.refresh() }
    }

    private func addNearby(_ machine: Machine) {
        do {
            try store.save(machine)
            search = ""
            selection = machine.id
        } catch { errorMessage = error.localizedDescription }
    }

    private func add() { editor = Machine(name: "", host: "") }
    private func edit(_ machine: Machine) {
        selection = machine.id
        editor = machine
    }
    private func open(_ machine: Machine) { Task { await connections.open(machine) } }
    private func remove(_ machine: Machine) {
        do {
            try store.remove(machine.id)
            if selection == machine.id { selection = nil }
            connections.removeDocuments(except: store.machines.map(\.id))
            undoManager?.registerUndo(withTarget: store) { _ in restore(machine) }
            undoManager?.setActionName("Remove “\(machine.name)”")
        } catch { errorMessage = error.localizedDescription }
    }

    /// Undoes a removal, registering the removal again as the redo action.
    private func restore(_ machine: Machine) {
        do {
            try store.save(machine)
            selection = machine.id
            undoManager?.registerUndo(withTarget: store) { _ in remove(machine) }
            undoManager?.setActionName("Remove “\(machine.name)”")
        } catch { errorMessage = "Couldn’t restore \(machine.name). \(error.localizedDescription)" }
    }
}

private struct MachineSearchField: NSViewRepresentable {
    let field: NSSearchField
    @Binding var text: String

    func makeNSView(context: Context) -> NSSearchField {
        let prompt = String(localized: "Find a Mac")
        field.placeholderString = prompt
        field.setAccessibilityLabel(prompt)
        field.sendsSearchStringImmediately = true
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        if field.stringValue != text { field.stringValue = text }
    }

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    final class Coordinator: NSObject, NSSearchFieldDelegate {
        @Binding var text: String

        init(text: Binding<String>) { _text = text }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSSearchField else { return }
            text = field.stringValue
        }
    }
}
