// TidyCore/ModelHealth.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (Apple Intelligence readiness)
import Foundation

public final class ModelHealth: @unchecked Sendable {
    public var ready: Bool
    public var status: String
    public var lastChecked: Date?

    public init(ready: Bool = false, status: String = "unknown", lastChecked: Date? = nil) {
        self.ready = ready
        self.status = status
        self.lastChecked = lastChecked
    }
}
