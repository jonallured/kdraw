// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "kdraw",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "KdrawKit", targets: ["KdrawKit"]),
        .executable(name: "kdraw", targets: ["KdrawApp"]),
    ],
    targets: [
        .target(name: "KdrawKit"),
        .executableTarget(name: "KdrawApp", dependencies: ["KdrawKit"]),
        .testTarget(name: "KdrawKitTests", dependencies: ["KdrawKit"]),
    ]
)
