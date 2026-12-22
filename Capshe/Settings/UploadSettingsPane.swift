import AppKit
import SwiftUI

/// Keep unsaved fields through navigation, but never beyond the lifetime of the window.
@MainActor @Observable
final class UploadSettingsModel {
    fileprivate let drafts = UploadProviderKind.allCases.map { ProviderDraft(kind: $0) }
    var defaultKind = Defaults.defaultUploadProviderKind
    var markdown = Defaults.copyUploadAsMarkdown {
        didSet { Defaults.copyUploadAsMarkdown = markdown }
    }
}

struct UploadSettingsPane: View {
    @Bindable var model: UploadSettingsModel

    var body: some View {
        Section {
            Toggle(isOn: $model.markdown) {
                SettingLabel(L10n.uploadMarkdownToggleTitle, L10n.uploadMarkdownToggleSubtitle)
            }
        }
        Section(L10n.settingsProviders) {
            ForEach(model.drafts, id: \.kind) { draft in
                ProviderSettings(draft: draft, isDefault: draft.kind == model.defaultKind)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .uploadProvidersDidChange)) { _ in
            model.defaultKind = Defaults.defaultUploadProviderKind
        }
    }
}

private struct ProviderSettings: View {
    @Bindable var draft: ProviderDraft
    let isDefault: Bool

    var body: some View {
        DisclosureGroup(isExpanded: $draft.expanded) {
            if draft.kind == .custom {
                Picker(L10n.uploadPresetLabel, selection: Binding(get: { draft.preset }, set: draft.changePreset)) {
                    ForEach(CustomUploadPreset.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
            }
            ForEach(draft.visibleFields, id: \.key) { field in
                ProviderInput(field: field, value: Binding(get: { draft.values[field.key] ?? "" },
                                                           set: { draft.change(field.key, to: $0) }))
            }
            if draft.kind == .custom {
                Text(draft.preset == .other ? L10n.uploadCustomOtherHint : L10n.uploadCustomPresetHint)
                    .font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            actions
            if !draft.log.isEmpty { messages }
        } label: {
            HStack {
                Text(draft.kind.displayName)
                if isDefault {
                    Text(L10n.uploadCurrentDefault).font(.subheadline).foregroundStyle(.tint)
                }
                Spacer()
                Toggle(draft.kind.displayName, isOn: Binding(get: { draft.enabled }, set: draft.setEnabled))
                    .labelsHidden()
            }
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(draft.status.title).foregroundStyle(Color(nsColor: draft.status.color))
                if draft.status == .testing { ProgressView().controlSize(.small) }
                Spacer()
                Button(L10n.uploadSetDefaultButton, action: draft.setDefault)
                    .disabled(!draft.enabled || isDefault || !draft.usable)
            }
            HStack {
                Button(L10n.uploadClearButton, role: .destructive, action: draft.clear)
                Spacer()
                if draft.kind == .custom {
                    Button(L10n.uploadTestUploadButton, action: draft.runValidation)
                        .disabled(draft.status == .testing)
                }
                Button(L10n.uploadSaveButton, action: draft.save)
            }
        }
        .padding(.vertical, 4)
    }

    private var messages: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(draft.log) { entry in
                    HStack(alignment: .firstTextBaseline) {
                        Text(entry.date, style: .time).foregroundStyle(.secondary)
                        Text(verbatim: entry.message).foregroundStyle(entry.color)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .defaultScrollAnchor(.bottom)
        .font(.caption.monospaced())
        .textSelection(.enabled)
        .frame(maxHeight: 120)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ProviderInput: View {
    let field: ProviderField
    @Binding var value: String
    @State private var revealed = false
    @FocusState private var editing: Bool

    private var multiline: Bool { field.key == "headers" || field.key == "formFields" }

    var body: some View {
        LabeledContent(field.label) {
            HStack {
                Group {
                    if field.secure && multiline && !revealed {
                        SecureMultilineField(value: $value, label: field.label, placeholder: field.placeholder)
                            .frame(height: 64)
                    } else if field.secure && !revealed {
                        SecureField(field.label, text: $value, prompt: Text(field.placeholder))
                    } else if multiline {
                        TextEditor(text: $value)
                            .frame(height: 64)
                            .accessibilityLabel(field.label)
                            .help(field.placeholder)
                    } else {
                        TextField(field.label, text: $value, prompt: Text(field.placeholder))
                    }
                }
                .focused($editing)
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                if field.secure {
                    Button {
                        revealed.toggle()
                        editing = true
                    } label: {
                        Image(systemName: revealed ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(revealed ? L10n.settingsHideSecret : L10n.settingsShowSecret)
                }
            }
            .frame(maxWidth: 340)
        }
        .onDisappear { revealed = false }
    }
}

/// SwiftUI's SecureField submits on Return. Custom HTTP parameters use one line per entry.
private struct SecureMultilineField: NSViewRepresentable {
    @Binding var value: String
    let label: String
    let placeholder: String

    func makeCoordinator() -> Coordinator { Coordinator(value: $value) }

    func makeNSView(context: Context) -> NSSecureTextField {
        let field = NSSecureTextField()
        field.usesSingleLineMode = false
        field.cell?.isScrollable = false
        field.cell?.wraps = true
        field.lineBreakMode = .byWordWrapping
        field.maximumNumberOfLines = 0
        field.bezelStyle = .roundedBezel
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSSecureTextField, context: Context) {
        context.coordinator.value = $value
        field.setAccessibilityLabel(label)
        field.placeholderString = placeholder
        if field.stringValue != value { field.stringValue = value }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var value: Binding<String>
        init(value: Binding<String>) { self.value = value }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSSecureTextField else { return }
            value.wrappedValue = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
            guard command == #selector(NSResponder.insertNewline(_:)) else { return false }
            textView.insertNewlineIgnoringFieldEditor(nil)
            return true
        }
    }
}

@MainActor @Observable
private final class ProviderDraft {
    let kind: UploadProviderKind
    var expanded: Bool
    private(set) var enabled: Bool
    private(set) var values: [String: String]
    private(set) var preset: CustomUploadPreset
    private(set) var status: TestStatus = .untested
    private(set) var log: [LogEntry] = []
    @ObservationIgnored private var pendingTestToken: UUID?

    init(kind: UploadProviderKind) {
        self.kind = kind
        let active = ProviderConfigStore.isEnabled(kind: kind)
        enabled = active
        expanded = active
        let config = ProviderConfigStore.load(kind: kind)
        values = config?.fields ?? [:]
        preset = config.flatMap { CustomUploadPreset.selected(in: $0) } ?? .zipline
    }

    var visibleFields: [ProviderField] {
        let fields = Self.fields(for: kind)
        guard kind == .custom else { return fields }
        switch preset {
        case .zipline, .easyImages:
            return fields.filter { $0.key == preset.siteKey || $0.key == preset.tokenKey }
        case .other:
            return fields.filter { ["endpoint", "fileField", "headers", "formFields", "responsePath"].contains($0.key) }
        }
    }

    private var config: ProviderConfig {
        var fields = values.mapValues { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.value.isEmpty }
        if kind == .custom { fields["preset"] = preset.rawValue }
        return ProviderConfig(kind: kind, fields: fields)
    }

    var usable: Bool { Uploaders.provider(for: kind).validate(config) == nil }

    private func persistFields() {
        ProviderConfigStore.save(config)
    }

    func change(_ key: String, to value: String) {
        values[key] = value
        invalidateTest()
    }

    func changePreset(_ next: CustomUploadPreset) {
        preset = next
        persistFields()
        invalidateTest()
        log.removeAll()
    }

    private func invalidateTest() {
        pendingTestToken = nil
        status = .untested
    }

    func setDefault() {
        guard enabled, usable else { return }
        persistFields()
        Defaults.defaultUploadProviderKind = kind
    }

    func setEnabled(_ on: Bool) {
        enabled = on
        ProviderConfigStore.setEnabled(on, kind: kind)
        invalidateTest()
        if !on {
            expanded = false
            append(.info, L10n.uploadLogProviderDisabled)
        } else if kind == .custom {
            expanded = true
            persistFields()
        } else {
            if !usable { expanded = true }
            runValidation()
        }
    }

    func save() {
        append(.info, L10n.uploadLogConfigSaved)
        if kind == .custom {
            persistFields()
            invalidateTest()
        } else {
            runValidation()
        }
    }

    func clear() {
        let wasDefault = Defaults.defaultUploadProviderKind == kind
        values.removeAll()
        ProviderConfigStore.clear(kind: kind)
        if wasDefault { Defaults.defaultUploadProviderKind = nil }
        invalidateTest()
        log.removeAll()
        append(.info, L10n.uploadLogConfigCleared)
    }

    private func append(_ level: LogEntry.Level, _ message: String) {
        log.append(LogEntry(level: level, message: message))
    }

    static func fields(for kind: UploadProviderKind) -> [ProviderField] {
        switch kind {
        case .tencent:
            return [
                .init(key: "secretId",  label: "SecretId",  placeholder: "AKIDxxxxxxxx", secure: false),
                .init(key: "secretKey", label: "SecretKey", placeholder: "********",     secure: true),
                .init(key: "bucket",    label: L10n.uploadFieldBucket,
                      placeholder: "examplebucket-1250000000", secure: false),
                .init(key: "region",    label: L10n.uploadFieldRegion,
                      placeholder: "ap-shanghai", secure: false),
                .init(key: "path",      label: L10n.uploadFieldPathOptional,
                      placeholder: "screenshots", secure: false),
                .init(key: "customUrl", label: L10n.uploadFieldCustomUrlOptional,
                      placeholder: "https://cdn.example.com", secure: false),
            ]
        case .qiniu:
            return [
                .init(key: "accessKey", label: "AccessKey", placeholder: "********", secure: false),
                .init(key: "secretKey", label: "SecretKey", placeholder: "********", secure: true),
                .init(key: "bucket",    label: L10n.uploadFieldBucketSpace,
                      placeholder: "my-bucket", secure: false),
                .init(key: "domain",    label: L10n.uploadFieldPublicDomain,
                      placeholder: "https://cdn.example.com", secure: false),
                .init(key: "region",    label: L10n.uploadFieldRegionOptional,
                      placeholder: "z0 / z1 / z2 / na0 / as0 / cn-east-2", secure: false),
                .init(key: "path",      label: L10n.uploadFieldPathOptional,
                      placeholder: "screenshots", secure: false),
            ]
        case .aliyun:
            return [
                .init(key: "accessKeyId",     label: "AccessKey Id",     placeholder: "LTAIxxxxxxx",  secure: false),
                .init(key: "accessKeySecret", label: "AccessKey Secret", placeholder: "********",     secure: true),
                .init(key: "bucket",          label: L10n.uploadFieldBucket,
                      placeholder: "my-bucket", secure: false),
                .init(key: "area",            label: L10n.uploadFieldEndpointArea,
                      placeholder: "oss-cn-hangzhou", secure: false),
                .init(key: "path",            label: L10n.uploadFieldPathOptional,
                      placeholder: "screenshots", secure: false),
                .init(key: "customUrl",       label: L10n.uploadFieldCustomUrlOptional,
                      placeholder: "https://cdn.example.com", secure: false),
            ]
        case .s3:
            return [
                .init(key: "accessKeyId",     label: "Access Key ID",     placeholder: "AKIAxxxxxxxx", secure: false),
                .init(key: "secretAccessKey", label: "Secret Access Key", placeholder: "********",      secure: true),
                .init(key: "bucket",          label: L10n.uploadFieldBucket,
                      placeholder: "my-bucket", secure: false),
                .init(key: "region",          label: L10n.uploadFieldRegion,
                      placeholder: "us-east-1", secure: false),
                .init(key: "endpoint",        label: L10n.uploadFieldEndpointOptional,
                      placeholder: "minio.example.com", secure: false),
                .init(key: "path",            label: L10n.uploadFieldPathOptional,
                      placeholder: "screenshots", secure: false),
                .init(key: "customUrl",       label: L10n.uploadFieldCustomUrlOptional,
                      placeholder: "https://cdn.example.com", secure: false),
            ]
        case .r2:
            return [
                .init(key: "accessKeyId",     label: "Access Key ID",     placeholder: "********", secure: false),
                .init(key: "secretAccessKey", label: "Secret Access Key", placeholder: "********", secure: true),
                .init(key: "accountId",       label: L10n.uploadFieldAccountId,
                      placeholder: "Cloudflare Account ID", secure: false),
                .init(key: "bucket",          label: L10n.uploadFieldBucket,
                      placeholder: "my-bucket", secure: false),
                .init(key: "path",            label: L10n.uploadFieldPathOptional,
                      placeholder: "screenshots", secure: false),
                .init(key: "customUrl",       label: L10n.uploadFieldCustomUrlOptional,
                      placeholder: "https://img.example.com", secure: false),
            ]
        case .custom:
            return [
                .init(key: "ziplineURL", label: L10n.uploadFieldCustomSiteURL,
                      placeholder: "https://zipline.example.com", secure: false),
                .init(key: "ziplineToken", label: L10n.uploadFieldCustomToken,
                      placeholder: "Token", secure: true),
                .init(key: "easyImagesURL", label: L10n.uploadFieldCustomSiteURL,
                      placeholder: "https://images.example.com", secure: false),
                .init(key: "easyImagesToken", label: L10n.uploadFieldCustomToken,
                      placeholder: "Token", secure: true),
                .init(key: "endpoint",    label: L10n.uploadFieldCustomEndpoint,
                      placeholder: "https://img.example.com/api/upload", secure: false),
                .init(key: "fileField",   label: L10n.uploadFieldCustomFileField,
                      placeholder: "file", secure: false),
                .init(key: "headers",     label: L10n.uploadFieldCustomHeadersOptional,
                      placeholder: "Authorization: Bearer token", secure: true),
                .init(key: "formFields", label: L10n.uploadFieldCustomFormFields,
                      placeholder: "token=your_token", secure: true),
                .init(key: "responsePath", label: L10n.uploadFieldCustomResponsePathOptional,
                      placeholder: "data.url", secure: false),
            ]
        }
    }

    func runValidation() {
        pendingTestToken = nil
        persistFields()
        let cfg = ProviderConfigStore.load(kind: kind) ?? ProviderConfig(kind: kind, fields: [:])

        let missing = requiredKeys(for: kind).filter { cfg.nonEmpty($0) == nil }
        if !missing.isEmpty {
            status = .invalid
            append(.error, L10n.uploadLogMissingFields(missing))
            return
        }
        if let err = Uploaders.provider(for: kind).validate(cfg) {
            status = .invalid
            append(.error, err)
            return
        }

        guard let png = Self.tinyTestPNG() else {
            status = .invalid
            append(.error, L10n.uploadTestImageFailed)
            return
        }

        status = .testing
        append(.info, L10n.uploadLogStartingTest)
        let token = UUID()
        pendingTestToken = token

        Uploaders.provider(for: kind).upload(
            data: png,
            fileName: "capshe-config-test.png",
            contentType: "image/png",
            config: cfg,
            progress: { _ in }
        ) { [weak self] result in
            guard let self else { return }
            // Drop late results from a superseded run.
            guard self.pendingTestToken == token else { return }
            self.pendingTestToken = nil
            switch result {
            case .success(let url):
                self.status = .valid
                self.append(.success, L10n.uploadLogTestSucceeded(url.absoluteString))
            case .failure(let err):
                self.status = .invalid
                self.append(.error, L10n.uploadLogTestFailed(err.localizedDescription))
            }
        }
    }

    /// Tiny 1×1 transparent PNG (~70 bytes). Generated on demand so the bundle
    /// stays free of binary blobs.
    private static func tinyTestPNG() -> Data? {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 1, pixelsHigh: 1,
            bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0
        )
        return rep?.representation(using: .png, properties: [:])
    }
}

private struct LogEntry: Identifiable {
    enum Level { case info, success, error }
    let id = UUID()
    let date = Date()
    let level: Level
    let message: String

    var color: Color {
        switch level {
        case .info: .primary
        case .success: .green
        case .error: .orange
        }
    }
}

// MARK: - Field model

private struct ProviderField {
    let key: String
    let label: String
    let placeholder: String
    let secure: Bool
}

/// Required field keys per provider, used to compute "missing fields" for the
/// log line before the provider's own validate() runs.
private func requiredKeys(for kind: UploadProviderKind) -> [String] {
    switch kind {
    case .tencent: return ["secretId", "secretKey", "bucket", "region"]
    case .qiniu:   return ["accessKey", "secretKey", "bucket", "domain"]
    case .aliyun:  return ["accessKeyId", "accessKeySecret", "bucket", "area"]
    case .s3:      return ["accessKeyId", "secretAccessKey", "bucket", "region"]
    case .r2:      return ["accessKeyId", "secretAccessKey", "accountId", "bucket"]
    // 自定义配置允许先保存空白草稿，必需的网络参数只在测试或上传时校验
    case .custom:  return []
    }
}

// MARK: - Validation status

private enum TestStatus {
    case untested
    case testing
    case valid
    case invalid

    var title: String {
        switch self {
        case .untested: return L10n.uploadStatusUntested
        case .testing:  return L10n.uploadStatusTesting
        case .valid:    return L10n.uploadStatusValid
        case .invalid:  return L10n.uploadStatusInvalid
        }
    }

    var color: NSColor {
        switch self {
        case .untested: return NSColor.secondaryLabelColor
        case .testing:  return NSColor.systemBlue
        case .valid:    return NSColor.systemGreen
        case .invalid:  return NSColor.systemOrange
        }
    }
}
