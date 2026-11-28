// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Recolor",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "Recolor", path: "Sources/Recolor", swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "RecolorTests", dependencies: ["Recolor"], path: "Tests/RecolorTests",
                    swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
