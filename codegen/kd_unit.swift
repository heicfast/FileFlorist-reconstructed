import Foundation

// Probe 2 for KnownDocuments — restructured isDue (Arabic check inside `default`)
// with spelling variants of the Arabic range, then the other decoded units:
// company, join, match, person, value(in:after:).  Compare each function's
// instruction stream (calls + immediates) with the original at the addresses
// noted in SESSIONS.md.

enum KDP2 {
    static let dueWords = ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"]

    /// E: inner `switch` on a closed range.
    static func e(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first {
                switch first.value {
                case 0x3040...0x30FF, 0x3400...0x9FFF, 0xF900...0xFAFF, 0xAC00...0xD7AF, 0x1100, 0xE00:
                    if text.contains(word) { return true }
                default:
                    if text.contains(" " + word + " ") { return true }
                    switch first.value {
                    case 0x620...0x64A:
                        if !word.hasPrefix("ال"), text.contains(" ال" + word + " ") { return true }
                    default: break
                    }
                }
            } else if text.contains(" " + word + " ") { return true }
        }
        return false
    }

    /// F: pattern-match operator.
    static func f(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first {
                switch first.value {
                case 0x3040...0x30FF, 0x3400...0x9FFF, 0xF900...0xFAFF, 0xAC00...0xD7AF, 0x1100, 0xE00:
                    if text.contains(word) { return true }
                default:
                    if text.contains(" " + word + " ") { return true }
                    if (0x620...0x64A) ~= first.value, !word.hasPrefix("ال"), text.contains(" ال" + word + " ") { return true }
                }
            } else if text.contains(" " + word + " ") { return true }
        }
        return false
    }

    /// G: chained comparisons.
    static func g(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first {
                switch first.value {
                case 0x3040...0x30FF, 0x3400...0x9FFF, 0xF900...0xFAFF, 0xAC00...0xD7AF, 0x1100, 0xE00:
                    if text.contains(word) { return true }
                default:
                    if text.contains(" " + word + " ") { return true }
                    if first.value >= 0x620, first.value <= 0x64A, !word.hasPrefix("ال"), text.contains(" ال" + word + " ") { return true }
                }
            } else if text.contains(" " + word + " ") { return true }
        }
        return false
    }

    /// H: half-open range switch.
    static func h(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first {
                switch first.value {
                case 0x3040...0x30FF, 0x3400...0x9FFF, 0xF900...0xFAFF, 0xAC00...0xD7AF, 0x1100, 0xE00:
                    if text.contains(word) { return true }
                default:
                    if text.contains(" " + word + " ") { return true }
                    switch first.value {
                    case 0x620..<0x64B:
                        if !word.hasPrefix("ال"), text.contains(" ال" + word + " ") { return true }
                    default: break
                    }
                }
            } else if text.contains(" " + word + " ") { return true }
        }
        return false
    }

    /// company 0x10049f020.
    static func company(_ text: String) -> String {
        let first = text.split(separator: ",").first.map { String($0) } ?? text
        let cleaned = first.replacingOccurrences(of: #"(?i)\s+(pvt\.?|private)?\s*(ltd\.?|limited|llp)$"#, with: "", options: .regularExpression)
        return cleaned.split(separator: " ").prefix(5).joined(separator: " ")
    }

    /// join 0x10049f224.
    static func join(_ parts: String?...) -> String {
        parts.compactMap { $0?.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// match 0x10049f808.
    static func match(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        guard let match = regex.firstMatch(in: text, options: [], range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: text) else { return nil }
        return String(text[range]).trimmingCharacters(in: .whitespaces)
    }

    /// person 0x10049fa6c.
    static func person(_ text: String?) -> String? {
        guard let text else { return nil }
        let words = text.split(separator: " ").map { String($0) }
        if words.count == 1 {
            let word = words[0]
            guard (2...5).contains(word.count), Classifier.joinsWords(word), word.allSatisfy(\.isLetter) else { return nil }
            return word
        }
        guard (2...4).contains(words.count) else { return nil }
        for word in words {
            guard word.allSatisfy({ $0.isLetter || $0 == "." }) else { return nil }
        }
        return words.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    /// value(in:after:) 0x10049e6c4.
    static func value(in text: String, after labels: [String]) -> String? {
        let lines = text.split(whereSeparator: \.isNewline).map { String($0) }
        guard !lines.isEmpty else { return nil }
        for line in lines {
            let lowered = line.lowercased()
            for label in labels {
                guard let range = lowered.range(of: label) else { continue }
                let before = lowered[..<range.lowerBound]
                let marked = before.contains { $0.asciiValue == nil } && before.allSatisfy { $0.asciiValue == nil || $0 == " " || $0 == "/" }
                let cleaned = before.trimmingCharacters(in: .whitespaces)
                guard marked || cleaned.isEmpty else { continue }
                let offset = lowered.distance(from: lowered.startIndex, to: range.upperBound)
                let value = line[line.index(line.startIndex, offsetBy: offset)...]
                    .trimmingCharacters(in: CharacterSet(charactersIn: " :.-–"))
                    .trimmingCharacters(in: .whitespaces)
                guard marked, !value.isEmpty else { continue }
                return value
            }
        }
        return nil
    }
}

enum Classifier {
    static func joinsWords(_ name: String) -> Bool { !name.isEmpty }
}
