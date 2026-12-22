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
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0")
    ],
    targets: [
        .executableTarget(
            name: "Capshe",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            path: "Capshe",
            exclude: ["App/Info.plist"],
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"]),
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("CoreImage"),
                .linkedFramework("ImageIO"),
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
