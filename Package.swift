// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "swift-url-request-components",
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15),
        .tvOS(.v13),
        .watchOS(.v6),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "URLRequestComponents",
            targets: ["URLRequestComponents"]
        )
    ],
    targets: [
        .target(
            name: "URLRequestComponents",
            path: "Sources",
            swiftSettings: [
                .enableUpcomingFeature("NonisolatedNonsendingByDefault")
            ]
        ),
        .testTarget(
            name: "URLRequestComponentsTests",
            dependencies: ["URLRequestComponents"],
            path: "Tests"
        )
    ]
)
