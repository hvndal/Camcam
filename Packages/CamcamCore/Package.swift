// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CamcamCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "CamcamCore", targets: ["CamcamCore"]),
    ],
    targets: [
        .target(name: "CamcamCore"),
        .testTarget(name: "CamcamCoreTests", dependencies: ["CamcamCore"]),
    ],
    swiftLanguageModes: [.v6]
)
