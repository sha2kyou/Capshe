import AppKit
import SwiftUI

/// Shared only while a settings window is open. Each pane reads its current
/// preferences when selected, including changes made from the capture overlay.
@MainActor @Observable
final class SettingsSession {
    @ObservationIgnored weak var window: NSWindow?
    @ObservationIgnored lazy var uploads = UploadSettingsModel()
    let recorder = SettingsShortcutRecorder()
    let isStartup: Bool
    var tab: SettingsTab {
        didSet {
            guard tab != oldValue else { return }
            recorder.cancel()
            window?.title = tab.title
            refreshPermissions()
        }
    }
    var language = Defaults.language {
        didSet {
            Defaults.language = language
            window?.title = tab.title
        }
    }
    private(set) var permissions: [AppPermission: AppPermission.Action] = [:]

    init(window: NSWindow, startup: Bool, tab: SettingsTab) {
        self.window = window
        self.isStartup = startup
        self.tab = tab
        window.title = tab.title
        refreshPermissions()
    }

    var canLaunch: Bool {
        permissions[.accessibility] == .granted && permissions[.screenRecording] == .granted
    }

    func refreshPermissions() {
        guard isStartup || tab == .permissions else { return }
        let current: [AppPermission: AppPermission.Action] = [
            .accessibility: AppPermission.accessibility.action,
            .screenRecording: AppPermission.screenRecording.action,
            .microphone: AppPermission.microphone.action
        ]
        if permissions != current { permissions = current }
    }
}

struct SettingsView: View {
    @Bindable var session: SettingsSession
    let menuBarChanged: (Bool) -> Void
    let launch: () -> Void

    var body: some View {
        NavigationSplitView {
            SettingsSidebar(tab: $session.tab)
        } detail: {
            Form {
                pane
            }
            .formStyle(.grouped)
            .toggleStyle(.switch)
            .id(session.tab)
            .navigationTitle(session.tab.title)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if session.isStartup {
                    HStack {
                        Spacer()
                        Button(L10n.launchApp, action: launch)
                            .keyboardShortcut(.defaultAction)
                            .buttonStyle(.glassProminent)
                            .controlSize(.large)
                            .disabled(!session.canLaunch)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                }
            }
        }
        .id(session.language)
        .environment(\.locale, Locale(identifier: session.language.lprojName))
        .task(id: session.isStartup || session.tab == .permissions) {
            guard session.isStartup || session.tab == .permissions else { return }
            while !Task.isCancelled {
                session.refreshPermissions()
                do { try await Task.sleep(for: .milliseconds(1500)) }
                catch { return }
            }
        }
    }

    @ViewBuilder private var pane: some View {
        switch session.tab {
        case .general: GeneralSettingsPane(language: $session.language, isStartup: session.isStartup,
                                           menuBarChanged: menuBarChanged)
        case .shortcuts: ShortcutSettingsPane(recorder: session.recorder)
        case .permissions: PermissionSettingsPane(session: session)
        case .capture: CaptureSettingsPane()
        case .recording: RecordingSettingsPane()
        case .toolbar: ToolbarSettingsPane(recorder: session.recorder)
        case .files: FileSettingsPane(session: session)
        case .upload: UploadSettingsPane(model: session.uploads)
        case .about: AboutSettingsPane()
        }
    }
}

/// Keep the existing Defaults setters as the persistence and normalization boundary.
extension Binding {
    func saving(_ write: @escaping (Value) -> Void) -> Binding<Value> {
        Binding(get: { wrappedValue }, set: { value in
            wrappedValue = value
            write(value)
        })
    }
}

struct SettingLabel: View {
    let title: String
    let hint: String

    init(_ title: String, _ hint: String) {
        self.title = title
        self.hint = hint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
            Text(hint)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct GeneralSettingsPane: View {
    @Binding var language: AppLanguage
    let isStartup: Bool
    let menuBarChanged: (Bool) -> Void

    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var showMenuBar = Defaults.showMenuBar
    @State private var showCopyToast = Defaults.showCopyToast
    @State private var confirmingQuit = false

    var body: some View {
        Section {
            Toggle(L10n.launchAtLogin, isOn: Binding(get: { launchAtLogin }, set: { enabled in
                launchAtLogin = LaunchAtLogin.setEnabled(enabled) ? enabled : LaunchAtLogin.isEnabled
            }))
            Toggle(L10n.showMenuBarIcon, isOn: $showMenuBar.saving {
                Defaults.showMenuBar = $0
                menuBarChanged($0)
            })
        }

        Section {
            Picker(L10n.languageHeader, selection: $language) {
                ForEach(AppLanguage.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            Toggle(isOn: $showCopyToast.saving { Defaults.showCopyToast = $0 }) {
                SettingLabel(L10n.showCopyToast, L10n.showCopyToastHint)
            }
        }

        if !isStartup {
            Section {
                Button(L10n.settingsQuit, role: .destructive) { confirmingQuit = true }
                    .alert(L10n.quitConfirmTitle, isPresented: $confirmingQuit) {
                        Button(L10n.quitConfirmAction, role: .destructive) { NSApp.terminate(nil) }
                        Button(L10n.quitConfirmCancel, role: .cancel) {}
                    } message: {
                        Text(L10n.quitConfirmMessage)
                    }
            }
        }
    }
}

private struct CaptureSettingsPane: View {
    @State private var delay = Defaults.countdownSeconds
    @State private var shadow = Defaults.windowShadowEnabled
    @State private var size = Defaults.windowShadowSize
    @State private var pinAcrossSpaces = Defaults.pinAcrossSpaces

    var body: some View {
        Section {
            Picker(selection: $delay.saving { Defaults.countdownSeconds = $0 }) {
                ForEach(Defaults.countdownSecondsMin...Defaults.countdownSecondsMax, id: \.self) { seconds in
                    Text("\(seconds)\(L10n.countdownSecondsSuffix)").tag(seconds)
                }
            } label: {
                SettingLabel(L10n.countdownLabel, L10n.countdownHint)
            }
        }
        Section {
            Toggle(isOn: $shadow.saving { Defaults.windowShadowEnabled = $0 }) {
                SettingLabel(L10n.windowShadowToggleLabel, L10n.windowShadowToggleHint)
            }
            LabeledContent {
                HStack {
                    Slider(value: $size.saving { Defaults.windowShadowSize = $0 },
                           in: Defaults.windowShadowSizeMin...Defaults.windowShadowSizeMax, step: 1)
                        .accessibilityLabel(L10n.shadowSizeLabel)
                        .frame(minWidth: 100, idealWidth: 150, maxWidth: 178)
                    Text("\(Int(size))").monospacedDigit().foregroundStyle(.secondary)
                }
            } label: {
                SettingLabel(L10n.shadowSizeLabel, L10n.windowShadowSizeHint)
            }
            .disabled(!shadow)
        }
        Section {
            Toggle(isOn: $pinAcrossSpaces.saving { Defaults.pinAcrossSpaces = $0 }) {
                SettingLabel(L10n.pinAcrossSpaces, L10n.pinAcrossSpacesHint)
            }
        }
    }
}

private struct RecordingSettingsPane: View {
    @State private var format = Defaults.recordingSavePreference
    @State private var audio = Defaults.recordingSystemAudioEnabled
    @State private var microphone = Defaults.recordingMicrophoneEnabled
    @State private var devices = AudioInputDevices.available()
    @State private var deviceID = Defaults.recordingMicrophoneDeviceUID ?? ""
    @State private var showDenied = false

    var body: some View {
        Section {
            Picker(L10n.recordingSaveFormatSettingLabel, selection: $format.saving {
                Defaults.recordingSavePreference = $0
            }) {
                ForEach(RecordingSavePreference.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.segmented)
        }

        Section(L10n.settingsAudio) {
            Toggle(isOn: $audio.saving { Defaults.recordingSystemAudioEnabled = $0 }) {
                SettingLabel(L10n.recordingSystemAudioLabel, L10n.recordingSystemAudioHint)
            }
            Toggle(isOn: Binding(get: { microphone }, set: setMicrophone)) {
                SettingLabel(L10n.recordingMicrophoneLabel, L10n.recordingMicrophoneHint)
            }
            .alert(L10n.recordingMicrophoneDeniedTitle, isPresented: $showDenied) {
                Button(L10n.openSystemSettings) { AppPermission.microphone.openSystemSettings() }
                Button(L10n.shortcutCancel, role: .cancel) {}
            } message: {
                Text(L10n.recordingMicrophoneDeniedMessage)
            }

            Picker(L10n.recordingMicrophoneDeviceLabel, selection: Binding(get: {
                devices.contains(where: { $0.uid == deviceID }) ? deviceID : ""
            }, set: { uid in
                deviceID = uid
                Defaults.recordingMicrophoneDeviceUID = uid.isEmpty ? nil : uid
            })) {
                Text(L10n.recordingMicrophoneDeviceDefault).tag("")
                ForEach(devices, id: \.uid) { Text($0.name).tag($0.uid) }
            }
            .disabled(!microphone)
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                devices = AudioInputDevices.available()
                microphone = Defaults.recordingMicrophoneEnabled
                deviceID = Defaults.recordingMicrophoneDeviceUID ?? ""
            }
        }
    }

    private func setMicrophone(_ enabled: Bool) {
        microphone = enabled
        Defaults.recordingMicrophoneEnabled = enabled
        guard enabled else { return }
        switch AppPermission.microphone.action {
        case .granted: break
        case .openSettings:
            microphone = false
            Defaults.recordingMicrophoneEnabled = false
            showDenied = true
        case .request:
            AppPermission.requestMicrophonePermission { granted in
                if !granted {
                    microphone = false
                    Defaults.recordingMicrophoneEnabled = false
                }
            }
        }
    }
}

private struct PermissionSettingsPane: View {
    let session: SettingsSession

    var body: some View {
        if session.isStartup {
            AppIdentity(showVersion: false)
        }
        Section(L10n.settingsRequired) {
            permission(.accessibility, "accessibility", L10n.accessibilityPermission, L10n.accessibilityDescription)
            permission(.screenRecording, "rectangle.on.rectangle", L10n.screenRecordingPermission,
                       L10n.screenRecordingDescription)
        }
        Section(L10n.settingsOptional) {
            permission(.microphone, "mic", L10n.microphonePermission, L10n.microphoneDescription)
        }
    }

    private func permission(_ permission: AppPermission, _ symbol: String, _ title: String, _ hint: String) -> some View {
        let action = session.permissions[permission] ?? permission.action
        return LabeledContent {
            if action == .granted {
                Label(L10n.permissionGranted, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .fixedSize()
            } else {
                Button {
                    permission.authorize { [weak session] in session?.refreshPermissions() }
                } label: {
                    if action == .openSettings {
                        Label(L10n.openSystemSettings, systemImage: "arrow.up.forward")
                    } else {
                        Text(L10n.requestPermission)
                    }
                }
                .accessibilityHint(title)
            }
        } label: {
            Label {
                SettingLabel(title, hint)
            } icon: {
                Image(systemName: symbol).foregroundStyle(.secondary)
            }
        }
    }
}
