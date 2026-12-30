import Foundation

// TidyCore/SearchIndex.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (SQLite search index)

public final class SearchIndex: @unchecked Sendable {
    var queue: DispatchQueue
    var open: Bool

    public init(queue: DispatchQueue = .init(label: "tidy.search"), open: Bool = false) {
        self.queue = queue
        self.open = open
    }
}

enum SpotlightSearch {
    static func search(_ text: String) -> [SearchItem] { [] }
}
