// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Grabby",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Grabby",
            path: "Sources/Grabby",
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
            ]
        )
    ]
)
