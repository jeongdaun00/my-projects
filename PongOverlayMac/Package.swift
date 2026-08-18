// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PongOverlay",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "PongOverlay",
            path: "Sources/PongOverlay"
        )
    ]
)
