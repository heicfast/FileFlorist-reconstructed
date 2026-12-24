import Foundation
import UniformTypeIdentifiers

// TidyCore/FinderMarks.swift — Finder tags (OpenMeta-style extended attributes),
// the way the badges extension reads them.
// Evidence: demangled symbols — addTag(_:to:)->Bool, removeTag(_:from:)->(),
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
        guard let data = try? url.extendedAttribute(forName: commentKey) else { return nil }
        return decodeBinaryplist(data)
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
        let data = encodeBinaryPlist(text)
        do {
            try url.setExtendedAttribute(data: data, forName: commentKey)
            return true
        } catch {
            return false
        }
    }

    /// Take the Finder comment off a file.
    public static func removeComment(from url: URL) {
        try? url.removeExtendedAttribute(forName: commentKey)
    }

    // MARK: - The raw entries, in Finder's own binary-plist shape.

    static func tagEntries(of url: URL) -> [String] {
        guard let data = try? url.extendedAttribute(forName: tagsKey),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let names = plist as? [String] else { return [] }
        return names
    }

    static func setTagEntries(_ entries: [String], on url: URL) -> Bool {
        let data = (try? PropertyListSerialization.data(fromPropertyList: entries,
                                                        format: .binary, options: 0)) ?? Data()
        do {
            try url.setExtendedAttribute(data: data, forName: tagsKey)
            return true
        } catch {
            return false
        }
    }

    static func decodeBinaryplist(_ data: Data) -> String? {
        guard let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) else {
            return nil
        }
        return plist as? String
    }

    static func encodeBinaryPlist(_ text: String) -> Data {
        (try? PropertyListSerialization.data(fromPropertyList: text, format: .binary, options: 0)) ?? Data()
    }
}
