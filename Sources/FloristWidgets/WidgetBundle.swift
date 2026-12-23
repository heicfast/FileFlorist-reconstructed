// FloristWidgets/WidgetBundle.swift — reconstructed from binary evidence
// Evidence: WidgetKit symbols in appex binary (TimelineEntry/Provider symbols)
import WidgetKit
import SwiftUI

struct FloristEntry: TimelineEntry {
    let date: Date
    let snapshot: Data?
}

struct FloristProvider: TimelineProvider {
    func placeholder(in context: Context) -> FloristEntry {
        FloristEntry(date: .init(), snapshot: nil)
    }
    func getSnapshot(in context: Context, completion: @escaping (FloristEntry) -> ()) {
        completion(FloristEntry(date: .init(), snapshot: nil))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<FloristEntry>) -> ()) {
        completion(Timeline(entries: [], policy: .atEnd))
    }
}

struct FloristWidgetView: View {
    var entry: FloristEntry
    var body: some View {
        VStack { }
    }
}

@main
struct FloristWidgets: WidgetBundle {
    var body: some Widget {
        EmptyWidget()
    }
}

struct EmptyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Florist", provider: FloristProvider()) { entry in
            FloristWidgetView(entry: entry)
        }
    }
}
