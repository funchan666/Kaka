// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KakaVerse",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/vapor/vapor.git", from: "4.121.4")
    ],
    targets: [
        .executableTarget(name: "KakaVerse", dependencies: [
            .product(name: "Vapor", package: "vapor")
        ])
    ]
)
