// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CapacitorVin",
    platforms: [.iOS(.v15)],
    products: [
        .library(
            name: "CapacitorVin",
            targets: ["VinPlugin"])
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor-swift-pm.git", "8.0.0"..<"10.0.0")
    ],
    targets: [
        .target(
            name: "VinPlugin",
            dependencies: [
                "VinKit",
                .product(name: "Capacitor", package: "capacitor-swift-pm"),
                .product(name: "Cordova", package: "capacitor-swift-pm")
            ],
            path: "ios/Sources/VinPlugin"),
        .binaryTarget(name: "VinKit", path: "ios/Frameworks/VinKit.xcframework")
    ]
)
