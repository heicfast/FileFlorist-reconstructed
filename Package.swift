// swift-tools-version:6.2
// File Florist — reconstructed Package.swift
// Original build: SwiftPM Release, arm64, macOS 26.0 SDK, Xcode 26 linker 27037.1.0
// Evidence: AnswerBook/ContentCache/Lane/ModelHealth/PhotoLooks/SearchIndex/
// Turns/Vigil carry $defaultActor (Builtin.DefaultActorStorage) + unownedExecutor
// -> those 8 are `actor` decls; the module has NO default isolation (the
// $defaultActor fields are actor storage, not defaultIsolation markers).
// Language mode: Swift 5 — the original has 39 nonisolated mutable statics
// (unsafeMutableAddressor symbols: Stopwatch.on, SpeechReader.forNaming,
// Confidence.isOn, ...) with no @MainActor/isolation evidence, and the
// original's warnings are Swift-5-style (non-Sendable conversions warn, not error).
import PackageDescription

let package = Package(
    name: "Tidy",
    platforms: [.macOS("26.0")],
    targets: [
        .target(
            name: "TidyCore",
            path: "Sources/TidyCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .binaryTarget(
            name: "Sparkle",
            path: "Bundled/Sparkle.xcframework"
        ),
        .target(
            name: "Tidy",
            dependencies: ["TidyCore", "FloristWidgetFace", "Sparkle"],
            path: "Sources/Tidy",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .target(
            name: "FloristWidgetFace",
            path: "Sources/FloristWidgetFace"
        ),
        .executableTarget(
            name: "FloristReader",
            path: "Sources/FloristReader"
        ),
        .executableTarget(
            name: "FloristWidgets",
            dependencies: ["FloristWidgetFace"],
            path: "Sources/FloristWidgets",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [.linkedFramework("WidgetKit", .when(platforms: [.macOS])),
                              .linkedFramework("SwiftUI", .when(platforms: [.macOS]))]
        ),
        .executableTarget(
            name: "FloristBadges",
            path: "Sources/FloristBadges",
            linkerSettings: [.linkedFramework("FinderSync", .when(platforms: [.macOS]))]
        ),
    ]
)

// Sparkle updater (byte-identical framework from the original app bundle)
// swiftlint:disable:next line_length

