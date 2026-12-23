import AppKit
import Carbon
import SwiftUI

/// Only one local monitor may own a key press, even when switching panes.
@MainActor @Observable
final class SettingsShortcutRecorder {
    enum Target: Equatable {
        case hotkey(HotkeySlot)
        case editor(EditorShortcutAction)

        var defaultBinding: ShortcutBinding? {
            switch self {
            case .hotkey(let slot): slot.defaultHotkey.binding
            case .editor(let action): action.defaultBinding
            }
        }
    }

    private(set) var target: Target?
    @ObservationIgnored private var monitor: Any?

    func cancel() {
        guard target != nil else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        target = nil
        HotkeyManager.shared.endRecording()
    }

    func record(_ action: EditorShortcutAction) {
        begin(.editor(action)) { EditorShortcutRegistry.setBinding($0, for: action) }
    }

    func clear(_ target: Target) {
        switch target {
        case .hotkey(let slot):
            Defaults.setHotkey(.disabled, for: slot)
            if self.target == nil {
                NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
            }
        case .editor(let action):
            EditorShortcutRegistry.disable(action)
        }
        cancel()
    }

    func restore(_ target: Target) {
        cancel()
        if let key = target.defaultBinding, let issue = issue(for: key, target: target) {
            showIssue(title: issue.title, message: issue.message)
            return
        }
        switch target {
        case .hotkey(let slot):
            Defaults.setHotkey(slot.defaultHotkey, for: slot)
            NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
        case .editor(let action):
            EditorShortcutRegistry.restoreDefault(for: action)
        }
    }

    // 批量还原前只检查本次不会被重置的绑定，避免写到一半才发现冲突
    func restoreAllHotkeys() {
        cancel()
        let editor = Defaults.editorShortcutConfiguration
        for slot in HotkeySlot.allCases {
            if let key = slot.defaultHotkey.binding,
               let conflict = EditorShortcutAction.allCases.first(where: {
                   $0.hotkeySlot == nil && editor.binding(for: $0) == key
               }) {
                showIssue(title: key.displayString + " " + L10n.shortcutConflictTitle,
                          message: L10n.editorShortcutConflict(conflict.localizedTitle))
                return
            }
        }
        for slot in HotkeySlot.allCases { Defaults.setHotkey(slot.defaultHotkey, for: slot) }
        NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
    }

    func restoreAllEditorShortcuts() {
        cancel()
        for action in EditorShortcutAction.allCases {
            if let key = action.defaultBinding, let conflict = HotkeySlot.conflict(for: key, globalsOnly: true) {
                showIssue(title: key.displayString + " " + L10n.shortcutConflictTitle, message: conflict)
                return
            }
        }
        EditorShortcutRegistry.restoreAllDefaults()
    }

    private func showIssue(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        if let window = NSApp.keyWindow {
            alert.beginSheetModal(for: window)
        } else {
            alert.runModal()
        }
    }

    func begin(_ next: Target, assign: @escaping (ShortcutBinding) -> Void) {
        let stopping = target == next
        cancel()
        guard !stopping, let window = NSApp.keyWindow else { return }
        target = next
        HotkeyManager.shared.beginRecording()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self, weak window] event in
            guard let self, let window, window.isKeyWindow else { return event }
            let key = ShortcutBinding(event: event)
            if key.keyCode == UInt32(kVK_Escape), key.modifiers == 0 {
                self.cancel()
                return nil
            }
            if key.modifiers == 0, key.keyCode == UInt32(kVK_Delete) || key.keyCode == UInt32(kVK_ForwardDelete) {
                self.clear(next)
                return nil
            }
            if let issue = self.issue(for: key, target: next) {
                self.cancel()
                self.showIssue(title: issue.title, message: issue.message)
            } else {
                assign(key)
                self.cancel()
            }
            return nil
        }
        if monitor == nil { cancel() }
    }

    private func issue(for key: ShortcutBinding, target: Target) -> (title: String, message: String)? {
        let conflict: String?
        switch target {
        case .editor(let action):
            conflict = EditorShortcutRegistry.validationMessage(for: key, assigningTo: action)
        case .hotkey(.clipboard):
            conflict = EditorShortcutRegistry.validationMessage(for: key, assigningTo: .toolbar(.confirm))
        case .hotkey(.fileSave):
            conflict = EditorShortcutRegistry.validationMessage(for: key, assigningTo: .toolbar(.save))
        case .hotkey(let slot):
            guard key.isValidGlobalHotkey else {
                return (L10n.shortcutNeedsModifierTitle, L10n.shortcutNeedsModifier)
            }
            if let action = EditorShortcutAction.allCases.first(where: {
                EditorShortcutRegistry.binding(for: $0) == key
            }) {
                conflict = L10n.editorShortcutConflict(action.localizedTitle)
            } else {
                conflict = HotkeySlot.conflict(for: key, assigningTo: slot)
            }
        }
        return conflict.map { (L10n.shortcutConflictTitle, $0) }
    }
}

struct ShortcutSettingsPane: View {
    let recorder: SettingsShortcutRecorder
    @State private var entries = ShortcutSettingsPane.bindings

    private enum Group: CaseIterable {
        case capture, pin, images, editor
        var title: String {
            switch self {
            case .capture: L10n.settingsCaptureShortcuts
            case .pin: L10n.settingsPinShortcuts
            case .images: L10n.settingsImageShortcuts
            case .editor: L10n.settingsEditorShortcuts
            }
        }
    }

    var body: some View {
        ForEach(Group.allCases, id: \.self) { group in
            Section(group.title) {
                ForEach(entries.filter { $0.group == group }, id: \.slot) { entry in
                    shortcut(entry)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .hotkeyDidChange)) { _ in
            entries = Self.bindings
        }

        Section {
            Button(L10n.toolbarSettingsReset) {
                recorder.restoreAllHotkeys()
            }
        }
    }

    private func shortcut(_ entry: Entry) -> some View {
        let active = recorder.target == .hotkey(entry.slot)
        return LabeledContent(entry.title) {
            HStack(spacing: 10) {
                Button {
                    recorder.begin(.hotkey(entry.slot)) { key in
                        Defaults.setHotkey(.key(key), for: entry.slot)
                    }
                } label: {
                    Text(active ? L10n.shortcutWaiting : entry.value)
                        .frame(minWidth: 112)
                }
                .tint(active ? Color.accentColor : nil)
                .help(L10n.shortcutSet)
                .accessibilityLabel(entry.title)
                .accessibilityValue(active ? L10n.shortcutWaiting : entry.value)
                Button {
                    recorder.clear(.hotkey(entry.slot))
                } label: {
                    Image(systemName: "xmark.circle")
                }
                .buttonStyle(.borderless)
                .disabled(!entry.assigned)
                .help(L10n.toolbarSettingsShortcutClear)
                .accessibilityLabel(L10n.toolbarSettingsShortcutClear)
                Button {
                    recorder.restore(.hotkey(entry.slot))
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .disabled(!entry.customized || active)
                .help(L10n.shortcutRestore)
                .accessibilityLabel(L10n.shortcutRestore)
            }
        }
    }

    private struct Entry {
        let slot: HotkeySlot
        let title: String
        let value: String
        let assigned: Bool
        let customized: Bool

        init(_ slot: HotkeySlot, _ title: String) {
            self.slot = slot
            self.title = title
            let hotkey = slot.hotkey
            assigned = hotkey != .disabled
            customized = hotkey != slot.defaultHotkey
            value = hotkey.displayString ?? L10n.shortcutNotSet
        }

        var group: Group {
            switch slot {
            case .screenshot, .fullScreenScreenshot, .record: .capture
            case .quickPin, .selectedImagePin, .clipboardImagePin, .clipboardTextPin: .pin
            case .selectedImageEdit, .clipboardImageEdit: .images
            case .clipboard, .fileSave: .editor
            }
        }
    }

    private static var bindings: [Entry] {
        [
            Entry(.screenshot, L10n.shortcutHeader),
            Entry(.fullScreenScreenshot, L10n.fullScreenScreenshotShortcutHeader),
            Entry(.record, L10n.recordShortcutHeader),
            Entry(.quickPin, L10n.quickPinShortcutHeader),
            Entry(.selectedImagePin, L10n.selectedImagePinShortcutHeader),
            Entry(.clipboardImagePin, L10n.clipboardImagePinShortcutHeader),
            Entry(.clipboardTextPin, L10n.clipboardTextPinShortcutHeader),
            Entry(.selectedImageEdit, L10n.selectedImageEditShortcutHeader),
            Entry(.clipboardImageEdit, L10n.clipboardImageEditShortcutHeader),
            Entry(.clipboard, L10n.clipboardShortcutHeader),
            Entry(.fileSave, L10n.fileSaveShortcutHeader),
        ]
    }
}
