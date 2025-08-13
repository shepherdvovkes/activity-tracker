// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ActivityTracker",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "ActivityTracker",
            targets: ["ActivityTracker"]
        )
    ],
    targets: [
        .executableTarget(
            name: "ActivityTracker",
            path: "ActivityTracker",
            sources: ["ActivityTracker.swift"]
        )
    ]
)
