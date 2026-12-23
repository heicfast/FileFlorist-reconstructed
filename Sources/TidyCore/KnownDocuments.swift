import Foundation

// TidyCore/KnownDocuments.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct Known: Codable, Equatable, Sendable {
    public let category: String
    public let title: String
    public let undated: Bool
    public let amount: String?
    public let date: Foundation.Date?
    public init(category: ionModels9GenerableAaD31ConvertibleFromGeneratedContentPWb, title: String, undated: Bool, amount: String?, date: Foundation.Date?) {
        self.category = category
        self.title = title
        self.undated = undated
        self.amount = amount
        self.date = date
    }
}

public enum KnownDocuments {
    public struct Known: Equatable, Sendable { public var id: String = "" } /* members from spec */ }
