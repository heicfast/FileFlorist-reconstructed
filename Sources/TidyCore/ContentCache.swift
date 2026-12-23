// TidyCore/ContentCache.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (file-content disk cache)
import Foundation

public final class ContentCache: @unchecked Sendable {
    public var store: URL?
    public var entries: [String: Date]
    public var loaded: Bool
    public var saving: Bool

    public init(store: URL? = nil, entries: [String: Date] = [:], loaded: Bool = false, saving: Bool = false) {
        self.store = store
        self.entries = entries
        self.loaded = loaded
        self.saving = saving
    }
}
