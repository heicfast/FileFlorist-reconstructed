import SwiftUI
import UserNotifications
import QuickLookThumbnailing
import TidyCore

// Tidy/Notifier.swift — posts "Sorted 12 files" with the sorted file's thumbnail after background sorts

/// The macOS notification when new files have been sorted in the background.
/// Clicking it shows them in History.
enum Notifier {

    /// Tell the user what got sorted while they weren't looking.
    /// Evidence: the run's copy of this closure (0x1001ee1d4 in Tidy/Notifier,
    /// the one sortArrivals hands its entries to) — `guard` on the count: one
    /// entry titles "Sorted 1 file" ("Sorted 1" 0x1001ee390 + " file"
    /// 0x1001ee380), otherwise "Sorted " + count.description (0x1001ee440) +
    /// " files" (0x1001ee458); the body is from.lastPathComponent (field 3,
    /// +0x1c, 0x1001ee49c) + " → " (U+2192 between spaces, 0x1001ee4ac) +
    /// to.lastPathComponent (field 4, +0x20, 0x1001ee4c4), then ", and " +
    /// (count - 1).description + " more" when the count is above one
    /// (0x1001ee4ec-0x1001ee55c); setTitle: 0x1001ee490, setBody:
    /// 0x1001ee58c; no sound and no per-call authorization request. The
    /// attachment is the sorted file's Quick Look thumbnail:
    /// QLThumbnailGenerator.Request(fileAtURL: to, size: 160 × 160, scale: 2,
    /// representationTypes: .all) (initWithFileAtURL:size:scale:representationTypes:
    /// 0x1001ee5d0: 0x4064000000000000, d2 = 2.0, w3 = 4), generateBestRepresentation
    /// (for:completionHandler:) awaited
    /// (0x1001ee6e8), NSBitmapImageRep(cgImage:) (0x1001ee7c8) →
    /// representation(using: .png, properties: [:]) (0x1001ee844, type 4) →
    /// Data.write(to:) under FileManager.default.temporaryDirectory (0x1001ee8b4)
    /// as UUID().uuidString + ".png" (0x1001ee924-0x1001ee984) →
    /// UNNotificationAttachment(identifier: UUID().uuidString, url:, options:
    /// nil) (0x1001eea24); the request's identifier is a fresh UUID
    /// (requestWithIdentifier:content:trigger: 0x1001eead8, trigger nil),
    /// setAttachments: (0x1001eec80), addNotificationRequest:withCompletionHandler:
    /// (0x1001eebc4).
    static func tidied(_ entries: [TidyCore.HistoryEntry]) async {
        guard let first = entries.first else { return }
        let content = UNMutableNotificationContent()
        content.title = entries.count == 1 ? "Sorted 1 file" : "Sorted \(entries.count) files"
        var body = "\(first.from.lastPathComponent) → \(first.to.lastPathComponent)"
        if entries.count > 1 {
            body += ", and \(entries.count - 1) more"
        }
        content.body = body
        if let image = await thumbnail(of: first.to)?.cgImage {
            let rep = NSBitmapImageRep(cgImage: image)
            if let data = rep.representation(using: .png, properties: [:]) {
                let file = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString + ".png")
                if (try? data.write(to: file)) != nil,
                   let attachment = try? UNNotificationAttachment(identifier: UUID().uuidString, url: file, options: nil) {
                    content.attachments = [attachment]
                }
            }
        }
        let request = UNNotificationRequest(identifier: UUID().uuidString,
                                            content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }

    /// The sorted file's Quick Look thumbnail, as the notification shows it.
    private static func thumbnail(of url: URL) async -> QLThumbnailRepresentation? {
        let request = QLThumbnailGenerator.Request(fileAtURL: url, size: CGSize(width: 160, height: 160),
                                                   scale: 2, representationTypes: .all)
        return await withCheckedContinuation { continuation in
            QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { thumbnail, _ in
                continuation.resume(returning: thumbnail)
            }
        }
    }

    /// Take the notification back (the user clicked it: History is already showing).
    static func seen(_ identifier: String) {
        UNUserNotificationCenter.current()
            .removeDeliveredNotifications(withIdentifiers: [identifier])
    }
}
