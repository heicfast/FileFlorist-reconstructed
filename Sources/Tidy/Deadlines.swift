import SwiftUI
import TidyCore

// Tidy/Deadlines.swift — bills to pay and papers to renew, added to Reminders on the right day

/// The "coming up" side of things: what deserves a reminder, and adding it to Reminders.
enum Deadlines {

    /// Remind the user about one coming bill or renewal.
    ///
    /// Returns the line to show beside the row. `testing` says what *would*
    /// happen, so the tour and previews can show it without touching Reminders.
    static func remind(_ row: Insight.Row, kind: InsightKind, date: Date, testing: Bool) async -> String {
        let title = row.title
        // Bills are remembered for the day they're due; trips for the day before.
        let day = kind == .trips ? Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date : date
        let when = day.formatted(date: .abbreviated, time: .omitted)

        guard !testing else { return "Would remind you: “\(title)”, on \(when)" }
        do {
            try await Reminders.add(title, on: day, file: row.files.first ?? url)
            return "Added to Reminders: “\(title)” in Reminders, on \(when)"
        } catch let problem as Reminders.Problem {
            return problem.errorDescription ?? problem.localizedDescription
        } catch {
            return "File Florist couldn’t add the reminder: \(error.localizedDescription)"
        }
    }

    /// The fallback file when a row lists none of its own.
    private static let url = URL(fileURLWithPath: "/")
}
