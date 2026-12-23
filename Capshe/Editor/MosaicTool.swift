import AppKit
import CoreImage

enum MosaicStyle: String, CaseIterable {
    case pixelate
    case blur
    case blackout
}

enum MosaicTool {
    private static let context = CIContext()

    // 先在原始像素上遮挡，再让放大镜插值。只渲染镜头实际取样的区域。
    static func maskedSample(
        _ image: CGImage, sourceBounds: NSRect, sample: NSRect, blackouts: [NSRect]
    ) -> (image: CGImage, rect: NSRect)? {
        guard !sourceBounds.isEmpty else { return nil }
        let pixels = CGAffineTransform(
            scaleX: CGFloat(image.width) / sourceBounds.width,
            y: CGFloat(image.height) / sourceBounds.height
        ).translatedBy(x: -sourceBounds.minX, y: -sourceBounds.minY)
        let extent = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let region = sample.applying(pixels).integral.intersection(extent)
        guard !region.isEmpty else { return nil }
        var masked: CIImage?
        for rect in blackouts {
            let cover = rect.applying(pixels).integral.intersection(region)
            guard !cover.isEmpty else { continue }
            let source = masked ?? CIImage(cgImage: image)
            masked = CIImage(color: .black).cropped(to: cover).composited(over: source)
        }
        let output: CGImage?
        if let masked {
            output = context.createCGImage(masked, from: region)
        } else {
            let crop = CGRect(x: region.minX, y: extent.height - region.maxY, width: region.width, height: region.height)
            output = image.cropping(to: crop)
        }
        guard let output else { return nil }
        return (output, region.applying(pixels.inverted()))
    }

    static func blur(_ image: CGImage, rect: NSRect, imageSize: NSSize, radius: CGFloat) -> NSImage? {
        // Blur before cropping so edge pixels sample their actual neighbours.
        let scale = CGFloat(image.width) / imageSize.width
        let scaleY = CGFloat(image.height) / imageSize.height
        let region = rect.applying(CGAffineTransform(scaleX: scale, y: scaleY))
        let blurred = CIImage(cgImage: image).clampedToExtent().applyingFilter(
            "CIGaussianBlur",
            parameters: [kCIInputRadiusKey: radius * scale]
        ).cropped(to: region)
        guard let output = context.createCGImage(blurred, from: region) else { return nil }
        return NSImage(cgImage: output, size: rect.size)
    }

    static func pixelate(_ cgImage: CGImage, rect: NSRect, imageSize: NSSize, blockSize: CGFloat) -> NSImage? {
        let scale = CGFloat(cgImage.width) / imageSize.width
        // CGImage cropping uses top-left coordinates, so flip the canvas Y.
        let cgRegion = CGRect(
            x: rect.origin.x * scale,
            y: (imageSize.height - rect.origin.y - rect.height) * scale,
            width: rect.width * scale,
            height: rect.height * scale
        )

        guard let croppedCG = cgImage.cropping(to: cgRegion) else { return nil }

        // Apply pixelation using CIFilter.
        let ciImage = CIImage(cgImage: croppedCG)
        let pixelateFilter = CIFilter(name: "CIPixellate")!
        pixelateFilter.setValue(ciImage, forKey: kCIInputImageKey)
        pixelateFilter.setValue(max(blockSize, 4), forKey: kCIInputScaleKey)
        pixelateFilter.setValue(CIVector(x: ciImage.extent.midX, y: ciImage.extent.midY), forKey: kCIInputCenterKey)

        guard let outputCI = pixelateFilter.outputImage else { return nil }

        guard let outputCG = context.createCGImage(outputCI, from: ciImage.extent) else { return nil }

        return NSImage(cgImage: outputCG, size: rect.size)
    }
}
