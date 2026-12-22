import AppKit

/// A stable, unrotated document for the scroll view. Keep the rotated
/// canvas inside the document even when its bounds extend left or down.
final class CanvasDocumentView: NSView {
    let canvas: EditCanvasView

    init(canvasView: EditCanvasView) {
        canvas = canvasView
        super.init(frame: NSRect(origin: .zero, size: canvas.frame.size))
        addSubview(canvas)
        canvasSizeDidChange()
    }

    required init?(coder: NSCoder) { nil }

    func canvasSizeDidChange() {
        canvas.setPresentationScale(canvas.presentationScale)
        setFrameSize(canvas.orientedDisplaySize)
        let extent = canvas.convert(canvas.bounds, to: self)
        canvas.setFrameOrigin(NSPoint(x: canvas.frame.origin.x - extent.minX,
                                      y: canvas.frame.origin.y - extent.minY))
    }
}
