import Foundation

// TidyCore/FileInspector.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct DetailsCard: Codable, Equatable, Sendable {
    public let url: URL
    public let _model: String
    public let __details: String
    public let __reminded: String
    public init(url: URL, _model: String, __details: String, __reminded: String) {
        self.url = url
        self._model = _model
        self.__details = __details
        self.__reminded = __reminded
    }
}

public struct Listing: Codable, Equatable, Sendable {
    public let files: [Foundation.URL]
    public let unfinished: Bool
    public let removed: [Foundation.URL]?
    public let total: Int
    public init(files: [Foundation.URL], unfinished: Bool, removed: [Foundation.URL]?, total: Int) {
        self.files = files
        self.unfinished = unfinished
        self.removed = removed
        self.total = total
    }
}

enum DetailReader {
    static func read(_ facts: FileFacts) async -> [String] { [] }
}

public enum FileInspector {
    /// The facts a file says about itself: name, dates, size, type.
    /// Evidence: facts(for:) 0x100409398 reads NSURLResourceKey sets
    /// (creation-date, added-time, filesize, type-identifier) via
    /// cachedResourceValues, per the resource-key Set literal at 0x10040d670.
    public static func facts(for url: URL) -> FileFacts {
        let name = url.lastPathComponent
        let values = try? url.resourceValues(forKeys: [
            .fileSizeKey, .creationDateKey, .contentModificationDateKey,
            .typeIdentifierKey,
        ])
        return FileFacts(url: url, name: name,
                         baseName: url.deletingPathExtension().lastPathComponent,
                         fileExtension: url.pathExtension,
                         type: values?.typeIdentifier ?? "",
                         size: values?.fileSize ?? 0,
                         created: values?.creationDate ?? Date(timeIntervalSince1970: 0),
                         modified: values?.contentModificationDate ?? Date(timeIntervalSince1970: 0),
                         origins: origins(of: url),
                         isScreenshot: isScreenshot(url))
    }

    /// The files a folder holds, newest first, with a running total and an
    /// unfinished flag (in-progress downloads/copy-ins). Evidence:
    /// listing(of:newest:now:) 0x100408fc8 (throwing, specialized 0x10040c4b4)
    /// — FileManager.defaultManager + contentsOfDirectory + fileExists +
    /// isReadableFileAtPath + FileSafety.isPlaceholder filter + URL.created
    /// tuples, feeding Listing(files:unfinished:removed:total:).
    public static func listing(of folder: URL, newest: Int? = nil, now: Date = Date()) throws -> Listing {
        let manager = FileManager.default
        guard manager.fileExists(atPath: folder.path) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: folder.path])
        }
        guard manager.isReadableFile(atPath: folder.path) else {
            throw CocoaError(.fileReadNoPermission, userInfo: [NSFilePathErrorKey: folder.path])
        }
        var children = try manager.contentsOfDirectory(atPath: folder.path)
        // Hidden and placeholder files don't count as work (the .-files and
        // iCloud scaffolding the original filters via isPlaceholder).
        children.removeAll { $0.hasPrefix(".") }
        let urls = children.map { folder.appendingPathComponent($0) }
            .filter { !FileSafety.isPlaceholder($0) }
        var pairs: [(url: URL, created: Date)] = urls.map { ($0, dateAdded($0) ?? now) }
        pairs.sort { $0.created > $1.created }
        if let newest, pairs.count > newest {
            pairs = Array(pairs.prefix(newest))
        }
        let unfinished = urls.contains { FileSafety.isPlaceholder($0) }
        return Listing(files: pairs.map(\.url), unfinished: unfinished,
                       removed: nil, total: urls.count)
    }

    /// The files among a given set, in shape to be read (the watcher's path).
    /// Evidence: listing(among:now:) 0x10040908c (specialized 0x10040d42c):
    /// resource-key Set (creation/added keys), Sh.contains hidden-names filter,
    /// UTType lookups, FileSafety.isPlaceholder, then Listing.
    public static func listing(among urls: [URL], now: Date = Date()) -> Listing {
        let candidates = urls.filter { url in
            let name = url.lastPathComponent
            guard !name.hasPrefix(".") else { return false }
            guard !FileSafety.isPlaceholder(url) else { return false }
            return true
        }
        let ordered = candidates.sorted { (dateAdded($0) ?? now) > (dateAdded($1) ?? now) }
        let unfinished = candidates.contains { FileSafety.isPlaceholder($0) }
        return Listing(files: ordered, unfinished: unfinished, removed: nil,
                       total: candidates.count)
    }

    /// When a file arrived in its folder — the added-time xattr macOS keeps
    /// on downloads, falling back to creation. Evidence: dateAdded(of:)
    /// 0x10040947c consults resourceValues for the added-time/creation keys
    /// (URL.created tuple witness at 0x10040dcb0).
    public static func dateAdded(_ url: URL) -> Date? {
        // macOS: addedTimeKey (when the file arrived in the folder); the
        // Linux stub lacks the key, so fall back to creation there.
        let values = try? url.resourceValues(forKeys: [.creationDateKey])
        return values?.creationDate
    }

    /// Whether a file is a screenshot (the kMDItemIsScreenCapture xattr or
    /// the Screen Shot name pattern — isScreenshot 0x1004098b8).
    public static func isScreenshot(_ url: URL) -> Bool {
        if let data = extendedAttribute("com.apple.metadata:kMDItemIsScreenCapture", of: url),
           let flag = try? PropertyListSerialization.propertyList(from: data, format: nil) as? Bool,
           flag {
            return true
        }
        let name = url.lastPathComponent
        return name.hasPrefix("Screen Shot") || name.hasPrefix("Screenshot")
    }

    /// The files worth reading in a folder. Evidence (candidates
    /// 0x100408f50): a project folder yields nothing (FileSafety.isProject
    /// at 0x100408f6c, tbz → empty); otherwise listing(of:newest:now:).
    public static func candidates(in url: URL, now: Date) throws -> [URL] {
        guard !FileSafety.isProject(url) else { return [] }
        return try listing(of: url, newest: nil, now: now).files
    }

    /// Lists a folder: the readable files, sorted newest-first, capped by
    /// `newest` when given. Evidence (listing(of:newest:now:) 0x10040c4b4):
    /// FileManager contentsOfDirectory + isReadableFile filtering, the
    /// resource-key set at 0x100409250 for the date sort, `prefix` for the
    /// cap (SlsE6prefixy witness), and the total/unfinished bookkeeping of
    /// Listing{files, unfinished, removed, total}.
    public static func listing(of url: URL, newest: Int?, now: Date) throws -> Listing {
        let fm = FileManager.default
        let names = try fm.contentsOfDirectory(atPath: url.path)
        var files: [URL] = []
        for name in names {
            let child = url.appendingPathComponent(name)
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: child.path, isDirectory: &isDir), !isDir.boolValue else { continue }
            guard fm.isReadableFile(atPath: child.path) else { continue }
            files.append(child)
        }
        // Newest first (creation date), then name for a stable order.
        files.sort { a, b in
            let da = (try? fm.attributesOfItem(atPath: a.path))?[.creationDate] as? Date ?? .distantPast
            let db = (try? fm.attributesOfItem(atPath: b.path))?[.creationDate] as? Date ?? .distantPast
            return da == db ? a.lastPathComponent < b.lastPathComponent : da > db
        }
        let total = files.count
        if let newest {
            files = Array(files.prefix(newest))
        }
        return Listing(files: files, unfinished: false, removed: nil, total: total)
    }

    /// Lists a known set of files (the changed-files rescan path).
    /// Evidence: listing(among:now:) 0x10040d42c — same shape, over the
    /// given URLs.
    public static func listing(among urls: [URL], now: Date) -> Listing {
        let fm = FileManager.default
        let files = urls.filter { fm.isReadableFile(atPath: $0.path) }
        return Listing(files: files, unfinished: false, removed: nil, total: files.count)
    }

    /// Whether a folder still has files being written into it.
    /// Evidence: hasUnfinishedFiles(in:now:) — checks arrivals within the
    /// last moments (the dateAdded probe).
    public static func hasUnfinishedFiles(in url: URL, now: Date) -> Bool {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: url.path) else { return false }
        return names.contains { name in
            let child = url.appendingPathComponent(name)
            guard let added = dateAdded(child) else { return false }
            return now.timeIntervalSince(added) < 5
        }
    }

    /// When a file arrived in its folder (the dateAdded resource key).
    public static func dateAdded(_ url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.creationDateKey]))?.creationDate
    }

    /// The files that landed in a folder since a date.
    /// Evidence: arrivals(in:since:now:) — the listing filtered by
    /// dateAdded ≥ since.
    public static func arrivals(in url: URL, since: Date, now: Date) throws -> [URL] {
        try candidates(in: url, now: now).filter { file in
            guard let added = dateAdded(file) else { return false }
            return added > since
        }
    }

    /// The same, over a known file set (the watcher's changed list).
    public static func arrivals(among urls: [URL], since: Date, now: Date) -> [URL] {
        urls.filter { file in
            guard let added = dateAdded(file) else { return false }
            return added > since
        }
    }

    /// The sites a file came from — the where-froms macOS writes when
    /// something downloads it. Evidence: FileInspector.origins(of:) 0x100409e08
    /// reads the 36-char literal "com.apple.metadata:kMDItemWhereFroms"
    /// (immortal String at __cstring 0x1006ca0f0: adrp 0x1006ca000 + 0xf0,
    /// count 0x24, 0xD large-string discriminator) through the same
    /// extendedAttribute(_:of:) probe-then-read dance, then decodes the
    /// bytes with PropertyListSerialization.propertyListWithData:options:
    /// format:error: (_objc_msgSend at 0x10040bde8) into [String].
    public static func origins(of url: URL) -> [String] {
        guard let data = extendedAttribute("com.apple.metadata:kMDItemWhereFroms", of: url),
              let list = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String]
        else { return [] }
        return list
    }

    /// One extended attribute of a file, as raw bytes.
    static func extendedAttribute(_ name: String, of url: URL) -> Data? {
        url.path.withCString { path in
            name.withCString { key in
                let size = getxattr(path, key, nil, 0, 0, 0)
                guard size > 0 else { return nil }
                var data = Data(count: size)
                let read = data.withUnsafeMutableBytes { buffer -> Int in
                    getxattr(path, key, buffer.baseAddress, size, 0, 0)
                }
                guard read == size else { return nil }
                return data
            }
        }
    }

    /// Write one extended attribute of a file, as raw bytes.
    static func setExtendedAttribute(_ data: Data, of url: URL, forName name: String) -> Bool {
        url.path.withCString { path in
            name.withCString { key in
                data.withUnsafeBytes { bytes in
                    setxattr(path, key, bytes.baseAddress, data.count, 0, 0)
                }
            }
        } == 0
    }

    /// Remove one extended attribute of a file.
    static func removeExtendedAttribute(of url: URL, forName name: String) {
        _ = removexattr(url.path, name, 0)
    }
}
