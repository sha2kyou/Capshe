import AppKit
import Carbon
import SwiftUI

/// Only one local monitor may own a key press, even when switching panes.
@MainActor @Observable
final class SettingsShortcutRecorder {
    enum Target: Equatable {
        case hotkey(HotkeySlot)
        case editor(EditorShortcutAction)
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
            if let issue = self.issue(for: key, target: next) {
                self.cancel()
                let alert = NSAlert()
                alert.messageText = issue.title
                alert.informativeText = issue.message
                alert.beginSheetModal(for: window)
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
                recorder.cancel()
                for slot in HotkeySlot.allCases { Defaults.setHotkey(nil, for: slot) }
                NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
            }
        }
    }

    private func shortcut(_ entry: Entry) -> some View {
        let active = recorder.target == .hotkey(entry.slot)
        return LabeledContent(entry.title) {
            HStack(spacing: 10) {
                Button {
                    recorder.begin(.hotkey(entry.slot)) { key in
                        Defaults.setHotkey(key, for: entry.slot)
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
                    recorder.cancel()
                    Defaults.setHotkey(nil, for: entry.slot)
                    NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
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
        let customized: Bool

        init(_ slot: HotkeySlot, _ title: String) {
            self.slot = slot
            self.title = title
            customized = Defaults.hotkey(for: slot) != nil
            value = slot.binding?.displayString
                ?? (slot == .screenshot || slot == .clipboard ? L10n.shortcutDefaultDisplay : L10n.shortcutNotSet)
        }

        var group: Group {
            switch slot {
            case .screenshot, .fullScreenScreenshot, .record: .capture
            case .quickPin, .selectedImagePin, .clipboardImagePin, .clipboardTextPin: .pin
            case .selectedImageEdit, .clipboardImageEdit, .finderUpload, .imageMerge: .images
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
            Entry(.finderUpload, L10n.fileUploadShortcutHeader),
            Entry(.imageMerge, L10n.imageMergeShortcutHeader),
            Entry(.clipboard, L10n.clipboardShortcutHeader),
            Entry(.fileSave, L10n.fileSaveShortcutHeader),
        ]
    }
}
