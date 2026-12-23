// TidyCore/Part.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Part: Codable, Equatable, Sendable {
    public let pages: SNySiG
    public let title: String
    public init(pages: SNySiG, title: String) {
        self.pages = pages
        self.title = title
    }
}
