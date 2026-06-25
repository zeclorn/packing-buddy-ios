// swift-tools-version: 6.0
import PackageDescription

// Pure, UI-free domain logic for Packing Buddy. Mirrors the web app's `logic.js`
// (the canonical source of truth for garment/wear/laundry rules and JSON interop)
// so the same behavior can be verified from the command line via `swift test`.
let package = Package(
    name: "PackingBuddyCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PackingBuddyCore", targets: ["PackingBuddyCore"])
    ],
    targets: [
        .target(name: "PackingBuddyCore"),
        .testTarget(
            name: "PackingBuddyCoreTests",
            dependencies: ["PackingBuddyCore"]
        )
    ]
)
