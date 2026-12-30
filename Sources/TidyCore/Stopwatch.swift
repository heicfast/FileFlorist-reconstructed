import Foundation

// TidyCore/Stopwatch.swift — how long each part of a sort takes.
// Evidence: __swift5_fieldmd (lock, totals: [String: (seconds: Double, count: Int)],
// order) + demangled symbols (add/report/reset, static on, shared, time<A>).

/// A stopwatch for the parts of a sort, reported at the end of a run.
public final class Stopwatch: @unchecked Sendable {
    let lock = NSLock()
    var totals: [String: (seconds: Double, count: Int)] = [:]
    var order: [String] = []

    /// Whether times are being taken at all.
    public static var on = false

    /// The one stopwatch a run uses.
    public static let shared = Stopwatch()

    /// Note a span of time under a name.
    public func add(_ name: String, _ duration: Duration) {
        let seconds = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        lock.lock()
        if totals[name] == nil { order.append(name) }
        totals[name, default: (seconds: 0, count: 0)].seconds += seconds
        totals[name, default: (seconds: 0, count: 0)].count += 1
        lock.unlock()
    }

    /// The times taken, as one readable block.
    public func report() -> String {
        lock.lock()
        defer { lock.unlock() }
        let lines = order.compactMap { name -> (String, Double, Int)? in
            guard let total = totals[name] else { return nil }
            return (name, total.seconds, total.count)
        }
        .sorted { $0.1 > $1.1 }
        return lines.map { name, seconds, count in
            String(format: "  %-34@ %7.2f s in all  %4d×  %6.2f s each",
                   name, seconds, count, seconds / Double(max(count, 1)))
        }
        .joined(separator: "\n")
    }

    /// Forget every time taken so far.
    public func reset() {
        lock.lock()
        totals = [:]
        order = []
        lock.unlock()
    }

    /// Time one piece of async work, if times are being taken.
    public static func time<A>(_ name: String, _ work: () async throws -> A) async throws -> A {
        guard on else { return try await work() }
        let start = ContinuousClock.now
        defer { shared.add(name, start.duration(to: ContinuousClock.now)) }
        return try await work()
    }
}
