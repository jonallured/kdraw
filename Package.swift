// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "kdraw",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "KdrawKit", targets: ["KdrawKit"]),
    ],
    targets: [
        .target(name: "KdrawKit"),
        .testTarget(name: "KdrawKitTests", dependencies: ["KdrawKit"]),
    ]
)
