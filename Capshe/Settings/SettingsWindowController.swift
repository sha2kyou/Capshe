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

    func showAsSettings(menuBarChanged: @escaping (Bool) -> Void) {
        guard let window else { return }
        let needsPermissions = !AppPermission.allRequiredGranted
        if let session {
            if needsPermissions { session.tab = .permissions }
        } else {
            let state = SettingsSession(window: window, tab: needsPermissions ? .permissions : lastTab)
            session = state
            let settings = SettingsView(session: state, menuBarChanged: menuBarChanged)
            let host = NSHostingController(rootView: settings)
            host.sizingOptions = []
            let frame = window.frame
            window.contentViewController = host
            window.setFrame(frame, display: false)
        }
        showWindow(nil)
        NSApp.activate()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        session?.refreshPermissions()
    }

    func windowDidResignKey(_ notification: Notification) {
        session?.recorder.cancel()
    }

    func windowWillClose(_ notification: Notification) {
        if let session { lastTab = session.tab }
        session?.recorder.cancel()
        session = nil
        // Release the SwiftUI tree, including unsaved credentials and provider logs.
        window?.contentViewController = nil
    }
}
