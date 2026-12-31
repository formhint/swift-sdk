// swift-tools-version:5.0
import PackageDescription

let package = Package(
    name: "Formhint",
    products: [
        .library(name: "Formhint", targets: ["Formhint"]),
    ],
    targets: [
        .target(name: "Formhint"),
        .testTarget(name: "FormhintTests", dependencies: ["Formhint"]),
    ],
    swiftLanguageVersions: [.v5]
)
