// TidyCore/NameBuilder.swift — the finished name: title, amount, date, separator

import Foundation

/// Building the final file name, and keeping it unique and safe.
public enum NameBuilder {

    /// The day stamp: 2026-03-08.
    static let dayFormat: Date.ISO8601FormatStyle = .iso8601.year().month().day()

    /// The month stamp: 2026-03.
    static let monthFormat: Date.ISO8601FormatStyle = .iso8601.year().month()

    /// Names no file system wants to meet.
    static let reservedNames: Set<String> = [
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
    static func dateInName(_ name: String) -> Date? {
        guard let found = stamp(in: name) else { return nil }
        return (try? dayFormat.parse(found)) ?? (try? monthFormat.parse(found))
    }

    /// The name without the date stamp it carries. Evidence: specialization
    /// <Arg[1] = Dead> 0x10051664c (284 bytes): two replacingOccurrences(of:with:
    /// options:) calls, options 0x400 (.regularExpression), replacement "" -- first
    /// "[ _-]+(\\d{4}-\\d{2}(?:-\\d{2})?)(?: to (?:\\d{4}-\\d{2}-\\d{2}|\\d{2}))?$"
    /// (0x1006d3960, 67), then on the result "^(\\d{4}-\\d{2}(?:-\\d{2})?)(?: to (?:
    /// \\d{4}-\\d{2}-\\d{2}|\\d{2}))?[ _-]+" (0x1006d39b0, 67).
    public static func withoutStamp(_ name: String) -> String {
        name.replacingOccurrences(of: "[ _-]+(\\d{4}-\\d{2}(?:-\\d{2})?)(?: to (?:\\d{4}-\\d{2}-\\d{2}|\\d{2}))?$",
                                  with: "", options: .regularExpression)
            .replacingOccurrences(of: "^(\\d{4}-\\d{2}(?:-\\d{2})?)(?: to (?:\\d{4}-\\d{2}-\\d{2}|\\d{2}))?[ _-]+",
                                  with: "", options: .regularExpression)
    }

    /// The date stamp standing in the name, if there is one. Evidence:
    /// specialization <Arg[1] = Dead> 0x1005163bc (656 bytes): a two-element
    /// pattern literal (0x100730c20) tried in turn with
    /// try? NSRegularExpression(pattern:) (initWithPattern:options:error: with the
    /// NSError -> Error conversion and the thrown-error release), then
    /// NSRange(name.startIndex..<name.endIndex, in: name) (0x100516524),
    /// firstMatch(in:options:range:) with options 0, rangeAtIndex:1 turned into
    /// Range(_:in:), String(substring); no match -> next pattern, nil at the end.
    public static func stamp(in name: String) -> String? {
        for pattern in [
            "(?<!\\d)(\\d{4}-\\d{2}(?:-\\d{2})?)(?: to (?:\\d{4}-\\d{2}-\\d{2}|\\d{2}))?$",
            "^(\\d{4}-\\d{2}(?:-\\d{2})?)(?: to (?:\\d{4}-\\d{2}-\\d{2}|\\d{2}))?(?!\\d)",
        ] {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(name.startIndex..<name.endIndex, in: name)
            guard let match = regex.firstMatch(in: name, range: range),
                  let whole = Range(match.range(at: 1), in: name) else { continue }
            return String(name[whole])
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

    /// One before-and-after pair, for the settings to show. Evidence:
    /// example(settings:) 0x100515d68 — gated on settings.renameFiles (the
    /// first stored property, `ldrb w8,[x20]; tbz` at 0x100515e90) returning the
    /// pair unchanged; the facts come from the literals "/tmp/receipt_8823.pdf"
    /// (URL.init(fileURLWithPath:)), "receipt_8823.pdf", "receipt_8823", "pdf",
    /// a nil UTType, size 1, two Date.now calls for created/modified, the empty
    /// array and a zeroed Bool; the description is "Uber receipt" with
    /// try? Date("2026-10-14", strategy: .iso8601) (Date.init(_:strategy:) at
    /// 0x100515ff4, the once-initialised ISO8601FormatStyle), nil amount,
    /// category tag 1 = .receipt, "", undated false, settled false, theme nil
    /// (byte 11 = Theme's case count); fileName(for:facts:settings:) ?? before.
    public static func example(settings: TidySettings) -> (before: String, after: String) {
        let before = "receipt_8823.pdf"
        guard settings.renameFiles else { return (before, before) }
        let facts = FileFacts(
            url: URL(fileURLWithPath: "/tmp/receipt_8823.pdf"),
            name: "receipt_8823.pdf",
            baseName: "receipt_8823",
            fileExtension: "pdf",
            type: nil,
            size: 1,
            created: Date.now,
            modified: Date.now,
            origins: [],
            isScreenshot: false
        )
        let description = FileDescription(
            title: "Uber receipt",
            date: try? Date("2026-10-14", strategy: .iso8601),
            amount: nil,
            category: .receipt,
            summary: "",
            undated: false,
            settled: false,
            theme: nil
        )
        let after = fileName(for: description, facts: facts, settings: settings) ?? before
        return (before: before, after: after)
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
