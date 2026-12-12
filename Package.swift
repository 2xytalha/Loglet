// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "LogletCore", platforms: [.iOS(.v17), .macOS(.v13)], products: [.library(name: "LogletCore", targets: ["LogletCore"])], targets: [.target(name: "LogletCore", path: "Core"), .testTarget(name: "LogletCoreTests", dependencies: ["LogletCore"], path: "Tests/LogletCoreTests")])
