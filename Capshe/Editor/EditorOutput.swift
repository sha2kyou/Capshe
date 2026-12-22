import AppKit

/// The editor retains its canvas until the destination accepts the image.
enum EditorOutput {
    case clipboard
    case upload

    enum Outcome: Equatable {
        case success
        case failure(String)
    }

    typealias Completion = (Outcome) -> Void
    typealias Handler = (EditorOutput, NSImage, NSScreen, @escaping Completion) -> Void

    static func perform(
        _ destination: EditorOutput,
        image: NSImage,
        screen: NSScreen,
        completion: @escaping Completion
    ) {
        switch destination {
        case .clipboard:
            let quality = Defaults.screenshotClipboardQuality
            if quality.usesLossyCompression {
                ToastWindow.show(message: L10n.screenshotQualityCompressingClipboard, on: screen, duration: 600)
            }
            ClipboardManager.copyScreenshot(image, quality: quality) { copied in
                if quality.usesLossyCompression { ToastWindow.dismiss() }
                completion(copied ? .success : .failure(L10n.screenshotCopyFailed))
            }
        case .upload:
            UploadManager.shared.upload(image: image, on: screen, completion: completion)
        }
    }
}
