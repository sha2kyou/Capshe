import AppKit
import XCTest
@testable import Capshe

@MainActor
final class EditorOutputTests: XCTestCase {
    private enum TestError: Error { case encodeFailed }

    func testCompressionFailureRetriesOriginalOnceAndCopiesBothRepresentations() throws {
        let image = makeImage()
        let board = NSPasteboard(name: .init("capshe.copy.\(UUID().uuidString)"))
        defer { board.releaseGlobally() }
        let png = try XCTUnwrap(image.pngDataPreservingBacking())
        let tiff = try XCTUnwrap(image.tiffDataPreservingBacking())
        let primary = EncodedImageOutput(data: png, fileExtension: "png", contentType: "image/png",
                                         pasteboardType: .png, pixelSize: image.size)
        var attempts: [ScreenshotImageQuality] = []
        var results: [Bool] = []
        ClipboardManager.copyScreenshot(image, quality: .compressed, pasteboard: board, encode: { source, quality, finish in
            XCTAssertTrue(source === image)
            attempts.append(quality)
            if quality == .compressed {
                finish(.failure(TestError.encodeFailed))
            } else {
                finish(.success(EncodedClipboardImageOutput(primary: primary, tiffData: tiff)))
            }
        }) { results.append($0) }

        XCTAssertEqual(attempts, [.compressed, .original])
        XCTAssertEqual(results, [true])
        XCTAssertEqual(board.data(forType: .png), png)
        XCTAssertEqual(board.data(forType: .tiff), tiff)
    }

    func testEncoderFailuresPreservePreviousClipboardContents() {
        let board = NSPasteboard(name: .init("capshe.copy.\(UUID().uuidString)"))
        defer { board.releaseGlobally() }
        board.clearContents()
        XCTAssertTrue(board.setString("previous value", forType: .string))
        for quality in ScreenshotImageQuality.allCases {
            var attempts: [ScreenshotImageQuality] = []
            var results: [Bool] = []
            ClipboardManager.copyScreenshot(makeImage(), quality: quality, pasteboard: board, encode: { _, q, finish in
                attempts.append(q)
                finish(.failure(TestError.encodeFailed))
            }) { results.append($0) }
            XCTAssertEqual(attempts, quality == .compressed ? [.compressed, .original] : [.original])
            XCTAssertEqual(results, [false])
            XCTAssertEqual(board.string(forType: .string), "previous value")
        }
    }

    func testOutputFailureKeepsAnnotatedCanvasUntilSuccessfulRetry() throws {
        _ = NSApplication.shared
        let screen = try XCTUnwrap(NSScreen.main)
        let image = makeImage()
        let rect = NSRect(origin: NSPoint(x: 80, y: 100), size: image.size)
        for destination in [EditorOutput.upload, .clipboard] {
            let panel = NSPanel(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            panel.alphaValue = 0
            let host = SelectionView(frame: screen.frame)
            panel.contentView = host
            host.updateSelectionRect(rect)
            var attempts: [EditorOutput.Completion] = []
            var completed: [NSImage?] = []
            let editor = EditWindowController(
                captureRect: rect, screen: screen, selectionRect: rect, selectionViewRect: rect,
                hostSelectionView: host, overrideBaseImage: image,
                outputHandler: { target, _, _, finish in
                    XCTAssertEqual(target, destination)
                    attempts.append(finish)
                },
                onComplete: { completed.append($0) }
            )
            defer {
                editor.tearDown()
                panel.orderOut(nil)
                ToastWindow.dismiss()
            }
            editor.show()
            let scroll = try XCTUnwrap(host.subviews.compactMap { $0 as? EditorScrollView }.first)
            let canvas = try XCTUnwrap((scroll.documentView as? CanvasDocumentView)?.canvas)
            XCTAssertTrue(canvas.insertEmoji("🎯"))

            editor.submit(destination)
            editor.confirmFromKeyboard()
            XCTAssertEqual(attempts.count, 1)
            XCTAssertFalse(panel.isVisible)
            let first = try XCTUnwrap(attempts.first)
            first(.failure("Test failure"))
            XCTAssertTrue(completed.isEmpty)
            XCTAssertTrue(panel.isVisible)
            XCTAssertFalse(editor.isSubmittingOutput)
            XCTAssertTrue(scroll.superview === host)
            XCTAssertTrue(canvas.undo())
            XCTAssertTrue(canvas.redo())

            editor.submit(destination)
            XCTAssertEqual(attempts.count, 2)
            first(.success)
            XCTAssertTrue(completed.isEmpty)
            let retry = try XCTUnwrap(attempts.last)
            retry(.success)
            XCTAssertEqual(completed.count, 1)
            XCTAssertEqual(completed.first.flatMap { $0 } != nil, destination == .clipboard)
            XCTAssertNil(scroll.superview)
        }
    }

    private func makeImage() -> NSImage {
        NSImage(size: NSSize(width: 240, height: 160), flipped: false) { bounds in
            NSColor.blue.setFill()
            bounds.fill()
            return true
        }
    }
}
