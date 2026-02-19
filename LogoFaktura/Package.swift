// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "LogoFaktura",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/CoreOffice/CoreXLSX.git", .upToNextMinor(from: "0.14.1")),
        .package(url: "https://github.com/swiftcsv/SwiftCSV.git", .upToNextMinor(from: "0.10.0")),
    ],
    targets: [
        .executableTarget(
            name: "LogoFaktura",
            dependencies: ["CoreXLSX", "SwiftCSV"],
            path: "Sources",
            resources: [.process("Resources/appicon.png")]
        ),
    ]
)
