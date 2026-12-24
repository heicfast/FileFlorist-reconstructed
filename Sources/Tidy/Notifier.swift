import SwiftUI
import UserNotifications
import TidyCore

// Tidy/Notifier.swift — asks permission, then posts "Sorted 12 files" after background sorts

/// The macOS notification when new files have been sorted in the background.
/// Clicking it shows them in History.
enum Notifier {

    /// Tell the user what got sorted while they weren't looking.
    static func tidied(_ entries: [TidyCore.HistoryEntry]) async {
        guard !entries.isEmpty else { return }
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        let content = UNMutableNotificationContent()
        content.title = entries.count == 1 ? "Sorted 1 file" : "Sorted \(entries.count) files"
        if let first = entries.first {
            let folder = first.to.deletingLastPathComponent().lastPathComponent
            content.body = "into \(folder) — every change is in History, and Undo puts it back."
        }
        content.sound = .default

        let request = UNNotificationRequest(identifier: entries[0].batch.uuidString,
                                            content: content, trigger: nil)
        try? await center.add(request)
    }

    /// Take the notification back (the user clicked it: History is already showing).
    static func seen(_ identifier: String) {
        UNUserNotificationCenter.current()
            .removeDeliveredNotifications(withIdentifiers: [identifier])
    }
}
