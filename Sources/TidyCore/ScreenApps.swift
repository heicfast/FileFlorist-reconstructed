import Foundation

// TidyCore/ScreenApps.swift — the app a screenshot shows, named from its text.
// Evidence: `static TidyCore.ScreenApps.name(for: Swift.String, title: Swift.String?) -> Swift.String?`
// — the specialization <Arg[2] = Dead> at 0x1005d449c (2768 B), the only member the debug map
// lists for the type; the table is the static array at 0x10074b160 (30 tuples of
// (String, [String], Bool), 32 bytes apart).

enum ScreenApps {
    /// The apps a screenshot is named after: the name, the words its title bar shows, and
    /// whether it is a conversation — the line under the title is then read as the person.
    /// Order as in the static array (0x10074b180): the four conversation apps carry 1.
    static let apps: [(name: String, aliases: [String], chats: Bool)] = [
        ("WhatsApp", ["whatsapp"], true),
        ("Telegram", ["telegram"], true),
        ("Messages", ["imessage"], true),
        ("Slack", ["slack"], true),
        ("Figma", ["figma"], false),
        ("Gmail", ["gmail"], false),
        ("Outlook", ["outlook"], false),
        ("Google Maps", ["google maps"], false),
        ("System Settings", ["system settings", "system preferences"], false),
        ("Notion", ["notion"], false),
        ("Instagram", ["instagram"], false),
        ("YouTube", ["youtube"], false),
        ("LinkedIn", ["linkedin"], false),
        ("Swiggy", ["swiggy"], false),
        ("Zomato", ["zomato"], false),
        ("Paytm", ["paytm"], false),
        ("PhonePe", ["phonepe"], false),
        ("Google Pay", ["google pay", "gpay"], false),
        ("Amazon", ["amazon"], false),
        ("Flipkart", ["flipkart"], false),
        ("Zoom", ["zoom"], false),
        ("Microsoft Teams", ["microsoft teams"], false),
        ("Xcode", ["xcode"], false),
        ("Visual Studio Code", ["visual studio code"], false),
        ("Excel", ["microsoft excel"], false),
        ("Google Sheets", ["google sheets"], false),
        ("Google Docs", ["google docs"], false),
        ("Canva", ["canva"], false),
        ("Spotify", ["spotify"], false),
        ("Netflix", ["netflix"], false),
    ]

    /// The app a screenshot shows, for a name that already names it.
    /// Evidence (session 42): 0x1005d449c + 23 resumes —
    /// - lines: `split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)` (the
    ///   split specialization 0x1005d452c: Int.max, omitting 1, the key-path closure),
    ///   `map { $0.trimmingCharacters(in: .whitespaces) }` (0x1005d459c, CharacterSet.whitespaces
    ///   0x1005d4584), `filter { !$0.isEmpty }` (the small-string count test 0x1005d4648-0x1005d4658);
    /// - `head = Classifier.plain(lines.prefix(2).joined(separator: " "))` (the slice
    ///   0x1005d4740, `joined` 0x1005d47ac, `plain` 0x1005d47c8); empty lines → nil 0x1005d48dc;
    /// - the first line (element +0x20) and then the second (+0x30, only when count != 1
    ///   0x1005d4904) are probed with `Classifier.has(alias, in: Classifier.plain(line))` for
    ///   every alias of every app (0x1005d48ac / 0x1005d49d4); `skip` is 1 (0x1005d4820) then 2
    ///   (0x1005d4944); a miss on both → nil;
    /// - the joined head is then matched again with script-aware boundaries (`held(_:in:)`,
    ///   0x1005d4ad8-0x1005d4c90) and the first hit names the file: the line after the matched
    ///   one (`dropFirst(skip).first` 0x1005d4ce0) is a person for a conversation app
    ///   (`KnownDocuments.person` 0x1005d4d2c → " chat " + person, 0x1005d4d50-0x1005d4d70);
    ///   otherwise it is cut to 48 characters (`prefix(48)` 0x1005d4d94) — or `title` is used when
    ///   there is no such line (0x1005d4de8) — stripped of the app's name
    ///   (`replacingOccurrences(of:with:options: .caseInsensitive, range: nil)` 0x1005d4e58),
    ///   trimmed (0x1005d4e90) and dropped when empty; the app's name alone then.
    static func name(for text: String, title: String?) -> String? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let head = Classifier.plain(lines.prefix(2).joined(separator: " "))
        guard let first = lines.first else { return nil }
        var skip = 1
        if !apps.contains(where: { $0.aliases.contains { Classifier.has($0, in: Classifier.plain(first)) } }) {
            guard lines.count > 1 else { return nil }
            skip = 2
            let second = lines[1]
            guard apps.contains(where: { $0.aliases.contains { Classifier.has($0, in: Classifier.plain(second)) } }) else {
                return nil
            }
        }
        for app in apps {
            for alias in app.aliases where held(alias, in: head) {
                let next = lines.dropFirst(skip).first
                if app.chats, let person = KnownDocuments.person(next) {
                    return "\(app.name) chat \(person)"
                }
                let rest = next.map { String($0.prefix(48)) } ?? title ?? ""
                let cleaned = rest.replacingOccurrences(of: app.name, with: "", options: .caseInsensitive)
                    .trimmingCharacters(in: .whitespaces)
                return cleaned.isEmpty ? app.name : "\(app.name) \(cleaned)"
            }
        }
        return nil
    }

    /// Whether the flattened head holds an alias as a word of its own.
    /// Evidence: 0x1005d4af0 (`unicodeScalars.first`, the nil tag byte 0x1005d4af8);
    /// scripts written without the alias between spaces — [0x1100, 0x1200) (mask 0x1005d4b1c),
    /// [0xE00, 0xE80) (0x1005d4b2c), [0x3040, 0x3100) and [0x3400, 0x346C) (the two SIMD
    /// lanes, constants 0x100617b20 / 0x100617b30, 0x1005d4b00-0x1005d4b18) — match the bare
    /// alias (0x1005d4c68); every other first letter wants " alias " (0x1005d4b38-0x1005d4b98);
    /// an Arabic first letter (0x620..<0x64B, 0x1005d4bc8) that is not itself the article
    /// "ال" (0x1005d4bd4-0x1005d4bec) also matches " ال" + alias + " " (0x1005d4bf0-0x1005d4c48).
    private static func held(_ alias: String, in head: String) -> Bool {
        guard let first = alias.unicodeScalars.first?.value else { return head.contains(" \(alias) ") }
        switch first {
        case 0x1100...0x11FF, 0xE00...0xE7F, 0x3040...0x30FF, 0x3400...0x346B:
            return head.contains(alias)
        default:
            if head.contains(" \(alias) ") { return true }
            if (0x620..<0x64B).contains(first), !alias.hasPrefix("ال") {
                return head.contains(" ال\(alias) ")
            }
            return false
        }
    }
}
