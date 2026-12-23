import AppKit
import Carbon

enum Hotkey: Equatable {
    case disabled
    case doubleTapCommand
    case key(ShortcutBinding)

    var binding: ShortcutBinding? {
        guard case .key(let binding) = self else { return nil }
        return binding
    }

    var displayString: String? {
        switch self {
        case .disabled: nil
        case .doubleTapCommand: L10n.shortcutDefaultDisplay
        case .key(let binding): binding.displayString
        }
    }
}

enum HotkeySlot: String, CaseIterable {
    case screenshot, fullScreenScreenshot, record
    case quickPin, selectedImagePin, clipboardImagePin, clipboardTextPin
    case selectedImageEdit, clipboardImageEdit
    case clipboard, fileSave

    var isGlobal: Bool { self != .clipboard && self != .fileSave }

    var defaultHotkey: Hotkey {
        switch self {
        case .screenshot, .clipboard: .doubleTapCommand
        case .fileSave: .key(ShortcutBinding(keyCode: UInt32(kVK_ANSI_S), modifiers: UInt32(cmdKey)))
        default: .disabled
        }
    }

    var hotkey: Hotkey { Defaults.hotkey(for: self) }
    var binding: ShortcutBinding? { hotkey.binding }

    private var conflictMessage: String {
        switch self {
        case .screenshot: L10n.shortcutConflictScreenshot
        case .fullScreenScreenshot: L10n.shortcutConflictFullScreenScreenshot
        case .record: L10n.shortcutConflictRecord
        case .quickPin: L10n.shortcutConflictQuickPin
        case .selectedImagePin: L10n.shortcutConflictSelectedImagePin
        case .clipboardImagePin: L10n.shortcutConflictClipboardImagePin
        case .clipboardTextPin: L10n.shortcutConflictClipboardTextPin
        case .selectedImageEdit: L10n.shortcutConflictSelectedImageEdit
        case .clipboardImageEdit: L10n.shortcutConflictClipboardImageEdit
        case .clipboard: L10n.shortcutConflictClipboard
        case .fileSave: L10n.shortcutConflictFileSave
        }
    }

    static func conflict(
        for candidate: ShortcutBinding, assigningTo slot: Self? = nil, globalsOnly: Bool = false
    ) -> String? {
        if slot != .screenshot, candidate == screenshot.binding?.countdownVariant {
            return L10n.shortcutConflictCountdown
        }
        let countdown = slot == .screenshot ? candidate.countdownVariant : nil
        for other in allCases where other != slot && (!globalsOnly || other.isGlobal) {
            guard let key = other.binding else { continue }
            if key == candidate || key == countdown { return other.conflictMessage }
        }
        return nil
    }
}

struct ShortcutBinding: Codable, Equatable {
    let keyCode: UInt32
    let modifiers: UInt32

    init(keyCode: UInt32, modifiers: UInt32) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    init(event: NSEvent) {
        self.init(keyCode: UInt32(event.keyCode), modifiers: HotkeyManager.carbonModifiers(from: event.modifierFlags))
    }

    var isValidGlobalHotkey: Bool { modifiers != 0 || HotkeyManager.isFunctionKey(keyCode) }

    var countdownVariant: Self? {
        guard modifiers & UInt32(optionKey) == 0 else { return nil }
        return Self(keyCode: keyCode, modifiers: modifiers | UInt32(optionKey))
    }

    var displayString: String {
        HotkeyManager.modifierString(modifiers) + HotkeyManager.keyString(keyCode)
    }

    func matches(_ event: NSEvent) -> Bool {
        self == Self(event: event)
    }
}

final class HotkeyManager {
    static let shared = HotkeyManager()

    private static let signature: OSType = 0x4341_5043 // CAPC
    private var registrations: [UInt32: (ref: EventHotKeyRef, callback: () -> Void)] = [:]
    private var nextID: UInt32 = 1
    private var eventHandlerRef: EventHandlerRef?
    private(set) var isRecording = false

    private init() {}

    deinit {
        unregisterAll()
        if let eventHandlerRef { RemoveEventHandler(eventHandlerRef) }
    }

    func unregisterAll() {
        for entry in registrations.values { UnregisterEventHotKey(entry.ref) }
        registrations.removeAll(keepingCapacity: true)
    }

    func register(_ slot: HotkeySlot, callback: @escaping () -> Void) {
        guard slot.isGlobal, let binding = slot.binding else { return }
        register(binding, callback: callback)
    }

    func registerCountdown(callback: @escaping () -> Void) {
        guard let binding = HotkeySlot.screenshot.binding?.countdownVariant else { return }
        register(binding, callback: callback)
    }

    private func register(_ binding: ShortcutBinding, callback: @escaping () -> Void) {
        installEventHandlerIfNeeded()
        guard eventHandlerRef != nil else { return }
        let id = EventHotKeyID(signature: Self.signature, id: nextID)
        nextID &+= 1
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(binding.keyCode, binding.modifiers, id, GetApplicationEventTarget(), 0, &ref)
        if status == noErr, let ref {
            registrations[id.id] = (ref, callback)
        }
    }

    func beginRecording() {
        isRecording = true
        NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
    }

    func endRecording() {
        isRecording = false
        NotificationCenter.default.post(name: .hotkeyDidChange, object: nil)
    }

    private func installEventHandlerIfNeeded() {
        guard eventHandlerRef == nil else { return }
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(
            GetEventDispatcherTarget(),
            { (_, eventRef, userData) -> OSStatus in
                guard let userData = userData else { return OSStatus(eventNotHandledErr) }
                let mgr = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()

                var hkID = EventHotKeyID()
                let status = GetEventParameter(
                    eventRef,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hkID
                )

                guard status == noErr, hkID.signature == HotkeyManager.signature,
                      let entry = mgr.registrations[hkID.id] else { return OSStatus(eventNotHandledErr) }
                MainRunLoopScheduler.perform(entry.callback)
                return noErr
            },
            1, &spec, selfPtr, &eventHandlerRef
        )
    }

    // MARK: - Keycode helpers

    static func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        let activeMask: NSEvent.ModifierFlags = [.command, .shift, .option, .control]
        let mods = flags.intersection(activeMask)
        var carbonMods: UInt32 = 0
        if mods.contains(.command) { carbonMods |= UInt32(cmdKey) }
        if mods.contains(.shift)   { carbonMods |= UInt32(shiftKey) }
        if mods.contains(.option)  { carbonMods |= UInt32(optionKey) }
        if mods.contains(.control) { carbonMods |= UInt32(controlKey) }
        return carbonMods
    }

    static func isFunctionKey(_ keyCode: UInt32) -> Bool {
        let codes: Set<UInt32> = [
            UInt32(kVK_F1), UInt32(kVK_F2), UInt32(kVK_F3), UInt32(kVK_F4),
            UInt32(kVK_F5), UInt32(kVK_F6), UInt32(kVK_F7), UInt32(kVK_F8),
            UInt32(kVK_F9), UInt32(kVK_F10), UInt32(kVK_F11), UInt32(kVK_F12),
            UInt32(kVK_F13), UInt32(kVK_F14), UInt32(kVK_F15), UInt32(kVK_F16),
            UInt32(kVK_F17), UInt32(kVK_F18), UInt32(kVK_F19), UInt32(kVK_F20),
        ]
        return codes.contains(keyCode)
    }

    static func modifierString(_ m: UInt32) -> String {
        var s = ""
        if m & UInt32(controlKey) != 0 { s += "\u{2303}" }
        if m & UInt32(optionKey) != 0  { s += "\u{2325}" }
        if m & UInt32(shiftKey) != 0   { s += "\u{21E7}" }
        if m & UInt32(cmdKey) != 0     { s += "\u{2318}" }
        return s
    }

    static func keyString(_ keyCode: UInt32) -> String {
        if let mapped = keyMap[keyCode] { return mapped }
        return "Key \(keyCode)"
    }

    // MARK: - NSMenuItem integration

    static func apply(_ slot: HotkeySlot, to item: NSMenuItem) {
        let hotkey = slot.hotkey
        guard let binding = hotkey.binding else {
            item.keyEquivalent = hotkey == .doubleTapCommand ? "⌘" : ""
            item.keyEquivalentModifierMask = hotkey == .doubleTapCommand ? .command : []
            return
        }
        let kc = binding.keyCode
        let mods = binding.modifiers
        var flags: NSEvent.ModifierFlags = []
        if mods & UInt32(cmdKey) != 0     { flags.insert(.command) }
        if mods & UInt32(shiftKey) != 0   { flags.insert(.shift) }
        if mods & UInt32(optionKey) != 0  { flags.insert(.option) }
        if mods & UInt32(controlKey) != 0 { flags.insert(.control) }

        let key: String
        if let special = menuKeyCharMap[kc] {
            key = special
        } else {
            let display = keyString(kc)
            guard !display.hasPrefix("Key ") else {
                item.keyEquivalent = ""
                item.keyEquivalentModifierMask = []
                return
            }
            key = display.lowercased()
        }
        item.keyEquivalent = key
        item.keyEquivalentModifierMask = flags
    }

    private static let menuKeyCharMap: [UInt32: String] = [
        UInt32(kVK_F1): "\u{F704}", UInt32(kVK_F2): "\u{F705}", UInt32(kVK_F3): "\u{F706}",
        UInt32(kVK_F4): "\u{F707}", UInt32(kVK_F5): "\u{F708}", UInt32(kVK_F6): "\u{F709}",
        UInt32(kVK_F7): "\u{F70A}", UInt32(kVK_F8): "\u{F70B}", UInt32(kVK_F9): "\u{F70C}",
        UInt32(kVK_F10): "\u{F70D}", UInt32(kVK_F11): "\u{F70E}", UInt32(kVK_F12): "\u{F70F}",
        UInt32(kVK_F13): "\u{F710}", UInt32(kVK_F14): "\u{F711}", UInt32(kVK_F15): "\u{F712}",
        UInt32(kVK_F16): "\u{F713}", UInt32(kVK_F17): "\u{F714}", UInt32(kVK_F18): "\u{F715}",
        UInt32(kVK_F19): "\u{F716}", UInt32(kVK_F20): "\u{F717}",
        UInt32(kVK_Space): " ", UInt32(kVK_Return): "\r", UInt32(kVK_Tab): "\t",
        UInt32(kVK_Delete): "\u{7F}", UInt32(kVK_ForwardDelete): "\u{F728}",
        UInt32(kVK_Escape): "\u{1B}",
        UInt32(kVK_LeftArrow): "\u{F702}", UInt32(kVK_RightArrow): "\u{F703}",
        UInt32(kVK_UpArrow): "\u{F700}", UInt32(kVK_DownArrow): "\u{F701}",
        UInt32(kVK_Home): "\u{F729}", UInt32(kVK_End): "\u{F72B}",
        UInt32(kVK_PageUp): "\u{F72C}", UInt32(kVK_PageDown): "\u{F72D}",
    ]

    private static let keyMap: [UInt32: String] = [
        UInt32(kVK_ANSI_A): "A", UInt32(kVK_ANSI_B): "B", UInt32(kVK_ANSI_C): "C",
        UInt32(kVK_ANSI_D): "D", UInt32(kVK_ANSI_E): "E", UInt32(kVK_ANSI_F): "F",
        UInt32(kVK_ANSI_G): "G", UInt32(kVK_ANSI_H): "H", UInt32(kVK_ANSI_I): "I",
        UInt32(kVK_ANSI_J): "J", UInt32(kVK_ANSI_K): "K", UInt32(kVK_ANSI_L): "L",
        UInt32(kVK_ANSI_M): "M", UInt32(kVK_ANSI_N): "N", UInt32(kVK_ANSI_O): "O",
        UInt32(kVK_ANSI_P): "P", UInt32(kVK_ANSI_Q): "Q", UInt32(kVK_ANSI_R): "R",
        UInt32(kVK_ANSI_S): "S", UInt32(kVK_ANSI_T): "T", UInt32(kVK_ANSI_U): "U",
        UInt32(kVK_ANSI_V): "V", UInt32(kVK_ANSI_W): "W", UInt32(kVK_ANSI_X): "X",
        UInt32(kVK_ANSI_Y): "Y", UInt32(kVK_ANSI_Z): "Z",
        UInt32(kVK_ANSI_0): "0", UInt32(kVK_ANSI_1): "1", UInt32(kVK_ANSI_2): "2",
        UInt32(kVK_ANSI_3): "3", UInt32(kVK_ANSI_4): "4", UInt32(kVK_ANSI_5): "5",
        UInt32(kVK_ANSI_6): "6", UInt32(kVK_ANSI_7): "7", UInt32(kVK_ANSI_8): "8",
        UInt32(kVK_ANSI_9): "9",
        UInt32(kVK_ANSI_Minus): "-", UInt32(kVK_ANSI_Equal): "=",
        UInt32(kVK_ANSI_LeftBracket): "[", UInt32(kVK_ANSI_RightBracket): "]",
        UInt32(kVK_ANSI_Backslash): "\\", UInt32(kVK_ANSI_Semicolon): ";",
        UInt32(kVK_ANSI_Quote): "'", UInt32(kVK_ANSI_Comma): ",",
        UInt32(kVK_ANSI_Period): ".", UInt32(kVK_ANSI_Slash): "/",
        UInt32(kVK_ANSI_Grave): "`",
        UInt32(kVK_F1): "F1", UInt32(kVK_F2): "F2", UInt32(kVK_F3): "F3",
        UInt32(kVK_F4): "F4", UInt32(kVK_F5): "F5", UInt32(kVK_F6): "F6",
        UInt32(kVK_F7): "F7", UInt32(kVK_F8): "F8", UInt32(kVK_F9): "F9",
        UInt32(kVK_F10): "F10", UInt32(kVK_F11): "F11", UInt32(kVK_F12): "F12",
        UInt32(kVK_F13): "F13", UInt32(kVK_F14): "F14", UInt32(kVK_F15): "F15",
        UInt32(kVK_F16): "F16", UInt32(kVK_F17): "F17", UInt32(kVK_F18): "F18",
        UInt32(kVK_F19): "F19", UInt32(kVK_F20): "F20",
        UInt32(kVK_Space): "Space", UInt32(kVK_Return): "Return", UInt32(kVK_Tab): "Tab",
        UInt32(kVK_Delete): "Delete", UInt32(kVK_ForwardDelete): "Fwd Del",
        UInt32(kVK_Escape): "Esc",
        UInt32(kVK_LeftArrow): "\u{2190}", UInt32(kVK_RightArrow): "\u{2192}",
        UInt32(kVK_UpArrow): "\u{2191}", UInt32(kVK_DownArrow): "\u{2193}",
        UInt32(kVK_Home): "Home", UInt32(kVK_End): "End",
        UInt32(kVK_PageUp): "PgUp", UInt32(kVK_PageDown): "PgDn",
    ]
}
