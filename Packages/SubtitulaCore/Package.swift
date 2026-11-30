// swift-tools-version: 6.2
import PackageDescription

// Pure, model-free logic of Subtitula: audio segmentation, streaming commit policy,
// caption pipeline (behind ports), caption feed and preferences. Tested with `swift test`.
let package = Package(
    name: "SubtitulaCore",
    defaultLocalization: "es",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "SubtitulaCore", targets: ["SubtitulaCore"]),
    ],
    targets: [
        .target(name: "SubtitulaCore"),
        .testTarget(name: "SubtitulaCoreTests", dependencies: ["SubtitulaCore"]),
    ]
)
