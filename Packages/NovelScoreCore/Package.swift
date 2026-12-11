// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "NovelScoreCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "NovelScoreCore",
            targets: ["NovelScoreCore"]
        )
    ],
    targets: [
        .target(
            name: "NovelScoreCore",
            path: "Sources/NovelScoreCore"
        ),
        .testTarget(
            name: "NovelScoreCoreTests",
            dependencies: ["NovelScoreCore"],
            path: "Tests/NovelScoreCoreTests"
        )
    ]
)
