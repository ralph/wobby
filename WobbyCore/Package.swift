// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WobbyCore",
    platforms: [.iOS(.v18), .tvOS(.v18), .macOS(.v15)],
    products: [.library(name: "WobbyCore", targets: ["WobbyCore"])],
    targets: [
        .target(name: "WobbyCore"),
        .testTarget(name: "WobbyCoreTests", dependencies: ["WobbyCore"]),
    ]
)
