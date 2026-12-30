// stub module EventKit (local typecheck harness only — never shipped)
// Surface from the original binary's imports: EKEventStore (requestFullAccessToEvents/
// requestFullAccessToReminders/predicates/events), EKReminder, EKEvent, EKCalendar.
@_exported import Foundation

public class EKEventStore {
    public init() {}
    public func requestFullAccessToEvents() async throws -> Bool { false }
    public func requestFullAccessToReminders() async throws -> Bool { false }
    public func requestFullAccessToReminders(_ completion: @escaping (Bool, Error?) -> Void) { completion(false, nil) }
    public func requestAccessToEvents() async throws -> Bool { false }
    public func defaultCalendarForNewReminders() -> EKCalendar? { nil }
    public var defaultCalendarForNewEvents: EKCalendar? { nil }
    public func predicateForEvents(withStart start: Date, end: Date, calendars: [EKCalendar]?) -> NSPredicate { NSPredicate(value: true) }
    public func events(matching predicate: NSPredicate) -> [EKEvent] { [] }
    public func save(_ event: EKEvent, span: EKSpan) throws {}
    public func save(_ reminder: EKReminder, commit: Bool) throws {}
    public func remove(_ reminder: EKReminder, commit: Bool) throws {}
}

public enum EKSpan: Int { case thisEvent = 0, futureEvents }

public class EKCalendar {}

public class EKEvent {
    public init() {}
    public var title: String? { get { nil } set { } }
    public var startDate: Date { get { .distantPast } set { } }
    public var endDate: Date { get { .distantPast } set { } }
    public var isAllDay: Bool { get { false } set { } }
    public var calendar: EKCalendar? { get { nil } set { } }
}

public class EKReminder {
    public init(eventStore: EKEventStore) {}
    public var calendar: EKCalendar? { get { nil } set { } }
    public var title: String? { get { nil } set { } }
    public var url: URL? { get { nil } set { } }
    public var dueDateComponents: DateComponents? { get { nil } set { } }
    public var completed: Bool { get { false } set { } }
    public var notes: String? { get { nil } set { } }
    public func addAlarm(_ alarm: EKAlarm) {}
}

public class EKAlarm {
    public init(absoluteDate: Date) {}
}
