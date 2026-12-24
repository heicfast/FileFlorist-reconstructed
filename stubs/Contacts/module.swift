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
    public init(keysToFetch keys: [String]) {}
}
