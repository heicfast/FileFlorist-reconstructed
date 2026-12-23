import Foundation

// TidyCore/Past.swift — runs gone by: recording snapshots, seeing what changed

/// The past, kept on purpose: snapshots of how a folder was sorted, written beside
/// it so later runs can be held against them, and the changes between them told.
public enum Past {

    /// The file snapshots are kept in, beside the folder they describe.
    public static let fileName = "past.json"

    /// The snapshots recorded beside a folder, oldest first; empty when none were.
    public static func recorded(in folder: URL) -> [Scoreboard.Past] {
        let url = folder.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshots = (try? decoder.decode([Scoreboard.Past].self, from: data)) ?? []
        return snapshots.sorted { $0.date < $1.date }
    }

    /// Record one snapshot beside the folder it describes, keeping the ones before it.
    public static func record(_ snapshot: Scoreboard.Past, in folder: URL) throws {
        var snapshots = recorded(in: folder)
        snapshots.append(snapshot)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshots)
        try data.write(to: folder.appendingPathComponent(fileName), options: .atomic)
    }

    /// What changed from one snapshot to the next: groups that grew or shrank,
    /// files that moved house, and whether the model joined in or dropped out.
    public static func changes(from older: Scoreboard.Past, to newer: Scoreboard.Past) -> [String] {
        var lines: [String] = []
        if older.label != newer.label || older.date != newer.date {
            lines.append("\(newer.label), \(newer.date.formatted(date: .abbreviated, time: .shortened))")
        }
        if older.withModel != newer.withModel {
            let was = older.withModel == true ? "with the model" : "without the model"
            let now = newer.withModel == true ? "with the model" : "without the model"
            lines.append("Run \(was), this one \(now)")
        }
        let groups = Set(older.groups.keys).union(newer.groups.keys).sorted()
        for group in groups {
            let before = older.groups[group] ?? []
            let after = newer.groups[group] ?? []
            if after.count > before.count {
                lines.append("\(group): \(before.count) → \(after.count) (\(after.count - before.count) more)")
            } else if after.count < before.count {
                lines.append("\(group): \(before.count) → \(after.count) (\(before.count - after.count) fewer)")
            }
        }
        let settled = Set(older.groups.flatMap(\.value))
        let moved = settled.filter { index in
            let before = older.groups.first { $0.value.contains(index) }?.key
            let after = newer.groups.first { $0.value.contains(index) }?.key
            return before != after
        }
        if !moved.isEmpty {
            lines.append("\(moved.count) file\(moved.count == 1 ? "" : "s") sorted differently than before")
        }
        return lines
    }
}
