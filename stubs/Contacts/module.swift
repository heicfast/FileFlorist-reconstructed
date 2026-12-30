// stub module Contacts (local typecheck harness only — never shipped)
@_exported import Foundation

public class CNContactStore {
    public init() {}
    public func requestAccess(for entityType: CNEntityType) async throws -> Bool { false }
    public func enumerateContacts(with request: CNContactFetchRequest,
                                  usingBlock block: (CNContact, UnsafeMutablePointer<ObjCBool>) -> Void) throws {}
}

public enum CNEntityType: Int { case contacts = 0 }

public class CNContact {
    public var givenName: String { "" }
    public var familyName: String { "" }
    public var birthday: DateComponents? { nil }
}

public let CNContactGivenNameKey = "givenName"
public let CNContactFamilyNameKey = "familyName"
public let CNContactBirthdayKey = "birthday"

public class CNContactFetchRequest {
    /// The real macOS API takes key descriptors; NSString and String keys
    /// both work at the call sites we reconstruct.
    public init(keysToFetch keys: [NSObject]) {}
}

/// SDK shape (session 40): MacPermissions reads the Contacts authorization status.
public enum CNAuthorizationStatus: Int {
    case notDetermined = 0
    case restricted
    case denied
    case authorized
}

extension CNContactStore {
    public class func authorizationStatus(for entityType: CNEntityType) -> CNAuthorizationStatus { .notDetermined }
}
