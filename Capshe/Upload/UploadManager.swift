import AppKit

/// Coordinates the active upload: shows the floating progress chip, runs the
/// provider upload, copies the URL on success, surfaces a toast either way.
final class UploadManager {
    static let shared = UploadManager()

    private var inFlight = false
    private var progressWindow: UploadProgressWindow?

    private init() {}

    func upload(image: NSImage, on screen: NSScreen, completion: @escaping EditorOutput.Completion) {
        guard !inFlight else {
            completion(.failure(L10n.uploadingTitle))
            return
        }
        guard let kind = Defaults.defaultUploadProviderKind,
              let config = ProviderConfigStore.load(kind: kind) else {
            completion(.failure(L10n.uploadNoProvider))
            return
        }
        let providerType = Uploaders.provider(for: kind)
        if let err = providerType.validate(config) {
            completion(.failure(err))
            return
        }
        inFlight = true
        let quality = Defaults.screenshotUploadQuality
        if quality.usesLossyCompression {
            ToastWindow.show(message: L10n.screenshotQualityCompressingUpload, on: screen, duration: 600)
        }

        ImageOutputEncoder.encodeAsync(image: image, quality: quality) { [weak self] result in
            guard let self else { return }
            if quality.usesLossyCompression {
                ToastWindow.dismiss()
            }

            switch result {
            case .failure:
                self.inFlight = false
                completion(.failure(L10n.screenshotCompressionFailed))
            case .success(let output):
                let fileName = FilenameTemplate.imageFileName(
                    for: image,
                    fileExtension: output.fileExtension,
                    imageSize: output.pixelSize
                )

                let window = UploadProgressWindow(provider: kind.displayName)
                window.show(on: screen)
                self.progressWindow = window

                providerType.upload(
                    data: output.data,
                    fileName: fileName,
                    contentType: output.contentType,
                    config: config,
                    progress: { [weak self] pct in
                        self?.progressWindow?.setProgress(pct)
                    },
                    completion: { [weak self] result in
                        guard let self else { return }
                        self.inFlight = false
                        self.progressWindow?.dismiss()
                        self.progressWindow = nil
                        switch result {
                        case .success(let url):
                            let asMarkdown = Defaults.copyUploadAsMarkdown
                            let copyText = asMarkdown
                                ? "![](\(url.absoluteString))"
                                : url.absoluteString
                            guard ClipboardManager.copyToClipboard(text: copyText) else {
                                completion(.failure(L10n.uploadLinkCopyFailed))
                                return
                            }
                            completion(.success)
                            ToastWindow.show(
                                message: asMarkdown ? L10n.uploadCopiedMarkdown : L10n.uploadCopied,
                                on: screen
                            )
                        case .failure(let err):
                            let msg = (err as? UploadError)?.errorDescription
                                ?? err.localizedDescription
                            completion(.failure("\(L10n.uploadFailedPrefix) \(msg)"))
                        }
                    }
                )
            }
        }
    }

}
