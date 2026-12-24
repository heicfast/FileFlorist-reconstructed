import SwiftUI
import AppKit
import Observation
import TidyCore

// Tidy/Island.swift — the Dynamic-Island-style notch window that reports sorting.
// Evidence: __swift5_fieldmd (Island class with 20 @Observable fields; IslandItem
// struct with 9 fields; Island.Stage enum; Island.Geometry struct) + demangled
// symbols: init(), show([(entry: HistoryEntry, category: FileCategory)]),
// showNote(String, String), showSample(), showInFinder(), markSeen(), undo(),
// working(on: Int), dismiss().

/// One thing the island can say: a sorted batch, or a note.
struct IslandItem: Identifiable, Equatable {
    let id = UUID()
    var oldName: String
    var newName: String
    var folder: String?
    var category: FileCategory
    var others: Int
    var headline: String?
    var entries: [HistoryEntry]
    var recalled = false
}

@Observable
final class Island {

    enum Stage: Equatable {
        case hidden
        case working
        case open
    }

    struct Geometry: Equatable {
        var notchWidth = 0.0
        var notchHeight = 0.0
        var hasNotch = false
        var capsule = false
        var top = 0.0
    }

    // Observable state (fieldmd storage fields)
    var item: IslandItem?
    var stage: Stage = .hidden
    var tall = false
    var speaking = false
    var geometry = Geometry()
    var workingOn = 0
    var hovering = false
    private var queue: [IslandItem] = []
    var dismissed = false
    private(set) var unseen: [IslandItem] = []
    var glowing = false
    private var lookedAt = false
    @ObservationIgnored private var glowMonitors: [Any] = []
    @ObservationIgnored private var glowWatch: Task<(), Never>?
    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private var presenting = false
    @ObservationIgnored private var monitors: [Any] = []

    init() {}

    /// Show a batch of sorted entries.
    func show(_ pairs: [(entry: HistoryEntry, category: FileCategory)]) {
        guard let first = pairs.first else { return }
        let item = IslandItem(
            oldName: first.entry.from.lastPathComponent,
            newName: first.entry.to.lastPathComponent,
            folder: first.entry.to.deletingLastPathComponent().lastPathComponent,
            category: first.category,
            others: pairs.count - 1,
            headline: nil,
            entries: pairs.map(\.entry))
        queue.append(item)
        unseen.append(item)
        stage = .open
    }

    /// A note: title + body (licence, tips, alerts).
    func showNote(_ title: String, _ body: String) {
        let item = IslandItem(oldName: "", newName: title, folder: nil,
                              category: .other, others: 0,
                              headline: title, entries: [])
        queue.append(item)
        stage = .open
    }

    /// The demo content used in the welcome tour.
    func showSample() {
        stage = .open
    }

    /// Reveal the sorted files in Finder.
    func showInFinder() {
        guard let item, let first = item.entries.first else { return }
        NSWorkspace.shared.activate(ignoringOtherApps: true)
        _ = NSWorkspace.shared.selectFile(first.to.path,
                                      inFileViewerRootedAtPath: first.to.deletingLastPathComponent().path)
    }

    /// User has read the island; record it.
    func markSeen() {
        unseen.removeAll()
        lookedAt = true
    }

    /// Undo the last batch.
    func undo() {
        _ = queue.popLast()
        if queue.isEmpty { stage = .hidden }
    }

    /// Report busy state: how many files are being worked on.
    func working(on count: Int) {
        workingOn = count
        stage = count > 0 ? .working : (queue.isEmpty ? .hidden : .open)
    }

    /// Close the island.
    func dismiss() {
        queue.removeAll()
        unseen.removeAll()
        stage = .hidden
    }
}
