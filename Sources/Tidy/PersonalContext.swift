import SwiftUI
import AppKit
import EventKit
import Contacts
import TidyCore

// Tidy/PersonalContext.swift — the events and birthdays around an occasion, from
// Calendar and Contacts, and (per the original .o symbol map) the whole licence
// machinery: StoreLicence, LicenceServer, LicenceField, ProPane, ProSheet,
// ProOffer, LicenceProblem, BuyChoices.
// Evidence (session 10, disassembly + strings):
//   LicenceServer.post(_:_:) [String:String] → (Int, Data) via the Dodo server;
//   activate posts ["license_key": key, "name": macName] to licenses/activate,
//   maps 400/404 → notFound, 403 → turnedOff, 422 → tooManyMacs, other → server;
//   macName = sysctlbyname("hw.model"); Activation{ id, product{name}?,
//   customer{name?, email?} } decoded with JSONDecoder; validate/deactivate
//   post license_key_instance_id and read Answer{valid}.

/// What the personal side of things looks like while sorting: the calendar events
/// in flight, and the birthdays Contacts knows about.
enum PersonalContext {

    struct Snapshot: Equatable, Sendable {
        var events: [TidyCore.CalendarEvent] = []
        var birthdays: [TidyCore.Birthday] = []
    }

    /// Ask for Calendar and Contacts access; either one is enough.
    /// Evidence (session 40): requestAccess() 0x100228468 + resumes (1)–(7) —
    /// each request is the completion-handler form wrapped in a checked throwing
    /// continuation (requestFullAccessToEventsWithCompletion: 0x100228618,
    /// requestAccessForEntityType:completionHandler: 0x1002287b0) under `try?`;
    /// the (5) resume at 0x100228838 ORs the two Bool bytes (0x10022886c):
    /// `events || contacts`.
    static func requestAccess() async -> Bool {
        let events = (try? await EKEventStore().requestFullAccessToEvents()) ?? false
        let contacts = (try? await CNContactStore().requestAccess(for: .contacts)) ?? false
        return events || contacts
    }

    /// Load the events and birthdays around the given occasions.
    static func load(around occasions: [Occasion]) async -> Snapshot {
        await Task.detached(priority: .utility) { () async -> Snapshot in
            await gather(around: occasions)
        }.value
    }

    /// The events and birthdays themselves — kept apart from the detached hop
    /// so each line type-checks on its own.
    private static func gather(around occasions: [Occasion]) async -> Snapshot {
        var snapshot = Snapshot()
        guard !occasions.isEmpty else { return snapshot }

        // Both status flags are taken first (resume (1) 0x100227bb0 /
        // 0x100227bd0: authorizationStatus(for: .event) and (for: .contacts),
        // `cmp x0, #3` = .authorized) and each read is gated by its own. The
        // load never asks: the only requestAccessForEntityType calls in the
        // binary are inside requestAccess() (0x1002287b0, 0x1002289b0). Ours
        // asked for Contacts here, which put the system prompt up during the
        // drive and left the rebuilt's Calendar and Contacts row reading "Not
        // allowed. You can change that in System Settings." at stage 05
        // (run 53077475090) while the original's still said "Allow…".
        let eventsAllowed = EKEventStore.authorizationStatus(for: .event) == .authorized
        let contactsAllowed = CNContactStore.authorizationStatus(for: .contacts) == .authorized
        // The events that overlap any of the occasions, from their first start to their last end.
        let start = occasions.map(\.start).min() ?? .now
        let end = occasions.map(\.end).max() ?? start
        if eventsAllowed {
            let store = EKEventStore()
            let span = store.predicateForEvents(withStart: start, end: end, calendars: nil)
            snapshot.events = store.events(matching: span).map { event in
                CalendarEvent(title: event.title ?? "", start: event.startDate,
                              end: event.endDate, allDay: event.isAllDay)
            }
        }

        // The birthdays Contacts knows, so occasion names can mention whose they are.
        if contactsAllowed {
            let contacts = CNContactStore()
            let request = CNContactFetchRequest(keysToFetch: [CNContactGivenNameKey as NSString,
                                                               CNContactFamilyNameKey as NSString,
                                                               CNContactBirthdayKey as NSString])
            try? contacts.enumerateContacts(with: request) { contact, stop in
                guard let birthday = contact.birthday,
                      let month = birthday.month, let day = birthday.day,
                      month > 0, day > 0 else { return }
                let name = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
                snapshot.birthdays.append(TidyCore.Birthday(name: name, month: month, day: day))
            }
        }
        return snapshot
    }
}
