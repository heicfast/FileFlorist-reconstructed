import Sparkle
import SwiftUI

// Tidy/Updates.swift — the Sparkle updater, started once, with its feed set.
// Evidence: fieldmd Updates{controller: SPUStandardUpdaterController, rehearsal:
// RehearsalFeed?} + static shared; RehearsalFeed is an @objc NSObject with
// feedURLString(for: SPUUpdater) -> String? (SPUUpdaterDelegate's optional
// feed URL method), url: String field, init(String) and an @objc init();
// CheckForUpdatesButton{__canCheck: LazyState<Bool>} with body closure #2
// (Bool) -> () and a MainActor closure #1 (checkForUpdates then canCheck update).

/// Where the app's updates are read from: appcast URL + the file to fall back to.
final class RehearsalFeed: NSObject, SPUUpdaterDelegate {
    /// The appcast the updater reads.
    let url: String

    init(_ url: String) {
        self.url = url
        super.init()
    }

    // Evidence (session 35): the binary carries only
    // @_objc Tidy.RehearsalFeed.init() at 0x10031d520, which is the
    // compiler's _swift_stdlib_reportUnimplementedInitializer trap for the
    // required init() a designated init(_:) leaves unimplemented — so the
    // original writes no init() of its own.

    /// The feed the updater should use, as a string.
    func feedURLString(for updater: SPUUpdater) -> String? {
        url
    }
}

/// The updater itself: one controller, started when the app is.
final class Updates {
    /// Sparkle's controller, holding the updater and its standard UI.
    let controller: SPUStandardUpdaterController
    /// The feed the updater reads from. Evidence (session 35): the FieldRecord
    /// is a `let` (flags 0x0) and the one-time initialisation of `shared`
    /// (0x10031ce30) stores nil into it (xzr, 0x10031ce50) before the
    /// controller is made with startingUpdater: 1 and nil delegates
    /// (0x10031ce58-0x10031ce70); nothing reassigns it, so it stays nil and
    /// Sparkle's own feed URL is used. A class `let` optional has no implicit
    /// nil on the SDK (CI 52495037892: "'self.rehearsal' not initialized").
    /// The default is the right spelling, not an assignment in init(): in
    /// the one-time initialisation of shared (0x10031ce30) the nil store into
    /// rehearsal (offset 0x18) is `str xzr, [x0, #0x18]` at 0x10031ce50 —
    /// BEFORE the controller is made (alloc 0x10031ce5c, initWithStartingUpdater:
    /// 1 at 0x10031ce6c); the store at 0x10031ce70 is the controller
    /// (`str x0, [x19, #0x10]`, offset 0x10). Defaults are stored before the
    /// init body runs; a `rehearsal = nil` line would sit after the controller
    /// store. (Two sessions read 0x10031ce70 as rehearsal; with the default
    /// already on the declaration it is "immutable value may only be
    /// initialized once" — the local DI pass, merged tree 4bedd94.)
    private let rehearsal: RehearsalFeed? = nil

    /// The one updater the app runs.
    static let shared = Updates()

    init() {
        controller = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }

    /// The Sparkle updater itself.
    var updater: SPUUpdater { controller.updater }
}

/// The menu item that checks for updates, enabled only when Sparkle is idle.
struct CheckForUpdatesButton: View {
    @State private var canCheck = true

    var body: some View {
        Button("Check for Updates…") {
            Updates.shared.controller.checkForUpdates(nil)
        }
        .disabled(!canCheck)
        .task {
            canCheck = Updates.shared.updater.canCheckForUpdates
        }
    }
}
