// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Forme",
    platforms: [
        .iOS(.v17),
        .macOS(.v13),
    ],
    products: [
        .library(name: "FormeCore", targets: ["FormeCore"]),
    ],
    targets: [
        .target(name: "FormeCore"),
        .testTarget(name: "FormeCoreTests", dependencies: ["FormeCore"]),
    ]
)
