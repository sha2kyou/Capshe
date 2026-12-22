import AppKit

private enum MagnifierLensPanelLayout {
    static let panelWidth: CGFloat = 148
    static let infoRowHeight: CGFloat = 18
    static let infoGroupSpacing: CGFloat = 4
    static let infoVerticalInset: CGFloat = 8
    static let cornerRadius: CGFloat = 8
}

/// Cursor-adjacent magnified preview and selection coordinates.
final class MagnifierLensPanelWindow: NSPanel {

    private static let edgeMargin: CGFloat = 8

    private let lensView: MagnifierLensPanelView
    private var mouseMonitor: Any?

    init(aspectRatio: String?) {
        let view = MagnifierLensPanelView(frame: .zero)
        view.setAspectRatio(aspectRatio)
        self.lensView = view
        super.init(
            contentRect: NSRect(origin: .zero, size: view.panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .screenSaver + 1
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        sharingType = .none
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        contentView = lensView
    }

    deinit {
        stopTracking()
    }

    func show() {
        orderFrontRegardless()
        updatePosition()
        startTracking()
    }

    func dismiss() {
        stopTracking()
        orderOut(nil)
    }

    func update(
        snapshot: CGImage?,
        screenFrame: NSRect,
        mouseLocation: NSPoint
    ) {
        guard let snapshot else {
            lensView.clear()
            return
        }
        let pixelPoint = MagnifierLensPanelSampler.pixelCoordinate(
            globalPoint: mouseLocation,
            screenFrame: screenFrame,
            snapshotSize: CGSize(width: snapshot.width, height: snapshot.height)
        )
        lensView.update(
            pixelPoint: pixelPoint,
            mouseLocation: mouseLocation,
            snapshot: snapshot,
            screenFrame: screenFrame
        )
        updatePosition()
    }

    func setAspectRatio(_ ratio: String?) {
        lensView.setAspectRatio(ratio)
        if frame.size != lensView.panelSize {
            setContentSize(lensView.panelSize)
            updatePosition()
        }
    }

    // MARK: - Position tracking

    private func startTracking() {
        guard mouseMonitor == nil else { return }
        mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged]) { [weak self] event in
            self?.updatePosition()
            return event
        }
    }

    private func stopTracking() {
        if let m = mouseMonitor {
            NSEvent.removeMonitor(m)
            mouseMonitor = nil
        }
    }

    private func updatePosition() {
        let loc = NSEvent.mouseLocation
        let panelSize = frame.size
        let offsetX = Defaults.magnifierLensPanelOffsetX
        let offsetY = Defaults.magnifierLensPanelOffsetY
        // Default: panel sits directly below the cursor. AppKit panel origin
        // is the bottom-left corner, so panel.top = origin.y + height →
        // origin.y = cursor.y - offsetY - height.
        var origin = NSPoint(
            x: loc.x + offsetX,
            y: loc.y - offsetY - panelSize.height
        )
        if let screen = NSScreen.screens.first(where: { screen in
            let f = screen.frame
            return loc.x >= f.minX && loc.x <= f.maxX
                && loc.y >= f.minY && loc.y <= f.maxY
        }) {
            let frame = screen.frame
            let panelRight = origin.x + panelSize.width
            if panelRight > frame.maxX - Self.edgeMargin {
                origin.x = loc.x - offsetX - panelSize.width
            }
            if origin.y < frame.minY + Self.edgeMargin {
                origin.y = loc.y + offsetY
            }
        }
        setFrameOrigin(origin)
    }
}

/// Pure helpers for reading a single pixel from a `CGImage` and mapping a
/// global mouse location onto the image's coordinate space. Kept as a free
/// namespace so unit tests can exercise them without an `NSPanel`.
enum MagnifierLensPanelSampler {

    /// Maps an AppKit global mouse location (y-up) onto the CGImage coordinate
    /// space (y-down) of the supplied snapshot, accounting for the screen's
    /// pixel-to-point scale factor.
    static func pixelCoordinate(
        globalPoint: NSPoint,
        screenFrame: NSRect,
        snapshotSize: CGSize
    ) -> CGPoint {
        let scaleX = snapshotSize.width / max(screenFrame.width, 1)
        let scaleY = snapshotSize.height / max(screenFrame.height, 1)
        let xInScreen = ((globalPoint.x - screenFrame.origin.x) * scaleX).rounded()
        let yInScreenFromTop = ((screenFrame.maxY - globalPoint.y) * scaleY).rounded()
        let maxX = max(0, snapshotSize.width - 1)
        let maxY = max(0, snapshotSize.height - 1)
        return CGPoint(
            x: min(max(0, xInScreen), maxX),
            y: min(max(0, yInScreenFromTop), maxY)
        )
    }

    /// Picks the dark- or light-mode background color according to the user's
    /// `followSystemAppearance` preference. Pass `effectiveAppearance` from
    /// the view that needs to draw so this works regardless of AppKit quirks.
    static func backgroundColor(forAppearance appearance: NSAppearance) -> NSColor {
        if Defaults.magnifierLensPanelFollowSystemAppearance {
            let isDark = appearance.bestMatch(from: [.darkAqua, .vibrantDark]) == .darkAqua
            return isDark ? darkBackgroundColor() : lightBackgroundColor()
        }
        return darkBackgroundColor()
    }

    static func darkBackgroundColor() -> NSColor {
        NSColor(
            srgbRed: Defaults.lensBackgroundComponent("DarkBackgroundRed", default: 0),
            green: Defaults.lensBackgroundComponent("DarkBackgroundGreen", default: 0),
            blue: Defaults.lensBackgroundComponent("DarkBackgroundBlue", default: 0),
            alpha: Defaults.lensBackgroundComponent("DarkBackgroundAlpha", default: 0.8)
        )
    }

    static func lightBackgroundColor() -> NSColor {
        NSColor(
            srgbRed: Defaults.lensBackgroundComponent("LightBackgroundRed", default: 1),
            green: Defaults.lensBackgroundComponent("LightBackgroundGreen", default: 1),
            blue: Defaults.lensBackgroundComponent("LightBackgroundBlue", default: 1),
            alpha: Defaults.lensBackgroundComponent("LightBackgroundAlpha", default: 0.8)
        )
    }
}

final class MagnifierLensPanelView: NSView {

    private let aspectLabel = NSTextField(labelWithString: "")
    private let aspectValue = NSTextField(labelWithString: "")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        for field in [aspectLabel, aspectValue] {
            field.font = Self.tipFont
            field.textColor = NSColor.labelColor.withAlphaComponent(0.7)
            addSubview(field)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    var panelSize: NSSize {
        let infoHeight = 2 * MagnifierLensPanelLayout.infoRowHeight
            + MagnifierLensPanelLayout.infoGroupSpacing
            + MagnifierLensPanelLayout.infoVerticalInset * 2
        // Reserve room for both states so longer localized labels fit without resizing on R.
        let valueWidth = max(
            (L10n.magnifierLensPanelAspectFree as NSString).size(withAttributes: [.font: Self.tipFont]).width,
            ("2.35:1" as NSString).size(withAttributes: [.font: Self.tipFont]).width
        )
        let ratioWidth = infoLeftPadding + aspectLabel.intrinsicContentSize.width
            + infoColumnGap + ceil(valueWidth) + infoRightPadding
        let width = max(MagnifierLensPanelLayout.panelWidth, ratioWidth)
        return NSSize(width: width, height: width + infoHeight)
    }

    func setAspectRatio(_ ratio: String?) {
        aspectLabel.stringValue = L10n.magnifierLensPanelAspectHint
        aspectValue.stringValue = ratio ?? L10n.magnifierLensPanelAspectFree
        needsLayout = true
        needsDisplay = true
    }

    override func layout() {
        super.layout()
        let height = MagnifierLensPanelLayout.infoRowHeight
        let midY = MagnifierLensPanelLayout.infoVerticalInset + height / 2
        for field in [aspectLabel, aspectValue] {
            field.sizeToFit()
        }
        // Offset the label cell's text inset to match the directly drawn rows.
        let textInset: CGFloat = 2
        aspectLabel.setFrameOrigin(NSPoint(
            x: infoLeftPadding - textInset,
            y: midY - aspectLabel.frame.height / 2
        ))
        aspectValue.setFrameOrigin(NSPoint(
            x: bounds.width - infoRightPadding - aspectValue.frame.width,
            y: midY - aspectValue.frame.height / 2
        ))
    }

    private var currentPixelPoint: CGPoint = .zero
    private var mouseLocation: NSPoint = .zero
    private var snapshot: CGImage?
    private var screenFrame: NSRect = .zero

    // Layout
    private let infoLeftPadding: CGFloat = 10
    private let infoRightPadding: CGFloat = 10
    private let infoColumnGap: CGFloat = 6

    private static let labelFont = NSFont.systemFont(ofSize: 12, weight: .medium)
    private static let valueFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
    private static let tipFont = NSFont.systemFont(ofSize: 10.5, weight: .regular)

    func clear() {
        snapshot = nil
        needsDisplay = true
    }

    func update(
        pixelPoint: CGPoint,
        mouseLocation: NSPoint,
        snapshot: CGImage,
        screenFrame: NSRect
    ) {
        self.currentPixelPoint = pixelPoint
        self.mouseLocation = mouseLocation
        self.snapshot = snapshot
        self.screenFrame = screenFrame
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let panelWidth = bounds.width
        let panelHeight = bounds.height
        let magnifiedRect = NSRect(
            x: 0,
            y: panelHeight - panelWidth,
            width: panelWidth,
            height: panelWidth
        )

        // Panel background — pick dark or light based on appearance + setting.
        let bgPath = NSBezierPath(
            roundedRect: bounds,
            xRadius: MagnifierLensPanelLayout.cornerRadius,
            yRadius: MagnifierLensPanelLayout.cornerRadius
        )
        let panelBackground = MagnifierLensPanelSampler.backgroundColor(forAppearance: effectiveAppearance)
        panelBackground.setFill()
        bgPath.fill()

        NSGraphicsContext.current?.saveGraphicsState()
        bgPath.addClip()
        drawMagnifiedArea(in: magnifiedRect)
        drawInfo()
        NSGraphicsContext.current?.restoreGraphicsState()
    }

    private func drawMagnifiedArea(in rect: NSRect) {
        // Fill the entire area with a visually distinct out-of-bounds
        // colour so the user can tell which region sits beyond the
        // screen boundary. The valid crop is drawn on top afterwards.
        NSColor(calibratedWhite: 0.15, alpha: 0.6).setFill()
        NSBezierPath(rect: rect).fill()

        guard let snapshot else { return }

        // Source region (in pixels) = display size / zoom factor.
        let regionSize = max(2, rect.width / Defaults.magnifierLensPanelMagnification)
        let sourceX = max(0, currentPixelPoint.x - regionSize / 2)
        let sourceY = max(0, currentPixelPoint.y - regionSize / 2)
        let clampedWidth = min(regionSize, CGFloat(snapshot.width) - sourceX)
        let clampedHeight = min(regionSize, CGFloat(snapshot.height) - sourceY)

        guard clampedWidth > 0, clampedHeight > 0,
              let cropped = snapshot.cropping(to: CGRect(
                x: sourceX, y: sourceY, width: clampedWidth, height: clampedHeight
              )),
              let context = NSGraphicsContext.current?.cgContext else { return }

        // Compute where the valid crop should sit inside the display
        // rect so the out-of-bounds portion stays visible as the dimmed
        // background fill. The cursor pixel must land at rect.mid.
        // CGContext maps CGImage y=0 to drawRect.maxY (AppKit y-up),
        // so the cursor (at crop-y cursorOffsetY) sits at
        // drawRect.maxY - cursorOffsetY * scale == rect.midY.
        let scale = rect.width / regionSize
        let missingLeft = sourceX - (currentPixelPoint.x - regionSize / 2)  // ≥ 0
        let cursorOffsetY = currentPixelPoint.y - sourceY  // in crop (y-down)
        let drawMaxY = rect.midY + cursorOffsetY * scale
        let drawRect = NSRect(
            x: rect.minX + missingLeft * scale,
            y: drawMaxY - clampedHeight * scale,
            width: clampedWidth * scale,
            height: clampedHeight * scale
        )

        context.saveGState()
        context.clip(to: rect)
        context.interpolationQuality = .none
        context.draw(cropped, in: drawRect)
        context.restoreGState()

        // Thin app-accent crosshair spanning the full magnified area.
        let centerX = rect.midX
        let centerY = rect.midY
        accentGreen.setStroke()
        let bigCross = NSBezierPath()
        bigCross.lineWidth = 2
        bigCross.move(to: NSPoint(x: rect.minX, y: centerY))
        bigCross.line(to: NSPoint(x: rect.maxX, y: centerY))
        bigCross.move(to: NSPoint(x: centerX, y: rect.minY))
        bigCross.line(to: NSPoint(x: centerX, y: rect.maxY))
        bigCross.stroke()
    }

    private func drawInfo() {
        let labelParagraphStyle = NSMutableParagraphStyle()
        labelParagraphStyle.lineBreakMode = .byTruncatingTail
        let valueParagraphStyle = NSMutableParagraphStyle()
        valueParagraphStyle.alignment = .right
        valueParagraphStyle.lineBreakMode = .byTruncatingHead

        let labelAttrs: [NSAttributedString.Key: Any] = [
            .font: Self.labelFont,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: labelParagraphStyle,
        ]
        let valueAttrs: [NSAttributedString.Key: Any] = [
            .font: Self.valueFont,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: valueParagraphStyle,
        ]
        let coordinatesY = MagnifierLensPanelLayout.infoVerticalInset
            + MagnifierLensPanelLayout.infoRowHeight + MagnifierLensPanelLayout.infoGroupSpacing
        if snapshot != nil {
            let coordsValue: String
            switch Defaults.magnifierLensPanelCoordinateMode {
            case .points:
                let x = String(Int(mouseLocation.x))
                let y = String(Int(mouseLocation.y))
                coordsValue = "\(x), \(y)"
            case .pixels:
                let x = String(Int(currentPixelPoint.x))
                let y = String(Int(currentPixelPoint.y))
                coordsValue = "\(x), \(y)"
            }
            drawInfoRow(
                label: L10n.magnifierLensPanelCoordinatesLabel,
                value: coordsValue,
                labelAttrs: labelAttrs,
                valueAttrs: valueAttrs,
                at: coordinatesY
            )
        }

    }

    private func drawInfoRow(
        label: String,
        value: String,
        labelAttrs: [NSAttributedString.Key: Any],
        valueAttrs: [NSAttributedString.Key: Any],
        at y: CGFloat
    ) {
        let valueRightEdge = bounds.width - infoRightPadding
        let availableColumnWidth = max(
            0,
            valueRightEdge - infoLeftPadding - infoColumnGap
        )
        let measuredLabelWidth = ceil((label as NSString).size(withAttributes: labelAttrs).width)
        let labelWidth = min(measuredLabelWidth, floor(availableColumnWidth * 0.44))
        let valueX = infoLeftPadding + labelWidth + infoColumnGap
        let valueWidth = max(0, valueRightEdge - valueX)
        let labelRect = NSRect(
            x: infoLeftPadding,
            y: y,
            width: labelWidth,
            height: MagnifierLensPanelLayout.infoRowHeight
        )
        let valueRect = NSRect(
            x: valueX,
            y: y,
            width: valueWidth,
            height: MagnifierLensPanelLayout.infoRowHeight
        )
        (label as NSString).draw(in: labelRect, withAttributes: labelAttrs)
        (value as NSString).draw(in: valueRect, withAttributes: valueAttrs)
    }

}
