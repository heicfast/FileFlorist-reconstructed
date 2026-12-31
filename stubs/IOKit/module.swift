// IOKit.ps stub (local typecheck harness only — never shipped; the
// directory name is the module name, as `import IOKit.ps` spells it — CI
// 53027565517: `import IOKit` alone does not bring the IOPS functions in).
// Only what AppModel.easyGoing reads: the power-source description
// (macOS answers a CFString such as "AC Power" / "Battery Power"; Linux has none,
// so the shim answers nil and easyGoing's last test is false).
import Foundation

public func IOPSGetProvidingPowerSourceType(_ snapshot: AnyObject?) -> Unmanaged<NSObject>? { nil }
