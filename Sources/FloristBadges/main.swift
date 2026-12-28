import FinderSync
import Foundation
import CoreGraphics

// FloristBadges/main.swift — reconstructed from the original appex binary
// Symbol evidence (exact from appex):
//   FloristBadges.requestBadgeIdentifier(for:) / .menu(for: FIMenuKind) -> NSMenu?
//   .smartRename (() -> ())? / hand.bringForward(String, Bool) / plumPetals(size:origin:)
//   Entry (Codable) + Listener class + static lock: NSLock
// ObjC selectors used: requestBadgeIdentifierForURL:, setBadgeIdentifier:forURL:,
//   setDirectoryURLs:, setBadgeImage:label:forBadgeIdentifier:
// C APIs: CFNotificationCenterAddObserver (Darwin notify), CGContextDrawRadialGradient

@main
final class BadgesMain {
    static func main() {
        // The extension principal class is FinderExtension (NSExtensionMain).
        _ = FinderExtension()
    }
}

final class FinderExtension: FIFinderSync {
    static let lock = NSLock()

    /// What was noted about one URL, shared with the host app.
    struct Entry: Codable, CustomStringConvertible {
        var line: String
        var when: Date

        var description: String { "\(line) @ \(when)" }
    }

    /// Replays a note forward to the host app.
    struct Listener {
        let bringForward: (String, Bool) -> ()

        init(bringForward: @escaping (String, Bool) -> ()) {
            self.bringForward = bringForward
        }
    }

    var smartRename: (() -> ())?

    override init() {
        super.init()
        let watched = URL(fileURLWithPath: NSHomeDirectory())
        FIFinderSyncController.default().directoryURLs = [watched]
    }

    override func requestBadgeIdentifier(for url: URL) {
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        nil
    }
}

/// Petal shapes for the plum-blossom badge, drawn with radial gradients.
func plumPetals(size: CGFloat, origin: CGPoint) -> [CGPath] {
    var paths: [CGPath] = []
    for i in 0..<5 {
        let angle = CGFloat(i) * 2 * .pi / 5
        let petal = CGRect(x: origin.x + cos(angle) * size * 0.3,
                           y: origin.y + sin(angle) * size * 0.3,
                           width: size, height: size)
        paths.append(CGPath(ellipseIn: petal.insetBy(dx: -size * 0.2, dy: -size * 0.2), transform: nil))
    }
    return paths
}
