// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DetentCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "DetentCore", targets: ["DetentCore"]),
    ],
    targets: [
        .target(name: "DetentCore"),
        .testTarget(name: "DetentCoreTests", dependencies: ["DetentCore"]),
    ],
    swiftLanguageModes: [.v6]
)
