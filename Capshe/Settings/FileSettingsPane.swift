import AppKit
import SwiftUI

struct FileSettingsPane: View {
    let session: SettingsSession
    @State private var ask = Defaults.askSaveLocation
    @State private var reveal = Defaults.autoRevealSavedFiles
    @State private var images = Defaults.screenshotSaveDirectory
    @State private var recordings = Defaults.recordingSaveDirectory
    @State private var saveQuality = Defaults.screenshotSaveQuality
    @State private var copyQuality = Defaults.screenshotClipboardQuality

    var body: some View {
        Section {
            Toggle(isOn: $ask.saving { Defaults.askSaveLocation = $0 }) {
                SettingLabel(L10n.askSaveLocationLabel, L10n.askSaveLocationHint)
            }
            Toggle(isOn: $reveal.saving { Defaults.autoRevealSavedFiles = $0 }) {
                SettingLabel(L10n.autoRevealSavedFilesLabel, L10n.autoRevealSavedFilesHint)
            }
        }
        Section(L10n.savePathTitle) {
            directory(L10n.screenshotSavePathLabel, prompt: L10n.chooseScreenshotSavePathTitle,
                      url: $images.saving { Defaults.screenshotSaveDirectory = $0 })
            directory(L10n.recordingSavePathLabel, prompt: L10n.chooseRecordingSavePathTitle,
                      url: $recordings.saving { Defaults.recordingSaveDirectory = $0 })
        }
        Section(L10n.screenshotQualityTitle) {
            quality(L10n.screenshotQualitySaveLabel, $saveQuality.saving { Defaults.screenshotSaveQuality = $0 })
            quality(L10n.screenshotQualityClipboardLabel, $copyQuality.saving { Defaults.screenshotClipboardQuality = $0 })
        }
        FilenameRules(screenshotFileExtension: saveQuality.fileExtension)
    }

    private func quality(_ title: String, _ selection: Binding<ScreenshotImageQuality>) -> some View {
        Picker(selection: selection) {
            ForEach(ScreenshotImageQuality.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
        } label: {
            SettingLabel(title, selection.wrappedValue.localizedHint)
        }
    }

    private func directory(_ title: String, prompt: String, url: Binding<URL>) -> some View {
        let path = url.wrappedValue.path
        return LabeledContent {
            HStack {
                Button(L10n.savePathReveal) {
                    try? FileManager.default.createDirectory(at: url.wrappedValue, withIntermediateDirectories: true)
                    NSWorkspace.shared.activateFileViewerSelecting([url.wrappedValue])
                }
                Button(L10n.savePathChoose) { chooseDirectory(prompt: prompt, url: url) }
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                Label((path as NSString).abbreviatingWithTildeInPath, systemImage: "folder")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle)
                    .help(path)
            }
        }
    }

    private func chooseDirectory(prompt: String, url: Binding<URL>) {
        guard let window = session.window else { return }
        let panel = NSOpenPanel()
        panel.title = prompt
        panel.prompt = L10n.savePathChoose
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        let current = url.wrappedValue
        panel.directoryURL = [current, current.deletingLastPathComponent(),
                              Defaults.defaultScreenshotSaveDirectory.deletingLastPathComponent()]
            .first { FileManager.default.fileExists(atPath: $0.path) }
        panel.beginSheetModal(for: window) { response in
            if response == .OK, let directory = panel.url { url.wrappedValue = directory }
        }
    }
}

private struct FilenameRules: View {
    let screenshotFileExtension: String

    private enum Preset: Int, CaseIterable {
        case custom
        case short
        case compact
        case unique
        case counter
        case restore

        var title: String {
            switch self {
            case .custom: return L10n.filenameRulePresetCustom
            case .short: return L10n.filenameRulePresetShort
            case .compact: return L10n.filenameRulePresetCompact
            case .unique: return L10n.filenameRulePresetUnique
            case .counter: return L10n.filenameRulePresetCounter
            case .restore: return L10n.filenameRulePresetRestore
            }
        }

        var imageTemplate: String {
            switch self {
            case .custom: return Defaults.imageFilenameTemplate
            case .short: return "capshe-{date}-{time}"
            case .compact: return "c-{date}-{time}"
            case .unique: return "capshe-{date}-{time}-{rand:3}"
            case .counter: return "capshe-{date}-{daily:3}"
            case .restore: return Defaults.defaultImageFilenameTemplate
            }
        }

        var recordingTemplate: String {
            switch self {
            case .custom: return Defaults.recordingFilenameTemplate
            case .short: return "capshe-rec-{date}-{time}"
            case .compact: return "r-{date}-{time}"
            case .unique: return "capshe-rec-{date}-{time}-{rand:3}"
            case .counter: return "capshe-rec-{date}-{daily:3}"
            case .restore: return Defaults.defaultRecordingFilenameTemplate
            }
        }
    }

    @State private var image = Defaults.imageFilenameTemplate
    @State private var recording = Defaults.recordingFilenameTemplate
    @State private var imageSelection: TextSelection?
    @State private var recordingSelection: TextSelection?
    @State private var lastField = FilenameTemplate.OutputKind.image
    @FocusState private var focused: FilenameTemplate.OutputKind?

    var body: some View {
        Section {
            Picker(L10n.filenameRulePresetLabel, selection: Binding(get: { preset }, set: apply)) {
                ForEach(Preset.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            template(.image, title: L10n.filenameRuleImageLabel, text: $image, selection: $imageSelection)
            template(.recording, title: L10n.filenameRuleRecordingLabel, text: $recording, selection: $recordingSelection)
            LabeledContent(L10n.filenameRuleVariablesLabel) {
                HStack(spacing: 6) {
                    Button(L10n.filenameRuleVariableDate) { insert("{date}") }
                    Button(L10n.filenameRuleVariableTime) { insert("{time}") }
                    Button(L10n.filenameRuleVariableDaily) { insert("{daily:3}") }
                    Button(L10n.filenameRuleVariableRandom) { insert("{rand:4}") }
                    Button(L10n.filenameRuleVariableSize) { insert("{width}x{height}") }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        } header: {
            Text(L10n.filenameRuleTitle)
        } footer: {
            Text(L10n.filenameRuleSubtitle)
        }
        .onChange(of: focused) { _, focus in
            if let focus { lastField = focus }
        }
        .onChange(of: image) { _, value in Defaults.imageFilenameTemplate = value }
        .onChange(of: recording) { _, value in Defaults.recordingFilenameTemplate = value }
    }

    private var preset: Preset {
        Preset.allCases.first {
            $0 != .custom && $0 != .restore && $0.imageTemplate == image && $0.recordingTemplate == recording
        } ?? .custom
    }

    private func apply(_ preset: Preset) {
        guard preset != .custom else { return }
        image = preset.imageTemplate
        recording = preset.recordingTemplate
        imageSelection = nil
        recordingSelection = nil
    }

    private func template(_ kind: FilenameTemplate.OutputKind, title: String, text: Binding<String>,
                          selection: Binding<TextSelection?>) -> some View {
        let preview = FilenameTemplate.previewFileName(
            kind: kind, template: text.wrappedValue,
            fileExtension: kind == .image
                ? screenshotFileExtension
                : (Defaults.recordingSavePreference.format?.fileExtension ?? "mp4")
        )
        return LabeledContent(title) {
            VStack(alignment: .trailing, spacing: 4) {
                TextField(text: text, selection: selection) { Text(title) }
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .focused($focused, equals: kind)
                Text(L10n.filenameRulePreview(preview))
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle)
            }
            .frame(maxWidth: 360)
        }
    }

    private func insert(_ token: String) {
        let kind = focused ?? lastField
        let text = kind == .image ? $image : $recording
        let selection = kind == .image ? $imageSelection : $recordingSelection
        var value = text.wrappedValue
        var start = value.endIndex
        if let selected = selection.wrappedValue, case let .selection(range) = selected.indices,
           range.lowerBound <= value.endIndex, let index = range.lowerBound.samePosition(in: value) {
            start = index
        }
        let offset = value.distance(from: value.startIndex, to: start)
        value.insert(contentsOf: token, at: start)
        text.wrappedValue = value
        focused = kind
        let cursor = value.index(value.startIndex, offsetBy: min(value.count, offset + token.count))
        selection.wrappedValue = TextSelection(insertionPoint: cursor)
    }
}
