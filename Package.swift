// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Markwasnice",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(name: "Markwasnice", targets: ["Markwasnice"])
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.9.0"),
        .package(url: "https://github.com/mishamyrt/swift-typograf.git", from: "0.4.0"),
        .package(url: "https://github.com/mishamyrt/rdktr.git", from: "0.1.4"),
    ],
    targets: [
        .executableTarget(
            name: "Markwasnice",
            dependencies: [
                .product(name: "Markdown", package: "swift-markdown"),
                .product(name: "Typograf", package: "swift-typograf"),
                .product(name: "Rdktr", package: "rdktr"),
            ],
            resources: [
                .copy("../../Assets/Fonts"),
                .copy("../../Assets/text.line.middle.and.arrowtriangle.svg"),
            ]
        ),
        .testTarget(
            name: "MarkwasniceTests",
            dependencies: [
                "Markwasnice",
                .product(name: "Markdown", package: "swift-markdown"),
                .product(name: "Rdktr", package: "rdktr"),
            ],
            exclude: ["Resources/large_paste.md"]
        ),
    ]
)
