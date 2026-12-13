// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "Core",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v18),
        .watchOS(.v11),
        // Not shipped on macOS: without a declared minimum, SPM assumes 10.13
        // for host builds (`swift test`) and modern APIs stop compiling.
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "Core",
            targets: ["Core"]
        ),
    ],
    targets: [
        .target(
            name: "Core",
            path: "Sources/Core",
            resources: [
                .process("Localizable"),
            ]
        ),
        .testTarget(
            name: "CoreTests",
            dependencies: ["Core"],
            path: "Tests/CoreTests"
        ),
    ]
)
