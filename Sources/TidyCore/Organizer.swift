import Foundation

// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/Organizer.swift — carrying out what a proposal says, and putting it back

/// A history entry for one change, as written to the SQLite store.
public struct HistoryEntry: Codable, Identifiable, Sendable, Hashable {
    public var id: Int64
    public var date: Date
    public var original: URL
    public var renamed: URL?
    public var category: FileCategory?
    public var names: [String]
    public var summary: String

    public init(id: Int64 = 0, date: Date, original: URL, renamed: URL?,
                category: FileCategory?, names: [String], summary: String) {
        self.id = id
        self.date = date
        self.original = original
        self.renamed = renamed
        self.category = category
        self.names = names
        self.summary = summary
    }
}

// HistoryStore: fields from field metadata
public struct HistoryStore: Codable, Equatable, Sendable {
    public var fileURL: URL
    public var database: String
}

/// Does the moving and naming, and writes the history entry that undoes it.
public enum Organizer {

    /// The kinds of trouble that can stop a proposal going through.
    enum Trouble: Error, LocalizedError {
        case missing
        case occupied
        case failed(Int32)

        public var errorDescription: String? {
            switch self {
            case .missing: "The file wasn't where File Florist left it."
            case .occupied: "A file with the new name is already there."
            case .failed: "The move could not be made."
            }
        }
    }

    /// Carry out one proposal: make the folder, move the file in under its new name.
    public static func apply(_ proposal: Proposal, batch: UUID, settings: TidySettings) throws -> HistoryEntry {
        let manager = FileManager.default
        let original = proposal.original
        var final = original
        if let destination = proposal.destinationFolder {
            try? manager.createDirectory(at: destination, withIntermediateDirectories: true)
            let target = destination.appendingPathComponent(proposal.newName)
            guard !manager.fileExists(atPath: target.path) else { throw Trouble.occupied }
            try manager.moveItem(at: original, to: target)
            final = target
        } else if proposal.newName != original.lastPathComponent {
            let target = original.deletingLastPathComponent().appendingPathComponent(proposal.newName)
            guard !manager.fileExists(atPath: target.path) else { throw Trouble.occupied }
            try manager.moveItem(at: original, to: target)
            final = target
        }
        return HistoryEntry(date: Date(), original: original, renamed: final,
                            category: proposal.category, names: [proposal.newName],
                            summary: proposal.summary)
    }

    /// The pair that says a file is the same file, even under a new name: id and volume.
    public static func identity(of url: URL) -> (UInt64?, Int32?) {
        var status = stat()
        guard stat(url.path, &status) == 0 else { return (nil, nil) }
        return (UInt64(status.st_ino), status.st_dev)
    }

    /// What would stop this proposal going through, or nil if nothing would.
    public static func preflight(_ url: URL) -> String? {
        let manager = FileManager.default
        guard manager.fileExists(atPath: url.path) else { return "missing" }
        guard manager.isWritableFile(atPath: url.path) else { return "locked" }
        return nil
    }

    /// Put a file back where it was, under the name it had. Returns where it is now.
    public static func undo(_ entry: HistoryEntry) throws -> URL {
        let manager = FileManager.default
        guard let renamed = entry.renamed else {
            guard manager.fileExists(atPath: entry.original.path) else { throw Trouble.missing }
            return entry.original
        }
        guard manager.fileExists(atPath: renamed.path) else { throw Trouble.missing }
        try manager.createDirectory(at: entry.original.deletingLastPathComponent(),
                                    withIntermediateDirectories: true)
        var target = entry.original
        if manager.fileExists(atPath: target.path) {
            target = target.deletingLastPathComponent()
                .appendingPathComponent("Restored " + target.lastPathComponent)
        }
        try manager.moveItem(at: renamed, to: target)
        return target
    }

    /// Where the file a history entry is about sits now, if it is still around.
    public static func whereIsNow(_ entry: HistoryEntry) -> URL? {
        let manager = FileManager.default
        if let renamed = entry.renamed, manager.fileExists(atPath: renamed.path) { return renamed }
        if manager.fileExists(atPath: entry.original.path) { return entry.original }
        return nil
    }
}
