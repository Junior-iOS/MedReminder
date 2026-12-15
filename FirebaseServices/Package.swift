// swift-tools-version: 6.1

import PackageDescription

let package = Package(
    name: "FirebaseServices",
    platforms: [
        .iOS(.v18),
        // Host builds only (`swift build`); the app doesn't ship on macOS.
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "FirebaseServices",
            targets: ["FirebaseServices"]
        ),
    ],
    dependencies: [
        .package(path: "../Core"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", .upToNextMajor(from: "12.12.1")),
    ],
    targets: [
        .target(
            name: "FirebaseServices",
            dependencies: [
                .product(name: "Core", package: "Core"),
                .product(name: "FirebaseCore", package: "firebase-ios-sdk"),
                .product(name: "FirebaseAnalytics", package: "firebase-ios-sdk"),
                .product(name: "FirebaseCrashlytics", package: "firebase-ios-sdk"),
            ],
            path: "Sources/FirebaseServices"
        ),
    ]
)
