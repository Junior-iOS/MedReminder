// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "Persistence",
    platforms: [
        .iOS(.v18),
        .watchOS(.v11),
        // Host builds only (`swift test`); the app doesn't ship on macOS.
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "Persistence",
            targets: ["Persistence"]
        ),
    ],
    dependencies: [
        .package(path: "../Core"),
    ],
    targets: [
        .target(
            name: "Persistence",
            dependencies: [
                .product(name: "Core", package: "Core"),
            ],
            path: "Sources/Persistence"
        ),
        .testTarget(
            name: "PersistenceTests",
            dependencies: ["Persistence"],
            path: "Tests/PersistenceTests"
        ),
    ]
)
