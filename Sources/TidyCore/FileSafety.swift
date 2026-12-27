import Foundation

// TidyCore/FileSafety.swift — is a folder a code project? (leave it alone)
// Evidence: static FileSafety.isProject(URL) -> Bool 0x10041f724 — it
// builds a Set from the 26 projectMarkers at __DATA_CONST 0x100735130
// (stride 16, Swift small-strings + two large literals) and a 4-entry
// projectExtensions set at 0x1007352f0, then probes the folder.

public enum FileSafety {

    /// Files whose presence makes a folder a code project.
    /// Evidence: the 26 entries at 0x100735130-0x1007352c0 ('.git' …
    /// 'tsconfig.json', 'project.godot', 'Makefile') plus the two large
    /// literals 'requirements.txt' (0x1006d1c80) and
    /// 'build.gradle.kts' (0x1006d1ca0).
    public static let projectMarkers: Set<String> = [
        ".git", ".hg", ".svn",
        "package.json", "Package.swift", "Cargo.toml", "go.mod",
        "pyproject.toml", "setup.py", "requirements.txt", "Pipfile",
        "Gemfile", "pom.xml", "build.gradle", "build.gradle.kts",
        "settings.gradle", "Podfile", "Cartfile", "CMakeLists.txt",
        "composer.json", "pubspec.yaml", "mix.exs", "deno.json",
        "tsconfig.json", "project.godot", "Makefile",
    ]

    /// Directory extensions that themselves mark a project.
    /// Evidence: the 4 small-strings at 0x1007352f0-0x100735320.
    public static let projectExtensions: Set<String> = [
        "xcodeproj", "xcworkspace", "playground", "swiftpm",
    ]

    /// Whether the folder is a code project File Florist must not touch.
    public static func isProject(_ url: URL) -> Bool {
        let fm = FileManager.default
        if projectExtensions.contains(url.pathExtension) { return true }
        if projectMarkers.contains(url.lastPathComponent) { return true }
        guard let names = try? fm.contentsOfDirectory(atPath: url.path) else { return false }
        return names.contains {
            projectMarkers.contains($0) || projectExtensions.contains(($0 as NSString).pathExtension)
        }
    }
}
