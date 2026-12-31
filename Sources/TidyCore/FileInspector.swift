import Foundation
import UniformTypeIdentifiers

// TidyCore/FileInspector.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public enum FileInspector {
    /// What a folder listing comes to. Evidence: nominal type descriptor for
    /// TidyCore.FileInspector.Listing (public, nested); getters/setters for removed
    /// and total only (let files, let unfinished, var removed, var total); the
    /// property initializers at 0x10035d2f4 / 0x10035d2fc return nil / 0; no
    /// protocol conformance descriptors (not Equatable, Codable or Sendable).
    public struct Listing {
        public let files: [URL]
        public let unfinished: Bool
        public var removed: [URL]? = nil
        public var total: Int = 0
    }

    /// The facts a file says about itself: name, dates, size, type.
    /// Evidence: facts(for:) 0x1004086c8 — the resource-key Set literal is
    /// [.fileSizeKey, .creationDateKey, .contentModificationDateKey,
    /// .contentTypeKey] (GOT 0x100752c30/c28/c18/c20, four objc_retains),
    /// baseName = (lastPathComponent as NSString).deletingPathExtension
    /// (0x100408984), the type goes through sniffed(_:declared:) with
    /// values?.contentType (0x100408a04-0x100408a28), and a missing size or
    /// date falls back to 0 / Date.now (0x100408ba0, 0x100408cd8).
    public static func facts(for url: URL) -> FileFacts {
        let values = try? url.resourceValues(forKeys: [
            .fileSizeKey, .creationDateKey, .contentModificationDateKey, .contentTypeKey,
        ])
        let name = url.lastPathComponent
        return FileFacts(url: url,
                         name: name,
                         baseName: (name as NSString).deletingPathExtension,
                         fileExtension: url.pathExtension,
                         type: sniffed(url, declared: values?.contentType),
                         size: Int64(values?.fileSize ?? 0),
                         created: values?.creationDate ?? Date.now,
                         modified: values?.contentModificationDate ?? Date.now,
                         origins: origins(of: url),
                         isScreenshot: isScreenshot(url))
    }

    /// What a file really is when its declaration may be wrong. Evidence:
    /// sniffed(_:declared:) 0x100409a74 — only PDF- or image-conforming types
    /// are checked (conforms(to: .pdf) / .image at 0x100409b34/0x100409b60);
    /// dataless files (SF_DATALESS, byte bit 30 of st_flags at 0x100409c2c) and
    /// files under 8 bytes are trusted as declared; the first 8 bytes are read
    /// through FileHandle(forReadingAtPath:) + read(upToCount: 8) with
    /// `try? handle.close()` deferred (0x100409e0c = closeAndReturnError:).
    /// "%PDF" (Array("%PDF".utf8), 0x100409cd8) on a non-PDF declaration makes
    /// it a PDF; a PDF declaration that opens like [0xFF, 0xD8, 0xFF] or
    /// [0x89, 0x50, 0x4E, 0x47] becomes .jpeg / .png (0x1007348e8 / 0x100734910).
    static func sniffed(_ url: URL, declared: UTType?) -> UTType? {
        guard let declared, declared.conforms(to: .pdf) || declared.conforms(to: .image)
        else { return declared }
        var info = stat()
        guard stat(url.path, &info) == 0, info.st_flags & UInt32(SF_DATALESS) == 0, info.st_size >= 8,
              let handle = FileHandle(forReadingAtPath: url.path) else { return declared }
        defer { try? handle.close() }
        let bytes = [UInt8]((try? handle.read(upToCount: 8)) ?? Data())
        guard bytes.count >= 4 else { return declared }
        if bytes.starts(with: Array("%PDF".utf8)) {
            return declared.conforms(to: .pdf) ? declared : .pdf
        }
        guard declared.conforms(to: .pdf) else { return declared }
        if bytes.starts(with: [0xFF, 0xD8, 0xFF]) { return .jpeg }
        if bytes.starts(with: [0x89, 0x50, 0x4E, 0x47]) { return .png }
        return declared
    }

    /// The extensions a download still in flight wears (partialExtensions: the
    /// seven-element static literal at 0x100734818, built into a Set by the
    /// once-init 0x100408dd0): both listings drop a file whose lowercased
    /// pathExtension is one of them (0x10040ce00 / 0x10040d958).
    static let partialExtensions: Set<String> = ["crdownload", "download", "part", "partial", "tmp", "opdownload", "dtapart"]

    /// The moment a "created" date must stay away from: a file whose creation
    /// date lies within two days of 1984-01-24 08:00 UTC (443 779 200 s after
    /// the Unix epoch) counts as unfinished by both listings (|created - 443779200|
    /// < 172800: the fadd/fabs/fcmp at 0x10040ce78-0x10040ce8c and
    /// 0x10040db1c-0x10040db54). The reason for the sentinel is not in the
    /// binary; the practice files are back-dated to now - 60 s, well clear.
    static let unfinishedCreationEpoch: Double = 443_779_200

    /// The files a folder holds, newest first, with a running total and an
    /// unfinished flag (in-progress downloads/copy-ins). Evidence:
    /// listing(of:newest:now:) 0x100408fc8 (throwing, specialized 0x10040c4b4):
    /// fileExistsAtPath:isDirectory: (0x10040c6e4) and isReadableFileAtPath:
    /// (0x10040c744), else fileNoSuchFile / fileReadNoPermission; opendir
    /// (0x10040c780, a nil DIR is the same fileReadNoPermission error
    /// 0x10040c80c) then readdir (0x10040c7bc) until it answers nil, per entry:
    /// the name hasPrefix(".") (0x10040cc60), lstat (0x10040cd08; a failed
    /// stat drops the entry), st_mode & S_IFMT == S_IFREG (0x10040cd1c-
    /// 10040cd30), st_flags UF_HIDDEN (byte 1 bit 7, 0x10040cd34), the two
    /// Dates from st_birthtimespec / st_mtimespec (0x10040cd3c-0x10040cd7c),
    /// partialExtensions.contains(pathExtension.lowercased()) (0x10040cda8-
    /// 0x10040ce10), modified.timeIntervalSince(now) in [-2, 3) -> unfinished
    /// (0x10040ce58-0x10040ce90), the creation sentinel -> unfinished, then the
    /// (name, created: birth time) pair (0x10040cf60) up to `newest` entries
    /// (0x10040cf78-0x10040cf98), sorted by created (closure #2 compares the
    /// dates with Date.>, 0x10040acc0), files = folder.appendingPathComponent
    /// (0x10040d124).
    public static func listing(of folder: URL, newest: Int? = nil, now: Date = Date()) throws -> Listing {
        let manager = FileManager.default
        guard manager.fileExists(atPath: folder.path) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: folder.path])
        }
        guard manager.isReadableFile(atPath: folder.path) else {
            throw CocoaError(.fileReadNoPermission, userInfo: [NSFilePathErrorKey: folder.path])
        }
        guard let dir = opendir(folder.path) else {
            throw CocoaError(.fileReadNoPermission, userInfo: [NSFilePathErrorKey: folder.path])
        }
        defer { closedir(dir) }
        var pairs: [(url: URL, created: Date)] = []
        var unfinished = false
        var seen = 0
        while let entry = readdir(dir) {
            let name = withUnsafeBytes(of: &entry.pointee.d_name) { raw -> String in
                let bytes = raw.bindMemory(to: UInt8.self)
                let end = bytes.firstIndex(of: 0) ?? bytes.count
                return String(decoding: bytes[..<end], as: UTF8.self)
            }
            guard !name.hasPrefix(".") else { continue }
            let path = folder.path + "/" + name
            var info = stat()
            guard lstat(path, &info) == 0 else { continue }
            guard info.st_mode & S_IFMT == S_IFREG else { continue }
            guard info.st_flags & UInt32(UF_HIDDEN) == 0 else { continue }
            seen += 1
            let url = URL(fileURLWithPath: path)
            guard !partialExtensions.contains(url.pathExtension.lowercased()) else { continue }
            let created = Date(timeIntervalSince1970: Double(info.st_birthtimespec.tv_sec) + Double(info.st_birthtimespec.tv_nsec) / 1e9)
            let modified = Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9)
            let delta = modified.timeIntervalSince(now)
            if delta >= -2 && delta < 3 {
                unfinished = true
                continue
            }
            if abs(created.timeIntervalSince1970 - unfinishedCreationEpoch) < 172_800 {
                unfinished = true
                continue
            }
            if let newest, pairs.count >= newest { continue }
            pairs.append((url, created))
        }
        pairs.sort { $0.created > $1.created }
        return Listing(files: pairs.map(\.url), unfinished: unfinished,
                       removed: nil, total: seen)
    }

    /// The files among a given set, newest first (the watcher's path).
    /// Evidence: listing(among:now:) 0x10040908c (specialized 0x10040d42c),
    /// per file: lastPathComponent.hasPrefix(".") (0x10040d81c) drops it;
    /// `try? url.resourceValues(forKeys:)` (0x10040d8d0; a thrown error is
    /// released at 0x10040d8dc and the file dropped, 0x10040da00);
    /// isRegularFile == true (0x10040d908-0x10040d910); the partial-extension
    /// Set (pathExtension.lowercased() 0x10040d930-0x10040d938, contains
    /// 0x10040d958: a hit skips the date windows and drops the file through the
    /// `orr` with isHidden at 0x10040db90); the modification window
    /// contentModificationDate.timeIntervalSince(now) in [-2, 3) (0x10040da60-
    /// 0x10040dab4 -> unfinished, 0x10040db58); the creation sentinel
    /// (0x10040db1c-0x10040db54 -> unfinished); isAliasFile (0x10040db84) or
    /// isHidden (0x10040db8c) -> dropped; FileSafety.isPlaceholder
    /// (0x10040db9c) -> dropped; then (url, created: creationDate ??
    /// .distantPast) (0x10040dcfc / 0x10040dd2c), sorted by created newest
    /// first (closure #2, Date.> 0x10040acc0).
    public static func listing(among urls: [URL], now: Date = Date()) -> Listing {
        var pairs: [(url: URL, created: Date)] = []
        var unfinished = false
        for url in urls {
            guard !url.lastPathComponent.hasPrefix(".") else { continue }
            guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isHiddenKey, .isAliasFileKey,
                                                                 .contentModificationDateKey, .creationDateKey]) else { continue }
            guard values.isRegularFile == true else { continue }
            let partial = partialExtensions.contains(url.pathExtension.lowercased())
            if !partial {
                if let modified = values.contentModificationDate {
                    let delta = modified.timeIntervalSince(now)
                    if delta >= -2 && delta < 3 {
                        unfinished = true
                        continue
                    }
                }
                if let created = values.creationDate,
                   abs(created.timeIntervalSince1970 - unfinishedCreationEpoch) < 172_800 {
                    unfinished = true
                    continue
                }
            }
            if values.isAliasFile == true || values.isHidden == true || partial { continue }
            guard !FileSafety.isPlaceholder(url) else { continue }
            pairs.append((url, values.creationDate ?? .distantPast))
        }
        pairs.sort { $0.created > $1.created }
        return Listing(files: pairs.map(\.url), unfinished: unfinished, removed: nil,
                       total: pairs.count)
    }

    /// When a file arrived in its folder — the added-time xattr macOS keeps
    /// on downloads. Evidence: dateAdded(_:) 0x10040947c — a one-element
    /// resource-key Set (GOT 0x100752c08 = NSURLAddedToDirectoryDateKey,
    /// one objc_retain) read with try?, then values?.addedToDirectoryDate
    /// (0x100409594).
    public static func dateAdded(_ url: URL) -> Date? {
        let values = try? url.resourceValues(forKeys: [.addedToDirectoryDateKey])
        return values?.addedToDirectoryDate
    }

    /// The files among a set that arrived after a moment — the watcher's
    /// path into automatic sorting. Evidence: arrivals(among:since:now:)
    /// 0x100409090 (1004 B): listing(among: [URL], now: now) (specialized
    /// 0x10040d42c), then per file a one-key Set [.addedToDirectoryDateKey]
    /// (_nonEmptyArrayLiteral 0x100409250) read with try? resourceValues(forKeys:)
    /// (0x10040927c); a thrown error is released (0x100409288) and the file
    /// falls to the same `?? .distantPast` (0x100409300) as a missing value
    /// (addedToDirectoryDate 0x1004092cc); kept when `added > since`
    /// (Date.> 0x1005f67dc called at 0x100409358; the append at 0x10040938c follows
    /// a set low bit), appended in listing order (0x10040938c-0x1004093fc). The
    /// symbol `…AMtFZ` has no default-argument marker: `now` is a required argument.
    public static func arrivals(among urls: [URL], since: Date, now: Date) -> [URL] {
        var arrived: [URL] = []
        for url in listing(among: urls, now: now).files {
            let added = (try? url.resourceValues(forKeys: [.addedToDirectoryDateKey]))?.addedToDirectoryDate ?? .distantPast
            if added > since { arrived.append(url) }
        }
        return arrived
    }

    /// The same for a whole folder. Evidence: arrivals(in:since:now:)
    /// 0x1004095c4 (1096 B, throws): a code project yields nothing (isProject
    /// specialization 0x10041ffe4, empty array 0x1004096b0), else
    /// listing(of: folder, newest: 10_000, now: now) (0x1004096d0: w1 = 0x2710,
    /// tag 0) rethrown on error (0x1004096dc), then the per-file filter above
    /// inlined (Date.> 0x1005f67dc at 0x1004098e4; `…AMtKFZ`, no default argument).
    public static func arrivals(in folder: URL, since: Date, now: Date) throws -> [URL] {
        if FileSafety.isProject(folder) { return [] }
        var arrived: [URL] = []
        for url in try listing(of: folder, newest: 10_000, now: now).files {
            let added = (try? url.resourceValues(forKeys: [.addedToDirectoryDateKey]))?.addedToDirectoryDate ?? .distantPast
            if added > since { arrived.append(url) }
        }
        return arrived
    }

    /// Whether a folder still has a download or copy-in under way. Evidence:
    /// hasUnfinishedFiles(in:now:) 0x100409a0c — (try? listing(of:newest: nil,
    /// now:))?.unfinished ?? false (the error path stores false at 0x100409a40).
    public static func hasUnfinishedFiles(in url: URL, now: Date = Date()) -> Bool {
        (try? listing(of: url, newest: nil, now: now))?.unfinished ?? false
    }

    /// Whether a file is a screenshot — the kMDItemIsScreenCapture xattr macOS
    /// writes on screen captures (its mere presence: the Data is consumed
    /// unread at 0x10040c34c), else a name that starts like one. Evidence:
    /// isScreenshot 0x1004098b8 / specialization 0x10040c2e0 — the 41-byte key
    /// "com.apple.metadata:kMDItemIsScreenCapture" (0x1006ca2a0), then
    /// lastPathComponent.lowercased() against the three-element literal
    /// ["screen shot", "screenshot", "clean shot"] (arrayDestroy count 3 at
    /// 0x10040c45c).
    static func isScreenshot(_ url: URL) -> Bool {
        if extendedAttribute("com.apple.metadata:kMDItemIsScreenCapture", of: url) != nil {
            return true
        }
        let name = url.lastPathComponent.lowercased()
        return ["screen shot", "screenshot", "clean shot"].contains { name.hasPrefix($0) }
    }

    /// The files worth reading in a folder. Evidence (candidates
    /// 0x100408f50): a project folder yields nothing (FileSafety.isProject
    /// at 0x100408f6c, tbz → empty); otherwise listing(of:newest:now:).
    public static func candidates(in url: URL, now: Date) throws -> [URL] {
        guard !FileSafety.isProject(url) else { return [] }
        return try listing(of: url, newest: nil, now: now).files
    }

    /// The sites a file came from — the where-froms macOS writes when
    /// something downloads it, as bare host names. Evidence: origins(of:)
    /// 0x100409e08 → specialization 0x10040bce0: the 36-byte key
    /// "com.apple.metadata:kMDItemWhereFroms" (immortal String at 0x1006ca0f0)
    /// read through the extendedAttribute(_:of:) probe-then-read, decoded with
    /// PropertyListSerialization.propertyListWithData(_:options:format:error:)
    /// (x3 = nil options, x4 = nil format, 0x10040bde0) as [String]; items
    /// starting "message:" are dropped (0x10040becc), each other one becomes
    /// URL(string:)?.host(percentEncoded: false) with a leading "www." cut off
    /// (dropFirst(4), 0x10040bf98), else String(item.prefix(15)) (the
    /// String.index(_:offsetBy: 15, limitedBy: endIndex) path at 0x10040bfc8).
    public static func origins(of url: URL) -> [String] {
        guard let data = extendedAttribute("com.apple.metadata:kMDItemWhereFroms", of: url),
              let list = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String]
        else { return [] }
        return list.compactMap { item in
            guard !item.hasPrefix("message:") else { return nil }
            if let host = URL(string: item)?.host(percentEncoded: false) {
                return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
            }
            return String(item.prefix(15))
        }
    }

    /// One extended attribute of a file, as raw bytes. Evidence: closure #1
    /// 0x100409ed4 — url.withUnsafeFileSystemRepresentation { path in … } with
    /// a nil path returning nil (cbz at 0x100409f0c); getxattr(path, name, nil,
    /// 0, 0, 0) must report at least 1 byte (cmp #1 / b.lt at 0x100409f54),
    /// Data(count:) is filled by a second getxattr and only a positive read
    /// returns it (cmp #0 / b.gt at 0x10040a038).
    static func extendedAttribute(_ name: String, of url: URL) -> Data? {
        url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return nil }
            let size = getxattr(path, name, nil, 0, 0, 0)
            guard size > 0 else { return nil }
            var data = Data(count: size)
            let read = data.withUnsafeMutableBytes { buffer in
                getxattr(path, name, buffer.baseAddress, size, 0, 0)
            }
            guard read > 0 else { return nil }
            return data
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
