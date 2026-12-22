import AppKit

enum LauncherPreferences {
    static let showInDockKey = "showInDock"
    static let showInMenuBarKey = "showInMenuBar"
    static let sharedClipboardKey = "useSharedClipboard"
    static let dynamicResolutionKey = "useDynamicResolution"
    static let scalingKey = "useScaling"

    static func registerDefaults(in defaults: UserDefaults = .standard) {
        defaults.register(defaults: [
            sharedClipboardKey: true,
            dynamicResolutionKey: true,
            scalingKey: true,
            showInDockKey: true,
            showInMenuBarKey: true,
        ])
    }

    /// The launcher must stay reachable, so hiding both entry points keeps the Dock.
    static func activationPolicy(showInDock: Bool, showInMenuBar: Bool) -> NSApplication.ActivationPolicy {
        showInDock || !showInMenuBar ? .regular : .accessory
    }
}
