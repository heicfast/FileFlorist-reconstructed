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

/// The card a paper opens into: who it's from, its numbers, and when it runs out.
struct DetailsCard: View {
    let url: URL
    @Environment(AppModel.self) private var _model
    @State private var __details: KeyDetails?
    @State private var __reminded: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            CapsLabel(text: "Details", color: Color(Studio.serif))
            if let details = __details {
                row("Vendor", details.vendor)
                row("Number", details.number)
                row("Amount", details.amount)
                row("Dated", details.date?.formatted(date: .abbreviated, time: .omitted))
                row("Due", details.due?.formatted(date: .abbreviated, time: .omitted))
                row("Runs out", details.expires?.formatted(date: .abbreviated, time: .omitted))
            }
            if let reminded = __reminded {
                Text(reminded)
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            } else {
                Button("Remind Me") { remind() }
                    .help("Bills to pay and papers to renew, added to Reminders on the right day.")
            }
        }
        .task(id: url) {
            guard __details == nil else { return }
            __details = await _model.details(for: url)
        }
    }

    /// One line of the card: a label and what the paper said, if it said anything.
    private func row(_ label: String, _ value: String?) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value ?? "—").textSelection(.enabled)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func remind() {
        guard let details = __details, let (title, date) = Reminders.title(for: details, file: url) else { return }
        let when = date.formatted(date: .abbreviated, time: .omitted)
        __reminded = "In Reminders for \(when)"
        Task {
            do {
                try await Reminders.add(title, on: date, file: url)
                __reminded = "Added to Reminders: “\(title)” in Reminders, on \(when)"
            } catch let problem as Reminders.Problem {
                __reminded = problem.errorDescription
            } catch {
                __reminded = "File Florist couldn’t add the reminder: \(error.localizedDescription)"
            }
        }
    }
}
