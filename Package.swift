// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "Geoflash",
    products: [
        .library(
            name: "Geoflash",
            targets: ["Geoflash"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.0.0"),
    ],
    targets: [
        .target(
            name: "Geoflash"),
        .executableTarget(
            name: "GeoflashBenchmarks",
            dependencies: ["Geoflash"],
            path: "Benchmarks/GeoflashBenchmarks"),
        .testTarget(
            name: "GeoflashTests",
            dependencies: ["Geoflash"]),
    ]
)
