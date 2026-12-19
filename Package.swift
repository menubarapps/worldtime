// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WorldTime",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "WorldTimeKit", targets: ["WorldTimeKit"]),
        .executable(name: "WorldTime", targets: ["WorldTime"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0"),
    ],
    targets: [
        .target(name: "WorldTimeKit"),
        .executableTarget(
            name: "WorldTime",
            dependencies: [
                "WorldTimeKit",
                .product(name: "Sparkle", package: "Sparkle"),
            ]),
        .testTarget(name: "WorldTimeKitTests", dependencies: ["WorldTimeKit"]),
    ],
    swiftLanguageModes: [.v5]
)
