// FloristWidgets/main.swift — reconstructed from the original appex binary.
// Symbol evidence:
//   Entry: TimelineEntry {date, snapshot} (relevance default)
//   Provider: TimelineProvider — placeholder/getSnapshot/getTimeline
//     (context arg dead; reads Library/Application Support/Tidy/widget.json)
//   PondEntryView / ComingUpEntryView: @Environment(\.widgetFamily) family,
//     @Environment(\.colorScheme) scheme; body =
//     <face>.containerBackground(for: .widget){ WidgetPalette.paper(scheme) }
//          .widgetURL(URL(string: "file-florist://open"))
//   PondWidget/ComingUpWidget: StaticConfiguration(kind:provider:)
//     .configurationDisplayName(...).description(...).supportedFamilies([...])
//   FloristWidgets: @main WidgetBundle { PondWidget(); ComingUpWidget() }
//   descriptions (from __cstring):
//     PondWidget: "Files waiting to be sorted, and how many File Florist
//                  sorted this week."
//     ComingUpWidget: "Bills to pay and papers to renew, read from your files."
import WidgetKit
import SwiftUI
import FloristWidgetFace

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .init(), snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> ()) {
        let snapshot = WidgetSnapshot.load(from: WidgetSnapshot.file) ?? .sample
        completion(Entry(date: .init(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let snapshot = WidgetSnapshot.load(from: WidgetSnapshot.file) ?? .sample
        completion(Timeline(entries: [Entry(date: .init(), snapshot: snapshot)],
                            policy: .atEnd))
    }
}

struct PondEntryView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        PondFace(snapshot: entry.snapshot, wide: family != .systemSmall)
            .containerBackground(for: .widget) {
                WidgetPalette.paper(scheme)
            }
            .widgetURL(URL(string: "file-florist://open"))
    }
}

struct ComingUpEntryView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        DueList(items: Array(entry.snapshot.comingUp.prefix(3)), title: "Coming up")
            .containerBackground(for: .widget) {
                WidgetPalette.paper(scheme)
            }
            .widgetURL(URL(string: "file-florist://open"))
    }
}

struct PondWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PondWidget", provider: Provider()) { entry in
            PondEntryView(entry: entry)
        }
        .configurationDisplayName("PondWidget")
        .description("Files waiting to be sorted, and how many File Florist sorted this week.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct ComingUpWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ComingUpWidget", provider: Provider()) { entry in
            ComingUpEntryView(entry: entry)
        }
        .configurationDisplayName("ComingUpWidget")
        .description("Bills to pay and papers to renew, read from your files.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct FloristWidgets: WidgetBundle {
    var body: some Widget {
        PondWidget()
        ComingUpWidget()
    }
}
