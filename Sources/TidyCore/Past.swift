import Foundation

// TidyCore/Past.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct Past {
    public let label: String
    public let date: Date
    public let groups: [String: [Int]]
    public let withModel: Bool?
    public init(label: String, date: Date, groups: [String: [Int]], withModel: Bool?) {
        self.label = label
        self.date = date
        self.groups = groups
        self.withModel = withModel
    }
}
