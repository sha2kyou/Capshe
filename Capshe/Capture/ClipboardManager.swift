import AppKit

struct ClipboardManager {
    static func copyToClipboard(
        image: NSImage,
        pasteboard: NSPasteboard = .general
    ) {
        pasteboard.clearContents()

        if let pngData = image.pngDataPreservingBacking() {
            pasteboard.setData(pngData, forType: .png)
        }

        if let tiffData = image.tiffDataPreservingBacking() {
            pasteboard.setData(tiffData, forType: .tiff)
        }
    }

    typealias Encoder = (
        NSImage, ScreenshotImageQuality, @escaping (Result<EncodedClipboardImageOutput, Error>) -> Void
    ) -> Void

    /// Keep the previous clipboard intact until we have a usable representation.
    /// A failed compressed encode gets one attempt at original quality.
    static func copyScreenshot(
        _ image: NSImage,
        quality: ScreenshotImageQuality,
        pasteboard: NSPasteboard = .general,
        encode: @escaping Encoder = ImageOutputEncoder.encodeClipboardAsync,
        completion: @escaping (Bool) -> Void
    ) {
        encode(image, quality) { result in
            switch result {
            case .failure where quality == .compressed:
                copyScreenshot(image, quality: .original, pasteboard: pasteboard,
                               encode: encode, completion: completion)
            case .failure:
                completion(false)
            case .success(let output):
                let item = NSPasteboardItem()
                let primary = output.primary
                guard !primary.data.isEmpty, item.setData(primary.data, forType: primary.pasteboardType) else {
                    completion(false)
                    return
                }
                if let tiff = output.tiffData, !tiff.isEmpty {
                    item.setData(tiff, forType: .tiff)
                }
                pasteboard.clearContents()
                completion(pasteboard.writeObjects([item]))
            }
        }
    }

    @discardableResult
    static func copyToClipboard(text: String) -> Bool {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.setString(text, forType: .string)
    }
}
