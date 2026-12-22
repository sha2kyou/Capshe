import SwiftUI

struct AppIdentity: View {
    let showVersion: Bool

    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 76, height: 76)
                .accessibilityHidden(true)
            Text("Capshe").font(.title2.bold())
            Text(L10n.aboutTagline).foregroundStyle(.secondary)
            if showVersion {
                Text("v\(UpdateChecker.shared.currentVersion)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .listRowBackground(Color.clear)
    }
}

struct AboutSettingsPane: View {
    @State private var update = UpdateChecker.shared.state
    @State private var log = CrashLogReader.latestLogFile()
    @State private var expanded = false
    @State private var report = ""

    var body: some View {
        AppIdentity(showVersion: true)

        Section {
            LabeledContent {
                Button(updateAction, action: checkForUpdate)
                    .disabled(isUpdating)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.aboutUpdateTitle)
                    updateStatus.font(.subheadline)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .updateStateDidChange)) { _ in
                update = UpdateChecker.shared.state
            }
            LabeledContent(L10n.aboutLicense, value: "MIT")
            LabeledContent(L10n.aboutSourceCode) {
                Link(ProjectLinks.displayAddress, destination: ProjectLinks.home)
            }
        }

        Section {
            projectLink(L10n.aboutFeatureRequest, symbol: "lightbulb", url: ProjectLinks.featureRequest)
            projectLink(L10n.aboutBugReport, symbol: "ladybug", url: ProjectLinks.bugReport)
        }

        Section(L10n.aboutErrorLog) {
            LabeledContent {
                Button(L10n.aboutErrorLogRefresh) { reloadLog() }
            } label: {
                Text(log?.url.lastPathComponent ?? L10n.aboutErrorLogNoCrash)
                    .lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
            }
            if let log {
                DisclosureGroup(L10n.aboutErrorLog, isExpanded: $expanded) {
                    ScrollView {
                        Text(verbatim: report)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 160)
                    .task(id: log.date) { report = CrashLogReader.readableText(at: log.url) }
                    HStack {
                        Button(L10n.aboutErrorLogCopy) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(report, forType: .string)
                        }
                        Button(L10n.aboutErrorLogReveal) {
                            NSWorkspace.shared.activateFileViewerSelecting([log.url])
                        }
                        Spacer()
                        Button(L10n.aboutErrorLogClear, role: .destructive) {
                            CrashLogReader.deleteAllLogs()
                            reloadLog()
                        }
                    }
                }
            }
        }
    }

    private func projectLink(_ title: String, symbol: String, url: URL) -> some View {
        Link(destination: url) {
            HStack {
                Label(title, systemImage: symbol)
                Spacer()
                Image(systemName: "arrow.up.forward").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func reloadLog() {
        expanded = false
        report = ""
        log = CrashLogReader.latestLogFile()
    }

    private var isUpdating: Bool {
        switch update {
        case .checking, .downloading, .installing: true
        default: false
        }
    }

    private var updateAction: String {
        switch update {
        case .available, .downloading, .installing: L10n.updateInstallNowButton
        case .installFailed: L10n.updateDownloadButton
        case .failed: L10n.updateRetryButton
        default: L10n.checkForUpdates
        }
    }

    @ViewBuilder private var updateStatus: some View {
        switch update {
        case .idle: EmptyView()
        case .checking: Text(L10n.updateChecking).foregroundStyle(.secondary)
        case .upToDate: Text(L10n.updateUpToDateStatus).foregroundStyle(.secondary)
        case .available(let version): Text(L10n.updateNewVersionStatus(version)).foregroundStyle(.tint)
        case .downloading(_, let fraction):
            ProgressView(value: fraction) {
                Text(L10n.updateDownloadingStatus(Int(fraction * 100)))
            }
        case .installing: Text(L10n.updateInstallingStatus).foregroundStyle(.secondary)
        case .failed: Text(L10n.updateFailedStatus).foregroundStyle(.red)
        case .installFailed: Text(L10n.updateInstallFailedStatus).foregroundStyle(.red)
        }
    }

    private func checkForUpdate() {
        switch UpdateChecker.shared.state {
        case .available(let version):
            StatusBarController.presentUpdateAvailableAlertAfterRefresh(fallbackVersion: version)
        case .installFailed:
            if let url = UpdateChecker.shared.latestPageURL { NSWorkspace.shared.open(url) }
        default:
            UpdateChecker.shared.check(manual: true) { state in
                guard UpdateChecker.isDebugBuild, case .available(let version) = state else { return }
                StatusBarController.presentUpdateAvailableAlert(version: version)
            }
        }
    }
}
