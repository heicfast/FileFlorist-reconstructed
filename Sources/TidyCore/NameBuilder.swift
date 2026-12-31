// TidyCore/NameBuilder.swift — the finished name: title, amount, date, separator

import Foundation

/// Building the final file name, and keeping it unique and safe.
public enum NameBuilder {

    /// The day stamp: 2026-03-08.
    static let dayFormat: Date.ISO8601FormatStyle = .iso8601.year().month().day()

    /// The month stamp: 2026-03.
    static let monthFormat: Date.ISO8601FormatStyle = .iso8601.year().month()

    /// Names no file system wants to meet. Evidence: the static string array
    /// at 0x10073db88 (4 entries), the one-time initializer 0x100516154.
    static let reservedNames: Set<String> = ["CON", "PRN", "AUX", "NUL"]

    /// The ends a name never keeps. Evidence: the small string built at
    /// sanitize 0x100516b9c-0x100516bb0 and again at fileName 0x10051534c
    /// (bytes 20 2e 2d 5f 2c 3b 27).
    static let edgeCharacters = CharacterSet(charactersIn: " .-_,;'")

    /// The finished name for one file, or nil when it cannot have one.
    /// Evidence: fileName 0x100514aac (2716 B): the title through `sanitize`
    /// (0x100514bcc), nil under two characters (0x100514bdc), its first
    /// character uppercased (`prefix(1)` 0x100514c08, `uppercased` 0x100514c10,
    /// `dropFirst` 0x100514c30, `append(contentsOf:)` 0x100514c70); at 81 or
    /// more characters (0x100514c94) the first 80 are cut back to their last
    /// space (`prefix(80)` 0x100514cb0, `lastIndex(of: " ")` 0x100514d0c, the
    /// subscript 0x100515150... 0x100514d30) and trimmed of `edgeCharacters`
    /// (0x100515384) — with no space nothing is cut (0x100514d18); the parts
    /// start as the title (the stack array 0x100514d70-0x100514d94) and take
    /// `sanitize(amount)` when `settings.includeAmount` (byte +0x26, 0x100514d9c)
    /// and the description has an amount (field +0x18, 0x100514dac-0x100514db8);
    /// unless the description is `undated` (field +0x24, 0x100514e34) the
    /// moment is `description.date` (field +0x14) or `dateInName(facts.baseName)`
    /// (field +0x18 of FileFacts, 0x100514ea0-0x100514eb0) or `facts.created`
    /// (field +0x28, 0x100514ecc-0x100514ee4); with a moment, `dateStyle`
    /// (byte +0x23: 0 day, 1 month, 2 none — 0x100514f64-0x100514f70) picks
    /// `dayFormat` (0x10051505c) or `monthFormat` (0x1005150e4) through
    /// `Date.formatted(_:)`, and `datePosition` (byte +0x24) appends it (1,
    /// 0x100515138) or inserts it first (0x100515164); the parts joined by a
    /// space (0x1005151c4) go through `separated(_:by:)` with `settings.separator`
    /// (byte +0x25, 0x1005151cc); a kept extension (field +0x1c) is added as
    /// "." + extension (0x1005153c8-0x1005153dc) after the name is cut to
    /// 240 - extension.count - 1 characters when it is longer (0x100515224-
    /// 0x100515328, trimmed of `edgeCharacters`).
    public static func fileName(for description: FileDescription, facts: FileFacts,
                                settings: TidySettings) -> String? {
        var title = sanitize(description.title)
        guard title.count >= 2 else { return nil }
        title = title.prefix(1).uppercased() + title.dropFirst()
        if title.count > 80, let last = title.prefix(80).lastIndex(of: " ") {
            title = String(title.prefix(80)[..<last]).trimmingCharacters(in: edgeCharacters)
        }
        var parts = [title]
        if settings.includeAmount, let amount = description.amount {
            parts.append(sanitize(amount))
        }
        var when: Date?
        if !description.undated {
            when = description.date ?? dateInName(facts.baseName) ?? facts.created
        }
        if let when {
            let stamped = settings.dateStyle == .month ? when.formatted(monthFormat) : when.formatted(dayFormat)
            if settings.datePosition == .end {
                parts.append(stamped)
            } else {
                parts.insert(stamped, at: 0)
            }
        }
        var base = separated(parts.joined(separator: " "), by: settings.separator)
        if !facts.fileExtension.isEmpty {
            let room = 240 - facts.fileExtension.count - 1
            if base.count > room {
                var kept = ""
                for letter in base {
                    if kept.utf8.count + String(letter).utf8.count > room { break }
                    kept.append(letter)
                }
                base = kept.trimmingCharacters(in: edgeCharacters)
            }
            base += "."
            base += facts.fileExtension
        }
        return base
    }

    /// A calendar date written in a name: a year, a two-digit month and a
    /// two-digit day, apart or joined by a dash, a dot or an underscore.
    /// Evidence: the literal at 0x1006d5ed0 (0x4d = 77 bytes), the pattern
    /// dateInName gives NSRegularExpression (0x1005157f4).
    static let datePattern = "(?<!\\d)((?:19|20)\\d{2})[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12]\\d|3[01])(?!\\d)"

    /// The date a name already carries, if it carries one. Evidence:
    /// dateInName 0x100515634 (1844 B): `try? NSRegularExpression(pattern:
    /// datePattern, options: [])` (0x1005157f4, a thrown error → nil
    /// 0x1005157f8), `firstMatch(in:options:range:)` over the whole name
    /// (0x100515900, options 0), the three groups read with `rangeAtIndex:`
    /// (0x100515928/0x100515958/0x10051598c) and `Range(_:in:)` — any missing
    /// one answers nil (0x1005159a8); the groups are spelled back as
    /// "year-month-day" (the "-" appends 0x100515a20/0x100515a68) and the
    /// `dayFormat` parses that (0x100515d4c's once token 0x100773aa0).
    static func dateInName(_ name: String) -> Date? {
        guard let regex = try? NSRegularExpression(pattern: datePattern, options: []),
              let match = regex.firstMatch(in: name, options: [], range: NSRange(name.startIndex..., in: name)),
              let year = Range(match.range(at: 1), in: name),
              let month = Range(match.range(at: 2), in: name),
              let day = Range(match.range(at: 3), in: name) else { return nil }
        var spelled = String(name[year])
        spelled += "-"
        spelled += String(name[month])
        spelled += "-"
        spelled += String(name[day])
        return try? dayFormat.parse(spelled)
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

    /// Whether a name can safely be a file's name. Evidence: isSafe
    /// 0x100516ca8 (768 B): with a kept extension the name must end in "." +
    /// extension (`append` 0x100516d3c, `hasSuffix` 0x100516d50 — the suffix in
    /// x0/x1, the name in x2/x3) and the base is the name without its last
    /// `kept.count + 1` characters (0x100516d78-0x100516db4); the base trimmed
    /// of whitespace (0x100516e10) must not be empty and must fit 255
    /// characters or bytes (0x100516e50-0x100516e58, `_foreignCount`
    /// 0x100516f7c); it must not start with a dot (0x100516e70), hold a slash
    /// (0x100516ea0) or a colon (0x100516ed0), nor be a `reservedNames` word
    /// once uppercased (0x100516f28-0x100516f48); and the whole name must hold
    /// no control or format character (closure #1 0x100513de0 over the
    /// unicode scalars — `generalCategory` against .control 0x100756938 and
    /// .format 0x100756930; the answer is its negation 0x100516f6c).
    public static func isSafe(_ name: String, keepingExtension kept: String) -> Bool {
        var base = name
        if !kept.isEmpty {
            guard name.hasSuffix("." + kept) else { return false }
            base = String(name.dropLast(kept.count + 1))
        }
        let trimmed = base.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.count <= 255 else { return false }
        if trimmed.hasPrefix(".") || trimmed.contains("/") || trimmed.contains(":") { return false }
        if reservedNames.contains(trimmed.uppercased()) { return false }
        return !name.unicodeScalars.contains {
            $0.properties.generalCategory == .control || $0.properties.generalCategory == .format
        }
    }

    /// A dash glued to the word before it and followed by a word that is not a
    /// conjunction: "Note- Draft" becomes "Note - Draft", while "draft - and
    /// final" and its relatives in eight languages are left alone.
    /// Evidence: the literal at 0x1006d5f20, sanitize's second `replacingOccurrences`
    /// (0x100516a40, options 0x400, with " - ").
    static let spacedDashPattern = "(?i)(?<=\\p{L})- (?!(?:and|or|und|oder|bzw|et|ou|y|e|o|en|of|og|och|i)\\b)(?=\\S)"

    /// Characters no file system likes, out; the spaces they leave, tidied.
    /// Evidence: sanitize 0x100516920 (904 B) — five `replacingOccurrences(of:with:
    /// options:range:)` calls in a row: ":" → " - " (0x1005169e0, options 0, the
    /// literal 0x3a and the three-byte small string 0x2d20/0x20), then with
    /// .regularExpression (0x400) `spacedDashPattern` → " - " (0x100516a40),
    /// "[/\\|]" → "-" (0x100516ab0), the raw string at 0x1006d5f70 → ""
    /// (0x100516b18), "\\s+" → " " (0x100516b80); the ends trimmed of
    /// " .-_,;'" (0x100516b9c-0x100516bc8); a `reservedNames` word (uppercased,
    /// 0x100516c18-0x100516c38) gets " file" appended (0x100516c4c-0x100516c60).
    public static func sanitize(_ raw: String) -> String {
        var cleaned = raw
            .replacingOccurrences(of: ":", with: " - ")
            .replacingOccurrences(of: spacedDashPattern, with: " - ", options: .regularExpression)
            .replacingOccurrences(of: "[/\\|]", with: "-", options: .regularExpression)
            .replacingOccurrences(of: #"[\"*?<>\p{Cc}\p{Cf}]"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: " .-_,;'"))
        if reservedNames.contains(cleaned.uppercased()) { cleaned += " file" }
        return cleaned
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
