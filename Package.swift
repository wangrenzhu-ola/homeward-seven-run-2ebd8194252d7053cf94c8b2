// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HomewardSeven",
    platforms: [.macOS(.v13), .iOS(.v14)],
    products: [
        .library(name: "HomewardSevenCore", targets: ["HomewardSevenCore"])
    ],
    targets: [
        .target(name: "HomewardSevenCore"),
        .testTarget(name: "HomewardSevenCoreTests", dependencies: ["HomewardSevenCore"])
    ],
    swiftLanguageVersions: [.v5]
)
