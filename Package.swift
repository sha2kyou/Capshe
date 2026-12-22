// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Capshe",
    platforms: [
        .macOS("26.0")
    ],
    products: [
        .executable(name: "Capshe", targets: ["Capshe"]),
        .executable(name: "CapsheShareExtension", targets: ["CapsheShareExtension"])
    ],
    targets: [
        .executableTarget(
            name: "Capshe",
            path: "Capshe",
            exclude: ["App/Info.plist"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("AVKit"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("CoreImage"),
                .linkedFramework("ImageIO"),
                .linkedFramework("QuickLookThumbnailing"),
                .linkedFramework("QuickLookUI"),
                .linkedFramework("UniformTypeIdentifiers"),
                .linkedFramework("Carbon"),
                .linkedFramework("VideoToolbox"),
                .linkedLibrary("z"),
            ]
        ),
        .executableTarget(
            name: "CapsheShareExtension",
            path: "CapsheShareExtension",
            exclude: ["Info.plist"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("UniformTypeIdentifiers"),
            ]
        ),
        .testTarget(
            name: "CapsheTests",
            dependencies: ["Capshe"],
            path: "Tests/CapsheTests"
        )
    ]
)
