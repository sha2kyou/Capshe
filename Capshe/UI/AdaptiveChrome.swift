import AppKit

/// Shared semantic colors for Capshe's floating dialogs and editor chrome
///
/// AppKit semantic colors already follow the effective appearance when they
/// are used for text or drawing. Layer colors are different: assigning a
/// `CGColor` resolves the color once, so layer-backed views must resolve again
/// from `viewDidChangeEffectiveAppearance`
enum AdaptiveChrome {
    static let floatingBackground = NSColor(
        name: NSColor.Name("capshe.floatingBackground")
    ) { appearance in
        isDark(appearance)
            ? NSColor(white: 0.15, alpha: 0.94)
            : NSColor(white: 0.98, alpha: 0.96)
    }

    static let toolbarBackground = NSColor(
        name: NSColor.Name("capshe.toolbarBackground")
    ) { appearance in
        isDark(appearance)
            ? NSColor(white: 0.12, alpha: 0.90)
            : NSColor(white: 0.97, alpha: 0.94)
    }

    static let popoverBackground = NSColor(
        name: NSColor.Name("capshe.popoverBackground")
    ) { appearance in
        isDark(appearance)
            ? NSColor(calibratedRed: 0.12, green: 0.13, blue: 0.15, alpha: 1)
            : NSColor(calibratedWhite: 0.99, alpha: 1)
    }

    static let cardBackground = NSColor(
        name: NSColor.Name("capshe.cardBackground")
    ) { appearance in
        isDark(appearance)
            ? NSColor.white.withAlphaComponent(0.06)
            : NSColor.black.withAlphaComponent(0.055)
    }

    static let border = NSColor(
        name: NSColor.Name("capshe.border")
    ) { appearance in
        isDark(appearance)
            ? NSColor.white.withAlphaComponent(0.16)
            : NSColor.black.withAlphaComponent(0.16)
    }

    static let subtleFill = NSColor(
        name: NSColor.Name("capshe.subtleFill")
    ) { appearance in
        isDark(appearance)
            ? NSColor.white.withAlphaComponent(0.10)
            : NSColor.black.withAlphaComponent(0.08)
    }

    static let selectedFill = NSColor(
        name: NSColor.Name("capshe.selectedFill")
    ) { appearance in
        isDark(appearance)
            ? NSColor.white.withAlphaComponent(0.15)
            : NSColor.black.withAlphaComponent(0.10)
    }

    static let separator = NSColor(
        name: NSColor.Name("capshe.separator")
    ) { appearance in
        isDark(appearance)
            ? NSColor.white.withAlphaComponent(0.20)
            : NSColor.black.withAlphaComponent(0.16)
    }

    static func isDark(_ appearance: NSAppearance) -> Bool {
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    private static func resolvedColor(_ color: NSColor, for appearance: NSAppearance) -> NSColor {
        var resolved = color
        appearance.performAsCurrentDrawingAppearance {
            resolved = color.usingColorSpace(.deviceRGB) ?? color
        }
        return resolved
    }

    static func resolvedCGColor(_ color: NSColor, for appearance: NSAppearance) -> CGColor {
        resolvedColor(color, for: appearance).cgColor
    }
}

/// Shared geometry and surface metrics for compact floating operation bars
/// such as the recording HUD and the PIN image toolbar
enum FloatingControlChrome {
    static let height: CGFloat = 32
    static let buttonSide: CGFloat = 24
    static let cornerRadius: CGFloat = 10
    static let borderWidth: CGFloat = 0.5
    static let gap: CGFloat = 8
    static let screenEdgeInset: CGFloat = 4

    static func origin(
        for size: NSSize,
        relativeTo anchorRect: NSRect,
        visibleFrame: NSRect?
    ) -> NSPoint {
        var origin = NSPoint(
            x: anchorRect.maxX - size.width - gap,
            y: anchorRect.maxY + gap
        )

        guard let visibleFrame else { return origin }
        if origin.y + size.height > visibleFrame.maxY {
            origin.y = anchorRect.minY - size.height - gap
        }
        origin.x = max(
            visibleFrame.minX + screenEdgeInset,
            min(origin.x, visibleFrame.maxX - size.width - screenEdgeInset)
        )
        origin.y = max(
            visibleFrame.minY + screenEdgeInset,
            min(origin.y, visibleFrame.maxY - size.height - screenEdgeInset)
        )
        return origin
    }
}

/// A one-pixel semantic separator for layer-composited HUD layouts
final class AdaptiveSeparatorView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        applyAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyAppearance()
    }

    private func applyAppearance() {
        layer?.backgroundColor = AdaptiveChrome.resolvedCGColor(
            AdaptiveChrome.separator,
            for: effectiveAppearance
        )
    }
}
