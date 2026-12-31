// IOKit stub (local typecheck harness only — never shipped).
// Only what AppModel.easyGoing reads: the power-source description
// (macOS answers a CFString such as "AC Power" / "Battery Power"; Linux has none,
// so the shim answers nil and easyGoing's last test is false).
import Foundation

public func IOPSGetProvidingPowerSourceType() -> Unmanaged<NSObject>? { nil }
