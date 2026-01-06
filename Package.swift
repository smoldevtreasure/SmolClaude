// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "SmolClaude",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "SmolClaude", targets: ["SmolClaude"])
    ],
    targets: [
        .executableTarget(
            name: "SmolClaude",
            path: "Sources"
        )
    ]
)
