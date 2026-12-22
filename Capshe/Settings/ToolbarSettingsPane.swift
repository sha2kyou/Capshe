import AppKit
import SwiftUI

enum ToolbarSection {
    case primary, side, hidden
}

/// SwiftUI owns the form. The preview and drag surfaces use the editor's
/// icons, coordinate system and existing cross-grid drag handling.
struct ToolbarSettingsPane: View {
    let recorder: SettingsShortcutRecorder
    @State private var editor: ToolbarEditor
    @State private var shortcuts = ToolbarSettingsPane.currentShortcuts()

    init(recorder: SettingsShortcutRecorder) {
        self.recorder = recorder
        _editor = State(initialValue: ToolbarEditor(recorder: recorder))
    }

    private static func currentShortcuts() -> [EditorShortcutAction: String] {
        Dictionary(uniqueKeysWithValues: EditorShortcutAction.allCases.map {
            ($0, EditorShortcutRegistry.displayString(for: $0) ?? L10n.toolbarSettingsShortcutNone)
        })
    }

    private var recording: EditorShortcutAction? {
        if case .editor(let action) = recorder.target { return action }
        return nil
    }

    var body: some View {
        Section {
            ToolbarPreview(layout: editor.layout)
                .frame(maxWidth: .infinity)
        } footer: {
            Text(L10n.toolbarSettingsFootnote)
        }

        Section {
            grid(.primary, L10n.toolbarSettingsPrimaryTitle, L10n.toolbarSettingsPrimaryHint)
            grid(.side, L10n.toolbarSettingsSideTitle, L10n.toolbarSettingsSideHint)
            grid(.hidden, L10n.toolbarSettingsHiddenTitle, L10n.toolbarSettingsHiddenHint)
        } footer: {
            if let recording {
                Text(L10n.toolbarSettingsShortcutRecording(recording.localizedTitle)).foregroundStyle(.tint)
            } else {
                Text(L10n.toolbarSettingsShortcutHint)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .editorShortcutsDidChange)) { _ in
            shortcuts = Self.currentShortcuts()
        }
        .onReceive(NotificationCenter.default.publisher(for: .hotkeyDidChange)) { _ in
            shortcuts = Self.currentShortcuts()
        }

        Section(L10n.toolbarSettingsAdditionalShortcuts) {
            shortcut(.select)
            shortcut(.shapeFill)
        }
        Section {
            HStack {
                Button(L10n.toolbarSettingsShortcutResetAll) {
                    recorder.cancel()
                    EditorShortcutRegistry.restoreAllDefaults()
                }
                Spacer()
                Button(L10n.toolbarSettingsReset) {
                    recorder.cancel()
                    editor.reset()
                }
            }
        }
    }

    private func grid(_ section: ToolbarSection, _ title: String, _ hint: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingLabel(title, hint)
            ToolbarGrid(grid: editor.grid(section), items: editor.items(section),
                        recording: recording, shortcuts: shortcuts)
                .frame(maxWidth: .infinity)
        }
        .padding(.vertical, 4)
    }

    private func shortcut(_ action: EditorShortcutAction) -> some View {
        LabeledContent(action.localizedTitle) {
            Button {
                recorder.record(action)
            } label: {
                Text(recording == action ? L10n.shortcutWaiting : (shortcuts[action] ?? L10n.toolbarSettingsShortcutNone))
                    .frame(minWidth: 112)
            }
            .contextMenu {
                Button(L10n.toolbarSettingsShortcutRecord) { recorder.record(action) }
                if EditorShortcutRegistry.binding(for: action) != nil {
                    Button(L10n.toolbarSettingsShortcutClear) {
                        recorder.cancel()
                        EditorShortcutRegistry.disable(action)
                    }
                }
                if EditorShortcutRegistry.hasOverride(for: action) {
                    Button(L10n.toolbarSettingsShortcutRestore) {
                        recorder.cancel()
                        EditorShortcutRegistry.restoreDefault(for: action)
                    }
                }
            }
        }
    }
}

private struct ToolbarPreview: NSViewRepresentable {
    let layout: ToolbarLayout

    func makeNSView(context: Context) -> ToolbarLayoutPreviewView {
        ToolbarLayoutPreviewView(frame: .zero)
    }

    func updateNSView(_ view: ToolbarLayoutPreviewView, context: Context) {
        if view.layout != layout { view.layout = layout }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: ToolbarLayoutPreviewView, context: Context) -> CGSize? {
        let width = proposal.width ?? 480
        return CGSize(width: width.isFinite ? width : 480, height: nsView.preferredHeight)
    }
}

private struct ToolbarGrid: NSViewRepresentable {
    let grid: ToolbarSlotGridView
    let items: [ToolbarItemID]
    let recording: EditorShortcutAction?
    let shortcuts: [EditorShortcutAction: String]

    func makeNSView(context: Context) -> ToolbarSlotGridView { grid }

    func updateNSView(_ view: ToolbarSlotGridView, context: Context) {
        if view.items != items { view.setItems(items) }
        if case .toolbar(let item) = recording {
            view.setShortcutRecordingItem(item)
        } else {
            view.setShortcutRecordingItem(nil)
        }
        view.refreshTooltips()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: ToolbarSlotGridView, context: Context) -> CGSize? {
        let proposed = proposal.width ?? 480
        let width = proposed.isFinite ? proposed : 480
        return CGSize(width: width, height: nsView.height(forWidth: width, itemCount: items.count))
    }
}

@MainActor @Observable
private final class ToolbarEditor {
    let recorder: SettingsShortcutRecorder
    private(set) var layout = Defaults.toolbarLayout
    @ObservationIgnored private lazy var primary: ToolbarSlotGridView = makeGrid(.primary)
    @ObservationIgnored private lazy var side: ToolbarSlotGridView = makeGrid(.side)
    @ObservationIgnored private lazy var hidden: ToolbarSlotGridView = makeGrid(.hidden)

    init(recorder: SettingsShortcutRecorder) { self.recorder = recorder }

    func grid(_ section: ToolbarSection) -> ToolbarSlotGridView {
        switch section {
        case .primary: primary
        case .side: side
        case .hidden: hidden
        }
    }

    func items(_ section: ToolbarSection) -> [ToolbarItemID] {
        switch section {
        case .primary: layout.primary
        case .side: layout.side
        case .hidden: layout.hidden
        }
    }

    func reset() {
        layout = .default
        Defaults.toolbarLayout = layout
        for grid in [primary, side, hidden] { grid.setItems(items(grid.section)) }
    }

    private func makeGrid(_ section: ToolbarSection) -> ToolbarSlotGridView {
        let grid = ToolbarSlotGridView(section: section)
        grid.setItems(items(section))
        grid.gridProvider = { [weak self] in
            guard let self else { return [] }
            return [self.primary, self.side, self.hidden].filter { $0.window != nil }
        }
        grid.onLayoutChanged = { [weak self] in
            guard let self else { return }
            self.layout = ToolbarLayout(primary: self.primary.items, side: self.side.items, hidden: self.hidden.items)
            Defaults.toolbarLayout = self.layout
        }
        grid.onShortcutEdit = { [weak self] item in
            if item.supportsEditorShortcut { self?.recorder.record(.toolbar(item)) }
        }
        grid.onShortcutContextMenu = { [weak self] item, view, event in
            guard item.supportsEditorShortcut else { return }
            self?.showShortcutContextMenu(for: .toolbar(item), from: view, event: event)
        }
        return grid
    }

    func showShortcutContextMenu(
        for action: EditorShortcutAction,
        from view: NSView,
        event: NSEvent
    ) {
        recorder.cancel()
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.addItem(ShortcutClosureMenuItem(title: L10n.toolbarSettingsShortcutRecord) { [weak self] in
            self?.recorder.record(action)
        })

        if EditorShortcutRegistry.canDisable(action),
           EditorShortcutRegistry.binding(for: action) != nil {
            menu.addItem(ShortcutClosureMenuItem(title: L10n.toolbarSettingsShortcutClear) {
                EditorShortcutRegistry.disable(action)
            })
        }

        if EditorShortcutRegistry.hasOverride(for: action) {
            menu.addItem(ShortcutClosureMenuItem(title: L10n.toolbarSettingsShortcutRestore) {
                EditorShortcutRegistry.restoreDefault(for: action)
            })
        }

        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }
}

private final class ShortcutClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(title: String, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: nil, keyEquivalent: "")
        target = self
        action = #selector(runHandler)
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func runHandler() {
        handler()
    }
}
