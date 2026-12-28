// stub module Intents (local typecheck harness only — never shipped)
// Surface from the original binaries' bound symbols:
//   INFocusStatusCenter.default (.authorizationStatus, .focusStatus.isFocused,
//   .requestAuthorization), INFocusStatusAuthorizationStatus (.authorized)
@_exported import Foundation

public enum INFocusStatusAuthorizationStatus: Int {
    case notDetermined = 0
    case restricted
    case denied
    case authorized
}

public class INFocusStatus {
    public var isFocused: Bool { false }
    public init() {}
}

public class INFocusStatusCenter {
    public static let `default` = INFocusStatusCenter()
    public var authorizationStatus: INFocusStatusAuthorizationStatus { .notDetermined }
    public var focusStatus: INFocusStatus { INFocusStatus() }
    public func requestAuthorization(_ completion: @escaping (INFocusStatusAuthorizationStatus) -> Void) {
        completion(.notDetermined)
    }
}
