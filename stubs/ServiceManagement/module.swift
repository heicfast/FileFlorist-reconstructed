// stub module ServiceManagement (local typecheck harness only — never shipped)
// Surface from the original binary's bound symbols: _OBJC_CLASS_$_SMAppService
// with the selectors mainAppService, registerAndReturnError:,
// unregisterAndReturnError: and the class method openSystemSettingsLoginItems
// (objc_opt_self on the class at 0x100273160, then that selector).
@_exported import Foundation

public final class SMAppService {
    public enum Status: Int {
        case notRegistered = 0
        case enabled
        case requiresApproval
        case notFound
    }

    public static let mainAppService = SMAppService()
    public var status: Status { .notRegistered }
    public init() {}
    public func register() throws {}
    public func unregister() throws {}
    public static func openSystemSettingsLoginItems() {}
}
