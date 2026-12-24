import SwiftUI
import AppKit
import TidyCore

// Tidy/Mark.swift — Finder badge/marks glue: tags on sorted files, and telling the badges extension

/// The app's side of Finder marks: files it sorted wear a small blossom in Finder.
enum Mark {

    /// Tell the FloristBadges extension (and anything else listening) that history changed,
    /// so it re-reads what it badges.
    static func historyChanged() {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("com.fileflorist.app.historyChanged" as CFString),
            nil, nil, true)
    }

    /// Tag the files a sort just placed, so Finder can tell them apart from the rest.
    static func mark(sorted files: [URL], tag: String) {
        for url in files { _ = FinderMarks.addTag(tag, to: url) }
        historyChanged()
    }

    /// Take our marks off a file again (put back / undo).
    static func clear(_ url: URL, tag: String) {
        FinderMarks.removeTag(tag, from: url)
        FinderMarks.removeComment(from: url)
        historyChanged()
    }

    /// Has this file been marked sorted?
    static func isMarked(_ url: URL, tag: String) -> Bool {
        FinderMarks.tags(of: url).contains(tag)
    }

    /// The blossom preview shown where badges are set up: five plum petals around stamens.
    static func blossom(size: CGFloat) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        NSColor.systemPink.setFill()
        for index in 0..<5 {
            let petal = NSBezierPath()
            petal.appendOval(in: NSRect(x: size / 2 - size / 10, y: size / 2 - size / 3.4,
                                        width: size / 5, height: size / 2.6))
            petal.transform(using: AffineTransform(rotationByRadians: .pi * 2 / 5 * CGFloat(index)))
            petal.fill()
        }
        NSColor.systemYellow.setFill()
        NSBezierPath(ovalIn: NSRect(x: size / 2 - size / 12, y: size / 2 - size / 12,
                                    width: size / 6, height: size / 6)).fill()
        image.unlockFocus()
        return image
    }
}
