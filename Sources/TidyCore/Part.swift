import Foundation

// TidyCore/Part.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct Part {
    public let pages: Set<Int>
    public let title: String
    public init(pages: Set<Int>, title: String) {
        self.pages = pages
        self.title = title
    }
}
