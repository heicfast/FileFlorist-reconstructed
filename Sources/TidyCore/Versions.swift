import Foundation

// TidyCore/Versions.swift — telling a file from its own versions: "Report 2", "copy of Report"

/// Duplicate and version names: spotting the marker that says a file is another
/// file again, and marking a name as the next version when it has to stand aside.
public enum Versions {

    /// The marker that makes a name a version of another: "2" in "Report 2"
    /// or "Report (2)", "copy" in "copy of Report" or "Report copy". Nil when
    /// the name is no version of anything.
    public static func marker(_ name: String) -> String? {
        let lowered = name.lowercased()

        // "copy of Report", "Report copy" — the classic duplicate shapes.
        if lowered.hasPrefix("copy of ") || lowered.hasPrefix("kopie von ") { return "copy" }
        if lowered.hasSuffix(" copy") || lowered.hasSuffix(" kopie") { return "copy" }

        // "Report (2)" — the marker in parentheses.
        if lowered.hasSuffix(")"), let open = lowered.lastIndex(of: "(") {
            let inside = lowered[lowered.index(after: open)...].dropLast()
            if !inside.isEmpty, inside.allSatisfy(\.isNumber) { return String(inside) }
        }

        // "Report 2" — a bare trailing number, set off by a space, too short to be a year.
        guard let last = lowered.split(separator: " ").last,
              last.allSatisfy(\.isNumber), last.count <= 3 else { return nil }
        return String(last)
    }

    /// The name a duplicate should take: if it collides with `baseName` (or is already
    /// a numbered version of it), it comes back as the next number along — "Report",
    /// "Report 2", "Report 3". A name that clashes with nothing comes back as it was.
    public static func marked(_ name: String, baseName: String) -> String {
        let base = plain(baseName)
        guard !base.isEmpty, plain(name) == base else { return name }
        let next = (Int(marker(name) ?? "") ?? 1) + 1
        return "\(base) \(next)"
    }

    /// A name with its version marker taken off, so "Report 2" and "Report" meet as "Report".
    public static func plain(_ name: String) -> String {
        var words = name.split(separator: " ").map(String.init)
        if words.count > 1, let last = words.last, last.allSatisfy(\.isNumber), last.count <= 3 {
            words.removeLast()
        }
        var joined = words.joined(separator: " ")
        for prefix in ["copy of ", "kopie von "] where joined.lowercased().hasPrefix(prefix) {
            joined = String(joined.dropFirst(prefix.count))
        }
        if let parenthetical = joined.range(of: " \\(\\d+\\)$", options: .regularExpression) {
            joined = String(joined[..<parenthetical.lowerBound])
        }
        for suffix in [" copy", " kopie"] where joined.lowercased().hasSuffix(suffix) {
            joined = String(joined.dropLast(suffix.count))
        }
        return joined.trimmingCharacters(in: .whitespaces)
    }

    /// Whether two names are the same name, once their markers are out of the way.
    public static func sameFile(_ one: String, _ other: String) -> Bool {
        let left = plain(one).lowercased()
        let right = plain(other).lowercased()
        return !left.isEmpty && left == right
    }
}
