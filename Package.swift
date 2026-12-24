// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ShadowTracker",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "ShadowTrackerCore", targets: ["ShadowTrackerCore"]),
        .executable(name: "ShadowTracker", targets: ["ShadowTracker"]),
    ],
    targets: [
        .target(
            name: "ShadowTrackerCore",
            path: "Sources/ShadowTrackerCore"
        ),
        .executableTarget(
            name: "ShadowTracker",
            dependencies: ["ShadowTrackerCore"],
            path: "Sources/ShadowTracker"
        ),
        .testTarget(
            name: "ShadowTrackerTests",
            dependencies: ["ShadowTrackerCore"],
            path: "Tests/ShadowTrackerTests"
        ),
    ]
)
