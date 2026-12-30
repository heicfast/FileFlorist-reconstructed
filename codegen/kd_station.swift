import Foundation

// Probe 4 for KnownDocuments: station(_:) 0x1004a03e0 (2616 bytes) — the nested
// scan 0x1004a091c-0x1004a0b68 is the stdlib `removeAll(where:)` shape on
// `kept` in place (swapAt + replaceSubrange(_:with: EmptyCollection)), behind a
// `codes.count >= kept.count → keep` test at 0x1004a092c (`cmp; b.hs`), and
// the result is built from that array (the descriptive words, or all the codes
// when nothing else survived the first filter).

enum KD5 {
    /// S1: `if codes.count < names.count` with a `var names = kept` copy.
    static func s1(_ text: String?) -> String? {
        guard let text else { return nil }
        let generic: Set<String> = ["jn", "junction", "central", "cantt", "terminus", "terminal", "city", "rd", "road", "stn", "station"]
        let words = text.split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true).map { String($0) }
        let kept = words.filter { !generic.contains($0.lowercased()) && $0.allSatisfy(\.isLetter) }
        let codes = kept.filter { $0.count <= 4 && $0 == $0.uppercased() && !["NEW", "OLD"].contains($0) }
        var names = kept
        if codes.count < names.count {
            names.removeAll { codes.contains($0) }
        }
        guard names.count <= 3 else { return nil }
        return names.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    /// S2: the comparison written the other way round.
    static func s2(_ text: String?) -> String? {
        guard let text else { return nil }
        let generic: Set<String> = ["jn", "junction", "central", "cantt", "terminus", "terminal", "city", "rd", "road", "stn", "station"]
        let words = text.split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true).map { String($0) }
        let kept = words.filter { !generic.contains($0.lowercased()) && $0.allSatisfy(\.isLetter) }
        let codes = kept.filter { $0.count <= 4 && $0 == $0.uppercased() && !["NEW", "OLD"].contains($0) }
        var names = kept
        if names.count > codes.count {
            names.removeAll { codes.contains($0) }
        }
        guard names.count <= 3 else { return nil }
        return names.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    /// S3: `kept` itself a `var`, no copy.
    static func s3(_ text: String?) -> String? {
        guard let text else { return nil }
        let generic: Set<String> = ["jn", "junction", "central", "cantt", "terminus", "terminal", "city", "rd", "road", "stn", "station"]
        let words = text.split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true).map { String($0) }
        var kept = words.filter { !generic.contains($0.lowercased()) && $0.allSatisfy(\.isLetter) }
        let codes = kept.filter { $0.count <= 4 && $0 == $0.uppercased() && !["NEW", "OLD"].contains($0) }
        if codes.count < kept.count {
            kept.removeAll { codes.contains($0) }
        }
        guard kept.count <= 3 else { return nil }
        return kept.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }

    /// S4: the gate as a guard with the negated comparison.
    static func s4(_ text: String?) -> String? {
        guard let text else { return nil }
        let generic: Set<String> = ["jn", "junction", "central", "cantt", "terminus", "terminal", "city", "rd", "road", "stn", "station"]
        let words = text.split(separator: " ", maxSplits: .max, omittingEmptySubsequences: true).map { String($0) }
        var kept = words.filter { !generic.contains($0.lowercased()) && $0.allSatisfy(\.isLetter) }
        let codes = kept.filter { $0.count <= 4 && $0 == $0.uppercased() && !["NEW", "OLD"].contains($0) }
        if !(codes.count >= kept.count) {
            kept.removeAll { codes.contains($0) }
        }
        guard kept.count <= 3 else { return nil }
        return kept.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
    }
}
