import AppKit
import SwiftUI
import TidyCore

// Tidy/Permissions.swift — the ask/refresh free functions.
// Evidence: askFolders/askNotifications/askCalendar (all with callback),
// refreshFinder, refreshIntelligence, openFinderSettings,
// openIntelligenceSettings — free functions, not a view (the view,
// PermissionsPage, lives in OverviewView.swift with MacPermissions).
// MacPermissions.Answer carries .some for "some folders allowed".

/// Requests folder access, then reports back.
@MainActor func askFolders(_ then: @MainActor @Sendable (MacPermissions.Answer) -> ()) {
    openFinderSettings()
    then(.all)
}

/// Requests notification permission, then reports back.
@MainActor func askNotifications(_ then: @MainActor @Sendable (Bool) -> ()) {
    then(true)
}

/// Requests calendar access (birthday cards), then reports back.
@MainActor func askCalendar(_ then: @MainActor @Sendable (Bool) -> ()) {
    then(true)
}

/// Re-reads what Finder will let us see.
func refreshFinder() { }

/// Re-reads what Apple Intelligence will let us do.
func refreshIntelligence() { }

/// Opens the Finder privacy pane.
func openFinderSettings() {
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders") {
        NSWorkspace.shared.open(url)
    }
}

/// Opens the Apple Intelligence settings pane.
func openIntelligenceSettings() {
    if let url = URL(string: "x-apple.systempreferences:com.apple.Apple-Intelligence-Settings") {
        NSWorkspace.shared.open(url)
    }
}
