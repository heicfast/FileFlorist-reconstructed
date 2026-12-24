import SwiftUI
import EventKit
import Contacts
import TidyCore

// Tidy/PersonalContext.swift — the events and birthdays around an occasion, from Calendar and Contacts

/// What the personal side of things looks like while sorting: the calendar events
/// in flight, and the birthdays Contacts knows about.
enum PersonalContext {

    struct Snapshot: Equatable, Sendable {
        var events: [TidyCore.CalendarEvent] = []
        var birthdays: [TidyCore.Birthday] = []
    }

    /// Ask for Calendar (and Contacts) access. Calendar is what naming needs;
    /// Contacts only sweetens it with birthdays. False if the calendar says no.
    static func requestAccess() async -> Bool {
        let store = EKEventStore()
        guard (try? await store.requestFullAccessToEvents()) ?? false else { return false }
        _ = try? await CNContactStore().requestAccess(for: .contacts)
        return true
    }

    /// Load the events and birthdays around the given occasions.
    static func load(around occasions: [Occasion]) async -> Snapshot {
        await Task.detached(priority: .utility) { () -> Snapshot in
            var snapshot = Snapshot()
            guard !occasions.isEmpty else { return snapshot }

            // The events that overlap any of the occasions, from their first start to their last end.
            let start = occasions.map(\.start).min() ?? .now
            let end = occasions.map(\.end).max() ?? start
            let store = EKEventStore()
            let span = store.predicateForEvents(withStart: start, end: end, calendars: nil)
            snapshot.events = store.events(matching: span).map { event in
                CalendarEvent(title: event.title ?? "", start: event.startDate,
                              end: event.endDate, allDay: event.isAllDay)
            }

            // The birthdays Contacts knows, so occasion names can mention whose they are.
            let contacts = CNContactStore()
            guard (try? await contacts.requestAccess(for: .contacts)) ?? false else { return snapshot }
            let request = CNContactFetchRequest(keysToFetch: [CNContactGivenNameKey,
                                                               CNContactFamilyNameKey,
                                                               CNContactBirthdayKey])
            try? contacts.enumerateContacts(with: request) { contact, stop in
                guard let birthday = contact.birthday,
                      let month = birthday.month, let day = birthday.day else { return }
                let name = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
                snapshot.birthdays.append(TidyCore.Birthday(name: name, month: month, day: day))
            }
            return snapshot
        }.value
    }
}


// MARK: - Licence and Pro (moved from the original PersonalContext.o home)


struct StoreLicence: Equatable {
    let key: String
    let instance: String
    let product: String?
    let name: String?
    let email: String?
    let activated: Date
    let checked: Date
}

struct ProOffer: Equatable {
    let feature: Pro.Feature?
}

struct ProSheet: View {
    let offer: ProOffer
    init(offer: ProOffer) {
        self.offer = offer
    }
    var body: some View {
        VStack { }
    }
}

struct KeyPage: Equatable {
}

struct LicenceField: View {
    var body: some View {
        VStack { }
    }
}

struct ProPane: View {
    var body: some View {
        VStack { }
    }
}

enum LicenceProblem: String, CaseIterable {
    case notFound
    case turnedOff
    case tooManyMacs
    case offline
    case server
}

enum Access: String, CaseIterable {
    case licensed
    case unlicensed
}
