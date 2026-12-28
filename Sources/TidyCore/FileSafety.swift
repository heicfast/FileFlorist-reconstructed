import Foundation

// TidyCore/FileSafety.swift — the safety sets decoded byte-exact from the
// original's five lazy Set<String> initializers (toolFolders_WZ 0x10041fa28,
// sureMarkers_WZ 0x10041fba8, projectMarkers_WZ 0x10041f728,
// projectExtensions_WZ 0x10041f8a8, sourceFolders_WZ 0x10041fd28): each loops
// count entries of 16-byte Swift strings at __DATA_CONST 0x1007350a0+; the
// large-string entries resolve to __cstring 0x1006d1c80 (requirements.txt),
// 0x1006d1ca0 (build.gradle.kts), 0x1006d1cc0 (bower_components).

public enum FileSafety {

    /// Folders that a build tool owns — never tidied, never counted.
    /// 9 entries from toolFolders_WZ (cmp x23, #9).
    public static let toolFolders: Set<String> = [
        "node_modules", "Pods", "Carthage", "DerivedData", "__pycache__",
        "venv", ".venv", "site-packages", "bower_components",
    ]

    /// Files whose folder is "surely" a project — a marker to respect.
    /// 7 entries from sureMarkers_WZ (mov w0, #7).
    public static let sureMarkers: Set<String> = [
        ".git", ".hg", ".svn", "node_modules", "Pods", "DerivedData", ".build",
    ]

    /// Marker files that make a folder a project (26 from projectMarkers_WZ).
    public static let projectMarkers: Set<String> = [
        ".git", ".hg", ".svn", "package.json", "Package.swift", "Cargo.toml",
        "go.mod", "pyproject.toml", "setup.py", "requirements.txt", "Pipfile",
        "Gemfile", "pom.xml", "build.gradle", "build.gradle.kts",
        "settings.gradle", "Podfile", "Cartfile", "CMakeLists.txt",
        "composer.json", "pubspec.yaml", "mix.exs", "deno.json",
        "tsconfig.json", "project.godot", "Makefile",
    ]

    /// Extensions that mark a path as a project (4 from projectExtensions_WZ).
    public static let projectExtensions: Set<String> = [
        "xcodeproj", "xcworkspace", "playground", "swiftpm",
    ]

    /// Folders that hold source code (8 from sourceFolders_WZ).
    public static let sourceFolders: Set<String> = [
        "src", "Sources", "lib", "app", "cmd", "pkg", "Tests", "test",
    ]

    /// Whether a path sits inside a project — the original consults the
    /// marker/extension sets (isProject 0x10041ffe4, specialized body).
    public static func isProject(_ url: URL) -> Bool {
        var walked = url
        for _ in 0..<12 {
            let name = walked.lastPathComponent
            if projectMarkers.contains(name) || projectExtensions.contains(walked.pathExtension) {
                return true
            }
            if let parent = walked.parentURL, parent.path != walked.path {
                walked = parent
            } else {
                break
            }
        }
        return false
    }

    /// Whether a path is code the app should not touch (isCode 0x100420628).
    public static func isCode(_ url: URL) -> Bool {
        let name = url.lastPathComponent
        if toolFolders.contains(name) { return true }
        let ext = url.pathExtension.lowercased()
        let codeExtensions: Set<String> = ["swift", "m", "mm", "c", "cc", "cpp", "h", "hpp",
                                          "py", "rb", "go", "rs", "js", "ts", "jsx", "tsx",
                                          "java", "kt", "scala", "sh", "pl", "php"]
        return codeExtensions.contains(ext)
    }

    /// Whether a file is a placeholder the system owns — Spotlight, iCloud
    /// dataless scaffolding (isPlaceholder 0x100420b3c).
    public static func isPlaceholder(_ url: URL) -> Bool {
        let values = try? url.resourceValues(forKeys: [.isUbiquitousItemKey])
        return values?.isUbiquitousItem ?? false
    }

    /// Whether the folder is one the app leaves alone entirely.
    /// (leavesAlone — the union the disassembly checks.)
    public static func leavesAlone(_ url: URL) -> Bool {
        let name = url.lastPathComponent
        if toolFolders.contains(name) { return true }
        if let parent = url.parentURL, sureMarkers.contains(parent.lastPathComponent) { return true }
        return false
    }
}

extension URL {
    /// The parent URL (nil at the filesystem root).
    var parentURL: URL? {
        let parent = deletingLastPathComponent()
        return parent.path == path ? nil : parent
    }
}
