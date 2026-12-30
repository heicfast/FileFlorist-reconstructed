// stub module ServiceManagement (local typecheck harness only — never shipped)
// macOS shape. Surface from the original binary's objc selectors:
//   _OBJC_CLASS_$_SMAppService — +mainAppService (objc_opt_self on the class,
//   the Swift-visible spelling is `mainApp` after the SDK rename (run
//   52729212588: 'mainAppService' has been renamed to 'mainApp'),
//   0x100273160), -registerAndReturnError:, -unregisterAndReturnError:,
//   -status (-statusCode), +openSystemSettingsLoginItems.
// AppModel.init reads .status (.enabled → opensAtLogin, .requiresApproval →
// loginItemNeedsApproval); setOpensAtLogin registers/unregisters; the
// GeneralPane's "Open Login Items" button opens the pane.
@_exported import Foundation

open class SMAppService: NSObject {
    public static var mainApp: SMAppService { SMAppService() }
    public class func agent(plistName: String) -> SMAppService { SMAppService() }
    public class func daemon(plistName: String) -> SMAppService { SMAppService() }
    public class func loginItem(identifier: String) -> SMAppService { SMAppService() }
    public func register() throws {}
    public func unregister() throws {}
    public func unregister() async throws {}
    public var status: SMAppService.Status { .notRegistered }
    public class func openSystemSettingsLoginItems() {}

    public enum Status: Int, Sendable {
        case notRegistered = 0
        case enabled = 1
        case requiresApproval = 2
        case notFound = 3
    }
}
