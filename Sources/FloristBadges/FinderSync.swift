// FloristBadges/FinderSync.swift — reconstructed from binary evidence
// Evidence: FinderSync.FinderSync symbols in appex binary (beginObservingDirectory etc.)
import FinderSync

@main
class FinderExtension: FinderSync {
    override init() {
        super.init()
        FinderSync.default().beginObservingDirectory(at: URL(fileURLWithPath: "/Users"))
    }

    override func endObservingDirectory(at url: URL) {
    }
}
