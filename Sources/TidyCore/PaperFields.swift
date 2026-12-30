import Foundation

// TidyCore/PaperFields.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct PaperFields {
    var sender: String?
    var issued: Date
    var due: Date
    var total: String?
    var reference: String?
    init(sender: String?, issued: Date, due: Date, total: String?, reference: String?) {
        self.sender = sender
        self.issued = issued
        self.due = due
        self.total = total
        self.reference = reference
    }
}
