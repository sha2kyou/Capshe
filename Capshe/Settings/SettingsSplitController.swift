import AppKit

enum SettingsTab: CaseIterable {
    case general
    case shortcuts
    case toolbar
    case capture
    case recording
    case history
    case files
    case upload
    case permissions
    case about

    var title: String {
        switch self {
        case .general: return L10n.settingsTabGeneral
        case .shortcuts: return L10n.settingsTabShortcuts
        case .capture: return L10n.settingsGeneralCapture
        case .recording: return L10n.settingsGeneralRecording
        case .history: return L10n.settingsGeneralHistory
        case .files: return L10n.settingsGeneralFiles
        case .toolbar: return L10n.settingsTabToolbar
        case .upload: return L10n.settingsTabUpload
        case .permissions: return L10n.settingsTabPermissions
        case .about: return L10n.settingsTabAbout
        }
    }

    var iconName: String {
        switch self {
        case .general: return "gearshape.fill"
        case .shortcuts: return "keyboard"
        case .capture: return "crop"
        case .recording: return "record.circle"
        case .history: return "clock"
        case .files: return "doc"
        case .toolbar: return "slider.horizontal.3"
        case .upload: return "icloud.and.arrow.up.fill"
        case .permissions: return "lock.shield.fill"
        case .about: return "info.circle.fill"
        }
    }
}

/// Let AppKit own sidebar materials, titlebar integration, selection and resizing.
final class SettingsSplitController: NSSplitViewController, NSTableViewDataSource,
                                     NSTableViewDelegate, NSToolbarDelegate {
    let detail = SettingsView(frame: .zero)
    private let list = NSTableView()
    private let tabs = SettingsTab.allCases
    private var selected: SettingsTab = .general

    override func viewDidLoad() {
        super.viewDidLoad()
        splitView.isVertical = true
        let column = NSTableColumn(identifier: .init("Category"))
        column.resizingMask = .autoresizingMask
        list.addTableColumn(column)
        list.headerView = nil
        list.style = .sourceList
        list.rowSizeStyle = .medium
        list.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        list.allowsEmptySelection = false
        list.backgroundColor = .clear
        list.delegate = self
        list.dataSource = self
        list.reloadData()
        list.setAccessibilityLabel(L10n.settingsTitle)
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.documentView = list
        list.frame = scroll.contentView.bounds
        list.autoresizingMask = [.width]
        let navigation = NSViewController()
        navigation.view = scroll
        let sidebar = NSSplitViewItem(sidebarWithViewController: navigation)
        sidebar.minimumThickness = 178
        sidebar.maximumThickness = 260
        sidebar.canCollapse = true
        addSplitViewItem(sidebar)

        let content = NSViewController()
        content.view = detail
        let item = NSSplitViewItem(viewController: content)
        item.minimumThickness = 570
        addSplitViewItem(item)
        NotificationCenter.default.addObserver(self, selector: #selector(languageChanged),
                                               name: .languageDidChange, object: nil)
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [.toggleSidebar, .sidebarTrackingSeparator, .flexibleSpace]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func present(startup: Bool, permissions: Bool) {
        if permissions { selected = .permissions }
        else if detail.isStartup { selected = .general }
        detail.isStartup = startup
        let row = tabs.firstIndex(of: selected) ?? 0
        if list.selectedRow == row {
            displaySelectedTab()
        } else {
            list.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        }
    }

    @objc private func languageChanged() {
        list.setAccessibilityLabel(L10n.settingsTitle)
        list.reloadData()
        if view.window?.isVisible == true { displaySelectedTab() }
    }

    private func displaySelectedTab() {
        view.window?.title = selected.title
        detail.display(selected)
    }

    func numberOfRows(in tableView: NSTableView) -> Int { tabs.count }

    func tableViewSelectionDidChange(_ notification: Notification) {
        guard tabs.indices.contains(list.selectedRow) else { return }
        selected = tabs[list.selectedRow]
        displaySelectedTab()
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let tab = tabs[row]
        let cell = NSTableCellView()
        let symbol = NSImageView()
        symbol.image = NSImage(systemSymbolName: tab.iconName, accessibilityDescription: nil)
        symbol.contentTintColor = .controlAccentColor
        let title = NSTextField(labelWithString: tab.title)
        title.lineBreakMode = .byTruncatingTail
        cell.imageView = symbol
        cell.textField = title
        for v in [symbol as NSView, title] {
            v.translatesAutoresizingMaskIntoConstraints = false
            cell.addSubview(v)
        }
        NSLayoutConstraint.activate([
            symbol.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
            symbol.widthAnchor.constraint(equalToConstant: 20),
            symbol.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
            title.leadingAnchor.constraint(equalTo: symbol.trailingAnchor, constant: 7),
            title.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
            title.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -4)
        ])
        return cell
    }
}
