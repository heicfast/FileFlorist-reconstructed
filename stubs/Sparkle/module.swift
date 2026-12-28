// Sparkle stub (local typecheck harness only — never shipped).
// API surface from the original app bundle's Sparkle.framework headers (Versions/B/Headers).
import Foundation
#if !canImport(ObjectiveC)
// Linux harness: SPU delegate is a plain protocol here (never shipped)
#endif

open class SPUUpdater: NSObject {
    open var canCheckForUpdates: Bool { false }
    open var automaticallyChecksForUpdates: Bool {
        get { false }
        set { }
    }
    open func checkForUpdates() {}
    open func checkForUpdatesInBackground() {}
    open var sessionInProgress: Bool { false }
}

public protocol SPUUpdaterDelegate: AnyObject {
    func feedURLString(for updater: SPUUpdater) -> String?
}

open class SPUStandardUpdaterController: NSObject {
    public init(startingUpdater: Bool, updaterDelegate: (any SPUUpdaterDelegate)?, userDriverDelegate: AnyObject?) {}
    public convenience init(updaterDelegate: (any SPUUpdaterDelegate)?, userDriverDelegate: AnyObject?) {
        self.init(startingUpdater: true, updaterDelegate: updaterDelegate, userDriverDelegate: nil)
    }
    open var updater: SPUUpdater { SPUUpdater() }
    open func startUpdater() {}
    open func checkForUpdates(_ sender: Any?) {}
    open func checkForUpdatesInBackground(_ sender: Any?) {}
}
