import AppKit

struct AgentImageFinish: Decodable {
    let crop: [Int]?

    func validate(imageSize: NSSize) throws {
        if let crop {
            guard crop.count == 4, crop[0] >= 0, crop[1] >= 0, crop[2] > 0, crop[3] > 0,
                  Double(crop[0]) + Double(crop[2]) <= imageSize.width,
                  Double(crop[1]) + Double(crop[3]) <= imageSize.height else {
                throw AgentCLIError.failure("crop must be [x,y,width,height] in integer input pixels, fully inside the input image")
            }
        }
    }

    func render(_ image: NSImage) throws -> NSImage {
        var result = image
        if let crop {
            guard let cg = image.cgImagePreservingBacking()?.cropping(to: CGRect(x: crop[0], y: crop[1], width: crop[2], height: crop[3])) else {
                throw AgentCLIError.failure("Could not crop annotated image")
            }
            result = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        }
        return result
    }

    var metadata: [String: Any] {
        var value: [String: Any] = ["order": ["annotate", "crop"],
                                  "inputToOutputOffset": [0 - (crop?[0] ?? 0), 0 - (crop?[1] ?? 0)]]
        if let crop { value["crop"] = crop }
        return value
    }
}
