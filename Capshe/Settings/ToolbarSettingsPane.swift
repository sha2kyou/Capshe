import AppKit
import SwiftUI

enum ToolbarSection: CaseIterable {
    case left, right, hidden

    var title: String {
        switch self {
        case .left: L10n.toolbarSettingsLeftTitle
        case .right: L10n.toolbarSettingsRightTitle
        case .hidden: L10n.toolbarSettingsHiddenTitle
        }
    }

    var moveTitle: String {
        switch self {
        case .left: L10n.toolbarSettingsMoveLeft
        case .right: L10n.toolbarSettingsMoveRight
        case .hidden: L10n.toolbarSettingsHide
        }
    }
}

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
            VStack(spacing: 10) {
                HStack {
                    Text(L10n.toolbarSettingsPreview).font(.headline)
                    Spacer()
                    Button(L10n.toolbarSettingsResetLayout) {
                        recorder.cancel()
                        editor.reset()
                    }
                    .controlSize(.small)
                    .disabled(editor.layout == .default)
                }
                ToolbarPreview(layout: editor.layout)
            }
            .padding(.vertical, 4)

            HStack(alignment: .top, spacing: 12) {
                grid(.left)
                Divider()
                grid(.right)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 4)

            grid(.hidden)
                .padding(.vertical, 4)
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
            Button(L10n.toolbarSettingsShortcutResetAll) {
                recorder.restoreAllEditorShortcuts()
            }
        }
    }

    private func grid(_ section: ToolbarSection) -> some View {
        let items = editor.items(section)
        let smallerGroup = section != .hidden && items.count < editor.items(section == .left ? .right : .left).count
        // Keep the smaller group near two rows and leave room for an empty drop target.
        let columns = max(3, (items.count + 1) / 2)
        let width = ToolbarSlotGridView.width(forColumns: columns)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(section.title)
                Text(items.count, format: .number)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            ToolbarGrid(grid: editor.grid(section), items: items,
                        recording: recording, shortcuts: shortcuts)
                .frame(maxWidth: .infinity)
                .overlay {
                    if items.isEmpty {
                        Text(section == .hidden ? L10n.toolbarSettingsHiddenHint : L10n.toolbarSettingsDropHint)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .allowsHitTesting(false)
                    }
                }
        }
        .frame(maxWidth: smallerGroup ? width : .infinity, alignment: .leading)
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
                if EditorShortcutRegistry.displayString(for: action) != nil {
                    Button(L10n.toolbarSettingsShortcutClear) {
                        recorder.cancel()
                        EditorShortcutRegistry.disable(action)
                    }
                }
                if EditorShortcutRegistry.hasOverride(for: action) {
                    Button(L10n.toolbarSettingsShortcutRestore) {
                        recorder.restore(.editor(action))
                    }
                }
            }
        }
    }
}

private struct ToolbarPreview: View {
    let layout: ToolbarLayout

    var body: some View {
        GeometryReader { proxy in
            let items = layout.visibleItems
            let dividerWidth: CGFloat = layout.dividerIndex == nil ? 0 : 11
            let slot = max(1, min(28, (proxy.size.width - 16 - dividerWidth) / CGFloat(max(1, items.count))))
            HStack(spacing: 0) {
                if items.isEmpty {
                    Text(L10n.toolbarSettingsEmpty)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(items.enumerated()), id: \.element) { index, item in
                    if index == layout.dividerIndex {
                        Rectangle()
                            .fill(Color(nsColor: AdaptiveChrome.separator))
                            .frame(width: 1, height: 20)
                            .frame(width: dividerWidth)
                    }
                    if let icon = item.iconImage(pointSize: min(14, floor(slot * 0.55))) {
                        Image(nsImage: icon)
                            .renderingMode(.template)
                            .foregroundStyle(Color(nsColor: item.normalColor))
                            .frame(width: slot)
                    }
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 36)
            .background(Color(nsColor: .controlBackgroundColor), in: .rect(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.separator))
            .frame(maxWidth: .infinity)
        }
        .frame(height: 36)
        .accessibilityHidden(true)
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
    @ObservationIgnored private lazy var left = makeGrid(.left)
    @ObservationIgnored private lazy var right = makeGrid(.right)
    @ObservationIgnored private lazy var hidden = makeGrid(.hidden)

    init(recorder: SettingsShortcutRecorder) { self.recorder = recorder }

    func grid(_ section: ToolbarSection) -> ToolbarSlotGridView {
        switch section {
        case .left: left
        case .right: right
        case .hidden: hidden
        }
    }

    func items(_ section: ToolbarSection) -> [ToolbarItemID] {
        switch section {
        case .left: layout.left
        case .right: layout.right
        case .hidden: layout.hidden
        }
    }

    func reset() {
        layout = .default
        Defaults.toolbarLayout = layout
        for grid in [left, right, hidden] { grid.setItems(items(grid.section)) }
    }

    private func saveLayout() {
        layout = ToolbarLayout(left: left.items, right: right.items, hidden: hidden.items)
        Defaults.toolbarLayout = layout
    }

    private func makeGrid(_ section: ToolbarSection) -> ToolbarSlotGridView {
        let grid = ToolbarSlotGridView(section: section)
        grid.setItems(items(section))
        grid.gridProvider = { [weak self] in
            guard let self else { return [] }
            return [self.left, self.right, self.hidden].filter { $0.window != nil }
        }
        grid.onLayoutChanged = { [weak self] in self?.saveLayout() }
        grid.onShortcutEdit = { [weak self] item in
            if item.supportsEditorShortcut { self?.recorder.record(.toolbar(item)) }
        }
        grid.onItemContextMenu = { [weak self] item, view, event in
            self?.showItemMenu(for: item, in: section, from: view, event: event)
        }
        return grid
    }

    private func showItemMenu(
        for item: ToolbarItemID,
        in section: ToolbarSection,
        from view: NSView,
        event: NSEvent
    ) {
        recorder.cancel()
        let menu = NSMenu()
        menu.autoenablesItems = false
        for destination in ToolbarSection.allCases where destination != section {
            menu.addItem(ShortcutClosureMenuItem(title: destination.moveTitle) { [weak self] in
                guard let self else { return }
                let source = self.grid(section)
                let target = self.grid(destination)
                source.setItems(source.items.filter { $0 != item })
                target.setItems(target.items + [item])
                self.saveLayout()
            })
        }
        if item.supportsEditorShortcut {
            menu.addItem(.separator())
            addShortcutItems(to: menu, for: .toolbar(item))
        }
        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }

    private func addShortcutItems(to menu: NSMenu, for action: EditorShortcutAction) {
        menu.addItem(ShortcutClosureMenuItem(title: L10n.toolbarSettingsShortcutRecord) { [weak self] in
            self?.recorder.record(action)
        })

        if EditorShortcutRegistry.displayString(for: action) != nil {
            menu.addItem(ShortcutClosureMenuItem(title: L10n.toolbarSettingsShortcutClear) {
                EditorShortcutRegistry.disable(action)
            })
        }

        if EditorShortcutRegistry.hasOverride(for: action) {
            menu.addItem(ShortcutClosureMenuItem(title: L10n.toolbarSettingsShortcutRestore) { [weak self] in
                self?.recorder.restore(.editor(action))
            })
        }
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
