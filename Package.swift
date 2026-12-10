// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Folio",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Folio", targets: ["Folio"])
    ],
    dependencies: [
        .package(url: "https://github.com/nmdias/FeedKit.git", from: "9.1.2"),
        .package(url: "https://github.com/scinfu/SwiftSoup.git", from: "2.7.0")
    ],
    targets: [
        .executableTarget(
            name: "Folio",
            dependencies: [
                "FeedKit",
                "SwiftSoup"
            ],
            path: "Sources/Folio"
        )
    ]
)
