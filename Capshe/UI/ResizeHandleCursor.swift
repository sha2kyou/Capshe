import AppKit

enum ResizeHandleCursor {
    static func frameResizeCursor(for position: FramePosition) -> NSCursor {
        NSCursor.frameResize(position: position.systemPosition, directions: .all)
    }

    static func setFrameResizeCursor(for position: FramePosition) {
        frameResizeCursor(for: position).set()
    }

    enum FramePosition {
        case topLeft, top, topRight, right, bottomRight, bottom, bottomLeft, left

        var systemPosition: NSCursor.FrameResizePosition {
            switch self {
            case .topLeft: return .topLeft
            case .top: return .top
            case .topRight: return .topRight
            case .right: return .right
            case .bottomRight: return .bottomRight
            case .bottom: return .bottom
            case .bottomLeft: return .bottomLeft
            case .left: return .left
            }
        }
    }
}
