// swift-tools-version: 5.9
import PackageDescription

// TechSee My Guru SDK, as compiled frameworks.
//
// Add this package to the app, link the `TechSeeGuru` product, and write
// `import TechSeeGuru`. The six frameworks travel together: do not link or
// embed them one by one.
let package = Package(
    name: "TechSeeGuru",
    platforms: [.iOS(.v17)],
    products: [
        .library(
            name: "TechSeeGuru",
            targets: [
                "TechSeeGuru",
                "TechSeeGuruCore",
                "TechSeeGuruDesign",
                "TechSeeGuruScan",
                "TechSeeGuruUI",
                "NonLidarSDK",
            ]
        ),
        // For the file that holds the app's App Intents. It re-exports the
        // one module those intents need and has no code of its own.
        .library(name: "TechSeeGuruShortcuts", targets: ["TechSeeGuruShortcuts"]),
    ],
    targets: [
        .binaryTarget(
            name: "TechSeeGuru",
            url: "https://github.com/TechSeePublic/techsee-my-guru-ios/releases/download/1.0.0/TechSeeGuru.xcframework.zip",
            checksum: "1fca8683bcecf7efe37e6ca2efc24dd1b64a0ee23a1571927e98c7fc7a74bd68"
        ),
        .binaryTarget(
            name: "TechSeeGuruCore",
            url: "https://github.com/TechSeePublic/techsee-my-guru-ios/releases/download/1.0.0/TechSeeGuruCore.xcframework.zip",
            checksum: "f59eaff59f00bee9ac1804e01ddf628269912284b52c5ad0ba77ae7ef10b4700"
        ),
        .binaryTarget(
            name: "TechSeeGuruDesign",
            url: "https://github.com/TechSeePublic/techsee-my-guru-ios/releases/download/1.0.0/TechSeeGuruDesign.xcframework.zip",
            checksum: "9c4dfbc433190d7cca4c1d5e4126ebd5c10a8445649bb6d0a469f94d7c0d8476"
        ),
        .binaryTarget(
            name: "TechSeeGuruScan",
            url: "https://github.com/TechSeePublic/techsee-my-guru-ios/releases/download/1.0.0/TechSeeGuruScan.xcframework.zip",
            checksum: "6e5c4926407839ec9e4f8a292f6be3f9fb7847be901668dc6383492ef79c84c2"
        ),
        .binaryTarget(
            name: "TechSeeGuruUI",
            url: "https://github.com/TechSeePublic/techsee-my-guru-ios/releases/download/1.0.0/TechSeeGuruUI.xcframework.zip",
            checksum: "3e3e95ed4cffa13792a1fc412b56bd98c9982d6acaddc15393f2f4c78e610a5c"
        ),
        .binaryTarget(
            name: "NonLidarSDK",
            url: "https://github.com/TechSeePublic/techsee-my-guru-ios/releases/download/1.0.0/NonLidarSDK.xcframework.zip",
            checksum: "828682383999e775683dbc09f8934838cec24ae96287c80bb81ec35248e05519"
        ),
        .target(name: "TechSeeGuruShortcuts", dependencies: ["TechSeeGuruCore"]),
    ]
)
