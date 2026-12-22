import AppKit
import SwiftUI

private final class SettingsWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
        if modifiers == .command, event.charactersIgnoringModifiers?.lowercased() == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

/// Capshe uses an AppKit application delegate and has no SwiftUI App scene.
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    static let shared = SettingsWindowController()

    var onMenuBarToggle: ((Bool) -> Void)?
    var onLaunch: (() -> Void)?
    private var session: SettingsSession?
    private var lastTab: SettingsTab = .general

    private init() {
        let window = SettingsWindow(
            contentRect: NSRect(x: 0, y: 0, width: 840, height: 580),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        super.init(window: window)
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 730, height: 460)
        window.toolbarStyle = .unified
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("CapsheSettingsWindow")
    }

    required init?(coder: NSCoder) { nil }

    func showAsStartupDialog() {
        present(startup: true, permissions: true)
    }

    func showAsSettings(focusingPermissions: Bool? = nil) {
        present(startup: false, permissions: focusingPermissions ?? !AppPermission.allRequiredGranted)
    }

    private func present(startup: Bool, permissions: Bool) {
        guard let window else { return }
        if let session, session.isStartup == startup {
            if permissions { session.tab = .permissions }
        } else {
            session?.recorder.cancel()
            let state = SettingsSession(window: window, startup: startup, tab: permissions ? .permissions : lastTab)
            session = state
            let settings = SettingsView(session: state, menuBarChanged: { [weak self] visible in
                self?.onMenuBarToggle?(visible)
            }, launch: { [weak self] in
                guard let self, AppPermission.allRequiredGranted else { return }
                self.dismissStartupDialogForExternalOpen()
                self.onLaunch?()
            })
            let host = NSHostingController(rootView: settings)
            host.sizingOptions = []
            let frame = window.frame
            window.contentViewController = host
            window.setFrame(frame, display: false)
        }
        showWindow(nil)
        NSApp.activate()
    }

    func dismissStartupDialogForExternalOpen() {
        guard let session, session.isStartup else { return }
        lastTab = .general
        session.recorder.cancel()
        self.session = nil
        window?.close()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        session?.refreshPermissions()
    }

    func windowDidResignKey(_ notification: Notification) {
        session?.recorder.cancel()
    }

    func windowWillClose(_ notification: Notification) {
        let shouldQuit = session?.isStartup == true
        if let session { lastTab = session.tab }
        session?.recorder.cancel()
        session = nil
        // Release the SwiftUI tree, including unsaved credentials and provider logs.
        window?.contentViewController = nil
        if shouldQuit { NSApp.terminate(nil) }
    }
}
