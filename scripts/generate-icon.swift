import AppKit
import ImageIO
import UniformTypeIdentifiers

// The asset catalog defines both the PNG filenames and the ICNS representations.
struct Catalog: Decodable {
    struct Entry: Decodable {
        let filename: String
        let size: String
        let scale: String
    }
    let images: [Entry]
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

let input = URL(fileURLWithPath: CommandLine.arguments[1])
let resources = URL(fileURLWithPath: CommandLine.arguments[2])
let directory = resources.appendingPathComponent("Assets.xcassets/AppIcon.appiconset")
let manifest = try Data(contentsOf: directory.appendingPathComponent("Contents.json"))
let catalog = try JSONDecoder().decode(Catalog.self, from: manifest)
guard let image = NSImage(contentsOf: input) else { fail("Cannot open \(input.path)") }

let icon = NSMutableData()
guard let destination = CGImageDestinationCreateWithData(
    icon, UTType.icns.identifier as CFString, catalog.images.count, nil
) else { fail("Cannot create the ICNS encoder") }

var files: [URL: Data] = [:]
for entry in catalog.images {
    guard let size = Int(entry.size.prefix(while: { $0 != "x" })),
          let scale = Int(entry.scale.dropLast()) else { fail("Invalid size for \(entry.filename)") }
    let pixels = size * scale
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { fail("Cannot render \(entry.filename)") }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels),
               from: .zero, operation: .copy, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()

    guard let png = bitmap.representation(using: .png, properties: [:]),
          let cgImage = bitmap.cgImage else { fail("Cannot encode \(entry.filename)") }
    files[directory.appendingPathComponent(entry.filename)] = png
    let dpi = 72 * scale
    CGImageDestinationAddImage(destination, cgImage, [
        kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi
    ] as CFDictionary)
}

guard CGImageDestinationFinalize(destination),
      NSImage(data: icon as Data)?.representations.count == catalog.images.count else {
    fail("Incomplete AppIcon.icns")
}
files[resources.appendingPathComponent("AppIcon.icns")] = icon as Data
for (url, data) in files {
    try data.write(to: url, options: .atomic)
}
print("Generated \(catalog.images.count) app icons and AppIcon.icns")
