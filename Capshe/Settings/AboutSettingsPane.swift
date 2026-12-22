import AppKit
import SwiftUI

private struct AppIdentity: View {
    private static let icon: NSImage = Bundle.main.url(forResource: "AppIcon", withExtension: "icns")
        .flatMap { NSImage(contentsOf: $0) } ?? NSApp.applicationIconImage

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: Self.icon)
                .resizable()
                .scaledToFit()
                .frame(width: 76, height: 76)
                .accessibilityHidden(true)
            Text("Capshe").font(.title2.bold())
            Text(L10n.aboutTagline).foregroundStyle(.secondary)
            Text("v\(version)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .listRowBackground(Color.clear)
    }
}

struct AboutSettingsPane: View {
    @State private var log = CrashLogReader.latestLogFile()
    @State private var expanded = false
    @State private var report = ""

    var body: some View {
        AppIdentity()

        if let updater = AppUpdater.shared {
            SoftwareUpdateSettings(updater: updater)
        }

        Section {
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
}

private struct SoftwareUpdateSettings: View {
    @ObservedObject var updater: AppUpdater

    var body: some View {
        Section(L10n.aboutUpdateTitle) {
            Toggle(L10n.automaticUpdateChecks, isOn: Binding(
                get: { updater.automaticChecks }, set: updater.setAutomaticChecks
            ))
            Toggle(L10n.automaticUpdateDownloads, isOn: Binding(
                get: { updater.automaticChecks && updater.automaticDownloads },
                set: updater.setAutomaticDownloads
            ))
            .disabled(!updater.automaticChecks)
            HStack {
                Link(L10n.releaseNotes, destination: ProjectLinks.releases)
                Spacer()
                Button(updater.availableVersion.map(L10n.updateAvailableMenu) ?? L10n.checkForUpdates,
                       action: updater.check)
                    .disabled(!updater.canCheck)
            }
        }
    }
}
