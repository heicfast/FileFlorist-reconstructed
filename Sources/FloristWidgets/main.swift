import WidgetKit
import SwiftUI
import FloristWidgetFace

// FloristWidgets/main.swift — reconstructed from the original appex binary
// Symbol evidence:
//   PondWidget: Widget + PondEntryView(body: LinearGradient)
//   ComingUpWidget: Widget + ComingUpEntryView(body: LinearGradient)
//   Entry: TimelineEntry (date, relevance?) — with WidgetKit conformance witnesses
//   FloristWidgetFace: WidgetSnapshot(items: [Due], title: String) / (snapshot, wide)

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .init(), snapshot: .init())
    }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> ()) {
        completion(Entry(date: .init(), snapshot: .init()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        completion(Timeline(entries: [], policy: .atEnd))
    }
}

struct PondEntryView: View {
    let entry: Entry
    var body: some View {
        PondFace(snapshot: entry.snapshot, wide: false)
            .containerBackground(for: .widget) {
                LinearGradient(colors: [.white, .pink.opacity(0.15)],
                               startPoint: .top, endPoint: .bottom)
            }
    }
}

struct ComingUpEntryView: View {
    let entry: Entry
    var body: some View {
        DueList(items: entry.snapshot.comingUp, title: "Coming up")
            .containerBackground(for: .widget) {
                LinearGradient(colors: [.white, .pink.opacity(0.15)],
                               startPoint: .top, endPoint: .bottom)
            }
    }
}

struct PondWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PondWidget", provider: Provider()) { entry in
            PondEntryView(entry: entry)
        }
    }
}

struct ComingUpWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ComingUpWidget", provider: Provider()) { entry in
            ComingUpEntryView(entry: entry)
        }
    }
}

@main
struct FloristWidgets: WidgetBundle {
    var body: some Widget {
        PondWidget()
        ComingUpWidget()
    }
}

private extension Color {
    static let paper = Color(red: 245/255, green: 239/255, blue: 220/255)
}
