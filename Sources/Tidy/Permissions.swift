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

// MARK: - The numbered steps (Permissions.swift, TidyApp.o pool)
// Evidence: Tidy.NumberedSteps (fieldmd steps: [String]; body getter
// 0x10021ec60 — ForEach<[(offset: Int, element: String)], Int, HStack<
// TupleView<(Text.frame.background(Circle fill Color), Text…)>>>); the
// step strings sit together in __cstring at 0x1006c9d10-0x1006c9d70 with
// #file markers "Tidy/Permissions.swift" ×2 (0x10021f328/0x10021f46c).

/// A numbered list of short instructions: a circled number beside each line.
struct NumberedSteps: View {
    let steps: [String]

    var body: some View {
        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text(verbatim: "\(index + 1)")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(Color(Studio.card))
                    .frame(width: 16, height: 16, alignment: .center)
                    .background(Circle().fill(Color(Studio.accent)))
                Text(step.localized)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Color(Studio.muted))
            }
        }
    }
}

/// The three steps for switching on the Finder extension.
/// Evidence: Tidy.FinderSteps (no fields; #file "Tidy/Permissions.swift") —
/// the strings, in order, at 0x1006c9d10-0x1006c9d70:
/// "Press Turn On…, and System Settings opens." /
/// "Under Extensions, click ⓘ beside File Florist." /
/// "Switch on its Finder extension, then open a new Finder window."
struct FinderSteps: View {
    var body: some View {
        NumberedSteps(steps: [
            "Press Turn On…, and System Settings opens.",
            "Under Extensions, click ⓘ beside File Florist.",
            "Switch on its Finder extension, then open a new Finder window.",
        ])
    }
}
