import Foundation
import AppKit
import CoreGraphics
import UniformTypeIdentifiers
import ImageIO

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

    /// The icon of a photo at a given side, for a folder cover: the photo
    /// framed in a white card that is tilted a little, with a five-petal
    /// rosette at its lower-right corner. Evidence: function signature
    /// specialization <Arg[2] = Dead> of static EventCover.icon(from: URL,
    /// side: CGFloat) -> NSImage? 0x1003e0d18-0x1003e1920.
    /// - `CGImageSourceCreateWithURL(url as CFURL, nil)` (0x1003e0d94; nil →
    ///   nil), thumbnail options `[kCGImageSourceCreateThumbnailFromImageAlways:
    ///   true, kCGImageSourceCreateThumbnailWithTransform: true,
    ///   kCGImageSourceThumbnailMaxPixelSize: Int(side * 1.2)]` (1.2 at
    ///   0x1003e0fc8, the Int conversion 0x1003e0e6c; keys 0x100753628/630/638)
    ///   → `CGImageSourceCreateThumbnailAtIndex(source, 0, options)` 0x1003e0f24.
    /// - sRGB space (CGColorSpaceCreateWithName 0x1003e0f7c) and
    ///   `CGBitmapContextCreate(nil, Int(side), Int(side), 8, 0, space,
    ///   premultipliedLast)` (0x1003e0fa4, bitmapInfo 1).
    /// - the tilt: translate(side/2, side/2) 0x1003e1010, rotate(-0.06)
    ///   0x1003e102c, translate(-side/2, -side/2) 0x1003e1040.
    /// - the card: shadow offset (-0.02, 0.05)·side, blur 0.13·side, gray 0 @
    ///   0.3 (0x1003e1044-0x1003e109c), fill gray 1 @ 1, `CGPath(roundedRect:
    ///   CGRect(x: 0.12·side, y: 0.13·side, width: 0.76·side, height: 0.76·side),
    ///   cornerWidth: 0.03·side, cornerHeight: 0.03·side, transform: nil)`
    ///   (0x1003e10cc-0x1003e1110), addPath + fillPath(using: .winding)
    ///   (0x1003e1150), shadow cleared (0x1003e1174).
    /// - the photo: `inner = frame.insetBy(dx: 0.035·side, dy: 0.035·side)`
    ///   (0x1003e11ac), saveGState, clip to the inner rounded path with
    ///   0.012·side corners (0x1003e1200-0x1003e1230), `scale = min(inner.width
    ///   / image.width, inner.height / image.height)` (0x1003e1250-0x1003e1294),
    ///   `interpolationQuality = .high` (`CGContextSetInterpolationQuality(ctx, 3)`
    ///   0x1003e12c0 — kCGInterpolationHigh is raw 3 in the SDK's CF_ENUM:
    ///   default 0, none 1, low 2, medium 4, high 3), `draw(image, in:
    ///   CGRect(x: inner.midX - scale·w/2, y: inner.midY - scale·h/2, …))`
    ///   (0x1003e1318), restoreGState.
    /// - the rosette: unit = 0.045·side, anchor (frame.maxX - 0.04·side,
    ///   frame.minY + 0.04·side) (0x1003e134c-0x1003e1390), shadow offset (0,
    ///   -0.006·side), blur 0.012·side, gray 0 @ 0.25 (0x1003e13c8-0x1003e13f4),
    ///   five unrolled petals at 90° + 72°·k, centre = anchor + (unit·cos, unit·sin)
    ///   ·0.9 (the folded cos/sin 0x1003e1420-0x1003e1754; the ring factor is
    ///   the exact 0.9, 0x3FECCCCCCCCCCCCD at 0x1003e1428), each iteration its
    ///   own `CGColorCreateSRGB(0.97, 0.78, 0.86, 1)` + SetFillColor + a
    ///   1.5·unit FillEllipseInRect (0x1003e14b0-0x1003e17a4 — the colour is made
    ///   inside the loop, not hoisted), then the shadow cleared and a centre
    ///   sRGB(0.78, 0.26, 0.42, 1) 0.7·unit wide (0x1003e17b8-0x1003e1840).
    /// - `CGBitmapContextCreateImage` (0x1003e1848; nil → nil) wrapped in
    ///   `NSImage(cgImage:size: (side, side))` (initWithCGImage:size:
    ///   0x1003e1870).
    public static func icon(from url: URL, side: CGFloat) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(side * 1.2)
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let pixels = Int(side)
        guard let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                                     bytesPerRow: 0, space: space,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: side * 0.5, y: side * 0.5)
        context.rotate(by: -0.06)
        context.translateBy(x: -side * 0.5, y: -side * 0.5)
        let frame = CGRect(x: side * 0.12, y: side * 0.13, width: side * 0.76, height: side * 0.76)
        context.setShadow(offset: CGSize(width: -side * 0.02, height: side * 0.05), blur: side * 0.13,
                          color: CGColor(gray: 0, alpha: 0.3))
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.addPath(CGPath(roundedRect: frame, cornerWidth: side * 0.03, cornerHeight: side * 0.03,
                               transform: nil))
        context.fillPath(using: .winding)
        context.setShadow(offset: .zero, blur: 0, color: nil)
        let inner = frame.insetBy(dx: side * 0.035, dy: side * 0.035)
        context.saveGState()
        context.addPath(CGPath(roundedRect: inner, cornerWidth: side * 0.012, cornerHeight: side * 0.012,
                               transform: nil))
        context.clip(using: .winding)
        let scale = min(inner.width / Double(thumbnail.width), inner.height / Double(thumbnail.height))
        let width = scale * Double(thumbnail.width), height = scale * Double(thumbnail.height)
        context.interpolationQuality = .high
        context.draw(thumbnail, in: CGRect(x: inner.midX - width / 2, y: inner.midY - height / 2,
                                          width: width, height: height))
        context.restoreGState()
        let unit = side * 0.045
        let anchor = CGPoint(x: frame.maxX - side * 0.04, y: frame.minY + side * 0.04)
        context.setShadow(offset: CGSize(width: 0, height: -side * 0.006), blur: side * 0.012,
                          color: CGColor(gray: 0, alpha: 0.25))
        for petal in 0..<5 {
            let angle = Double(petal) * 2 * .pi / 5 + .pi / 2
            let centre = CGPoint(x: anchor.x + unit * cos(angle) * 0.9,
                                 y: anchor.y + unit * sin(angle) * 0.9)
            context.setFillColor(CGColor(red: 0.97, green: 0.78, blue: 0.86, alpha: 1))
            context.fillEllipse(in: CGRect(x: centre.x - unit * 0.75, y: centre.y - unit * 0.75,
                                          width: unit * 1.5, height: unit * 1.5))
        }
        context.setShadow(offset: .zero, blur: 0, color: nil)
        context.setFillColor(CGColor(red: 0.78, green: 0.26, blue: 0.42, alpha: 1))
        context.fillEllipse(in: CGRect(x: anchor.x - unit * 0.35, y: anchor.y - unit * 0.35,
                                      width: unit * 0.7, height: unit * 0.7))
        guard let image = context.makeImage() else { return nil }
        return NSImage(cgImage: image, size: NSSize(width: side, height: side))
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
