// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Pixelscape",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(name: "Pixelscape", targets: ["Pixelscape"]),
    ],
    targets: [
        .target(
            name: "PixelscapeCore",
            resources: [
                .copy("Resources/Sprites"),
                .copy("Resources/MenuBarIcon.png"),
            ]
        ),
        .executableTarget(
            name: "Pixelscape",
            dependencies: ["PixelscapeCore"]
        ),
    ]
)
