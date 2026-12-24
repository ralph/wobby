// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "WobbyCore",
    platforms: [.iOS(.v26), .tvOS(.v26), .macOS(.v26)],
    products: [.library(name: "WobbyCore", targets: ["WobbyCore"])],
    targets: [
        .target(name: "WobbyCore"),
        .testTarget(name: "WobbyCoreTests", dependencies: ["WobbyCore"]),
    ]
)
