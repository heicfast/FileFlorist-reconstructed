// FloristBadges/FinderSync.swift — reconstructed from binary evidence
// Evidence: FinderSync.FinderSync symbols in appex binary (beginObservingDirectory etc.)
// Note: original was an .appex; SwiftPM builds it as a library target here.
import FinderSync
import Foundation

@main
final class FinderSyncMain {
    static func main() {
        _ = FinderExtension()
    }
}

final class FinderExtension: FIFinderSync {
    override init() {
        super.init()
        FIFinderSyncController.default().beginObservingDirectory(at: URL(fileURLWithPath: "/Users"))
    }

    override func endObservingDirectory(at url: URL) {
    }
}
