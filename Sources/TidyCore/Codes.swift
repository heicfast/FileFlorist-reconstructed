import Foundation

// TidyCore/Codes.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd descriptors + demangled symbols
// TidyCore/KeyDetails.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata

/// PrintedCode: reconstructed from field metadata.
public struct PrintedCode: Equatable, Sendable {
    public var kind: Kind = .boardingPass
    public var payee: String?
    public var amount: Double?
    public var currency: String?
    public var reference: String?
    public var from: String?
    public var to: String?
    public var flight: String?
    public var dayOfYear: Int?
    public var date: String?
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
