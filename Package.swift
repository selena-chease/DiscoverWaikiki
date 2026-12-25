// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DiscoverWaikiki",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "DiscoverWaikiki", targets: ["DiscoverWaikiki"])
    ],
    targets: [
        .executableTarget(
            name: "DiscoverWaikiki",
            path: "Sources/DiscoverWaikiki"
        )
    ]
)
