import AppKit

/// Renders a toolbar icon flat-tinted to a single color.
func tintedToolbarIcon(_ id: ToolbarItemID, pointSize: CGFloat, color: NSColor) -> NSImage? {
    guard let symbol = id.iconImage(pointSize: pointSize) else { return nil }
    let tinted = NSImage(size: symbol.size, flipped: false) { rect in
        symbol.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
        color.set()
        rect.fill(using: .sourceAtop)
        return true
    }
    return tinted
}

// MARK: - Tool tile

/// A single draggable tool icon in a `ToolbarSlotGridView`. Pressing it
/// starts a drag handled by the owning grid.
final class ToolbarItemTile: NSView {
    let itemID: ToolbarItemID
    weak var grid: ToolbarSlotGridView?
    private var hoverTip: String?
    private var hoverTrackingArea: NSTrackingArea?
    private var tooltipScrollObserver: NSObjectProtocol?
    var isRecordingShortcut = false {
        didSet {
            refreshTooltip()
            needsDisplay = true
        }
    }

    init(itemID: ToolbarItemID) {
        self.itemID = itemID
        super.init(frame: .zero)
        wantsLayer = true
        refreshTooltip()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let tooltipScrollObserver {
            NotificationCenter.default.removeObserver(tooltipScrollObserver)
        }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    func refreshTooltip() {
        hoverTip = itemID.tooltip
    }

    func clearTooltip() {
        hoverTip = nil
        dismissTooltip()
    }

    private func dismissTooltip() {
        if let tooltipScrollObserver {
            NotificationCenter.default.removeObserver(tooltipScrollObserver)
            self.tooltipScrollObserver = nil
        }
        ToolTipWindow.hide()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area = hoverTrackingArea {
            removeTrackingArea(area)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        guard let tip = hoverTip, let window else { return }
        dismissTooltip()
        // Scrolling can move the tile away without delivering mouseExited
        // Cancel both visible and delayed tips when their screen anchor changes
        if let clipView = enclosingScrollView?.contentView {
            clipView.postsBoundsChangedNotifications = true
            tooltipScrollObserver = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification,
                object: clipView,
                queue: .main
            ) { [weak self] _ in
                self?.dismissTooltip()
            }
        }
        let frameInWindow = convert(bounds, to: nil)
        let frameOnScreen = window.convertToScreen(frameInWindow)
        ToolTipWindow.show(text: tip, anchor: frameOnScreen)
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        dismissTooltip()
    }

    override func mouseDown(with event: NSEvent) {
        dismissTooltip()
        grid?.beginDrag(from: self, startEvent: event)
    }

    override func rightMouseDown(with event: NSEvent) {
        dismissTooltip()
        grid?.showItemMenu(for: self, event: event)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { dismissTooltip() }
    }

    override func draw(_ dirtyRect: NSRect) {
        let body = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 8, yRadius: 8)
        NSColor.quaternaryLabelColor.setFill()
        body.fill()
        (isRecordingShortcut ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
        body.lineWidth = isRecordingShortcut ? 2 : 1
        body.stroke()

        if let icon = tintedToolbarIcon(itemID, pointSize: 15, color: itemID.normalColor) {
            let size = icon.size
            let centerY = itemID.supportsEditorShortcut ? bounds.maxY - 13.5 : bounds.midY
            icon.draw(in: NSRect(
                x: bounds.midX - size.width / 2,
                y: centerY - size.height / 2,
                width: size.width,
                height: size.height
            ))
        }

        guard itemID.supportsEditorShortcut else { return }
        if isRecordingShortcut {
            drawShortcutBadge("…")
        } else if EditorShortcutAction.toolbar(itemID).hotkeySlot?.hotkey == .doubleTapCommand {
            drawShortcutBadge("⌘⌘")
        } else {
            drawShortcutBadge(itemID.editorShortcutDisplay ?? "—")
        }
    }

    private func drawShortcutBadge(_ display: String) {
        let badgeRect = NSRect(x: 3, y: 3, width: bounds.width - 6, height: 13)
        let badge = NSBezierPath(roundedRect: badgeRect, xRadius: 4.5, yRadius: 4.5)
        (isRecordingShortcut ? NSColor.controlAccentColor.withAlphaComponent(0.28) : NSColor.controlBackgroundColor).setFill()
        badge.fill()

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byClipping
        let font = NSFont.monospacedSystemFont(ofSize: 8, weight: .semibold)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraph,
        ]
        let textRect = badgeRect.insetBy(dx: 2, dy: 0)
        let fittedDisplay = Self.fittedShortcutDisplay(
            display,
            maximumWidth: textRect.width,
            font: font
        )
        let textHeight = ceil((fittedDisplay as NSString).size(withAttributes: attributes).height)
        (fittedDisplay as NSString).draw(
            in: NSRect(
                x: textRect.minX,
                y: badgeRect.midY - textHeight / 2,
                width: textRect.width,
                height: textHeight
            ),
            withAttributes: attributes
        )
    }

    private static func fittedShortcutDisplay(
        _ display: String,
        maximumWidth: CGFloat,
        font: NSFont
    ) -> String {
        let singleLine = display
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        let measurementAttributes: [NSAttributedString.Key: Any] = [.font: font]
        guard (singleLine as NSString).size(withAttributes: measurementAttributes).width > maximumWidth else {
            return singleLine
        }

        let suffix = ".."
        var prefix = ""
        for character in singleLine {
            let candidate = prefix + String(character) + suffix
            if (candidate as NSString).size(withAttributes: measurementAttributes).width > maximumWidth {
                break
            }
            prefix.append(character)
        }
        return prefix + suffix
    }
}

// MARK: - Slot grid

/// A wrapping grid of tool tiles for one toolbar section, with drag-and-drop
/// reordering both within the grid and across sibling grids.
final class ToolbarSlotGridView: NSView {
    static let tileWidth: CGFloat = 34
    static let tileHeight: CGFloat = 44
    static let gap: CGFloat = 8

    static func width(forColumns columns: Int) -> CGFloat {
        CGFloat(columns) * (tileWidth + gap) - gap
    }

    let section: ToolbarSection
    private(set) var items: [ToolbarItemID] = []

    /// Fired after a drag-and-drop edit changes any grid's contents.
    var onLayoutChanged: (() -> Void)?
    var onShortcutEdit: ((ToolbarItemID) -> Void)?
    var onItemContextMenu: ((ToolbarItemID, NSView, NSEvent) -> Void)?
    /// Supplies all sibling grids so a drag can move tiles across sections.
    var gridProvider: (() -> [ToolbarSlotGridView])?

    /// Insertion point shown during a drag (`nil` when not a drop target).
    var dropIndicator: Int? {
        didSet { if oldValue != dropIndicator { needsLayout = true; needsDisplay = true } }
    }

    private var tiles: [ToolbarItemTile] = []
    private(set) var columns: Int = 10
    private var animateNextLayout = false

    init(section: ToolbarSection) {
        self.section = section
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }

    // MARK: Contents

    func setItems(
        _ newItems: [ToolbarItemID],
        animated: Bool = false,
        initialFrames: [ToolbarItemID: NSRect] = [:]
    ) {
        items = newItems
        // Reuse existing tiles by id so layout changes can animate.
        var cache = Dictionary(tiles.map { ($0.itemID, $0) }, uniquingKeysWith: { a, _ in a })
        var reordered: [ToolbarItemTile] = []
        var created = Set<ToolbarItemID>()
        for id in newItems {
            if let existing = cache.removeValue(forKey: id) {
                reordered.append(existing)
            } else {
                let tile = ToolbarItemTile(itemID: id)
                tile.grid = self
                if let frame = initialFrames[id] {
                    tile.frame = frame
                } else if bounds.width > 0 {
                    columns = currentColumns()
                    tile.frame = slotFrame(at: reordered.count)
                }
                addSubview(tile)
                reordered.append(tile)
                created.insert(id)
            }
        }
        for (_, leftover) in cache { leftover.removeFromSuperview() }
        tiles = reordered
        refreshTooltips()
        // Newly created tiles without an explicit drag-start frame get their
        // final frame immediately so they don't animate in from the origin.
        if bounds.width > 0 {
            columns = currentColumns()
            for (index, tile) in tiles.enumerated()
            where created.contains(tile.itemID)
                && initialFrames[tile.itemID] == nil
                && tile.frame == .zero {
                tile.frame = slotFrame(at: index)
            }
        }
        animateNextLayout = animated
        needsLayout = true
        needsDisplay = true
    }

    func refreshTooltips() {
        for tile in tiles {
            tile.refreshTooltip()
            tile.needsDisplay = true
        }
    }

    func setShortcutRecordingItem(_ item: ToolbarItemID?) {
        for tile in tiles {
            tile.isRecordingShortcut = tile.itemID == item
        }
    }

    // MARK: Geometry

    private func currentColumns() -> Int {
        max(1, Int((bounds.width + Self.gap) / (Self.tileWidth + Self.gap)))
    }

    private func rowHeight(rows: Int) -> CGFloat {
        CGFloat(rows) * Self.tileHeight + CGFloat(max(0, rows - 1)) * Self.gap
    }

    func height(forWidth width: CGFloat, itemCount: Int) -> CGFloat {
        let capacity = max(1, Int((width + Self.gap) / (Self.tileWidth + Self.gap)))
        return rowHeight(rows: max(1, (itemCount + capacity - 1) / capacity))
    }

    override func layout() {
        super.layout()
        guard bounds.width > 0 else { return }
        columns = currentColumns()
        let animated = animateNextLayout
        animateNextLayout = false
        for (index, tile) in tiles.enumerated() {
            let frame = slotFrame(at: index)
            if animated {
                tile.animator().frame = frame
            } else {
                tile.frame = frame
            }
        }
    }

    /// Frame of the slot at a flow index (flipped: row 0 sits at the top).
    func slotFrame(at index: Int) -> NSRect {
        let cols = max(1, columns)
        let col = index % cols
        let row = index / cols
        return NSRect(
            x: CGFloat(col) * (Self.tileWidth + Self.gap),
            y: CGFloat(row) * (Self.tileHeight + Self.gap),
            width: Self.tileWidth,
            height: Self.tileHeight
        )
    }

    /// Insertion index nearest a point in this grid's coordinate space.
    func insertionIndex(at point: NSPoint) -> Int {
        let horizontalCell = Self.tileWidth + Self.gap
        let verticalCell = Self.tileHeight + Self.gap
        let col = Int((point.x + Self.tileWidth / 2 + Self.gap) / horizontalCell)
        let row = max(0, Int(point.y / verticalCell))
        let index = row * columns + min(max(0, col), columns)
        return min(max(0, index), items.count)
    }

    override func draw(_ dirtyRect: NSRect) {
        if dropIndicator != nil {
            NSColor.controlAccentColor.withAlphaComponent(0.08).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 7, yRadius: 7).fill()
        }
        if items.isEmpty {
            (dropIndicator == nil ? NSColor.separatorColor : .controlAccentColor).setStroke()
            let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 7, yRadius: 7)
            path.setLineDash([3, 3], count: 2, phase: 0)
            path.stroke()
        }

        // Drop insertion bar.
        if let indicator = dropIndicator {
            let slot = slotFrame(at: indicator)
            let wrapsPastEnd = indicator > 0 && slot.minY >= bounds.maxY
            let previous = slotFrame(at: max(0, indicator - 1))
            let x = wrapsPastEnd ? previous.maxX + Self.gap / 2 : slot.minX - Self.gap / 2
            let bar = NSRect(
                x: min(max(0, x - 1.5), max(0, bounds.width - 3)),
                y: wrapsPastEnd ? previous.minY : slot.minY,
                width: 3,
                height: Self.tileHeight
            )
            NSColor.controlAccentColor.setFill()
            NSBezierPath(roundedRect: bar, xRadius: 1.5, yRadius: 1.5).fill()
        }
    }

    // MARK: Drag & drop

    /// Runs a modal drag-tracking loop for `tile` until the mouse is released.
    func beginDrag(from tile: ToolbarItemTile, startEvent: NSEvent) {
        guard
            let window,
            let contentView = window.contentView
        else { return }

        let grids = gridProvider?() ?? [self]
        let draggedID = tile.itemID
        let sourceGrid = self
        let sourceIndex = items.firstIndex(of: draggedID) ?? 0

        var ghost: NSView?
        var dragging = false
        var targetGrid: ToolbarSlotGridView?
        var targetIndex = 0

        func startDrag() {
            dragging = true
            // Lift the tile out of its grid so every grid reflows around the gap.
            var src = sourceGrid.items
            if let idx = src.firstIndex(of: draggedID) {
                src.remove(at: idx)
                sourceGrid.setItems(src, animated: true)
            }
            let view = Self.makeGhost(for: draggedID)
            contentView.addSubview(view)
            ghost = view
            NSCursor.closedHand.set()
        }

        func positionGhost(_ event: NSEvent) {
            guard let ghost else { return }
            let point = contentView.convert(event.locationInWindow, from: nil)
            ghost.setFrameOrigin(NSPoint(
                x: point.x - ghost.frame.width / 2,
                y: point.y - ghost.frame.height / 2
            ))
        }

        trackingLoop: while true {
            guard let event = window.nextEvent(matching: [.leftMouseDragged, .leftMouseUp])
            else { break }

            switch event.type {
            case .leftMouseDragged:
                if !dragging { startDrag() }
                positionGhost(event)
                let hit = Self.dropTarget(windowPoint: event.locationInWindow, grids: grids)
                targetGrid = hit.grid
                targetIndex = hit.index
                for grid in grids {
                    grid.dropIndicator = (grid === targetGrid) ? targetIndex : nil
                }
            case .leftMouseUp:
                break trackingLoop
            default:
                break
            }
        }

        let ghostFrameInContent = ghost?.frame
        ghost?.removeFromSuperview()
        for grid in grids { grid.dropIndicator = nil }
        NSCursor.arrow.set()

        guard dragging else {
            onShortcutEdit?(draggedID)
            return
        }

        let destGrid = targetGrid ?? sourceGrid
        var destItems = destGrid.items
        // No target grid means the drop landed outside — restore the tile.
        let insertAt = targetGrid == nil
            ? min(sourceIndex, destItems.count)
            : min(max(0, targetIndex), destItems.count)
        destItems.insert(draggedID, at: insertAt)
        let initialFrame = ghostFrameInContent.map { destGrid.convert($0, from: contentView) }
        destGrid.setItems(
            destItems,
            animated: true,
            initialFrames: initialFrame.map { [draggedID: $0] } ?? [:]
        )
        onLayoutChanged?()
    }

    func showItemMenu(for tile: ToolbarItemTile, event: NSEvent) {
        onItemContextMenu?(tile.itemID, tile, event)
    }

    /// Finds the grid (and insertion index) under a window-space point.
    private static func dropTarget(
        windowPoint: NSPoint,
        grids: [ToolbarSlotGridView]
    ) -> (grid: ToolbarSlotGridView?, index: Int) {
        for grid in grids {
            let local = grid.convert(windowPoint, from: nil)
            if grid.bounds.insetBy(dx: -10, dy: -10).contains(local) {
                return (grid, grid.insertionIndex(at: local))
            }
        }
        return (nil, 0)
    }

    /// A lifted copy of a tile that follows the cursor during a drag.
    private static func makeGhost(for id: ToolbarItemID) -> NSView {
        let ghost = ToolbarItemTile(itemID: id)
        ghost.clearTooltip()
        ghost.frame = NSRect(x: 0, y: 0, width: tileWidth, height: tileHeight)
        ghost.alphaValue = 0.95
        ghost.shadow = {
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.45)
            shadow.shadowBlurRadius = 8
            shadow.shadowOffset = NSSize(width: 0, height: -3)
            return shadow
        }()
        return ghost
    }
}
