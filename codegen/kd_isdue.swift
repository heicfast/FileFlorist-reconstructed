import Foundation

// Candidates for KnownDocuments.isDue / isPaid / isGST (0x10049e42c et al.), all
// 664 bytes: a loop over an outlined [String] literal, Foundation
// StringProtocol.contains(_:), two String.append calls (" " + word + " "),
// a first-scalar combining check ahead of it and a bare `text.contains(word)`
// alternate, then the 0x620...0x64A + hasPrefix("ال") + " ال" + word branch.

enum KDProbe {
    /// A: the plain forms, no combining check — expected to lack the SIMD guard.
    static func a(_ text: String, _ word: String) -> Bool {
        if text.contains(" " + word + " ") { return true }
        if word.hasPrefix("ال") { return false }
        return text.contains(" ال" + word)
    }

    /// B: explicit combining-script guard with a range switch.
    static func b(_ text: String, _ word: String) -> Bool {
        if let first = word.unicodeScalars.first {
            switch first.value {
            case 0x3040...0x30FF, 0x3400...0x9FFF, 0xF900...0xFAFF, 0xAC00...0xD7AF, 0x1100, 0xE00:
                if text.contains(word) { return true }
            default:
                if text.contains(" " + word + " ") { return true }
            }
        } else if text.contains(" " + word + " ") { return true }
        if let first = word.unicodeScalars.first, (0x620...0x64A).contains(first.value),
           !word.hasPrefix("ال"), text.contains(" ال" + word) { return true }
        return false
    }

    /// C: the guard spelled as chained comparisons.
    static func c(_ text: String, _ word: String) -> Bool {
        if let first = word.unicodeScalars.first {
            let v = first.value
            if (0x3040...0x30FF).contains(v) || (0x3400...0x9FFF).contains(v) || (0xF900...0xFAFF).contains(v) || (0xAC00...0xD7AF).contains(v) || v == 0x1100 || v == 0xE00 {
                if text.contains(word) { return true }
            } else if text.contains(" " + word + " ") { return true }
        } else if text.contains(" " + word + " ") { return true }
        if let first = word.unicodeScalars.first, first.value >= 0x620, first.value <= 0x64A,
           !word.hasPrefix("ال"), text.contains(" ال" + word) { return true }
        return false
    }

    /// D: full loop shape as hypothesised for isDue (array outlined by the compiler).
    static func d(_ text: String) -> Bool {
        for word in ["amount due", "total due", "balance due", "amount payable", "due date", "pay by", "net payable"] {
            if let first = word.unicodeScalars.first {
                switch first.value {
                case 0x3040...0x30FF, 0x3400...0x9FFF, 0xF900...0xFAFF, 0xAC00...0xD7AF, 0x1100, 0xE00:
                    if text.contains(word) { return true }
                default:
                    if text.contains(" " + word + " ") { return true }
                }
            } else if text.contains(" " + word + " ") { return true }
            if let first = word.unicodeScalars.first, (0x620...0x64A).contains(first.value),
               !word.hasPrefix("ال"), text.contains(" ال" + word) { return true }
        }
        return false
    }
}
