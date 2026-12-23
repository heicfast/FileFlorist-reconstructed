// TidyCore/Past.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Past: Codable, Equatable, Sendable {
    public let label: String
    public let date: Date
    public let groups: SDySSSaySiGG
    public let withModel: Bool?
    public init(label: String, date: Date, groups: SDySSSaySiGG, withModel: Bool?) {
        self.label = label
        self.date = date
        self.groups = groups
        self.withModel = withModel
    }
}
