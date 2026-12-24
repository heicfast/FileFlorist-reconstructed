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
        let seconds = Double(duration.components.seconds)
        lock.lock()
        if totals[name] == nil { order.append(name) }
        let held = totals[name] ?? (seconds: 0, count: 0)
        totals[name] = (seconds: held.seconds + seconds, count: held.count + 1)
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
            String(format: "%@ — %.2fs (%d)", name, seconds, count)
        }
        .joined(separator: "\n")
    }

    /// Forget every time taken so far.
    public func reset() {
        lock.lock()
        totals.removeAll()
        order.removeAll()
        lock.unlock()
    }

    /// Time one piece of async work, if times are being taken.
    public static func time<A>(_ name: String, _ work: () async throws -> A) async throws -> A {
        guard on else { return try await work() }
        let clock = ContinuousClock()
        let start = clock.now
        defer { shared.add(name, clock.now - start) }
        return try await work()
    }
}
