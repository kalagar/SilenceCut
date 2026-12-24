// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SilenceCut",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "SilenceCore"),
        .executableTarget(name: "SilenceCut", dependencies: ["SilenceCore"]),
        .executableTarget(name: "bench", dependencies: ["SilenceCore"]),
        .testTarget(name: "SilenceCoreTests", dependencies: ["SilenceCore"]),
    ]
)
