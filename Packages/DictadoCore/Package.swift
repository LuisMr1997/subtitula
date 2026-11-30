// swift-tools-version: 6.2
import PackageDescription

// Pure, model-free logic of Dictado: audio segmentation, streaming commit policy,
// caption pipeline (behind ports), caption feed and preferences. Tested with `swift test`.
let package = Package(
    name: "DictadoCore",
    defaultLocalization: "es",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "DictadoCore", targets: ["DictadoCore"]),
    ],
    targets: [
        .target(name: "DictadoCore"),
        .testTarget(name: "DictadoCoreTests", dependencies: ["DictadoCore"]),
    ]
)
