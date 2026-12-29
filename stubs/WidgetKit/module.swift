// WidgetKit stub (local typecheck harness only — never shipped).
// Surface taken from the original appex binary's bound symbols:
// TimelineEntry, TimelineProvider(+Context), Timeline, TimelineReloadPolicy,
// Widget, WidgetConfiguration, StaticConfiguration, WidgetBundle, WidgetFamily,
// plus the SwiftUI-view extensions WidgetKit provides (widgetURL, containerBackground).
@_exported import SwiftUI

public protocol TimelineEntry {
    var date: Date { get }
}

public struct TimelineEntryRelevance: Sendable {
    public init(value: Int = 0) {}
    public var value: Int { get { 0 } set { } }
    public var score: Int { get { 0 } set { } }
    public var duration: TimeInterval { get { 0 } set { } }
}

extension TimelineEntry {
    public var relevance: TimelineEntryRelevance? { nil }
}

public struct TimelineProviderContext {
    public init() {}
}

public protocol TimelineProvider {
    associatedtype Entry: TimelineEntry
    associatedtype Context = TimelineProviderContext
    func placeholder(in context: Context) -> Entry
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> ())
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ())
}

public enum TimelineReloadPolicy {
    case atEnd
    case after(Date)
    case never
}

public struct Timeline<Entry: TimelineEntry> {
    public init(entries: [Entry], policy: TimelineReloadPolicy) {}
    public var entries: [Entry] { fatalError() }
    public var policy: TimelineReloadPolicy { fatalError() }
}

public protocol Widget {
    associatedtype Body: WidgetConfiguration
    var body: Body { get }
}

public struct EmptyWidgetConfiguration: WidgetConfiguration {
    public init() {}
    public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}

public protocol WidgetConfiguration {
    associatedtype Body: WidgetConfiguration
    var body: Body { get }
}

public struct StaticConfiguration<Provider: TimelineProvider, Content: View>: WidgetConfiguration {
    public init(kind: String, provider: Provider,
                @ViewBuilder content: @escaping (Provider.Entry) -> Content) {}
    public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}

public struct IntentConfiguration<Content: View>: WidgetConfiguration {
    public init(kind: String, intent: Void, provider: some TimelineProvider,
                @ViewBuilder content: @escaping () -> Content) {}
    public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}

extension WidgetConfiguration {
    public func configurationDisplayName(_ name: LocalizedStringKey) -> some WidgetConfiguration { self }
    public func description(_ text: LocalizedStringKey) -> some WidgetConfiguration { self }
    public func supportedFamilies(_ families: [WidgetFamily]) -> some WidgetConfiguration { self }
    public func supportedFamilies(_ families: WidgetFamily...) -> some WidgetConfiguration { self }
}

@resultBuilder
public struct WidgetBundleBuilder {
    public static func buildBlock() -> some Widget { EmptyWidget() }
    public static func buildBlock<W0: Widget>(_ w0: W0) -> some Widget { w0 }
    public static func buildBlock<W0: Widget, W1: Widget>(_ w0: W0, _ w1: W1) -> some Widget { TupleWidget(w0, w1) }
}

public struct EmptyWidget: Widget {
    public init() {}
    public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}

public struct TupleWidget<W0: Widget, W1: Widget>: Widget {
    init(_ w0: W0, _ w1: W1) {}
    public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}

public protocol WidgetBundle {
    associatedtype Body: Widget
    @WidgetBundleBuilder var body: Body { get }
}

extension WidgetBundle {
    public static func main() {}
}

// MARK: - WidgetCenter (host-app side; Tidy/WidgetFeed.swift calls reloadAllTimelines)
public class WidgetCenter {
    public static let shared = WidgetCenter()
    public func reloadTimelines(ofKind kind: String) {}
    public func reloadAllTimelines() {}
}

// MARK: - View extensions WidgetKit adds (per appex symbolic evidence)
// (containerBackground + ContainerBackgroundPlacement live in SwiftUI; .widget
//  case exists there as well.)

extension View {
    public func widgetURL(_ url: URL?) -> some View { self }
}

// WidgetCenter (app side of WidgetKit): Tidy.WidgetFeed reloads the timelines after
// writing widget.json (CI-proven since 74bac24). SDK surface:
//   open class WidgetCenter { static let shared; reloadAllTimelines(); reloadTimelines(ofKind:) }
open class WidgetCenter {
    public static let shared: WidgetCenter = WidgetCenter()
    public func reloadAllTimelines() {}
    public func reloadTimelines(ofKind kind: String) {}
}
