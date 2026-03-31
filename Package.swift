// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SpriteSheetSlicer",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "SpriteSheetSlicer",
            path: "SpriteSheetSlicer",
            exclude: ["Info.plist", "SpriteSheetSlicer.entitlements"],
            resources: [
                .process("Assets.xcassets")
            ]
        )
    ]
)
