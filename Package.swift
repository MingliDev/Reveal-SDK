// swift-tools-version: 6.0
// Swift Package Manager manifest for the vendored Reveal Server binary.
// The zip is stored with Git LFS; use the media.githubusercontent.com URL.
// Run `swift package compute-checksum RevealServer-59.zip` after updating it.

import PackageDescription

let package = Package(
    name: "Reveal-SDK",
    platforms: [
        .iOS(.v15),
        .tvOS(.v15),
    ],
    products: [
        .library(
            name: "RevealServer",
            targets: ["RevealServer"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "RevealServer",
            url: "https://media.githubusercontent.com/media/MingliDev/Reveal-SDK/35a60ca1e5eb1831523130e80630569e1dd047bd/RevealServer-59.zip",
            checksum: "42f332cb301356d7a6175dcf6d70b429cd453d7429237ffe2cd2374224ccd79c"
        ),
    ]
)
