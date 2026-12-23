import Foundation

// TidyCore/Cleanup.swift — what Clean Up offers: files you no longer need.
// Evidence: __swift5_fieldmd + demangled symbols (CleanupItem url/reason/size,
// id, explanation; nested Reason installed/untouched/alike/large).

/// One file Clean Up suggests setting aside.
public struct CleanupItem: Equatable, Hashable, Identifiable, Sendable {
    public let url: URL
    public let reason: Reason
    public let size: Int64

    public init(url: URL, reason: Reason, size: Int64) {
        self.url = url
        self.reason = reason
        self.size = size
    }

    public var id: URL { url }

    /// Why this file is in the list, as the Clean Up pane says it.
    public var explanation: String {
        switch reason {
        case .installed(let app): "Left over from installing \(app)"
        case .untouched(let days): "Unopened for \(days) days"
        case .alike(let best): "A near copy of \(best)"
        case .large: "Taking up a lot of room"
        }
    }

    /// Why a file is being suggested.
    public enum Reason: Hashable, Sendable {
        case installed(app: String)
        case untouched(days: Int)
        case alike(best: String)
        case large
    }
}

/// The Clean Up pane itself.
public enum Cleanup { /* members from spec */ }
