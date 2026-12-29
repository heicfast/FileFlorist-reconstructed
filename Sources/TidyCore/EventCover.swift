import Foundation
import AppKit
import CoreGraphics
import UniformTypeIdentifiers

// TidyCore/EventCover.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata

// Moment: fields from field metadata
public struct Moment: Codable, Equatable, Sendable {
    public var taken: Foundation.Date?
    public var latitude: Double?
    public var longitude: Double?
    public var labels: [String]
    public var faces: Int
    public var text: String
}

public enum EventCover {
    /// The cover for an occasion folder: the photo as the folder's icon, and
    /// the note as its Finder comment. Evidence: 0x1003df670-0x1003df770.
    /// - `icon(from: photo, side: 512)` (d0 = 512.0, 0x1003df694; nil →
    ///   return false, 0x1003df6a4/0x1003df750).
    /// - `NSWorkspace.shared.setIcon(image, forFile: folder.path, options: [])`
    ///   (sharedWorkspace 0x1003df6b8, URL.path 0x1003df6d4 — self in x20 is
    ///   the `to:` URL — the retain 0x1003df6cc, setIcon:forFile:options: with
    ///   x4 = 0 at 0x1003df6fc); its Bool is the result (kept in x23 through
    ///   to the return).
    /// - `if let note, !note.isEmpty { FinderMarks.addComment(note, to: folder) }`
    ///   (nil word 0x1003df71c, the count 0x1003df720-0x1003df730, the
    ///   addComment specialization 0x1003df740; its Bool is dropped — x0 is
///   untouched after the call).
    public static func apply(to folder: URL, photo: URL, note: String?) -> Bool {
        guard let image = icon(from: photo, side: 512) else { return false }
        let set = NSWorkspace.shared.setIcon(image, forFile: folder.path, options: [])
        if let note, !note.isEmpty {
            _ = FinderMarks.addComment(note, to: folder)
        }
        return set
    }

    /// Take the cover off a folder. Evidence: 0x1003df770.
    /// `NSWorkspace.shared.setIcon(nil, forFile: url.path, options: [])` (x2 =
    /// 0 at 0x1003e7b8 — here 0x1003df7bc; options 0; Bool dropped), then
    /// `removexattr(url.path, "com.apple.metadata:kMDItemFinderComment", 0)`
    /// (the key at 0x1006d1430, the utf8CString bridge 0x1003df7e4, the call
    /// 0x1003df804) — the FinderMarks spelling of the same key.
    public static func remove(from url: URL) {
        _ = NSWorkspace.shared.setIcon(nil, forFile: url.path, options: [])
        _ = removexattr(url.path, "com.apple.metadata:kMDItemFinderComment", 0)
    }

    /// The icon of a photo at a given side, for a folder cover. Evidence:
    /// function signature specialization <Arg[2] = Dead> of static
    /// EventCover.icon(from: URL, side: CGFloat) -> NSImage? 0x1003e0d18 (the
    /// `side` argument is dead there; apply passes 512): CGImageSourceCreateWithURL
    /// 0x1003e0d94, a thumbnail option dictionary (kCGImageSourceThumbnailMaxPixelSize…,
    /// 0x1003e0e94) and CGImageSourceCreateThumbnailAtIndex 0x1003e0f24, a
    /// bitmap context (CGColorSpaceCreateWithName 0x1003e0f7c,
    /// CGBitmapContextCreate 0x1003e0fa4) and CGPath drawing. Body OPEN — nil
    /// is a placeholder (so apply returns false until it is decoded).
    public static func icon(from url: URL, side: CGFloat) -> NSImage? {
        nil
    }

    /// The note for an occasion's files: "3 photos and a video · Fri Dec 25,
    /// 2024, 10:05 AM", built by calendar. Evidence: 0x1003df81c-0x1003e0c14.
    /// - `count` (closure #1 0x1003e0c14): `number == 1 ? "a " + singular :
    ///   "\(number) " + plural` (cmp #1 0x1003e0c28, "a " 0x1003e0c30, the
    ///   Int description witness 0x1003e0c6c, " " 0x1003e0c78).
    /// - photos = the files whose `UTType(filenameExtension: pathExtension,
    ///   conformingTo: .data)` (0x1003dfd74 — not lowercased) conforms to one of
    ///   `BestShot.photoTypes` (the one-time init 0x1003e1e2c → the static at
    ///   0x100775e10, the loop 0x1003dfddc-0x1003dfdf4); videos = pathExtension.
    ///   lowercased in ["mov", "mp4", "m4v"] (0x1003dff58-0x1003dffd8).
    /// - `note = photos.isEmpty ? "" : count(photos.count, "photo", "photos")`
    ///   (0x1003e0120-0x1003e0160), then `if !videos.isEmpty { note += (note.
    ///   isEmpty ? "" : " and ") + count(videos.count, "video", "videos") }`
    ///   (" and " 0x1003e0184, the csel 0x1003e0194-0x1003e01a0).
    /// - `parts: [String]` starts empty and takes the capitalised note only
    ///   when it is non-empty: `note.prefix(1).uppercased() + note.dropFirst()`
    ///   (prefix 0x1003e024c, uppercased 0x1003e0254, dropFirst 0x1003e0274).
    /// - dates: `photos.compactMap { Capture.photo($0).taken ??
    ///   Capture.inName($0.deletingPathExtension().lastPathComponent) }.sorted()`
    ///   (0x1003e0324-0x1003e0588; the sort closure 0x1003e0cac), then
    ///   `if let first = dates.first, let last = dates.last` (0x1003e0598).
    /// - Two styles, each with the calendar set on it afterwards (the
    ///   Date.FormatStyle inits 0x1003e06d0/0x1003e0784 with the default
    ///   locale/timeZone/context, the calendar setter 0x1003e06fc/0x1003e07b0):
    ///   `day = Date.FormatStyle(date: .abbreviated, time: .omitted)`, `time =
    ///   Date.FormatStyle(date: .omitted, time: .shortened)`.
    /// - `weekday = first.formatted(.dateTime.weekday(.abbreviated))` (0x1003e085c;
    ///   .autoupdatingCurrent, not the parameter) is used only by the short
    ///   branch — released in the other two (0x1003e08d8, 0x1003e0944).
    /// - `calendar.isDate(first, inSameDayAs: last)` (0x1003e0880): same day →
    ///   `last.timeIntervalSince(first) < 120` (0x1003e0890-0x1003e08a4):
    ///   `weekday + " " + first.formatted(day) + ", " + first.formatted(time)`
    ///   (0x1003e08a8-0x1003e0a6c; " " 0x1003e0a14, ", " 0x1003e0a58), else
    ///   `first.formatted(time) + " – " + last.formatted(time)` (0x1003e0994-
    ///   0x1003e09d4, the en dash literal 0x1003e09c0); different days →
    ///   `first.formatted(day) + " to " + last.formatted(day)` (0x1003e08d8-
    ///   0x1003e0918, " to " 0x1003e090c). Each goes into `parts`.
    /// - `parts.joined(separator: " · ")` (0x1003e0b18, the middle dot
    ///   literal 0x1003e0b18; joined 0x1003e0b28).
    public static func note(for files: [URL], calendar: Calendar) -> String {
        let count = { (number: Int, singular: String, plural: String) in
            number == 1 ? "a " + singular : "\(number) " + plural
        }
        let photos = files.filter { url in
            guard let type = UTType(filenameExtension: url.pathExtension, conformingTo: .data) else { return false }
            return BestShot.photoTypes.contains { type.conforms(to: $0) }
        }
        let videos = files.filter { ["mov", "mp4", "m4v"].contains($0.pathExtension.lowercased()) }
        var note = photos.isEmpty ? "" : count(photos.count, "photo", "photos")
        if !videos.isEmpty {
            note += (note.isEmpty ? "" : " and ") + count(videos.count, "video", "videos")
        }
        var parts: [String] = []
        if !note.isEmpty {
            note = note.prefix(1).uppercased() + note.dropFirst()
            parts.append(note)
        }
        let dates = photos.compactMap { url in
            Capture.photo(url).taken ?? Capture.inName(url.deletingPathExtension().lastPathComponent)
        }.sorted()
        if let first = dates.first, let last = dates.last {
            var day = Date.FormatStyle(date: .abbreviated, time: .omitted)
            day.calendar = calendar
            var time = Date.FormatStyle(date: .omitted, time: .shortened)
            time.calendar = calendar
            let weekday = first.formatted(.dateTime.weekday(.abbreviated))
            if calendar.isDate(first, inSameDayAs: last) {
                if last.timeIntervalSince(first) < 120 {
                    parts.append(weekday + " " + first.formatted(day) + ", " + first.formatted(time))
                } else {
                    parts.append(first.formatted(time) + " – " + last.formatted(time))
                }
            } else {
                parts.append(first.formatted(day) + " to " + last.formatted(day))
            }
        }
        return parts.joined(separator: " · ")
    }
}
