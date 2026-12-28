import Foundation

// TidyCore/FinderMarks.swift — Finder tags (OpenMeta-style extended attributes),
// the way the badges extension reads them.
// Evidence (disassembly of the original, session 10):
//   tagEntries/comment: getxattr(url.path, key, nil, 0, 0, 0) probe ->
//   Data(count:) -> second getxattr into the buffer -> binary-plist decode;
//   setTagEntries: empty -> removexattr(url.path, tagsKey, 0) == 0, else
//   PropertyListSerialization.data(fromPropertyList:entries, format:.binary,
//   options:0) -> setxattr(url.path, tagsKey, buf, count, 0, 0) == 0;
//   removeComment: removexattr(url.path, commentKey, 0);
//   addComment: reads existing comment first (short-circuits when present),
//   then binary-plist encodes the text and setxattrs it.
// Public API from demangled symbols — addTag(_:to:)->Bool, removeTag(_:from:)->(),
// addComment(_:to:)->Bool, removeComment(from:)->(), comment(of:)->String?,
// tags(of:)->[String], private tagEntries(of:)/setTagEntries(_:on:)->Bool.

/// Finder tags and comments, read and written the way Finder stores them.
public enum FinderMarks {

    static let tagsKey = "com.apple.metadata:_kMDItemUserTags"
    static let commentKey = "com.apple.metadata:kMDItemFinderComment"

    /// The tags a file wears.
    public static func tags(of url: URL) -> [String] {
        tagEntries(of: url)
    }

    /// The Finder comment on a file, if any.
    public static func comment(of url: URL) -> String? {
        guard let data = readAttribute(commentKey, of: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) else { return nil }
        return plist as? String
    }

    /// Give a file a tag. Returns false if the file couldn't be written.
    public static func addTag(_ tag: String, to url: URL) -> Bool {
        var entries = tagEntries(of: url)
        guard !entries.contains(tag) else { return true }
        entries.append(tag)
        return setTagEntries(entries, on: url)
    }

    /// Take a tag off a file.
    public static func removeTag(_ tag: String, from url: URL) {
        var entries = tagEntries(of: url)
        entries.removeAll { $0 == tag }
        _ = setTagEntries(entries, on: url)
    }

    /// Set the Finder comment on a file.
    public static func addComment(_ text: String, to url: URL) -> Bool {
        if let existing = comment(of: url), !existing.isEmpty { return false }
        guard let data = try? PropertyListSerialization.data(fromPropertyList: text,
                                                             format: .binary, options: 0) else { return false }
        return data.withUnsafeBytes { buffer in
            setxattr(url.path, commentKey, buffer.baseAddress, buffer.count, 0, 0) == 0
        }
    }

    /// Take the Finder comment off a file.
    public static func removeComment(from url: URL) {
        _ = removexattr(url.path, commentKey, 0)
    }

    // MARK: - The raw entries, in Finder's own binary-plist shape.

    static func tagEntries(of url: URL) -> [String] {
        guard let data = readAttribute(tagsKey, of: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let names = plist as? [String] else { return [] }
        return names
    }

    static func setTagEntries(_ entries: [String], on url: URL) -> Bool {
        if entries.isEmpty { return removexattr(url.path, tagsKey, 0) == 0 }
        guard let data = try? PropertyListSerialization.data(fromPropertyList: entries,
                                                             format: .binary, options: 0) else { return false }
        return data.withUnsafeBytes { buffer in
            setxattr(url.path, tagsKey, buffer.baseAddress, buffer.count, 0, 0) == 0
        }
    }

    /// Reads one extended attribute off a file, in two passes the way the
    /// original does: a size probe, then the read itself.
    static func readAttribute(_ key: String, of url: URL) -> Data? {
        let size = getxattr(url.path, key, nil, 0, 0, 0)
        guard size > 0 else { return nil }
        var data = Data(count: size)
        let read = data.withUnsafeMutableBytes { buffer in
            getxattr(url.path, key, buffer.baseAddress, size, 0, 0)
        }
        guard read == size else { return nil }
        return data
    }
}
