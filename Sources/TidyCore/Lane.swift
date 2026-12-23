// TidyCore/Lane.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (concurrency lane accounting)
import Foundation

public final class Lane: @unchecked Sendable {
    public var free: Int
    public var waiting: [String]

    public init(free: Int = 0, waiting: [String] = []) {
        self.free = free
        self.waiting = waiting
    }
}
