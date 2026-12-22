import AppKit
import PermissionFlow

private final class FormStack: NSStackView {
    override var isFlipped: Bool { true }
}

/// Only the selected form is mounted. Values are read from Defaults when
/// entering a section so changes made in the editor also appear here.
final class SettingsView: NSView {
    var onMenuBarToggle: ((Bool) -> Void)?
    var onLaunch: (() -> Void)?
    var isStartup = false

    private let scroll = NSScrollView()
    private let form = FormStack()
    private let launchButton = NSButton()
    private let launchDivider = NSBox()
    private lazy var formBottom = scroll.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor)
    private lazy var startupBottom = scroll.bottomAnchor.constraint(equalTo: launchDivider.topAnchor)
    private var handlers: [ObjectIdentifier: (NSControl) -> Void] = [:]
    private var tab: SettingsTab = .general
    private weak var toolbarPane: ToolbarSettingsPane?
    private var uploadPane: UploadSettingsPane?
    private weak var shortcutsPane: ShortcutSettingsPane?
    private weak var aboutUpdateStatusLabel: NSTextField?
    private weak var aboutUpdateButton: NSButton?
    private var refreshTimer: Timer?
    private var permissionButtons: [(NSButton, () -> Bool)] = []
    private lazy var permissionFlowController = PermissionFlow.makeController(
        configuration: PermissionFlowConfiguration(
            requiredAppURLs: [Bundle.main.bundleURL],
            localeIdentifier: Defaults.language.lprojName
        )
    )

    override init(frame: NSRect) {
        super.init(frame: frame)
        form.orientation = .vertical
        form.alignment = .leading
        form.spacing = 16
        form.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        form.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = form
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        scroll.automaticallyAdjustsContentInsets = false
        launchButton.bezelStyle = .rounded
        launchButton.target = self
        launchButton.action = #selector(launch)
        launchDivider.boxType = .separator
        for view in [scroll as NSView, launchDivider, launchButton] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
            formBottom,
            form.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            form.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            form.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            launchDivider.leadingAnchor.constraint(equalTo: leadingAnchor),
            launchDivider.trailingAnchor.constraint(equalTo: trailingAnchor),
            launchButton.topAnchor.constraint(equalTo: launchDivider.bottomAnchor, constant: 12),
            launchButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            launchButton.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -12)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(refreshUpdateRow),
                                               name: .updateStateDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenParametersChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    required init?(coder: NSCoder) { nil }

    func dismiss() {
        resetForm()
        uploadPane?.clearLogs()
        uploadPane = nil
    }

    private func resetForm() {
        window?.makeFirstResponder(nil)
        refreshTimer?.invalidate()
        refreshTimer = nil
        shortcutsPane?.cancelRecording()
        toolbarPane?.cancelShortcutRecording()
        permissionFlowController.closePanel()
        permissionButtons.removeAll()
        handlers.removeAll()
        for view in form.arrangedSubviews {
            form.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }

    func display(_ section: SettingsTab) {
        resetForm()
        tab = section
        launchButton.title = L10n.launchApp
        launchButton.keyEquivalent = isStartup ? "\r" : ""
        launchButton.isHidden = !isStartup
        launchDivider.isHidden = !isStartup
        if startupBottom.isActive != isStartup {
            (isStartup ? formBottom : startupBottom).isActive = false
            (isStartup ? startupBottom : formBottom).isActive = true
        }
        switch section {
        case .general: general()
        case .capture: capture()
        case .recording: recording()
        case .history: history()
        case .files: files()
        case .permissions: permissions()
        case .about: about()
        case .toolbar:
            let editor = ToolbarSettingsPane()
            toolbarPane = editor
            append(editor)
        case .upload:
            let providers = uploadPane ?? UploadSettingsPane()
            uploadPane = providers
            append(providers)
        case .shortcuts:
            let shortcuts = ShortcutSettingsPane()
            shortcutsPane = shortcuts
            group(shortcuts)
        }
        refreshPermissionStatus()
        if section == .permissions || isStartup {
            refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
                self?.refreshPermissionStatus()
            }
        }
        layoutSubtreeIfNeeded()
        scroll.contentView.scroll(to: .zero)
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    @objc private func screenParametersChanged() {
        if tab == .history, window?.isVisible == true { display(.history) }
    }

    private func append(_ view: NSView) {
        view.translatesAutoresizingMaskIntoConstraints = false
        form.addArrangedSubview(view)
        view.widthAnchor.constraint(equalTo: form.widthAnchor, constant: -40).isActive = true
    }

    private func bind<T: NSControl>(_ control: T, _ run: @escaping (T) -> Void) {
        handlers[ObjectIdentifier(control)] = { if let sender = $0 as? T { run(sender) } }
        control.target = self
        control.action = #selector(controlChanged(_:))
    }

    @objc private func controlChanged(_ sender: NSControl) {
        handlers[ObjectIdentifier(sender)]?(sender)
    }

    private func button(_ title: String, _ perform: @escaping () -> Void) -> NSButton {
        let button = NSButton(title: title, target: nil, action: nil)
        bind(button) { _ in perform() }
        return button
    }

    private func group(_ rows: NSView...) {
        let box = NSBox()
        box.titlePosition = .noTitle
        box.contentViewMargins = .zero
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        box.contentView?.addSubview(stack)
        for (index, row) in rows.enumerated() {
            if index != 0 {
                let separator = NSBox()
                separator.boxType = .separator
                stack.addArrangedSubview(separator)
                separator.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            }
            stack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: box.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -12)
        ])
        append(box)
    }

    private func row(_ title: String, _ control: NSView, hint: String? = nil) -> NSStackView {
        row(title, control, detail: hint.map { NSTextField(wrappingLabelWithString: $0) })
    }

    private func row(_ title: String, _ control: NSView, detail: NSTextField?) -> NSStackView {
        let labels = NSStackView()
        labels.orientation = .vertical
        labels.alignment = .leading
        labels.spacing = 3
        detail?.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        detail?.textColor = .secondaryLabelColor
        let titleLabel = NSTextField(wrappingLabelWithString: title)
        for label in [titleLabel, detail].compactMap({ $0 }) {
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            label.setContentHuggingPriority(.defaultLow, for: .horizontal)
            labels.addArrangedSubview(label)
            label.widthAnchor.constraint(equalTo: labels.widthAnchor).isActive = true
        }
        labels.setHuggingPriority(.defaultLow, for: .horizontal)
        if let field = control as? NSControl { field.setAccessibilityLabel(title) }
        let line = NSStackView(views: [labels, control])
        line.orientation = .horizontal
        line.alignment = .centerY
        line.spacing = 16
        return line
    }

    private func toggle(_ title: String, _ value: Bool, hint: String? = nil,
                        changed: @escaping (NSSwitch) -> Void) -> NSView {
        let control = NSSwitch()
        control.state = value ? .on : .off
        bind(control, changed)
        return row(title, control, hint: hint)
    }

    private func popup(_ names: [String], _ selected: Int, _ changed: @escaping (Int) -> Void) -> NSPopUpButton {
        let control = NSPopUpButton(frame: .zero, pullsDown: false)
        // Distinct input devices can have identical display names.
        let menu = NSMenu()
        for name in names {
            menu.addItem(withTitle: name, action: nil, keyEquivalent: "")
        }
        control.menu = menu
        control.autoenablesItems = false
        control.selectItem(at: selected)
        control.widthAnchor.constraint(lessThanOrEqualToConstant: 252).isActive = true
        bind(control) { sender in
            let index = sender.indexOfSelectedItem
            if names.indices.contains(index) { changed(index) }
        }
        return control
    }

    private func slider(_ title: String, _ value: Int, _ range: ClosedRange<Int>,
                        step: Int = 1, suffix: String = "", hint: String? = nil,
                        changed: @escaping (Int) -> Void) -> (row: NSView, slider: NSSlider) {
        let control = NSSlider(value: Double(value), minValue: Double(range.lowerBound),
                               maxValue: Double(range.upperBound), target: nil, action: nil)
        control.setAccessibilityLabel(title)
        control.widthAnchor.constraint(equalToConstant: 148).isActive = true
        let label = NSTextField(labelWithString: "\(value)\(suffix)")
        label.alignment = .right
        label.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        label.widthAnchor.constraint(greaterThanOrEqualToConstant: 42).isActive = true
        if step > 1 {
            control.numberOfTickMarks = (range.upperBound - range.lowerBound) / step + 1
            control.allowsTickMarkValuesOnly = true
        }
        bind(control) { sender in
            let value = Int(sender.doubleValue.rounded())
            sender.doubleValue = Double(value)
            label.stringValue = "\(value)\(suffix)"
            changed(value)
        }
        return (row(title, NSStackView(views: [control, label]), hint: hint), control)
    }

    private func general() {
        let languages = AppLanguage.allCases
        let language = popup(languages.map(\.displayName), languages.firstIndex(of: Defaults.language) ?? 0) {
            Defaults.language = languages[$0]
        }
        group(row(L10n.languageHeader, language),
              toggle(L10n.showMenuBarIcon, Defaults.showMenuBar) { [weak self] sender in
                  Defaults.showMenuBar = sender.state == .on
                  self?.onMenuBarToggle?(Defaults.showMenuBar)
              },
              toggle(L10n.launchAtLogin, LaunchAtLogin.isEnabled) { sender in
                  if !LaunchAtLogin.setEnabled(sender.state == .on) {
                      sender.state = LaunchAtLogin.isEnabled ? .on : .off
                  }
              },
              toggle(L10n.showCopyToast, Defaults.showCopyToast, hint: L10n.showCopyToastHint) {
                  Defaults.showCopyToast = $0.state == .on
              })
        if !isStartup {
            let quit = button(L10n.settingsQuit) { [weak self] in self?.confirmQuit() }
            append(NSStackView(views: [NSView(), quit]))
        }
    }

    private func capture() {
        let delay = slider(L10n.countdownLabel, Defaults.countdownSeconds,
                           Defaults.countdownSecondsMin...Defaults.countdownSecondsMax,
                           suffix: L10n.countdownSecondsSuffix, hint: L10n.countdownHint) {
            Defaults.countdownSeconds = $0
        }
        let size = slider(L10n.shadowSizeLabel, Int(Defaults.windowShadowSize),
                          Int(Defaults.windowShadowSizeMin)...Int(Defaults.windowShadowSizeMax),
                          hint: L10n.windowShadowSizeHint) { Defaults.windowShadowSize = Double($0) }
        size.slider.isEnabled = Defaults.windowShadowEnabled
        group(delay.row, toggle(L10n.pinAcrossSpaces, Defaults.pinAcrossSpaces, hint: L10n.pinAcrossSpacesHint) {
            Defaults.pinAcrossSpaces = $0.state == .on
        })
        group(toggle(L10n.windowShadowToggleLabel, Defaults.windowShadowEnabled, hint: L10n.windowShadowToggleHint) {
            Defaults.windowShadowEnabled = $0.state == .on
            size.slider.isEnabled = Defaults.windowShadowEnabled
        }, size.row)
    }

    private func recording() {
        let devices = AudioInputDevices.available()
        let microphone = popup([L10n.recordingMicrophoneDeviceDefault] + devices.map(\.name),
                               (devices.firstIndex { $0.uid == Defaults.recordingMicrophoneDeviceUID } ?? -1) + 1) {
            Defaults.recordingMicrophoneDeviceUID = $0 == 0 ? nil : devices[$0 - 1].uid
        }
        microphone.isEnabled = Defaults.recordingMicrophoneEnabled
        let sound = toggle(L10n.recordingSystemAudioLabel, Defaults.recordingSystemAudioEnabled,
                           hint: L10n.recordingSystemAudioHint) { Defaults.recordingSystemAudioEnabled = $0.state == .on }
        let mic = toggle(L10n.recordingMicrophoneLabel, Defaults.recordingMicrophoneEnabled,
                         hint: L10n.recordingMicrophoneHint) { [weak self] sender in
            let enabled = sender.state == .on
            microphone.isEnabled = enabled
            Defaults.recordingMicrophoneEnabled = enabled
            guard enabled, !AppPermissions.microphoneGranted else { return }
            let denied = {
                sender.state = .off
                microphone.isEnabled = false
                Defaults.recordingMicrophoneEnabled = false
            }
            if AppPermissions.microphoneDenied {
                denied()
                self?.presentMicrophoneDeniedAlert()
            } else {
                AppPermissions.requestMicrophonePermission { if !$0 { denied() } }
            }
        }
        let formats = RecordingSavePreference.allCases
        let format = popup(formats.map(\.displayName), formats.firstIndex(of: Defaults.recordingSavePreference) ?? 0) {
            Defaults.recordingSavePreference = formats[$0]
        }
        group(row(L10n.recordingSaveFormatSettingLabel, format), sound, mic, row(L10n.recordingMicrophoneDeviceLabel, microphone))
    }

    private func history() {
        let media = slider(L10n.historyCacheLabel, Defaults.historyCacheLimit,
                           Defaults.historyCacheMin...Defaults.historyCacheMax, step: Defaults.historyCacheStep) {
            Defaults.historyCacheLimit = $0
        }
        let text = slider(L10n.clipboardTextHistoryLimitLabel, Defaults.clipboardTextHistoryLimit,
                          Defaults.clipboardTextHistoryLimitMin...Defaults.clipboardTextHistoryLimitMax,
                          step: Defaults.clipboardTextHistoryLimitStep) { Defaults.clipboardTextHistoryLimit = $0 }
        let options = [L10n.historyPanelDialogMode, L10n.historyPanelNotchMode]
        let triggers = Defaults.HistoryNotchTriggerMode.allCases
        let trigger = popup(triggers.map(\.localizedTitle), triggers.firstIndex(of: Defaults.historyNotchTriggerMode) ?? 0) {
            Defaults.historyNotchTriggerMode = triggers[$0]
        }
        let mode = popup(options, Defaults.historyPanelNotchEnabled ? 1 : 0) { index in
            if index == 1 { Defaults.historyPanelNotchEnabled = true }
            else { Defaults.historyPanelDialogEnabled = true }
            trigger.isEnabled = Defaults.historyPanelNotchEnabled
        }
        mode.item(at: 1)?.isEnabled = Defaults.historyPanelNotchAvailable
        let update = {
            media.slider.isEnabled = Defaults.historyCacheEnabled
            text.slider.isEnabled = Defaults.clipboardTextCacheEnabled
            mode.isEnabled = Defaults.isHistoryCacheAvailable
            trigger.isEnabled = mode.isEnabled && Defaults.historyPanelNotchEnabled && Defaults.historyPanelNotchAvailable
        }
        update()
        group(toggle(L10n.historyCacheToggleLabel, Defaults.historyCacheEnabled, hint: L10n.historyCacheToggleHint) {
            Defaults.historyCacheEnabled = $0.state == .on
            update()
        }, media.row)
        group(toggle(L10n.clipboardTextCacheToggleLabel, Defaults.clipboardTextCacheEnabled, hint: L10n.clipboardTextCacheToggleHint) {
            Defaults.clipboardTextCacheEnabled = $0.state == .on
            update()
        }, text.row)
        group(row(L10n.historyPanelDisplayModeLabel, mode, hint: L10n.historyPanelDisplayModeHint),
              row(L10n.historyNotchTriggerLabel, trigger, hint: L10n.historyPanelNotchModeHint))
    }

    private func files() {
        group(toggle(L10n.askSaveLocationLabel, Defaults.askSaveLocation, hint: L10n.askSaveLocationHint) {
            Defaults.askSaveLocation = $0.state == .on
        }, toggle(L10n.autoRevealSavedFilesLabel, Defaults.autoRevealSavedFiles, hint: L10n.autoRevealSavedFilesHint) {
            Defaults.autoRevealSavedFiles = $0.state == .on
        })
        group(directory(L10n.screenshotSavePathLabel, title: L10n.chooseScreenshotSavePathTitle,
                        url: Defaults.screenshotSaveDirectory) { Defaults.screenshotSaveDirectory = $0 },
              directory(L10n.recordingSavePathLabel, title: L10n.chooseRecordingSavePathTitle,
                        url: Defaults.recordingSaveDirectory) { Defaults.recordingSaveDirectory = $0 })
        group(quality(L10n.screenshotQualitySaveLabel, Defaults.screenshotSaveQuality) { Defaults.screenshotSaveQuality = $0 },
              quality(L10n.screenshotQualityClipboardLabel, Defaults.screenshotClipboardQuality) { Defaults.screenshotClipboardQuality = $0 },
              quality(L10n.screenshotQualityUploadLabel, Defaults.screenshotUploadQuality) { Defaults.screenshotUploadQuality = $0 })
        group(FilenameRuleCard())
    }

    private func directory(_ label: String, title: String, url: URL, save: @escaping (URL) -> Void) -> NSView {
        let path = NSPathControl()
        path.url = url
        path.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let choose = button(L10n.savePathChoose) { [weak self] in
            self?.chooseSaveDirectory(title: title, currentURL: path.url ?? url) { newURL in
                save(newURL)
                path.url = newURL
            }
        }
        let reveal = button(L10n.savePathReveal) { [weak self] in
            self?.revealSaveDirectory(path.url ?? url)
        }
        let controls = row(label, NSStackView(views: [reveal, choose]))
        let stack = NSStackView(views: [controls, path])
        stack.orientation = .vertical
        stack.alignment = .leading
        controls.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        path.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        return stack
    }

    private func quality(_ label: String, _ current: ScreenshotImageQuality,
                         save: @escaping (ScreenshotImageQuality) -> Void) -> NSView {
        let choices = ScreenshotImageQuality.allCases
        let detail = NSTextField(wrappingLabelWithString: current.localizedHint)
        let control = popup(choices.map(\.localizedTitle), choices.firstIndex(of: current) ?? 0) { index in
            save(choices[index])
            detail.stringValue = choices[index].localizedHint
        }
        return row(label, control, detail: detail)
    }

    private func permissions() {
        func permission(_ title: String, _ hint: String, _ check: @escaping () -> Bool, _ action: Selector) -> NSView {
            let button = NSButton(title: "", target: self, action: action)
            permissionButtons.append((button, check))
            return row(title, button, hint: hint)
        }
        group(permission(L10n.accessibilityPermission, L10n.accessibilityDescription,
                         { AppPermissions.accessibilityGranted }, #selector(openAccessibilitySettings(_:))),
              permission(L10n.screenRecordingPermission, L10n.screenRecordingDescription,
                         { AppPermissions.screenRecordingGranted }, #selector(openScreenRecordingSettings(_:))),
              permission(L10n.microphonePermission, L10n.microphoneDescription,
                         { AppPermissions.microphoneGranted }, #selector(openMicrophoneSettings(_:))))
    }

    private func refreshPermissionStatus() {
        for (button, check) in permissionButtons {
            let granted = check()
            button.title = granted ? L10n.permissionGranted : L10n.permissionNotGranted
            button.image = NSImage(systemSymbolName: granted ? "checkmark.circle.fill" : "arrow.up.forward",
                                   accessibilityDescription: nil)
            button.imagePosition = .imageLeading
            button.contentTintColor = granted ? .systemGreen : .controlAccentColor
            button.isEnabled = !granted
        }
        launchButton.isEnabled = isStartup && AppPermissions.allRequiredGranted
    }

    @objc private func launch() {
        guard isStartup, AppPermissions.allRequiredGranted else { return }
        onLaunch?()
    }

    private func about() {
        let icon = NSImageView()
        icon.image = NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.heightAnchor.constraint(equalToConstant: 88).isActive = true
        append(icon)
        let status = NSTextField(labelWithString: "")
        let update = NSButton(title: L10n.checkForUpdates, target: self, action: #selector(aboutUpdateButtonClicked))
        let version = NSStackView(views: [status, update])
        aboutUpdateStatusLabel = status
        aboutUpdateButton = update
        refreshUpdateRow()
        group(row("Capshe", version, hint: L10n.aboutTagline),
              row(L10n.aboutLicense, NSTextField(labelWithString: "MIT")),
              row(L10n.aboutSourceCode, button(ProjectLinks.displayAddress) { NSWorkspace.shared.open(ProjectLinks.home) }))
        let feedback = NSStackView(views: [
            button(L10n.aboutFeatureRequest) { NSWorkspace.shared.open(ProjectLinks.featureRequest) },
            button(L10n.aboutBugReport) { NSWorkspace.shared.open(ProjectLinks.bugReport) }
        ])
        feedback.distribution = .fillEqually
        append(feedback)
        let log = CrashLogReader.latestLogFile()
        let refresh = button(L10n.aboutErrorLogRefresh) { [weak self] in self?.display(.about) }
        let header = row(L10n.aboutErrorLog, refresh,
                         hint: log?.url.lastPathComponent ?? L10n.aboutErrorLogNoCrash)
        guard let log else { group(header); return }
        let report = NSTextView.scrollableTextView()
        report.heightAnchor.constraint(equalToConstant: 160).isActive = true
        let body = report.documentView as? NSTextView
        body?.isEditable = false
        body?.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        body?.string = CrashLogReader.readableText(at: log.url)
        let actions = NSStackView(views: [
            button(L10n.aboutErrorLogCopy) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(body?.string ?? "", forType: .string)
            },
            button(L10n.aboutErrorLogReveal) { NSWorkspace.shared.activateFileViewerSelecting([log.url]) },
            button(L10n.aboutErrorLogClear) { [weak self] in
                CrashLogReader.deleteAllLogs()
                self?.display(.about)
            }
        ])
        actions.distribution = .fillEqually
        group(header, report, actions)
    }

    private func chooseSaveDirectory(
        title: String,
        currentURL: URL,
        completion: @escaping (URL) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.title = title
        panel.prompt = L10n.savePathChoose
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = directoryURLForPanel(currentURL)

        let handle: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else { return }
            completion(url)
        }

        if let window {
            panel.beginSheetModal(for: window, completionHandler: handle)
        } else {
            panel.begin(completionHandler: handle)
        }
    }

    private func directoryURLForPanel(_ url: URL) -> URL {
        if FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        let parent = url.deletingLastPathComponent()
        if FileManager.default.fileExists(atPath: parent.path) {
            return parent
        }
        return Defaults.defaultScreenshotSaveDirectory.deletingLastPathComponent()
    }

    private func revealSaveDirectory(_ url: URL) {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    private func presentMicrophoneDeniedAlert() {
        guard let win = self.window else { return }
        let alert = NSAlert()
        alert.messageText = L10n.recordingMicrophoneDeniedTitle
        alert.informativeText = L10n.recordingMicrophoneDeniedMessage
        alert.alertStyle = .warning
        alert.addButton(withTitle: L10n.recordingMicrophoneOpenSettings)
        alert.addButton(withTitle: L10n.shortcutCancel)
        alert.beginSheetModal(for: win) { response in
            if response == .alertFirstButtonReturn {
                self.openMicrophoneSystemSettings()
            }
        }
    }

    @objc private func openAccessibilitySettings(_ sender: NSButton) {
        startPermissionFlow(.accessibility, from: sender)
    }

    @objc private func openScreenRecordingSettings(_ sender: NSButton) {
        startPermissionFlow(.screenRecording, from: sender)
    }

    @objc private func openMicrophoneSettings(_ sender: NSButton) {
        // Microphone is optional and macOS will not re-prompt once a decision
        // has been made. If a decision is still pending, request inline; if it
        // was already denied, jump straight to System Settings.
        if AppPermissions.microphoneGranted {
            return
        }
        if AppPermissions.microphoneDenied {
            openMicrophoneSystemSettings()
            return
        }
        AppPermissions.requestMicrophonePermission { [weak self] granted in
            guard let self else { return }
            self.refreshPermissionStatus()
            if !granted {
                self.openMicrophoneSystemSettings()
            }
        }
    }

    private func openMicrophoneSystemSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Microphone") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func startPermissionFlow(_ pane: PermissionFlowPane, from sourceView: NSView) {
        permissionFlowController.setLocaleIdentifier(Defaults.language.lprojName)
        permissionFlowController.authorize(
            pane: pane,
            suggestedAppURLs: [Bundle.main.bundleURL],
            sourceFrameInScreen: sourceFrameInScreen(for: sourceView)
        )
    }

    private func sourceFrameInScreen(for view: NSView) -> CGRect? {
        guard let window = view.window else { return nil }
        let frameInWindow = view.convert(view.bounds, to: nil)
        return window.convertToScreen(frameInWindow)
    }

    private func confirmQuit() {
        let alert = NSAlert()
        alert.messageText = L10n.quitConfirmTitle
        alert.informativeText = L10n.quitConfirmMessage
        alert.alertStyle = .warning
        let quitBtn = alert.addButton(withTitle: L10n.quitConfirmAction)
        quitBtn.hasDestructiveAction = true
        let cancelBtn = alert.addButton(withTitle: L10n.quitConfirmCancel)
        cancelBtn.keyEquivalent = "\u{1b}" // Escape

        let handle: (NSApplication.ModalResponse) -> Void = { response in
            if response == .alertFirstButtonReturn {
                NSApp.terminate(nil)
            }
        }
        if let win = self.window {
            alert.beginSheetModal(for: win, completionHandler: handle)
        } else {
            handle(alert.runModal())
        }
    }

    // MARK: - Version and updates

    private func appVersionString() -> String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "—"
        return "v\(short)"
    }

    @objc private func aboutUpdateButtonClicked() {
        switch UpdateChecker.shared.state {
        case .available(let version):
            StatusBarController.presentUpdateAvailableAlertAfterRefresh(fallbackVersion: version)
        case .installFailed:
            if let url = UpdateChecker.shared.latestPageURL {
                NSWorkspace.shared.open(url)
            }
        default:
            UpdateChecker.shared.check(manual: true) { state in
                guard UpdateChecker.isDebugBuild,
                      case .available(let version) = state else { return }
                StatusBarController.presentUpdateAvailableAlert(version: version)
            }
        }
    }

    /// Syncs the Updates row to the current check state.
    @objc private func refreshUpdateRow() {
        guard let statusLabel = aboutUpdateStatusLabel, let button = aboutUpdateButton else { return }
        let dim = NSColor.secondaryLabelColor
        let accent = NSColor.controlAccentColor
        let warn = NSColor.systemRed

        switch UpdateChecker.shared.state {
        case .idle:
            statusLabel.stringValue = appVersionString()
            statusLabel.textColor = dim
            button.title = L10n.checkForUpdates
            button.isEnabled = true
        case .checking:
            statusLabel.stringValue = L10n.updateChecking
            statusLabel.textColor = dim
            button.title = L10n.checkForUpdates
            button.isEnabled = false
        case .upToDate:
            statusLabel.stringValue = L10n.updateUpToDateStatus
            statusLabel.textColor = dim
            button.title = L10n.checkForUpdates
            button.isEnabled = true
        case .available(let version):
            statusLabel.stringValue = L10n.updateNewVersionStatus(version)
            statusLabel.textColor = accent
            button.title = L10n.updateInstallNowButton
            button.isEnabled = true
        case .downloading(_, let fraction):
            statusLabel.stringValue = L10n.updateDownloadingStatus(Int(fraction * 100))
            statusLabel.textColor = accent
            button.title = L10n.updateInstallNowButton
            button.isEnabled = false
        case .installing:
            statusLabel.stringValue = L10n.updateInstallingStatus
            statusLabel.textColor = accent
            button.title = L10n.updateInstallNowButton
            button.isEnabled = false
        case .failed:
            statusLabel.stringValue = L10n.updateFailedStatus
            statusLabel.textColor = warn
            button.title = L10n.updateRetryButton
            button.isEnabled = true
        case .installFailed:
            statusLabel.stringValue = L10n.updateInstallFailedStatus
            statusLabel.textColor = warn
            button.title = L10n.updateDownloadButton
            button.isEnabled = true
        }
    }

}
