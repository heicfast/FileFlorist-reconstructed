// swift-tools-version:6.2
// File Florist — reconstructed Package.swift
// Original build: SwiftPM Release, arm64, macOS 26.0 SDK, Xcode 26 linker 27037.1.0
// Evidence: every TidyCore class carries a $defaultActor field -> module-wide
// default MainActor isolation (Swift 6.2 defaultIsolation).
import PackageDescription

let package = Package(
    name: "Tidy",
    platforms: [.macOS("26.0")],
    targets: [
        .target(
            name: "TidyCore",
            path: "Sources/TidyCore",
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .target(
            name: "Tidy",
            dependencies: ["TidyCore", "FloristWidgetFace"],
            path: "Sources/Tidy",
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .target(
            name: "FloristWidgetFace",
            path: "Sources/FloristWidgetFace"
        ),
        .executableTarget(
            name: "FloristReader",
            path: "Sources/FloristReader"
        ),
        .target(
            name: "FloristWidgets",
            dependencies: ["FloristWidgetFace"],
            path: "Sources/FloristWidgets",
            swiftSettings: [.defaultIsolation(MainActor.self)],
            linkerSettings: [.linkedFramework("WidgetKit", .when(platforms: [.macOS])),
                              .linkedFramework("SwiftUI", .when(platforms: [.macOS]))]
        ),
        .target(
            name: "FloristBadges",
            path: "Sources/FloristBadges",
            linkerSettings: [.linkedFramework("FinderSync", .when(platforms: [.macOS]))]
        ),
    ]
)
