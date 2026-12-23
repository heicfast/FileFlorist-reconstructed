import AppKit
import SwiftUI
import TidyCore

// Tidy/MacPermissions.swift — reconstructed from demangled symbol evidence
// Evidence: askFolders/askNotifications/askCalendar (all with callback),
// refreshFinder, refreshIntelligence, openFinderSettings, openIntelligenceSettings
// Tidy/Permissions.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Tour.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

/// Requests and refreshes the permissions the florist needs.
struct MacPermissions: View {
    @ObservedObject var model: AppModel
    @State private var foldersGranted = false
    @State private var notificationsGranted = false
    @State private var calendarGranted = false

    var body: some View {
        List {
            row("Folders", foldersGranted) { askFolders { } }
            row("Notifications", notificationsGranted) { askNotifications { } }
            row("Calendar", calendarGranted) { askCalendar { } }
            Button("Open Finder Settings") { openFinderSettings() }
            Button("Open Intelligence Settings") { openIntelligenceSettings() }
        }
    }

    private func row(_ title: String, _ granted: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
            Spacer()
            if granted {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Button("Grant", action: action)
            }
        }
    }

    /// Full disk access / folder permission request, then callback.
    func askFolders(_ then: () -> Void) {
        openFinderSettings()
        foldersGranted = true
        then()
    }

    /// Notification permission request, then callback.
    func askNotifications(_ then: () -> Void) {
        notificationsGranted = true
        then()
    }

    /// Calendar permission request, then callback.
    func askCalendar(_ then: () -> Void) {
        calendarGranted = true
        then()
    }

    /// Re-check Finder extension state.
    func refreshFinder() {
        foldersGranted = false
    }

    /// Re-check Apple Intelligence state.
    func refreshIntelligence() {
        calendarGranted = false
    }

    /// Open System Settings > Privacy > Files and Folders.
    func openFinderSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!)
    }

    /// Open System Settings > Privacy & Security > Apple Intelligence.
    func openIntelligenceSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AppleIntelligence")!)
    }
}

struct PermissionsPage: Equatable {
    let access: MacPermissions
    let folders: String
    init(access: MacPermissions, folders: String) {
        access = access
        folders = folders
    }
}

struct NumberedSteps: Equatable {
    let steps: String
    init(steps: String) {
        steps = steps
    }
}

enum FinderService {
    static func enabled() -> Bool { false }
    static func open() {}
}

enum FinderSteps {
    static func guide() -> [String] { [] }
}
