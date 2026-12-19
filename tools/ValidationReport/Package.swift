// swift-tools-version: 6.0
import PackageDescription

// Not part of the app, the Xcode project or CI. Run on a computer from a backup file; see docs/VALIDATION_DAY.md.
let package = Package(
    name: "ValidationReport",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "validation-report", targets: ["validation-report"]),
    ],
    dependencies: [
        .package(path: "../../Packages/AppCore"),
    ],
    targets: [
        .target(name: "ValidationReportKit", dependencies: [.product(name: "AppCore", package: "AppCore")]),
        .executableTarget(name: "validation-report", dependencies: ["ValidationReportKit"]),
        .testTarget(name: "ValidationReportKitTests", dependencies: ["ValidationReportKit", .product(name: "AppCore", package: "AppCore")]),
    ]
)
