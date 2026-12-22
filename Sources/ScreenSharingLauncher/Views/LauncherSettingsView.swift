import AppKit
import SwiftUI

struct LauncherSettingsView: View {
    @AppStorage(LauncherPreferences.showInDockKey) private var showInDock = true
    @AppStorage(LauncherPreferences.showInMenuBarKey) private var showInMenuBar = true
    @AppStorage(LauncherPreferences.sharedClipboardKey) private var sharedClipboard = true
    @AppStorage(LauncherPreferences.dynamicResolutionKey) private var dynamicResolution = true
    @AppStorage(LauncherPreferences.scalingKey) private var scaling = true

    var body: some View {
        Form {
            // Disable whichever switch would hide the last way to reach the launcher.
            settingsToggle(
                "Show in Dock", systemImage: "dock.rectangle", isOn: $showInDock,
                detail: showInMenuBar ? "Reopen the main window from the Dock."
                    : "Show the menu bar item to hide this icon."
            )
            .disabled(!showInMenuBar)

            settingsToggle(
                "Show in menu bar", systemImage: "menubar.rectangle", isOn: $showInMenuBar,
                detail: showInDock ? "Connect to saved Macs from the menu bar."
                    : "Show the Dock icon to hide this item."
            )
            .disabled(!showInDock)

            Section {
                settingsToggle(
                    "Use Shared Clipboard", systemImage: "doc.on.clipboard", isOn: $sharedClipboard,
                    detail: "Copy between Macs in new sessions."
                )

                settingsToggle(
                    "Use Dynamic Resolution", systemImage: "arrow.up.left.and.arrow.down.right",
                    isOn: $dynamicResolution,
                    detail: "Match one virtual display to the window size."
                )

                settingsToggle(
                    "Use Scaling", systemImage: "arrow.down.right.and.arrow.up.left", isOn: $scaling,
                    detail: "Fit the screen when resolution is fixed."
                )
            }
        }
        .formStyle(.grouped)
        .background(SettingsFocusReset())
        .scrollDisabled(true)
        .frame(width: 420, height: 338)
    }

    private func settingsToggle(
        _ title: LocalizedStringKey, systemImage: String, isOn: Binding<Bool>, detail: LocalizedStringKey
    ) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
        .accessibilityLabel(Text(title))
        .accessibilityHint(Text(detail))
        .help(Text(detail))
    }
}

/// Keep Settings from auto-focusing the first toggle when the window opens.
private struct SettingsFocusReset: NSViewRepresentable {
    func makeNSView(context: Context) -> SettingsFocusResetView {
        SettingsFocusResetView()
    }

    func updateNSView(_ nsView: SettingsFocusResetView, context: Context) {}
}

private final class SettingsFocusResetView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil else { return }
        DispatchQueue.main.async { [weak self] in
            self?.window?.makeFirstResponder(nil)
        }
    }
}
