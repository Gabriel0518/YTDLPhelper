// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "YTDLPHelper",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "YTDLPHelper", targets: ["YTDLPHelper"])
    ],
    targets: [
        .executableTarget(
            name: "YTDLPHelper",
            path: "YTDLPHelper"
        )
    ]
)
