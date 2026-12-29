import Foundation

// TidyCore/Cleanup.swift — what Clean Up offers: files you no longer need.
// Evidence: __swift5_fieldmd + demangled symbols (CleanupItem url/reason/size,
// id, explanation; nested Reason installed/untouched/alike/large); the statics'
// getters 0x100383728 ("Old files": small string "Old file"+s, count 9),
// 0x100383750 (90), 0x100383764 (500_000_000), 0x100384b88 (50_000) and the
// one-time init 0x100384a04 ([URL(fileURLWithPath: "/Applications")] +
// FileManager.default.urls(for: .applicationDirectory, in: .userDomainMask)[0]
// — the index-0 trap is the `cbz` before the brk); suggestions 0x1003837b0,
// files 0x100384648 (+ nested walk 0x100384b90), installedApps 0x10039ebc8,
// installedApp 0x10039eea8, squeezed 0x10039eb08.

/// One file Clean Up suggests setting aside.
public struct CleanupItem: Equatable, Hashable, Identifiable, Sendable {
    public let url: URL
    public let reason: Reason
    public let size: Int64

    public init(url: URL, reason: Reason, size: Int64) {
        self.url = url
        self.reason = reason
        self.size = size
    }

    public var id: URL { url }

    /// Why this file is in the list, as the Clean Up pane says it.
    public var explanation: String {
        switch reason {
        case .installed(let app): "Left over from installing \(app)"
        case .untouched(let days): "Unopened for \(days) days"
        case .alike(let best): "A near copy of \(best)"
        case .large: "Taking up a lot of room"
        }
    }

    /// Why a file is being suggested.
    public enum Reason: Hashable, Sendable {
        case installed(app: String)
        case untouched(days: Int)
        case alike(best: String)
        case large
    }
}

/// The Clean Up engine: walks the chosen folders for installers, very large
/// files and files nobody has opened in a long while.
public enum Cleanup {
    /// Where "Set Aside" puts things, inside the folder that held them.
    public static let folderName = "Old files"
    /// A file nobody has touched for this many days counts as left alone.
    public static let untouchedDays = 90
    /// This many bytes makes a file "very large".
    public static let largeBytes: Int64 = 500_000_000
    /// The walk stops collecting after this many files.
    public static let mostFiles = 50_000

    /// /Applications and the user's own Applications folder.
    public static let defaultApplicationFolders: [URL] = [
        URL(fileURLWithPath: "/Applications"),
        FileManager.default.urls(for: .applicationDirectory, in: .userDomainMask)[0],
    ]

    /// Disk images and installers (by extension) whose app is already here.
    static let installerExtensions = ["dmg", "pkg", "mpkg"]

    /// Path components that name an architecture or a wrapper, not an app.
    static let noiseComponents = ["macos", "mac", "osx", "universal", "arm", "intel", "x64", "setup", "installer", "latest"]

    /// What could go, biggest first; equal sizes keep installers before
    /// large files, then the long-untouched, then near copies.
    public static func suggestions(in folders: [URL], applications: [URL], now: Date) -> [CleanupItem] {
        let installed = installedApps(in: applications)
        var items: [CleanupItem] = []
        var seen = Set<URL>()
        for url in files(in: folders) {
            guard seen.insert(url).inserted else { continue }
            guard let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey, .contentAccessDateKey, .addedToDirectoryDateKey]) else { continue }
            let size = Int64(values.fileSize ?? 0)
            let ext = url.pathExtension.lowercased()
            if installerExtensions.contains(ext), let app = installedApp(for: url, among: installed) {
                items.append(CleanupItem(url: url, reason: .installed(app: app), size: size))
                continue
            }
            if size >= largeBytes, !FileSafety.isPlaceholder(url) {
                items.append(CleanupItem(url: url, reason: .large, size: size))
                continue
            }
            let touched = [values.contentModificationDate, values.contentAccessDate, values.addedToDirectoryDate].compactMap { $0 }.max()
            if let touched, let days = Calendar.current.dateComponents([.day], from: touched, to: now).day, days >= untouchedDays {
                items.append(CleanupItem(url: url, reason: .untouched(days: days), size: size))
            }
        }
        items.sort { a, b in
            a.size == b.size ? rank(a.reason) < rank(b.reason) : a.size > b.size
        }
        return items
    }

    /// Installer before large, before long-untouched, before near copy.
    static func rank(_ reason: CleanupItem.Reason) -> Int {
        switch reason {
        case .installed: 0
        case .large: 1
        case .untouched: 2
        case .alike: 3
        }
    }

    /// Every file under the chosen folders, two levels deep at most, skipping
    /// dotfiles, Finder-hidden items, code projects, packages and our own
    /// "Old files" folders. A package (an app, a bundle) counts as one file.
    public static func files(in folders: [URL]) -> [URL] {
        var found: [URL] = []
        for folder in folders where !FileSafety.isProject(folder) {
            walk(folder, depth: 0)
        }
        return found

        func walk(_ url: URL, depth: Int) {
            guard found.count < mostFiles else { return }
            guard let dir = opendir(url.path) else { return }
            var subfolders: [URL] = []
            while let entry = readdir(dir) {
                guard found.count < mostFiles else { break }
                let name = withUnsafePointer(to: &entry.pointee.d_name) {
                    String(cString: unsafeBitCast($0, to: UnsafePointer<CChar>.self))
                }
                if name.hasPrefix(".") { continue }
                var full = url.path
                full += "/"
                full += name
                var info = stat()
                guard lstat(full, &info) == 0 else { continue }
                if info.st_flags & UInt32(UF_HIDDEN) != 0 { continue }
                if info.st_mode & S_IFMT == S_IFDIR {
                    let child = URL(fileURLWithPath: full, isDirectory: true)
                    if (try? child.resourceValues(forKeys: [.isPackageKey]))?.isPackage == true {
                        found.append(child)
                    } else if depth < 2, name != folderName, !FileSafety.isCode(child) {
                        subfolders.append(child)
                    }
                } else {
                    found.append(URL(fileURLWithPath: full, isDirectory: false))
                }
            }
            closedir(dir)
            for sub in subfolders { walk(sub, depth: depth + 1) }
        }
    }

    /// App names on disk, keyed by the name squeezed down to its letters:
    /// "Pages" → ["pages": "Pages"].
    static func installedApps(in folders: [URL]) -> [String: String] {
        var apps: [String: String] = [:]
        for folder in folders {
            let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
            for name in names where name.hasSuffix(".app") {
                let app = String(name.dropLast(4))
                apps[squeezed(app)] = app
            }
        }
        return apps
    }

    /// The app a file belongs to, by the letters of its path: tries the
    /// longest join of the components first, then shorter and shorter ones,
    /// and takes the first that names an installed app (3 letters or more).
    static func installedApp(for url: URL, among installed: [String: String]) -> String? {
        let parts = url.deletingPathExtension().lastPathComponent.lowercased()
            .split(maxSplits: .max, omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter })
            .map(String.init)
        var kept: [String] = []
        for part in parts {
            if noiseComponents.contains(part) { continue }
            kept.append(part)
        }
        for length in stride(from: kept.count, to: 0, by: -1) {
            let candidate = kept.prefix(length).joined()
            guard candidate.count >= 3 else { continue }
            if let app = installed[candidate] { return app }
        }
        return nil
    }

    /// The letters of a name, lowercased: "Pixelmator Pro" → "pixelmatorpro".
    static func squeezed(_ name: String) -> String {
        var out = ""
        for letter in name.lowercased() where letter.isLetter { out.append(letter) }
        return out
    }
}
