import AppKit
import Carbon
import SwiftUI

/// Only one local monitor may own a key press, even when switching panes.
@MainActor @Observable
final class SettingsShortcutRecorder {
    enum Target: Equatable {
        case hotkey(HotkeyManager.HotkeySlot)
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

    func begin(_ next: Target, assign: @escaping (EditorShortcutBinding) -> Void) {
        let stopping = target == next
        cancel()
        guard !stopping, let window = NSApp.keyWindow else { return }
        target = next
        HotkeyManager.shared.beginRecording()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self, weak window] event in
            guard let self, let window, window.isKeyWindow else { return event }
            let key = EditorShortcutBinding(event: event)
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

    private func issue(for key: EditorShortcutBinding, target: Target) -> (title: String, message: String)? {
        let conflict: String?
        switch target {
        case .editor(let action):
            conflict = EditorShortcutRegistry.validationMessage(for: key, assigningTo: action)
        case .hotkey(.clipboard):
            conflict = EditorShortcutRegistry.validationMessage(for: key, assigningTo: .toolbar(.confirm))
        case .hotkey(.fileSave):
            conflict = EditorShortcutRegistry.validationMessage(for: key, assigningTo: .toolbar(.save))
        case .hotkey(let slot):
            guard key.modifiers != 0 || HotkeyManager.isFunctionKey(key.keyCode) else {
                return (L10n.shortcutNeedsModifierTitle, L10n.shortcutNeedsModifier)
            }
            if let action = EditorShortcutAction.allCases.first(where: {
                EditorShortcutRegistry.binding(for: $0) == key
            }) {
                conflict = L10n.editorShortcutConflict(action.localizedTitle)
            } else {
                conflict = HotkeyManager.shared.hotkeyConflictMessage(
                    forKeyCode: key.keyCode, modifiers: key.modifiers, assigningTo: slot
                )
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
                Defaults.resetShortcutHotkeysToDefaults()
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
                        entry.assign(Int(key.keyCode), Int(key.modifiers))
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
                    entry.clear()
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
        let slot: HotkeyManager.HotkeySlot
        let title: String
        let value: String
        let customized: Bool
        let clear: () -> Void
        let assign: (Int, Int) -> Void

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
            Entry(slot: .screenshot, title: L10n.shortcutHeader,
                    value: HotkeyManager.currentDisplayString() ?? L10n.shortcutDefaultDisplay,
                    customized: Defaults.hasCustomScreenshotHotkey, clear: Defaults.clearScreenshotHotkey) {
                Defaults.screenshotHotkeyKeyCode = $0
                Defaults.screenshotHotkeyModifiers = $1
            },
            Entry(slot: .fullScreenScreenshot, title: L10n.fullScreenScreenshotShortcutHeader,
                    value: HotkeyManager.currentFullScreenScreenshotDisplayString() ?? L10n.fullScreenScreenshotShortcutDefaultDisplay,
                    customized: Defaults.hasCustomFullScreenScreenshotHotkey, clear: Defaults.clearFullScreenScreenshotHotkey) {
                Defaults.fullScreenScreenshotHotkeyKeyCode = $0
                Defaults.fullScreenScreenshotHotkeyModifiers = $1
            },
            Entry(slot: .record, title: L10n.recordShortcutHeader,
                    value: HotkeyManager.currentRecordDisplayString() ?? L10n.recordShortcutDefaultDisplay,
                    customized: Defaults.hasCustomRecordHotkey, clear: Defaults.clearRecordHotkey) {
                Defaults.recordHotkeyKeyCode = $0
                Defaults.recordHotkeyModifiers = $1
            },
            Entry(slot: .quickPin, title: L10n.quickPinShortcutHeader,
                    value: HotkeyManager.currentQuickPinDisplayString() ?? L10n.quickPinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomQuickPinHotkey, clear: Defaults.clearQuickPinHotkey) {
                Defaults.quickPinHotkeyKeyCode = $0
                Defaults.quickPinHotkeyModifiers = $1
            },
            Entry(slot: .selectedImagePin, title: L10n.selectedImagePinShortcutHeader,
                    value: HotkeyManager.currentSelectedImagePinDisplayString() ?? L10n.selectedImagePinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomSelectedImagePinHotkey, clear: Defaults.clearSelectedImagePinHotkey) {
                Defaults.selectedImagePinHotkeyKeyCode = $0
                Defaults.selectedImagePinHotkeyModifiers = $1
            },
            Entry(slot: .clipboardImagePin, title: L10n.clipboardImagePinShortcutHeader,
                    value: HotkeyManager.currentClipboardImagePinDisplayString() ?? L10n.clipboardImagePinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardImagePinHotkey, clear: Defaults.clearClipboardImagePinHotkey) {
                Defaults.clipboardImagePinHotkeyKeyCode = $0
                Defaults.clipboardImagePinHotkeyModifiers = $1
            },
            Entry(slot: .clipboardTextPin, title: L10n.clipboardTextPinShortcutHeader,
                    value: HotkeyManager.currentClipboardTextPinDisplayString() ?? L10n.clipboardTextPinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardTextPinHotkey, clear: Defaults.clearClipboardTextPinHotkey) {
                Defaults.clipboardTextPinHotkeyKeyCode = $0
                Defaults.clipboardTextPinHotkeyModifiers = $1
            },
            Entry(slot: .selectedImageEdit, title: L10n.selectedImageEditShortcutHeader,
                    value: HotkeyManager.currentSelectedImageEditDisplayString() ?? L10n.selectedImageEditShortcutDefaultDisplay,
                    customized: Defaults.hasCustomSelectedImageEditHotkey, clear: Defaults.clearSelectedImageEditHotkey) {
                Defaults.selectedImageEditHotkeyKeyCode = $0
                Defaults.selectedImageEditHotkeyModifiers = $1
            },
            Entry(slot: .clipboardImageEdit, title: L10n.clipboardImageEditShortcutHeader,
                    value: HotkeyManager.currentClipboardImageEditDisplayString() ?? L10n.clipboardImageEditShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardImageEditHotkey, clear: Defaults.clearClipboardImageEditHotkey) {
                Defaults.clipboardImageEditHotkeyKeyCode = $0
                Defaults.clipboardImageEditHotkeyModifiers = $1
            },
            Entry(slot: .finderUpload, title: L10n.fileUploadShortcutHeader,
                    value: HotkeyManager.currentFinderUploadDisplayString() ?? L10n.finderUploadShortcutDefaultDisplay,
                    customized: Defaults.hasCustomFinderUploadHotkey, clear: Defaults.clearFinderUploadHotkey) {
                Defaults.finderUploadHotkeyKeyCode = $0
                Defaults.finderUploadHotkeyModifiers = $1
            },
            Entry(slot: .imageMerge, title: L10n.imageMergeShortcutHeader,
                    value: HotkeyManager.currentImageMergeDisplayString() ?? L10n.imageMergeShortcutDefaultDisplay,
                    customized: Defaults.hasCustomImageMergeHotkey, clear: Defaults.clearImageMergeHotkey) {
                Defaults.imageMergeHotkeyKeyCode = $0
                Defaults.imageMergeHotkeyModifiers = $1
            },
            Entry(slot: .clipboard, title: L10n.clipboardShortcutHeader,
                    value: HotkeyManager.currentClipboardDisplayString() ?? L10n.clipboardShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardHotkey, clear: Defaults.clearClipboardHotkey) {
                Defaults.clipboardHotkeyKeyCode = $0
                Defaults.clipboardHotkeyModifiers = $1
            },
            Entry(slot: .fileSave, title: L10n.fileSaveShortcutHeader,
                    value: HotkeyManager.currentFileSaveDisplayString(),
                    customized: Defaults.hasCustomFileSaveHotkey, clear: Defaults.clearFileSaveHotkey) {
                Defaults.fileSaveHotkeyKeyCode = $0
                Defaults.fileSaveHotkeyModifiers = $1
            }
        ]
    }
}
