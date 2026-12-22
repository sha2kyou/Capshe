import AppKit
import ApplicationServices
import AVFoundation
import CoreGraphics

enum AppPermission: String {
    case accessibility = "Privacy_Accessibility"
    case screenRecording = "Privacy_ScreenCapture"
    case microphone = "Privacy_Microphone"

    static var allRequiredGranted: Bool {
        accessibility.isGranted && screenRecording.isGranted
    }

    // These checks never display a prompt, including during startup.
    var isGranted: Bool {
        switch self {
        case .accessibility: return AXIsProcessTrusted()
        case .screenRecording: return CGPreflightScreenCaptureAccess()
        case .microphone: return AVAudioApplication.shared.recordPermission == .granted
        }
    }

    enum Action {
        case request, openSettings, granted
    }

    // Accessibility and screen capture don't distinguish denial from a first
    // request. Offer System Settings after one explicit request in this session.
    @MainActor private static var requested: Set<AppPermission> = []

    @MainActor var action: Action {
        if isGranted { return .granted }
        if self == .microphone {
            return AVAudioApplication.shared.recordPermission == .denied ? .openSettings : .request
        }
        return Self.requested.contains(self) ? .openSettings : .request
    }

    @MainActor func authorize(onChange: @escaping @MainActor () -> Void) {
        switch action {
        case .granted:
            onChange()
        case .openSettings:
            openSystemSettings()
        case .request:
            switch self {
            case .accessibility:
                Self.requested.insert(self)
                let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
                _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
            case .screenRecording:
                Self.requested.insert(self)
                _ = CGRequestScreenCaptureAccess()
            case .microphone:
                Self.requestMicrophonePermission { _ in onChange() }
                return
            }
            // The user may still be deciding in a system dialog.
            onChange()
        }
    }

    @MainActor func openSystemSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?\(rawValue)") else { return }
        NSWorkspace.shared.open(url)
    }

    static func requestMicrophonePermission(completion: @escaping @MainActor (Bool) -> Void) {
        AVAudioApplication.requestRecordPermission { granted in
            Task { @MainActor in
                completion(granted)
            }
        }
    }
}
