// TidyCore/SearchIndex.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (SQLite search index)
import Foundation

public final class SearchIndex: @unchecked Sendable {
    public var queue: DispatchQueue
    public var open: Bool

    public init(queue: DispatchQueue = .init(label: "tidy.search"), open: Bool = false) {
        self.queue = queue
        self.open = open
    }
}


public enum SpotlightSearch {
    public static func search(_ text: String) -> [SearchItem] { [] }
}

