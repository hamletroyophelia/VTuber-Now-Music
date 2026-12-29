// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VTuberKit",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "VTuberKit", targets: ["VTuberKit"])],
    targets: [
        .target(name: "VTuberKit", path: "VTuber",
                exclude: ["Design", "App/DashboardView.swift", "App/VTuberApp.swift",
                          "Assets.xcassets", "PrivacyInfo.xcprivacy"],
                sources: ["Core", "Network", "App/Dashboard.swift"]),
        .testTarget(name: "VTuberKitTests", dependencies: ["VTuberKit"], path: "Tests")
    ]
)
