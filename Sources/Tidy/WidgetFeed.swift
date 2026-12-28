import SwiftUI
import WidgetKit
import FloristWidgetFace
import TidyCore

// Tidy/WidgetFeed.swift — feeds the pond and coming-up widgets from the app's own state

extension AppModel {

    /// Gather what the widgets show — how much is waiting, how much was sorted,
    /// what's coming up — write it where the extension reads it, and reload the
    /// timelines. The snapshot lands in ~/Library/Application Support/Tidy/widget.json.
    func updateWidgets() {
        let recent = profile.history.database?.newest(500) ?? []
        let snapshot = WidgetSnapshot(
            waiting: decks.values.reduce(0) { count, deck in count + deck.waiting.count },
            sortedToday: recent.filter { Calendar.current.isDateInToday($0.date) }.count,
            sortedThisWeek: recent.filter {
                Calendar.current.isDate($0.date, equalTo: .now, toGranularity: .weekOfYear)
            }.count,
            comingUp: comingUp())

        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        let folder = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
            .appendingPathComponent("Library/Application Support/Tidy", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: folder.appendingPathComponent("widget.json"), options: .atomic)

        WidgetCenter.shared.reloadAllTimelines()
    }

    /// What's coming up, from the key details read while sorting: bills to pay,
    /// papers to renew — soonest first, three at most.
    private func comingUp() -> [WidgetSnapshot.Due] {
        var found: [WidgetSnapshot.Due] = []
        for (url, details) in detailCache {
            guard let date = details.due ?? details.expires, date > .now else { continue }
            found.append(WidgetSnapshot.Due(title: url.deletingPathExtension().lastPathComponent,
                                            amount: details.amount, date: date))
        }
        found.sort { $0.date < $1.date }
        return Array(found.prefix(3))
    }
}
