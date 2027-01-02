// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "NightWorldCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "NightWorldCore", targets: ["NightWorldCore"])],
    targets: [
        .target(name: "NightWorldCore", path: "Core"),
        .testTarget(name: "NightWorldCoreTests", dependencies: ["NightWorldCore"], path: "Tests/NightWorldCoreTests")
    ]
)
