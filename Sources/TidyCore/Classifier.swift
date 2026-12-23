import Foundation

// TidyCore/Classifier.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata

/// How sure the classifier was.
public enum Certainty: Int, Comparable, CaseIterable, Sendable {
    case weak
    case likely
    case certain

    public static func < (l: Certainty, r: Certainty) -> Bool { l.rawValue < r.rawValue }
}

public enum Classifier { /* members from spec */ }

enum Engine {
    static let version = "1.0.0"
}
