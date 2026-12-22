import AppKit

private final class SettingsWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let commandModifiers: NSEvent.ModifierFlags = [.command, .shift, .option, .control]
        let modifiers = event.modifierFlags.intersection(commandModifiers)
        if modifiers == .command,
           event.charactersIgnoringModifiers?.lowercased() == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    static let shared = SettingsWindowController()

    var onMenuBarToggle: ((Bool) -> Void)?
    var onLaunch: (() -> Void)?
    private let settings = SettingsSplitController()
    private var isStartup = false

    private init() {
        let window = SettingsWindow(
            contentRect: NSRect(x: 0, y: 0, width: 860, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        super.init(window: window)
        window.isReleasedWhenClosed = false
        window.contentViewController = settings
        window.contentMinSize = NSSize(width: 780, height: 480)
        window.setContentSize(NSSize(width: 860, height: 620))
        window.title = L10n.settingsTitle
        window.toolbarStyle = .unified
        let toolbar = NSToolbar(identifier: "CapsheSettings")
        toolbar.delegate = settings
        toolbar.displayMode = .iconOnly
        window.toolbar = toolbar
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("CapsheSettingsWindow")
        settings.detail.onMenuBarToggle = { [weak self] visible in
            self?.onMenuBarToggle?(visible)
        }
        settings.detail.onLaunch = { [weak self] in
            guard let self else { return }
            self.isStartup = false
            self.window?.close()
            self.onLaunch?()
        }
    }

    required init?(coder: NSCoder) { nil }

    func showAsStartupDialog() {
        present(startup: true, permissions: true)
    }

    func showAsSettings(focusingPermissions: Bool? = nil) {
        present(startup: false, permissions: focusingPermissions ?? !AppPermission.allRequiredGranted)
    }

    private func present(startup: Bool, permissions: Bool) {
        isStartup = startup
        settings.present(startup: startup, permissions: permissions)
        showWindow(nil)
        NSApp.activate()
    }

    func dismissStartupDialogForExternalOpen() {
        guard isStartup else { return }
        isStartup = false
        window?.close()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        settings.detail.refreshPermissionStatus()
    }

    func windowWillClose(_ notification: Notification) {
        settings.detail.dismiss()
        if isStartup { NSApp.terminate(nil) }
    }
}
