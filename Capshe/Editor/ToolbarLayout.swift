import AppKit

/// Buttons available in the editor and toolbar settings.
enum ToolbarItemID: String, Codable, CaseIterable {
    // Annotation tools (toggle an `EditTool`)
    case rectangle
    case ellipse
    case arrow
    case line
    case pen
    case marker
    case spotlight
    case mosaic
    case eraser
    case magnifier
    case numbered
    case text
    case emoji

    // Stateful actions
    case undo
    case redo
    case moveSelection
    case crop
    case rotate

    // Output actions
    case save
    case upload
    case pin
    case record
    case close
    case confirm
}

extension ToolbarItemID {
    /// How the button behaves — drives which `on*` callback it fires and
    /// whether it carries a persistent selected/active state.
    enum Kind {
        /// Annotation tool — selecting it toggles an `EditTool`.
        case toggleTool
        /// Toggles an option such as crop or rotation.
        case toggleAction
        /// Fires once on click, no persistent state.
        case momentary
        /// Press-and-drag handle (move selection) — not a tappable button.
        case dragHandle
    }

    var kind: Kind {
        switch self {
        case .rectangle, .ellipse, .arrow, .line, .pen, .marker, .spotlight, .mosaic, .eraser, .magnifier, .numbered, .text, .emoji:
            return .toggleTool
        case .crop, .rotate:
            return .toggleAction
        case .moveSelection:
            return .dragHandle
        case .undo, .redo, .save, .upload, .pin, .record, .close, .confirm:
            return .momentary
        }
    }

    /// The annotation tool a `toggleTool` item maps to; `nil` for all others.
    var editTool: EditTool? {
        switch self {
        case .rectangle: return .rectangle
        case .ellipse:   return .ellipse
        case .arrow:     return .arrow
        case .line:      return .line
        case .pen:       return .pen
        case .marker:    return .marker
        case .spotlight: return .spotlight
        case .mosaic:    return .mosaic
        case .eraser:    return .eraser
        case .magnifier: return .magnifier
        case .numbered:  return .numbered
        case .text:      return .text
        case .emoji:     return .emoji
        default:         return nil
        }
    }

    private var symbolName: String? {
        switch self {
        case .rectangle:     return "rectangle"
        case .ellipse:       return "circle"
        case .arrow:         return "arrow.up.right"
        case .line:          return "line.diagonal"
        case .pen:           return "pencil.tip"
        case .marker:        return "highlighter"
        case .spotlight:     return "rectangle.inset.filled"
        case .mosaic:        return nil
        case .eraser:        return "eraser"
        case .magnifier:     return "plus.magnifyingglass"
        case .numbered:      return "1.circle"
        case .text:          return "textformat"
        case .emoji:         return "face.smiling"

        case .undo:          return "arrow.uturn.backward"
        case .redo:          return "arrow.uturn.forward"
        case .moveSelection: return "arrow.up.and.down.and.arrow.left.and.right"
        case .crop:          return "crop"
        case .rotate:        return "rotate.left"

        case .save:          return "square.and.arrow.down"
        case .upload:        return "icloud.and.arrow.up"
        case .pin:           return "pin"
        case .record:        return "record.circle"
        case .close:         return "xmark"
        case .confirm:       return "checkmark"
        }
    }

    func iconImage(pointSize: CGFloat) -> NSImage? {
        guard let symbolName else { return Self.mosaicIcon(pointSize: pointSize) }
        guard let base = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) else { return nil }
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
        let locale: Locale? = switch self {
        case .text: Locale(identifier: "en")
        default: nil
        }
        return (locale.map { base.withLocale($0) } ?? base).withSymbolConfiguration(config)
    }

    private static func mosaicIcon(pointSize: CGFloat) -> NSImage {
        let cell = max(1, (pointSize / 4).rounded())
        let side = cell * 4
        return NSImage(size: NSSize(width: side, height: side), flipped: false) { bounds in
            let opacity: [CGFloat] = [
                0.98, 0.45, 0.76, 0.31,
                0.55, 0.83, 0.33, 1.00,
                0.87, 0.25, 1.00, 0.55,
                0.37, 0.76, 0.51, 0.90,
            ]
            NSGraphicsContext.saveGraphicsState()
            let radius = cell * 0.58
            NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius).addClip()
            NSGraphicsContext.current?.cgContext.setShouldAntialias(false)
            for (index, alpha) in opacity.enumerated() {
                NSColor.black.withAlphaComponent(alpha).setFill()
                NSRect(x: CGFloat(index % 4) * cell, y: CGFloat(3 - index / 4) * cell,
                       width: cell, height: cell).fill()
            }
            NSGraphicsContext.restoreGraphicsState()
            return true
        }
    }

    var localizedTitle: String {
        switch self {
        case .rectangle:     return L10n.tipRectangle
        case .ellipse:       return L10n.tipEllipse
        case .arrow:         return L10n.tipArrow
        case .line:          return L10n.tipLine
        case .pen:           return L10n.tipPen
        case .marker:        return L10n.tipMarker
        case .spotlight:     return L10n.tipSpotlight
        case .mosaic:        return L10n.tipMosaic
        case .eraser:        return L10n.tipEraser
        case .magnifier:     return L10n.tipMagnifier
        case .numbered:      return L10n.tipNumbered
        case .text:          return L10n.tipText
        case .emoji:         return L10n.tipEmoji

        case .undo:          return L10n.tipUndo
        case .redo:          return L10n.tipRedo
        case .moveSelection: return L10n.tipMoveSelection
        case .crop:          return L10n.tipCrop
        case .rotate:        return L10n.tipRotate

        case .save:          return L10n.tipSave
        case .upload:        return L10n.tipUpload
        case .pin:           return L10n.tipPin
        case .record:        return L10n.tipRecord
        case .close:         return L10n.tipCancel
        case .confirm:       return L10n.tipConfirm
        }
    }

    /// Localized hover-tooltip text with the current configured shortcut.
    var tooltip: String {
        guard let shortcut = editorShortcutDisplay else { return localizedTitle }
        return "\(localizedTitle) (\(shortcut))"
    }

    var editorShortcutDisplay: String? {
        guard supportsEditorShortcut else { return nil }
        return EditorShortcutRegistry.displayString(for: .toolbar(self))
    }

    /// Icon tint in the resting state.
    var normalColor: NSColor {
        switch self {
        case .close:   return toolbarDangerRed
        case .confirm: return accentGreen
        default:       return .labelColor
        }
    }

    /// Icon tint while selected/active. For `momentary` items this equals
    /// `normalColor` — they never enter a selected state.
    var selectedColor: NSColor {
        switch kind {
        case .toggleTool, .toggleAction:
            return accentGreen
        case .momentary, .dragHandle:
            return normalColor
        }
    }
}

/// Red used for the cancel button's icon. Mirrors the literal previously
/// inlined in `ToolbarView.setupButtons()`.
let toolbarDangerRed = NSColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 1.0)

/// User-customizable assignment of every toolbar item to the primary
/// (horizontal) toolbar, the side (vertical) toolbar, or hidden.
struct ToolbarLayout: Codable, Equatable {
    var primary: [ToolbarItemID]
    var side: [ToolbarItemID]
    var hidden: [ToolbarItemID]

    /// Default layout: annotation tools + edit actions on the primary
    /// (horizontal) toolbar; capture/output actions on the side (vertical)
    /// toolbar.
    static var `default`: ToolbarLayout {
        ToolbarLayout(
            primary: [
                .rectangle, .ellipse, .line, .arrow, .pen, .marker, .spotlight, .mosaic, .eraser, .numbered, .text, .emoji,
                .magnifier, .crop, .rotate, .undo, .redo, .moveSelection,
            ],
            side: [.upload, .save, .pin, .record, .close, .confirm],
            hidden: []
        )
    }
}

extension Defaults {
    private static let toolbarLayoutKey = "editor.toolbarLayout"

    static var toolbarLayout: ToolbarLayout {
        get {
            guard let data = UserDefaults.standard.data(forKey: toolbarLayoutKey),
                  let layout = try? JSONDecoder().decode(ToolbarLayout.self, from: data)
            else { return .default }
            return layout
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            UserDefaults.standard.set(data, forKey: toolbarLayoutKey)
        }
    }
}
