// stub module UserNotifications (local typecheck harness only — never shipped)
@_exported import Foundation

public class UNUserNotificationCenter {
    public static func current() -> UNUserNotificationCenter { UNUserNotificationCenter() }
    public func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool { false }
    public func add(_ request: UNNotificationRequest) async throws {}
    public func removeDeliveredNotifications(withIdentifiers identifiers: [String]) {}
    public func removeAllDeliveredNotifications() {}
    public func getNotificationSettings() async -> UNNotificationSettings { UNNotificationSettings() }
    public var delegate: (any UNUserNotificationCenterDelegate)? { get { nil } set { } }
}

public protocol UNUserNotificationCenterDelegate {}

public struct UNAuthorizationOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let alert = UNAuthorizationOptions(rawValue: 1)
    public static let sound = UNAuthorizationOptions(rawValue: 2)
    public static let badge = UNAuthorizationOptions(rawValue: 4)
    public static let provisional = UNAuthorizationOptions(rawValue: 8)
}

public class UNMutableNotificationContent: UNNotificationContent {
    public override init() {}
    public override var title: String { get { "" } set { } }
    public var subtitle: String { get { "" } set { } }
    public override var body: String { get { "" } set { } }
    public var sound: UNNotificationSound? { get { nil } set { } }
    public var threadIdentifier: String { get { "" } set { } }
    public var categoryIdentifier: String { get { "" } set { } }
    public var userInfo: [AnyHashable: Any] { get { [:] } set { } }
    public var attachments: [UNNotificationAttachment] { get { [] } set { } }
}

/// SDK shape: a notification's attached media (identifier, a file URL, options).
public class UNNotificationAttachment {
    public init(identifier: String, url: URL, options: [AnyHashable: Any]?) throws {}
}

public class UNNotificationContent {
    public init() {}
    public var title: String { "" }
    public var body: String { "" }
}

public struct UNNotificationSound {
    public static let `default` = UNNotificationSound()
    public static func defaultCriticalSound(withAudioVolume volume: Double) -> UNNotificationSound { UNNotificationSound() }
    public init() {}
}

public class UNNotificationRequest {
    public class func request(identifier: String, content: UNNotificationContent,
                              trigger: UNNotificationTrigger?) -> UNNotificationRequest {
        UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }
    public init(identifier: String, content: UNNotificationContent, trigger: UNNotificationTrigger?) {}
}

public class UNNotificationTrigger {}
public class UNTimeIntervalNotificationTrigger: UNNotificationTrigger {
    public init(timeInterval: TimeInterval, repeats: Bool) {}
}

public class UNNotificationSettings {
    public var authorizationStatus: UNAuthorizationStatus { .notDetermined }
}

public enum UNAuthorizationStatus: Int {
    case notDetermined = 0
    case denied
    case authorized
    case provisional
    case ephemeral
}
