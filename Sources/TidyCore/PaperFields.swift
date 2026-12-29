import Foundation

// TidyCore/PaperFields.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct PaperFields {
    public var sender: String?
    public var issued: Date
    public var due: Date
    public var total: String?
    public var reference: String?
    public init(sender: String?, issued: Date, due: Date, total: String?, reference: String?) {
        self.sender = sender
        self.issued = issued
        self.due = due
        self.total = total
        self.reference = reference
    }
}
