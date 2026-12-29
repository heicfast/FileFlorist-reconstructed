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
            // Bare regex literals: every regex string in the original binary is
            // stored bare — "/[+-]\d+(?:\.\d+)?/" (Capture.video 0x1006d1480),
            // "/(?i)^\s*(?:please…" (CommandReader), "/(?i)(?:landlord|…",
            // "/(?i)\bfrom\s+…" (KeyDetails), "/(?im)^\s*surname…" — never the
            // "#/…/#" form, which embeds its delimiters. In Swift 5 mode the
            // bare form needs this flag (Swift 6 has it by default; the package
            // is v5, see the header).
            swiftSettings: [.swiftLanguageMode(.v5), .unsafeFlags(["-enable-bare-slash-regex"])]
        ),
        .binaryTarget(
            name: "Sparkle",
            path: "Bundled/Sparkle.xcframework"
        ),
        .executableTarget(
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
