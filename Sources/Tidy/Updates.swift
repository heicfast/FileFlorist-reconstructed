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
    var url: String

    init(_ url: String) {
        self.url = url
        super.init()
    }

    override required init() {
        self.url = ""
        super.init()
    }

    /// The feed the updater should use, as a string.
    func feedURLString(for updater: SPUUpdater) -> String? {
        url
    }
}

/// The updater itself: one controller, one feed, started when the app is.
final class Updates {
    /// Sparkle's controller, holding the updater and its standard UI.
    let controller: SPUStandardUpdaterController
    /// The feed the updater reads from.
    private var rehearsal: RehearsalFeed?

    /// The one updater the app runs.
    static let shared = Updates()

    init() {
        controller = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }

    /// Point the updater at its feed.
    func use(_ feed: String) {
        guard rehearsal?.url != feed else { return }
        rehearsal = RehearsalFeed(feed)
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
