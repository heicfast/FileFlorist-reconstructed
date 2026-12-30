import SwiftUI
import EventKit
import TidyCore

// Tidy/Paperwork.swift — a document's key details, with a "remind me" button that writes to Reminders

/// Reminders access: adding a reminder needs permission, and a list to add to.
enum Reminders {
    enum Problem: LocalizedError, Equatable {
        case notAllowed
        case noList

        var errorDescription: String? {
            switch self {
            case .notAllowed:
                "File Florist isn't allowed to add reminders. Turn it on in System Settings › Privacy & Security › Reminders."
            case .noList:
                "There's no Reminders list to add it to."
            }
        }
    }

    /// The reminder a document calls for — its title, and the day it comes due — if it has one.
    static func title(for details: KeyDetails, file: URL) -> (String, Date)? {
        let who = details.vendor ?? file.deletingPathExtension().lastPathComponent
        if let due = details.due, due > Date.now {
            var title = "Pay " + who
            if let amount = details.amount {
                MainActor.assumeIsolated {
                    title.append(", ")
                    title.append(amount)
                }
            }
            return (title, due)
        }
        if let expires = details.expires, expires > Date.now {
            let title = "Renew " + who + " (runs out " + expires.formatted(date: .abbreviated, time: .omitted) + ")"
            let remind = Calendar.current.date(byAdding: .month, value: -1, to: expires, wrappingComponents: false) ?? expires
            return (title, max(remind, Date.now))
        }
        return nil
    }

    /// Add the reminder; throws if Reminders says no.
    @MainActor static func add(_ title: String, on date: Date, file: URL) async throws {
        let store = EKEventStore()
        let granted = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Bool, Error>) in
            store.requestFullAccessToReminders { granted, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume(returning: granted) }
            }
        }
        guard granted else { throw Problem.notAllowed }
        guard let calendar = store.defaultCalendarForNewReminders() else { throw Problem.noList }

        let reminder = EKReminder(eventStore: store)
        reminder.calendar = calendar
        reminder.title = title
        reminder.url = file
        reminder.notes = file.path
        var parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        parts.hour = 9
        reminder.dueDateComponents = parts
        if let when = Calendar.current.date(from: parts) {
            reminder.addAlarm(EKAlarm(absoluteDate: when))
        }
        try store.save(reminder, commit: true)
    }
}


