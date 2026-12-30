// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RemoteExecuteKit",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(
            name: "RemoteExecuteKit",
            targets: ["RemoteExecuteKit"]
        ),
    ],
    targets: [
        .target(
            name: "RemoteExecuteKit",
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
        .testTarget(
            name: "RemoteExecuteKitTests",
            dependencies: ["RemoteExecuteKit"],
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
    ]
)
