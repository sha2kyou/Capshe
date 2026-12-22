import AppKit
import Carbon

/// A single event monitor records global shortcuts and local file and history actions.
final class ShortcutSettingsPane: NSView {
    private struct Binding {
        let slot: HotkeyManager.HotkeySlot
        let title: String
        let value: String
        let customized: Bool
        let clear: () -> Void
        let assign: (Int, Int) -> Void

        var requiresModifier: Bool {
            switch slot {
            case .clipboard, .fileSave, .previousHistoryImage, .nextHistoryImage: return false
            default: return true
            }
        }
    }

    private var bindings: [Binding] {
        [
            Binding(slot: .screenshot, title: L10n.shortcutHeader,
                    value: HotkeyManager.currentDisplayString() ?? L10n.shortcutDefaultDisplay,
                    customized: Defaults.hasCustomScreenshotHotkey, clear: Defaults.clearScreenshotHotkey) {
                Defaults.screenshotHotkeyKeyCode = $0
                Defaults.screenshotHotkeyModifiers = $1
            },
            Binding(slot: .fullScreenScreenshot, title: L10n.fullScreenScreenshotShortcutHeader,
                    value: HotkeyManager.currentFullScreenScreenshotDisplayString() ?? L10n.fullScreenScreenshotShortcutDefaultDisplay,
                    customized: Defaults.hasCustomFullScreenScreenshotHotkey, clear: Defaults.clearFullScreenScreenshotHotkey) {
                Defaults.fullScreenScreenshotHotkeyKeyCode = $0
                Defaults.fullScreenScreenshotHotkeyModifiers = $1
            },
            Binding(slot: .record, title: L10n.recordShortcutHeader,
                    value: HotkeyManager.currentRecordDisplayString() ?? L10n.recordShortcutDefaultDisplay,
                    customized: Defaults.hasCustomRecordHotkey, clear: Defaults.clearRecordHotkey) {
                Defaults.recordHotkeyKeyCode = $0
                Defaults.recordHotkeyModifiers = $1
            },
            Binding(slot: .quickPin, title: L10n.quickPinShortcutHeader,
                    value: HotkeyManager.currentQuickPinDisplayString() ?? L10n.quickPinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomQuickPinHotkey, clear: Defaults.clearQuickPinHotkey) {
                Defaults.quickPinHotkeyKeyCode = $0
                Defaults.quickPinHotkeyModifiers = $1
            },
            Binding(slot: .selectedImagePin, title: L10n.selectedImagePinShortcutHeader,
                    value: HotkeyManager.currentSelectedImagePinDisplayString() ?? L10n.selectedImagePinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomSelectedImagePinHotkey, clear: Defaults.clearSelectedImagePinHotkey) {
                Defaults.selectedImagePinHotkeyKeyCode = $0
                Defaults.selectedImagePinHotkeyModifiers = $1
            },
            Binding(slot: .clipboardImagePin, title: L10n.clipboardImagePinShortcutHeader,
                    value: HotkeyManager.currentClipboardImagePinDisplayString() ?? L10n.clipboardImagePinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardImagePinHotkey, clear: Defaults.clearClipboardImagePinHotkey) {
                Defaults.clipboardImagePinHotkeyKeyCode = $0
                Defaults.clipboardImagePinHotkeyModifiers = $1
            },
            Binding(slot: .clipboardTextPin, title: L10n.clipboardTextPinShortcutHeader,
                    value: HotkeyManager.currentClipboardTextPinDisplayString() ?? L10n.clipboardTextPinShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardTextPinHotkey, clear: Defaults.clearClipboardTextPinHotkey) {
                Defaults.clipboardTextPinHotkeyKeyCode = $0
                Defaults.clipboardTextPinHotkeyModifiers = $1
            },
            Binding(slot: .selectedImageEdit, title: L10n.selectedImageEditShortcutHeader,
                    value: HotkeyManager.currentSelectedImageEditDisplayString() ?? L10n.selectedImageEditShortcutDefaultDisplay,
                    customized: Defaults.hasCustomSelectedImageEditHotkey, clear: Defaults.clearSelectedImageEditHotkey) {
                Defaults.selectedImageEditHotkeyKeyCode = $0
                Defaults.selectedImageEditHotkeyModifiers = $1
            },
            Binding(slot: .clipboardImageEdit, title: L10n.clipboardImageEditShortcutHeader,
                    value: HotkeyManager.currentClipboardImageEditDisplayString() ?? L10n.clipboardImageEditShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardImageEditHotkey, clear: Defaults.clearClipboardImageEditHotkey) {
                Defaults.clipboardImageEditHotkeyKeyCode = $0
                Defaults.clipboardImageEditHotkeyModifiers = $1
            },
            Binding(slot: .finderUpload, title: L10n.fileUploadShortcutHeader,
                    value: HotkeyManager.currentFinderUploadDisplayString() ?? L10n.finderUploadShortcutDefaultDisplay,
                    customized: Defaults.hasCustomFinderUploadHotkey, clear: Defaults.clearFinderUploadHotkey) {
                Defaults.finderUploadHotkeyKeyCode = $0
                Defaults.finderUploadHotkeyModifiers = $1
            },
            Binding(slot: .imageMerge, title: L10n.imageMergeShortcutHeader,
                    value: HotkeyManager.currentImageMergeDisplayString() ?? L10n.imageMergeShortcutDefaultDisplay,
                    customized: Defaults.hasCustomImageMergeHotkey, clear: Defaults.clearImageMergeHotkey) {
                Defaults.imageMergeHotkeyKeyCode = $0
                Defaults.imageMergeHotkeyModifiers = $1
            },
            Binding(slot: .historyPanel, title: L10n.historyPanelShortcutHeader,
                    value: HotkeyManager.currentHistoryPanelDisplayString() ?? L10n.historyPanelShortcutDefaultDisplay,
                    customized: Defaults.hasCustomHistoryPanelHotkey, clear: Defaults.clearHistoryPanelHotkey) {
                Defaults.historyPanelHotkeyKeyCode = $0
                Defaults.historyPanelHotkeyModifiers = $1
            },
            Binding(slot: .clipboard, title: L10n.clipboardShortcutHeader,
                    value: HotkeyManager.currentClipboardDisplayString() ?? L10n.clipboardShortcutDefaultDisplay,
                    customized: Defaults.hasCustomClipboardHotkey, clear: Defaults.clearClipboardHotkey) {
                Defaults.clipboardHotkeyKeyCode = $0
                Defaults.clipboardHotkeyModifiers = $1
            },
            Binding(slot: .fileSave, title: L10n.fileSaveShortcutHeader,
                    value: HotkeyManager.currentFileSaveDisplayString(),
                    customized: Defaults.hasCustomFileSaveHotkey, clear: Defaults.clearFileSaveHotkey) {
                Defaults.fileSaveHotkeyKeyCode = $0
                Defaults.fileSaveHotkeyModifiers = $1
            },
            Binding(slot: .previousHistoryImage, title: L10n.previousHistoryImageShortcutHeader,
                    value: HotkeyManager.currentPreviousHistoryImageDisplayString(),
                    customized: Defaults.hasCustomPreviousHistoryImageHotkey, clear: Defaults.clearPreviousHistoryImageHotkey) {
                Defaults.previousHistoryImageHotkeyKeyCode = $0
                Defaults.previousHistoryImageHotkeyModifiers = $1
            },
            Binding(slot: .nextHistoryImage, title: L10n.nextHistoryImageShortcutHeader,
                    value: HotkeyManager.currentNextHistoryImageDisplayString(),
                    customized: Defaults.hasCustomNextHistoryImageHotkey, clear: Defaults.clearNextHistoryImageHotkey) {
                Defaults.nextHistoryImageHotkeyKeyCode = $0
                Defaults.nextHistoryImageHotkeyModifiers = $1
            },
        ]
    }

    private var monitor: Any?
    private var recording: Int?
    private var recordButtons: [NSButton] = []
    private var restoreButtons: [NSButton] = []

    init() {
        super.init(frame: .zero)
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .trailing
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        let initialBindings = bindings
        for (i, binding) in initialBindings.enumerated() {
            let title = NSTextField(wrappingLabelWithString: binding.title)
            title.setContentHuggingPriority(.defaultLow, for: .horizontal)
            title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let record = NSButton(title: binding.value, target: self, action: #selector(begin(_:)))
            record.setAccessibilityLabel(binding.title)
            record.toolTip = L10n.shortcutSet
            record.tag = i
            record.widthAnchor.constraint(greaterThanOrEqualToConstant: 136).isActive = true
            let restore = NSButton(image: NSImage(systemSymbolName: "arrow.counterclockwise",
                                                  accessibilityDescription: L10n.shortcutRestore) ?? NSImage(size: .zero),
                                   target: self, action: #selector(revert(_:)))
            restore.toolTip = L10n.shortcutRestore
            restore.tag = i
            restore.isEnabled = binding.customized
            let row = NSStackView(views: [title, record, restore])
            row.orientation = .horizontal
            row.alignment = .centerY
            row.spacing = 10
            stack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            recordButtons.append(record)
            restoreButtons.append(restore)
            guard i < initialBindings.count - 1 else { continue }
            let separator = NSBox()
            separator.boxType = .separator
            stack.addArrangedSubview(separator)
            separator.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        let reset = NSButton(title: L10n.toolbarSettingsReset, target: self, action: #selector(resetAll))
        stack.addArrangedSubview(reset)
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        for (i, binding) in bindings.enumerated() {
            recordButtons[i].title = recording == i ? L10n.shortcutWaiting : binding.value
            restoreButtons[i].isEnabled = binding.customized && recording != i
        }
    }

    func cancelRecording() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        recording = nil
        HotkeyManager.shared.endRecording()
        refresh()
    }

    @objc private func begin(_ sender: NSButton) {
        let stop = recording == sender.tag
        cancelRecording()
        guard !stop else { return }
        let binding = bindings[sender.tag]
        recording = sender.tag
        HotkeyManager.shared.beginRecording()
        refresh()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            let code = UInt32(event.keyCode)
            let mods = HotkeyManager.carbonModifiers(from: event.modifierFlags)
            if code == UInt32(kVK_Escape), mods == 0 {
                self.cancelRecording()
            } else if binding.requiresModifier && mods == 0 && !HotkeyManager.isFunctionKey(code) {
                self.cancelRecording()
                self.alert(L10n.shortcutNeedsModifierTitle, L10n.shortcutNeedsModifier)
            } else if let conflict = self.conflict(for: event, slot: binding.slot) {
                self.cancelRecording()
                self.alert(L10n.shortcutConflictTitle, conflict)
            } else {
                binding.assign(Int(code), Int(mods))
                self.cancelRecording()
            }
            return nil
        }
    }

    private func conflict(for event: NSEvent, slot: HotkeyManager.HotkeySlot) -> String? {
        let key = EditorShortcutBinding(event: event)
        switch slot {
        case .clipboard:
            return EditorShortcutRegistry.validationMessage(for: key, assigningTo: .toolbar(.confirm))
        case .fileSave:
            return EditorShortcutRegistry.validationMessage(for: key, assigningTo: .toolbar(.save))
        default:
            if let action = EditorShortcutAction.allCases.first(where: {
                EditorShortcutRegistry.binding(for: $0) == key
            }) {
                return L10n.editorShortcutConflict(action.localizedTitle)
            }
            return HotkeyManager.shared.hotkeyConflictMessage(
                forKeyCode: key.keyCode, modifiers: key.modifiers, assigningTo: slot
            )
        }
    }

    private func alert(_ title: String, _ message: String) {
        guard let window else { return }
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.beginSheetModal(for: window, completionHandler: nil)
    }

    @objc private func revert(_ sender: NSButton) {
        cancelRecording()
        bindings[sender.tag].clear()
        bindingsChanged()
    }

    @objc private func resetAll() {
        cancelRecording()
        Defaults.resetShortcutHotkeysToDefaults()
        bindingsChanged()
    }

    private func bindingsChanged() {
        NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
        refresh()
    }
}
