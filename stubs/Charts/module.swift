// stub module Charts (local harness only) — mirrors the macOS API surface
// the original binary uses (from the demangled ColumnChart tree).
import SwiftUI

public protocol ChartContent {
    associatedtype ChartBody = Never
}

@resultBuilder
public struct ChartContentBuilder {
    public static func buildBlock<C: ChartContent>(_ c: C) -> C { c }
}

public struct ChartPlotBody<Data: RandomAccessCollection, C: ChartContent>: ChartContent, View {
    public var body: some View { EmptyView() }
}

public struct Chart<Content: Charts.ChartContent>: View {
    public init(@ChartContentBuilder _ content: () -> Content) {}
    public init<Data: RandomAccessCollection, C: ChartContent>(
        _ data: Data, content: (Data.Element) -> C) where Content == ChartPlotBody<Data, C> {}
    public var body: some View { EmptyView() }
}

public protocol Plottable {}
extension Date: Charts.Plottable {}
extension Double: Charts.Plottable {}

public struct PlottableValue<Value> {
    public let label: String
    public let value: Value
    public init(_ label: String, _ value: Value) { self.label = label; self.value = value }
}

public struct PlottableUnitValue<Value> {
    public let label: String
    public let value: Value
    public let unit: Calendar.Component
    public init(_ label: String, _ value: Value, unit: Calendar.Component) {
        self.label = label; self.value = value; self.unit = unit
    }
}

// The .value(...) factories used inside BarMark(x:y:) calls.
extension PlottableValue where Value == Double {
    public static func value(_ label: String, _ value: Double) -> PlottableValue<Double> {
        PlottableValue(label, value)
    }
}
extension PlottableValue where Value == Date {
    public static func value(_ label: String, _ value: Date) -> PlottableValue<Date> {
        PlottableValue(label, value)
    }
}
extension PlottableUnitValue where Value == Date {
    public static func value(_ label: String, _ value: Date, unit: Calendar.Component) -> PlottableUnitValue<Date> {
        PlottableUnitValue(label, value, unit: unit)
    }
}

public struct BarMark: ChartContent {
    public init(x: PlottableValue<Date>, y: PlottableValue<Double>) {}
    public init(x: PlottableUnitValue<Date>, y: PlottableValue<Double>) {}
    public init(x: PlottableValue<Double>, y: PlottableValue<Double>) {}
    public func foregroundStyle(_ style: some ShapeStyle) -> Self { self }
    public func annotation(position: AnnotationPosition = .top,
                           alignment: Alignment = .center,
                           spacing: CGFloat? = nil,
                           overflowResolution: AnnotationOverflowResolution = .default,
                           @ViewBuilder content: () -> some View) -> Self { self }
}

public enum AnnotationPosition { case top, bottom, leading, trailing, overlay, automatic }
public struct AnnotationOverflowResolution { public static let `default` = AnnotationOverflowResolution() }

@resultBuilder
public struct AxisMarkBuilder {
    public static func buildBlock<C: AxisMark>(_ c: C) -> C { c }
    public static func buildBlock<C1: AxisMark, C2: AxisMark>(_ c1: C1, _ c2: C2) -> TupleAxisMark<C1, C2> { TupleAxisMark(c1, c2) }
}
public struct TupleAxisMark<A: AxisMark, B: AxisMark>: AxisMark { init(_ a: A, _ b: B) {} }

public struct AxisMarks<Content: Charts.AxisMark>: View {
    public init(values: AxisMarkValues = .automatic, @AxisMarkBuilder content: () -> Content) {}
    public var body: some View { EmptyView() }
}
public struct AxisMarkValues {
    public static let automatic = AxisMarkValues()
    public static func stride(by: Calendar.Component, count: Int = 1) -> AxisMarkValues { AxisMarkValues() }
}
public protocol AxisMark {}
public struct AxisValueLabel: AxisMark, View {
    public init(format: Date.FormatStyle) {}
    public init(text: Text) {}
    public var body: some View { EmptyView() }
}
public struct AxisGridLine: AxisMark, View {
    public init(centered: Bool = true, stroke: StrokeStyle? = nil) {}
    public var body: some View { EmptyView() }
}
public struct AxisValue: Identifiable {
    public var id: Int { 0 }
    public var index: Int { 0 }
}

public struct ChartLegendVisibility { public init() {} }
public enum ChartLegend {
    public static let hidden = ChartLegendVisibility()
}

extension View {
    public func chartLegend(_ visibility: ChartLegendVisibility) -> some View { self }
    public func chartXAxis(@ViewBuilder _ axis: () -> some View) -> some View { self }
    public func chartYAxis(@ViewBuilder _ axis: () -> some View) -> some View { self }
}
