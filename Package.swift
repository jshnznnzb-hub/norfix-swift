// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "norfix-demo",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "NorfixDemo", path: "Sources")
    ]
)
