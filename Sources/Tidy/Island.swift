import SwiftUI
import TidyCore

// Tidy/Island.swift — reconstructed from demangled symbol evidence
// Evidence: show([(entry: HistoryEntry, category: FileCategory)]), showNote(String, String),
// showSample(), showInFinder(), dismiss(), markSeen(), undo(), working(on: Int)

/// The island: a Dynamic-Island-style panel that reports each sort.
struct Island: View {
    @State private var entries: [(entry: HistoryEntry, category: FileCategory)] = []
    @State private var note: (title: String, body: String)? = nil
    @State private var sample = false
    @State private var seen = false
    @State private var workingCount = 0

    var body: some View {
        VStack(spacing: 8) {
            if workingCount > 0 {
                Label("Tidying \(workingCount) files", systemImage: "leaf")
            } else if let note {
                VStack(alignment: .leading) {
                    Text(note.title).font(.headline)
                    Text(note.body).font(.caption).foregroundStyle(.secondary)
                }
            } else if sample {
                showSampleBody
            } else if !entries.isEmpty {
                entriesList
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 18).fill(.regularMaterial))
        .animation(.spring, value: workingCount)
    }

    private var entriesList: some View {
        ForEach(entries.prefix(3), id: \.entry.id) { pair in
            HStack {
                Image(systemName: "doc")
                Text(pair.entry.newName)
                Text(pair.category.rawValue).font(.caption2)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(.tint.opacity(0.15)))
            }
        }
    }

    private var showSampleBody: some View {
        Label("Sorted 3 files into Documents", systemImage: "sparkles")
    }

    /// Show a batch of sorted entries.
    func show(_ pairs: [(entry: HistoryEntry, category: FileCategory)]) {
        entries = pairs
        seen = false
    }

    /// A note: title + body (licence, tips, alerts).
    func showNote(_ title: String, _ body: String) {
        note = (title, body)
    }

    /// The demo content used in the welcome tour.
    func showSample() {
        sample = true
    }

    /// Reveal the sorted files in Finder.
    func showInFinder() {
        if let first = entries.first {
            NSWorkspace.shared.activate()
            NSWorkspace.shared.selectFile(first.entry.newName, inFileViewerRootedAtPath: first.entry.directory)
        }
    }

    /// User has read the island; record it.
    func markSeen() {
        seen = true
    }

    /// Undo the last batch.
    func undo() {
        entries.removeAll()
    }

    /// Report busy state: how many files are being worked on.
    func working(on count: Int) {
        workingCount = count
    }

    /// Close the island.
    func dismiss() {
        entries.removeAll()
        note = nil
        sample = false
        workingCount = 0
    }
}
