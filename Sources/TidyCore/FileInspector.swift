import Foundation
import UniformTypeIdentifiers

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
    public var removed: [Foundation.URL]?
    public var total: Int
    public init(files: [Foundation.URL], unfinished: Bool, removed: [Foundation.URL]?, total: Int) {
        self.files = files
        self.unfinished = unfinished
        self.removed = removed
        self.total = total
    }
}


public enum FileInspector {
    /// The facts a file says about itself: name, dates, size, type.
    /// Evidence: facts(for:) 0x1004086c8 — the resource-key Set literal is
    /// [.fileSizeKey, .creationDateKey, .contentModificationDateKey,
    /// .contentTypeKey] (GOT 0x100752c30/c28/c18/c20, four objc_retains),
    /// baseName = (lastPathComponent as NSString).stringByDeletingPathExtension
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
                         baseName: (name as NSString).stringByDeletingPathExtension,
                         fileExtension: url.pathExtension,
                         type: sniffed(url, declared: values?.contentType),
                         size: values?.fileSize ?? 0,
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
        guard stat(url.path, &info) == 0, info.st_flags & SF_DATALESS == 0, info.st_size >= 8,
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
    /// on downloads. Evidence: dateAdded(_:) 0x10040947c — a one-element
    /// resource-key Set (GOT 0x100752c08 = NSURLAddedToDirectoryDateKey,
    /// one objc_retain) read with try?, then values?.addedToDirectoryDate
    /// (0x100409594).
    public static func dateAdded(_ url: URL) -> Date? {
        let values = try? url.resourceValues(forKeys: [.addedToDirectoryDateKey])
        return values?.addedToDirectoryDate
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
    public static func isScreenshot(_ url: URL) -> Bool {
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
              let list = try? PropertyListSerialization.propertyListWithData(data, options: [], format: nil) as? [String]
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
