import Foundation

// TidyCore/Codes.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd descriptors + demangled symbols
// TidyCore/KeyDetails.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata

/// PrintedCode: reconstructed from field metadata.
public struct PrintedCode: Equatable, Sendable {
    public var kind: Kind = .boardingPass
    public var payee: String? = nil
    public var amount: Double? = nil
    public var currency: String? = nil
    public var reference: String? = nil
    public var from: String? = nil
    public var to: String? = nil
    public var flight: String? = nil
    public var dayOfYear: Int? = nil
    public var date: String? = nil
    public init() { }
}

/// Codes found in text (barcodes, product codes) — reconstructed.
public enum Codes {
    public static func find(in text: String) -> [PrintedCode]? { nil }
}

/// A tax pack: the papers of one period gathered into one folder.
/// Evidence: enum in the original (fieldmd kind: enum, no cases stored) with
/// static kinds : [FileCategory] (unsafeMutableAddressor) and
/// static make(from: [HistoryEntry], period: TaxPack.Period, to: URL) throws -> Int
/// (returns the count of papers filed; $defer #1 closes the pack afterwards).
public enum TaxPack {

    /// The kinds of paper that belong in a pack.
    public static var kinds: [FileCategory] {
        [.receipt, .invoice, .taxDocument, .bankStatement]
    }

    /// Gather one period's papers from history into a folder; returns how many.
    public static func make(from history: [HistoryEntry], period: Period, to folder: URL) throws -> Int {
        let filed = history.filter { entry in
            guard let category = entry.category else { return false }
            return kinds.contains(category) && period.contains(entry.date.formatted())
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for entry in filed {
            let to = folder.appendingPathComponent(entry.to.lastPathComponent)
            if FileManager.default.fileExists(atPath: to.path) == false {
                try FileManager.default.copyItem(at: entry.to, to: to)
            }
        }
        return filed.count
    }
}
