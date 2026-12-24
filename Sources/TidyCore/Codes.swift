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

public struct TaxPack: Codable, Equatable {
    public var year: String
    public var files: [String]
    public init(year: String, files: [String]) {
        self.year = year
        self.files = files
    }
}
