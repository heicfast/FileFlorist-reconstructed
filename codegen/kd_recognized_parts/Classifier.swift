import Foundation

// The three Classifier helpers KnownDocuments calls, verbatim (Classifier.swift).
// Its own module (kd_parts), so -O cannot inline them (as in the original's
// KnownDocuments.o, where every Classifier.has stays a call).
public enum Classifier {
    public static func has(_ needle: String, in haystack: String) -> Bool {
        haystack.range(of: needle, options: .caseInsensitive) != nil
    }

    public static func plain(_ s: String) -> String {
        let flattened = s.lowercased().map { ($0.isLetter || $0.isNumber) ? String($0) : " " }.joined()
        return flattened.split(separator: " ").joined(separator: " ")
    }

    public static func joinsWords(_ name: String) -> Bool {
        let pattern = try? NSRegularExpression(pattern: "([a-z])([A-Z])")
        let range = NSRange(name.startIndex..., in: name)
        if pattern?.firstMatch(in: name, range: range) != nil { return true }
        return name.contains("_") || name.contains("-")
    }

}
