// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MjIpaCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "MjIpaCore", targets: ["MjIpaCore"])],
    dependencies: [
        .package(url: "https://github.com/weichsel/ZIPFoundation.git", from: "0.9.21")
    ],
    targets: [
        .target(name: "MjIpaCore", dependencies: [
            .product(name: "ZIPFoundation", package: "ZIPFoundation")
        ]),
        .testTarget(name: "MjIpaCoreTests", dependencies: ["MjIpaCore"])
    ]
)
