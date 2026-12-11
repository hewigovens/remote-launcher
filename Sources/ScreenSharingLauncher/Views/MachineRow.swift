import SwiftUI

struct MachineRow: View {
    let machine: Machine
    let isSelected: Bool
    let isOpen: Bool
    let isOpening: Bool
    let open: () -> Void
    let edit: () -> Void
    let remove: () -> Void

    @State private var isHovered = false

    private var showsActions: Bool { isSelected || isHovered }
    private var loginAddress: String {
        machine.username.isEmpty ? machine.address : "\(machine.username)@\(machine.address)"
    }

    private var openHelp: String {
        isOpen ? "Show \(machine.name)’s existing Screen Sharing window" : "Connect to \(machine.name) with High Performance screen sharing"
    }

    private var machineIcon: some View {
        // The accent tint would disappear against a focused selection’s accent background.
        let style: AnyShapeStyle = isOpen && !isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary)
        return Image(systemName: machine.kind.symbolName)
            .font(.system(size: 21, weight: .medium))
            .symbolRenderingMode(.hierarchical)
            .frame(width: 38, height: 38)
            .background {
                RoundedRectangle(cornerRadius: 9).opacity(0.1)
            }
            .foregroundStyle(style)
            .overlay(alignment: .bottomTrailing) {
                if isOpen {
                    // Cut through the tile so the ring matches the row in every selection state.
                    ZStack {
                        Circle().blendMode(.destinationOut)
                        Circle().fill(Color(nsColor: .systemGreen)).padding(2)
                    }
                    .frame(width: 13, height: 13)
                    .offset(x: 5, y: 3)
                }
            }
            .compositingGroup()
            .help(isOpen ? "\(machine.kind.title), Window open" : machine.kind.title)
    }

    var body: some View {
        HStack(spacing: 12) {
            machineIcon
            VStack(alignment: .leading, spacing: 4) {
                Text(machine.name).fontWeight(.semibold).foregroundStyle(.primary)
                    .lineLimit(1).help(machine.name)
                HStack(spacing: 6) {
                    Text(loginAddress).truncationMode(.middle).help(loginAddress)
                    if machine.virtualDisplays == 2 {
                        Text("·")
                        Text(machine.displayDescription).fixedSize()
                    }
                }
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)

            Button(action: open) {
                Label(isOpen ? "Show" : "Connect", systemImage: isOpen ? "arrow.up.forward.app" : "arrow.up.right")
                    .frame(width: 84)
            }
            .buttonStyle(.bordered)
            .disabled(isOpening || !showsActions)
            .help(openHelp)
            .opacity(showsActions && !isOpening ? 1 : 0)
            .allowsHitTesting(showsActions && !isOpening)
            .overlay {
                if isOpening { ProgressView().controlSize(.small) }
            }

            Menu {
                Button("Edit Mac…", systemImage: "pencil", action: edit)
                Divider()
                Button("Remove from List", systemImage: "minus.circle", role: .destructive, action: remove)
            } label: {
                Image(systemName: "ellipsis").frame(width: 16, height: 20)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Edit or remove \(machine.name)")
            .disabled(!showsActions)
            .opacity(showsActions ? 1 : 0)
            .allowsHitTesting(showsActions)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        // VoiceOver reads one element per row; its actions replace the hidden controls.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(machine.name), \(machine.kind.title), \(loginAddress), \(machine.displayDescription)")
        .accessibilityValue(isOpening ? "Opening" : isOpen ? "Window open" : "Ready to connect")
        .accessibilityHint(openHelp)
        .accessibilityAction { if !isOpening { open() } }
        .accessibilityActions {
            if !isOpening { Button(isOpen ? "Show Window" : "Connect", action: open) }
            Button("Edit Mac…", action: edit)
            Button("Remove from List", role: .destructive, action: remove)
        }
    }
}
