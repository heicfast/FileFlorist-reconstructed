import Foundation

// TidyCore/Organizer.swift — carrying out what a proposal says, and putting it back
// (HistoryEntry and HistoryStore live in HistoryDatabase.swift, per the .o evidence.)

/// Does the moving and naming, and writes the history entry that undoes it.
public enum Organizer {

    /// The kinds of trouble that can stop a proposal going through.
    enum Trouble: Error, LocalizedError {
        case missing
        case occupied
        case failed(Int32)

        var errorDescription: String? {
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
        // Evidence (apply 0x10052a428): the target goes through
        // NameBuilder.uniqueURL(for:ignoring:) (0x10052a7e8, after
        // appendingPathComponent 0x10052a794) — a taken name gets the Finder's
        // " 2" rather than failing; the original's practice run leaves
        // "Amazon Web Services invoice $43.12 2026-10-02 2.pdf" beside its twin.
        if let destination = proposal.destinationFolder {
            try? manager.createDirectory(at: destination, withIntermediateDirectories: true)
            let target = NameBuilder.uniqueURL(for: destination.appendingPathComponent(proposal.newName), ignoring: original)
            try move(original, to: target)
            final = target
        } else if proposal.newName != original.lastPathComponent {
            let target = NameBuilder.uniqueURL(for: original.deletingLastPathComponent().appendingPathComponent(proposal.newName), ignoring: original)
            try move(original, to: target)
            final = target
        }
        let (fileID, device) = identity(of: final)
        SortLog.note("apply \(original.lastPathComponent) -> \(final.path) | \(proposal.category) sure=\(proposal.sure)" + (final == original ? " (left in place)" : ""))
        return HistoryEntry(batch: batch, date: Date(), from: original, to: final,
                            tag: proposal.rule,
                            noted: settings.notesForSpotlight ? true : nil,
                            summary: proposal.summary, category: proposal.category,
                            amount: proposal.amount, fileID: fileID, device: device)
    }

    /// Move a file, copying across drives where a plain move would fail.
    static func move(_ url: URL, to target: URL) throws {
        let manager = FileManager.default
        if onSameDrive(url, target) {
            try manager.moveItem(at: url, to: target)
        } else {
            try copyThenRemove(url, to: target)
        }
    }

    /// Copy a file across drives, then drop the original once the copy has landed.
    static func copyThenRemove(_ url: URL, to target: URL) throws {
        let manager = FileManager.default
        try manager.copyItem(at: url, to: target)
        try? manager.removeItem(at: url)
    }

    /// Whether two paths sit on the same drive, where moves are cheap.
    static func onSameDrive(_ first: URL, _ second: URL) -> Bool {
        identity(of: first).1 == identity(of: second).1
    }

    /// The pair that says a file is the same file, even under a new name: id and volume.
    public static func identity(of url: URL) -> (UInt64?, Int32?) {
        var status = stat()
        guard stat(url.path, &status) == 0 else { return (nil, nil) }
        return (UInt64(status.st_ino), Int32(status.st_dev))
    }

    /// What would stop this proposal going through, or nil if nothing would.
    public static func preflight(_ url: URL) -> String? {
        let values = try? url.resourceValues(forKeys: [.volumeIsReadOnlyKey,
                                                       .volumeAvailableCapacityForImportantUsageKey])
        if values?.volumeIsReadOnly == true {
            return "“\(url.lastPathComponent)” is on a drive that can only be read, so nothing in it can be moved."
        }
        guard FileManager.default.isWritableFile(atPath: url.path) else {
            return "File Florist isn’t allowed to change “\(url.lastPathComponent)”. Check its permissions in Finder (Get Info › Sharing & Permissions)."
        }
        if let free = values?.volumeAvailableCapacityForImportantUsage, free < 50_000_000 {
            return "The drive “\(url.lastPathComponent)” is on is almost full. Free up some space, then sort again."
        }
        return nil
    }

    /// Put a file back where it was, under the name it had. Returns where it is now.
    public static func undo(_ entry: HistoryEntry) throws -> URL {
        let manager = FileManager.default
        guard manager.fileExists(atPath: entry.to.path) else {
            guard manager.fileExists(atPath: entry.from.path) else { throw Trouble.missing }
            return entry.from
        }
        try manager.createDirectory(at: entry.from.deletingLastPathComponent(),
                                    withIntermediateDirectories: true)
        var target = entry.from
        if manager.fileExists(atPath: target.path) {
            target = target.deletingLastPathComponent()
                .appendingPathComponent("Restored " + target.lastPathComponent)
        }
        try move(entry.to, to: target)
        return target
    }

    /// Where the file a history entry is about sits now, if it is still around.
    public static func whereIsNow(_ entry: HistoryEntry) -> URL? {
        let manager = FileManager.default
        if manager.fileExists(atPath: entry.to.path) { return entry.to }
        if manager.fileExists(atPath: entry.from.path) { return entry.from }
        return nil
    }
}
