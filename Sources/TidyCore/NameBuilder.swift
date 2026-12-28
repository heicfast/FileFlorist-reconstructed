// TidyCore/NameBuilder.swift — the finished name: title, amount, date, separator

import Foundation

/// Building the final file name, and keeping it unique and safe.
public enum NameBuilder {

    /// The day stamp: 2026-03-08.
    public static let dayFormat: Date.ISO8601FormatStyle = .iso8601.year().month().day()

    /// The month stamp: 2026-03.
    public static let monthFormat: Date.ISO8601FormatStyle = .iso8601.year().month()

    /// Names no file system wants to meet.
    public static let reservedNames: Set<String> = [
        "con", "prn", "aux", "nul",
        "com1", "com2", "com3", "com4", "com5", "com6", "com7", "com8", "com9",
        "lpt1", "lpt2", "lpt3", "lpt4", "lpt5", "lpt6", "lpt7", "lpt8", "lpt9"
    ]

    /// The finished name for one file, or nil when it cannot have one.
    public static func fileName(for description: FileDescription, facts: FileFacts,
                                settings: TidySettings) -> String? {
        // the title without any stamp it might already carry
        let title = sanitize(withoutStamp(description.title))
        guard !title.isEmpty else { return nil }
        // the parts, in the order you put them
        var parts: [String] = [title]
        if settings.includeAmount, let amount = description.amount, !amount.isEmpty {
            parts.append(sanitize(amount))
        }
        if settings.dateStyle != .none {
            let when = description.date ?? facts.created
            let stamped = settings.dateStyle == .month ? monthFormat.format(when) : dayFormat.format(when)
            switch settings.datePosition {
            case .start: parts.insert(stamped, at: 0)
            case .end: parts.append(stamped)
            }
        }
        let base = separated(parts.joined(separator: " "), by: settings.separator)
        guard isSafe(base, keepingExtension: facts.fileExtension) else { return nil }
        return facts.fileExtension.isEmpty ? base : base + "." + facts.fileExtension
    }

    /// The date a name already carries, if it carries one.
    public static func dateInName(_ name: String) -> Date? {
        guard let found = stamp(in: name) else { return nil }
        return (try? dayFormat.parse(found)) ?? (try? monthFormat.parse(found))
    }

    /// The name without the date stamp it carries.
    public static func withoutStamp(_ name: String) -> String {
        guard let found = stamp(in: name) else { return name }
        return name.replacingOccurrences(of: found, with: " ")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    /// The date stamp standing in the name, if there is one.
    public static func stamp(in name: String) -> String? {
        for word in name.split(whereSeparator: \.isWhitespace) {
            let token = word.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
            if (try? dayFormat.parse(token)) != nil || (try? monthFormat.parse(token)) != nil {
                return token
            }
        }
        return nil
    }

    /// Whether a name can safely be a file's name.
    public static func isSafe(_ name: String, keepingExtension kept: String) -> Bool {
        // the name as it lands, without the extension it keeps
        var base = name
        let suffix = kept.isEmpty ? "" : "." + kept.lowercased()
        if !suffix.isEmpty, base.lowercased().hasSuffix(suffix) {
            base = String(base.dropLast(suffix.count))
        }
        guard !base.isEmpty else { return false }
        // never a path, never a dot file, never a reserved device
        if base.contains("/") || base.contains("\\") { return false }
        if base.hasPrefix(".") { return false }
        if base.contains(where: \.isNewline) { return false }
        if reservedNames.contains(base.lowercased()) { return false }
        return true
    }

    /// Characters no file system likes, out; the spaces they leave, tidied.
    public static func sanitize(_ raw: String) -> String {
        var cleaned = raw
        for bad in ["\\", "/", ":", "*", "?", "\"", "|", "<", ">"] {
            cleaned = cleaned.replacingOccurrences(of: bad, with: " ")
        }
        return cleaned.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// A free URL for the name, numbered the way the Finder numbers them.
    public static func uniqueURL(for wanted: URL, ignoring: URL?) -> URL {
        // a name is free when nothing sits at it, or the file being moved itself does
        func isFree(_ candidate: URL) -> Bool {
            if let ignoring, candidate == ignoring { return true }
            return !FileManager.default.fileExists(atPath: candidate.path)
        }
        if isFree(wanted) { return wanted }
        let folder = wanted.deletingLastPathComponent()
        let stem = wanted.deletingPathExtension().lastPathComponent
        let ext = wanted.pathExtension
        for number in 2...100 {
            let named = ext.isEmpty ? "\(stem) \(number)" : "\(stem) \(number).\(ext)"
            let candidate = folder.appendingPathComponent(named)
            if isFree(candidate) { return candidate }
        }
        return wanted
    }

    /// One before-and-after pair, for the settings to show.
    public static func example(settings: TidySettings) -> (before: String, after: String) {
        let when = Date(timeIntervalSince1970: 1_772_928_000)
        let facts = FileFacts(
            url: URL(fileURLWithPath: "/Example/IMG_4832.jpg"),
            name: "IMG_4832.jpg",
            baseName: "IMG_4832",
            fileExtension: "jpg",
            type: "public.jpeg",
            size: 2_400_000,
            created: when,
            modified: when,
            origins: [],
            isScreenshot: false
        )
        let description = FileDescription(
            title: "Beach picnic",
            date: when,
            amount: nil,
            category: .photo,
            summary: "What the picture shows: beach, picnic",
            undated: false,
            settled: true,
            theme: nil
        )
        let after = fileName(for: description, facts: facts, settings: settings) ?? facts.name
        return (before: facts.name, after: after)
    }

    /// The separator you chose, in place of every space.
    static func separated(_ name: String, by separator: TidySettings.Separator) -> String {
        let mark = switch separator {
        case .space: " "
        case .dash: "-"
        case .underscore: "_"
        }
        return name.split(whereSeparator: \.isWhitespace).joined(separator: mark)
    }
}
