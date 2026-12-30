import Foundation

// Session 39 probe: the decoded KnownDocuments units VERBATIM under their real
// names (the same text as Sources/TidyCore/KnownDocuments.swift), so the emitted
// arm64 streams can be diffed against the original at the addresses in the file:
// isPaid 0x10049e194 (664 B), isDue 0x10049e42c (664 B), isGST 0x10049f570 (672 B),
// company 0x10049f020 (516 B), join 0x10049f224 (844 B), match 0x10049f808 (612 B),
// person 0x10049fa6c (1328 B), trainName 0x10049ff9c (1092 B), value 0x10049e6c4
// (2396 B). Differences from the earlier probes: the Hangul Jamo and Thai checks
// are RANGES (0x1100...0x11FF, 0xE00...0xE7F — the binary's `& 0xffffff00 ==
// 0x1100` / `& 0xffffff80 == 0xe00` are the compiler's masked form of an aligned
// range, a single scalar would be a plain `cmp`), and the Arabic check sits in
// the `else` only (the bare-contains path's miss goes straight to the next word).

enum KnownDocuments {
    enum Classifier { static func joinsWords(_ name: String) -> Bool { !name.isEmpty } }

    static func isPaid(_ text: String) -> Bool {
        let words = ["paid by", "paid via", "paid with", "paid using", "amount paid", "total paid",
                     "payment received", "received with thanks", "thank you for shopping",
                     "has been delivered", "payment successful", "paid", "card ending", "upi ref", "cash memo"]
        for word in words {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                if text.contains(" " + word + " ") { return true }
                if let first = word.unicodeScalars.first, ("\u{0620}"..."\u{064A}").contains(first),
                   !word.hasPrefix("ال"), text.contains(" ال" + word + " ") { return true }
            }
        }
        return false
    }

    static func isDue(_ text: String) -> Bool {
        let words = ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"]
        for word in words {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                if text.contains(" " + word + " ") { return true }
                if let first = word.unicodeScalars.first, ("\u{0620}"..."\u{064A}").contains(first),
                   !word.hasPrefix("ال"), text.contains(" ال" + word + " ") { return true }
            }
        }
        return false
    }

    static func isGST(_ text: String) -> Bool {
        let words = ["gst", "cgst", "sgst", "igst", "gstin", "goods and services tax"]
        for word in words {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                if text.contains(" " + word + " ") { return true }
                if let first = word.unicodeScalars.first, ("\u{0620}"..."\u{064A}").contains(first),
                   !word.hasPrefix("ال"), text.contains(" ال" + word + " ") { return true }
            }
        }
        return false
    }

    static func company(_ text: String) -> String {
        let line = text.split(separator: ",").first.map(String.init) ?? text
        let cleaned = line.replacingOccurrences(of: #"(?i)\s+(pvt\.?|private)?\s*(ltd\.?|limited|llp)$"#,
                                               with: "", options: .regularExpression)
        return cleaned.split(separator: " ").prefix(5).joined(separator: " ")
    }

    static func join(_ parts: String?...) -> String {
        parts.compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    static func match(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: text) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespaces)
    }

    static func person(_ text: String?) -> String? {
        guard let text else { return nil }
        let words = text.split(separator: " ").map { String($0) }
        if words.count == 1 {
            let word = words[0]
            guard (2...5).contains(word.count), Classifier.joinsWords(word),
                  word.allSatisfy({ $0.isLetter || $0 == "." }) else { return nil }
            return word
        }
        guard (2..<5).contains(words.count),
              words.allSatisfy({ $0.allSatisfy { $0.isLetter || $0 == "." } }) else { return nil }
        return words.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    static func trainName(in text: String) -> String? {
        guard let line = value(in: text, after: ["train no./name", "train no. / name", "train name", "train no/name"]) else { return nil }
        let cleaned = line.split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter && $0 != " " }).joined(separator: " ")
        let words = cleaned.split(separator: " ").map { String($0) }
        guard !words.isEmpty, words.count < 4 else { return nil }
        return words.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    static func value(in text: String, after labels: [String]) -> String? {
        let lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }
        for line in lines {
            let lower = line.lowercased()
            for label in labels {
                guard let range = lower.range(of: label, options: .caseInsensitive) else { continue }
                let rest = lower[range.upperBound...].drop(while: { $0 == "\r\n" || $0 == " " || $0 == "/" || $0.isWhitespace })
                let value = rest.trimmingCharacters(in: CharacterSet(charactersIn: " :.-–")).trimmingCharacters(in: .whitespaces)
                if !value.isEmpty { return value }
            }
        }
        return nil
    }
}

// Helper form: the original ends every exit with `_swift_arrayDestroy(_, 15)`,
// the shape of an inlined function that takes the words as an owned parameter.
enum KDP39 {
    private static func mentions(_ words: [String], in text: String) -> Bool {
        for word in words {
            if let first = word.unicodeScalars.first,
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if text.contains(word) { return true }
            } else {
                var probe = " "
                probe += word
                probe += " "
                if text.contains(probe) { return true }
                if let first = word.unicodeScalars.first, ("\u{0620}"..."\u{064A}").contains(first),
                   !word.hasPrefix("ال") {
                    var arabic = " ال"
                    arabic += word
                    arabic += " "
                    if text.contains(arabic) { return true }
                }
            }
        }
        return false
    }

    static func isPaid(_ text: String) -> Bool {
        mentions(["paid by", "paid via", "paid with", "paid using", "amount paid", "total paid",
                  "payment received", "received with thanks", "thank you for shopping",
                  "has been delivered", "payment successful", "paid", "card ending", "upi ref", "cash memo"], in: text)
    }

    static func isDue(_ text: String) -> Bool {
        mentions(["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"], in: text)
    }
}
