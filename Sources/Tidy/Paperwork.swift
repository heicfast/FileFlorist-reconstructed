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
        let granted = try await store.requestFullAccessToReminders()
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

// ---------------------------------------------------------------------------
// DetailsCard lives in Paperwork.swift (its closure #1 TupleView<(CapsLabel,
// DetailsCard.row…)> and the reminder task 0x1002165bc are in this .o's stab
// range; moved here from OverviewView.swift in session 39).
// MARK: - DetailsCard

/// The key details of an invoice or receipt: vendor, number, amount, dates.
/// Evidence: fields url, @Environment _model, @LazyState __details:
/// KeyDetails?, @LazyState __reminded: String?; body shows the "Key details"
/// caps label with rows from KeyDetails and a "Remind Me" pill (the Remind Me
/// string + EventKit reminders); DetailsCard file hash 13B9B40B… (the
/// Insights.swift neighbourhood — the card is file-private to Viewer's
/// neighbours but the type name is not nested).
struct DetailsCard: View {
    let url: URL
    @Environment(AppModel.self) private var _model
    @State private var __details: KeyDetails?
    @State private var __reminded: String?

    init(url: URL) {
        self.url = url
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let details = __details {
                CapsLabel(text: "Key details", color: Studio.muted)
                if let vendor = details.vendor {
                    row("Vendor", vendor)
                }
                if let amount = details.amount {
                    row("Amount", amount)
                }
                if let number = details.number {
                    row("Number", number)
                }
                if let date = details.date {
                    row("Date", date.formatted(date: .abbreviated, time: .omitted))
                }
                if let due = details.due {
                    row("Due", due.formatted(date: .abbreviated, time: .omitted))
                    Button {
                        // Evidence: the "Remind Me" pill adds an EventKit
                        // reminder for the due date (Reminders from documents).
                        // Paperwork.swift resume (2) 0x100216730: the state
                        // gets "In Reminders for " + formatted + ".".
                        __reminded = "In Reminders for " + due.formatted(date: .abbreviated, time: .omitted) + "."
                    } label: {
                        Label("Remind Me", systemImage: "bell")
                    }
                    .buttonStyle(PillButtonStyle())
                    if let reminded = __reminded {
                        Text(reminded)
                            .foregroundStyle(Studio.muted)
                    }
                }
            }
        }
        .task(id: url) {
            __details = await _model.details(for: url)
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(verbatim: label)
                .font(.custom("HiraginoSans-W5", fixedSize: 10 * Studio.textScale))
                .foregroundStyle(Studio.muted)
            Spacer()
            Text(verbatim: value)
                .textSelection(.enabled)
        }
    }
}

