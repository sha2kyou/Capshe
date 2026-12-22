import AppKit

private struct DoubleTapCommandSequence {
    enum Outcome {
        /// Nothing to act on.
        case idle
        /// Second ⌘ press inside the window: regular screenshot.
        case doubleTap
        /// Second ⌥⌘ press inside the window: countdown screenshot.
        case countdown
    }

    private var lastPressTime: TimeInterval = 0
    private var lastPressOption = false
    private var commandIsDown = false
    private var otherKeyPressed = false

    mutating func reset() {
        lastPressTime = 0
        commandIsDown = false
        otherKeyPressed = false
    }

    /// A key press or modifier that is not a bare ⌘ press interrupts the sequence.
    mutating func registerInterruption() {
        otherKeyPressed = true
    }

    mutating func handle(
        commandIsDown: Bool,
        optionIsDown: Bool,
        hasDisruptiveModifiers: Bool,
        at time: TimeInterval,
        interval: TimeInterval
    ) -> Outcome {
        if hasDisruptiveModifiers {
            otherKeyPressed = true
            self.commandIsDown = commandIsDown
            return .idle
        }

        var outcome = Outcome.idle
        if commandIsDown && !self.commandIsDown {
            let withinWindow = (time - lastPressTime) < interval
            // Both presses must share the same Option state — a sequence that
            // mixes ⌘ then ⌥⌘ is treated as a fresh first press, not a double-tap.
            let isDoubleTap = !otherKeyPressed
                && withinWindow
                && lastPressOption == optionIsDown

            if isDoubleTap {
                outcome = optionIsDown ? .countdown : .doubleTap
                lastPressTime = 0
            } else {
                lastPressTime = time
                lastPressOption = optionIsDown
            }
            otherKeyPressed = false
        }

        self.commandIsDown = commandIsDown
        return outcome
    }
}

final class KeyMonitor {
    static let accessibilityDidChange = Notification.Name("capshe.accessibilityDidChange")

    /// Master switch. When false, neither trigger fires (used during shortcut recording).
    var isEnabled: Bool = true {
        didSet {
            if !isEnabled { sequence.reset() }
        }
    }

    /// Plain double-tap ⌘ → regular screenshot. Disabled when a custom hotkey is registered.
    var isRegularDoubleTapEnabled: Bool = true {
        didSet { if !isRegularDoubleTapEnabled { sequence.reset() } }
    }

    private var permissionObserver: NSObjectProtocol?
    private var appActivationObserver: NSObjectProtocol?
    private var eventTap: CFMachPort?
    private var eventTapSource: CFRunLoopSource?
    private var sequence = DoubleTapCommandSequence()
    private let onTrigger: () -> Void
    private let onCountdownTrigger: () -> Void

    init(onTrigger: @escaping () -> Void,
         onCountdownTrigger: @escaping () -> Void) {
        self.onTrigger = onTrigger
        self.onCountdownTrigger = onCountdownTrigger
        startMonitoring()
    }

    deinit {
        stopMonitoring()
    }

    private func startMonitoring() {
        // ⌘-Tab is consumed by the system app switcher, so its Tab keyDown never
        // reaches this process: `otherKeyPressed` would stay false and the next
        // single ⌘ tap would look like the second tap of a double-tap. Reset the
        // sequence whenever the frontmost app changes instead.
        appActivationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.sequence.reset()
            self?.startKeyEventsIfPermitted()
        }

        permissionObserver = NotificationCenter.default.addObserver(
            forName: Self.accessibilityDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            self?.startKeyEventsIfPermitted()
        }
        startKeyEventsIfPermitted()
    }

    private func stopMonitoring() {
        if let permissionObserver { NotificationCenter.default.removeObserver(permissionObserver) }
        if let appActivationObserver { NSWorkspace.shared.notificationCenter.removeObserver(appActivationObserver) }
        stopEventTap()
    }

    private func stopEventTap() {
        sequence.reset()
        if let source = eventTapSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            eventTapSource = nil
        }
        if let tap = eventTap {
            CFMachPortInvalidate(tap)
            eventTap = nil
        }
    }

    private func startKeyEventsIfPermitted() {
        guard AppPermission.accessibility.isGranted else {
            stopEventTap()
            return
        }
        guard eventTap == nil else { return }
        let types: [CGEventType] = [.flagsChanged, .keyDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let monitor = Unmanaged<KeyMonitor>.fromOpaque(refcon).takeUnretainedValue()
                monitor.handleTappedEvent(type: type, event: event)
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTap = tap
        eventTapSource = source
    }

    private func handleTappedEvent(type: CGEventType, event: CGEvent) {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
        case .keyDown:
            sequence.registerInterruption()
        case .flagsChanged:
            guard isEnabled else { return }
            let flags = event.flags
            handle(sequence.handle(
                commandIsDown: flags.contains(.maskCommand),
                optionIsDown: flags.contains(.maskAlternate),
                hasDisruptiveModifiers: flags.contains(.maskShift) || flags.contains(.maskControl),
                at: Double(event.timestamp) / 1_000_000_000,
                interval: Defaults.doubleTapInterval
            ))
        default:
            break
        }
    }

    private func handle(_ outcome: DoubleTapCommandSequence.Outcome) {
        switch outcome {
        case .doubleTap:
            guard isRegularDoubleTapEnabled else { return }
            MainRunLoopScheduler.perform { [weak self] in self?.onTrigger() }
        case .countdown:
            MainRunLoopScheduler.perform { [weak self] in self?.onCountdownTrigger() }
        case .idle:
            break
        }
    }
}
