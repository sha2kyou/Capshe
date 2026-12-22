import SwiftUI

enum SettingsTab: Hashable {
    case general, shortcuts, permissions
    case capture, recording, toolbar
    case files, upload, about

    var title: String {
        switch self {
        case .general: L10n.settingsTabGeneral
        case .shortcuts: L10n.settingsTabShortcuts
        case .capture: L10n.settingsGeneralCapture
        case .recording: L10n.settingsGeneralRecording
        case .files: L10n.settingsGeneralFiles
        case .toolbar: L10n.settingsTabToolbar
        case .upload: L10n.settingsTabUpload
        case .permissions: L10n.settingsTabPermissions
        case .about: L10n.settingsTabAbout
        }
    }

    var symbol: (name: String, color: Color) {
        switch self {
        case .general: ("gearshape.fill", .gray)
        case .shortcuts: ("keyboard.fill", .indigo)
        case .permissions: ("hand.raised.fill", .blue)
        case .capture: ("camera.viewfinder", .purple)
        case .recording: ("video.fill", .red)
        case .toolbar: ("slider.horizontal.3", .orange)
        case .files: ("folder.fill", .blue)
        case .upload: ("icloud.and.arrow.up.fill", .teal)
        case .about: ("info.circle.fill", .gray)
        }
    }
}

struct SettingsSidebar: View {
    @Binding var tab: SettingsTab

    var body: some View {
        List(selection: Binding<SettingsTab?>(get: { tab }, set: { if let next = $0 { tab = next } })) {
            categories([.general, .shortcuts, .permissions])
            categories([.capture, .recording, .toolbar])
            categories([.files, .upload])
            categories([.about])
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 180, ideal: 205, max: 265)
        .accessibilityLabel(L10n.settingsTitle)
    }

    private func categories(_ tabs: [SettingsTab]) -> some View {
        Section {
            ForEach(tabs, id: \.self) { item in
                Label {
                    Text(item.title)
                } icon: {
                    Image(systemName: item.symbol.name)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(item.symbol.color.gradient, in: .rect(cornerRadius: 5))
                }
                .padding(.vertical, 2)
                .tag(item)
            }
        }
    }
}
