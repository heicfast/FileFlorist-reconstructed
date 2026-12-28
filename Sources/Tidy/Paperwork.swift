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
                "File Florist isn’t allowed to add reminders. Turn it on in System Settings › Privacy & Security › Reminders."
            case .noList:
                "There’s no Reminders list to add it to."
            }
        }
    }

    /// The reminder a document calls for — its title, and the day it comes due — if it has one.
    static func title(for details: KeyDetails, file: URL) -> (String, Date)? {
        guard let date = details.due ?? details.expires else { return nil }
        let who = details.vendor ?? file.deletingPathExtension().lastPathComponent
        return (who, date)
    }

    /// Add the reminder; throws if Reminders says no.
    static func add(_ title: String, on date: Date, file: URL) async throws {
        let store = EKEventStore()
        guard try await store.requestFullAccessToReminders() else { throw Problem.notAllowed }
        guard let list = store.defaultCalendarForNewReminders() else { throw Problem.noList }

        let reminder = EKReminder(eventStore: store)
        reminder.calendar = list
        reminder.title = title
        reminder.url = file
        reminder.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day], from: date)
        try store.save(reminder, commit: true)
    }
}


