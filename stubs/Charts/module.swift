// stub module Charts (local harness only) — API surface modeled from the
// original binary's call targets (macOS 26 SDK shapes).
// Real signatures (demangled):
//   Chart.init(content: () -> A) -> Chart<A>
//   BarMark.init(x:y:width:height:stacking:)
//   RuleMark.init(xStart:xEnd:y:) / (y:)
//   PlottableValue.value(LocalizedStringKey, A) -> PlottableValue<A>
//   ChartContent.annotation(position:alignment:spacing:overflowResolution:content:)
//   ChartContent.foregroundStyle(Color)
//   AxisMarks.init(preset:position:values:content:)
//   AxisValueLabel.init(centered:anchor:multiLabelAlignment:collisionResolution:
//                       offsetsMarks:orientation:horizontalSpacing:verticalSpacing:content:)
//   AxisValue.as<A>(A.Type) -> A?
//   View.chartXSelection(value: Binding<P?>) / chartXAxis/chartYAxis(content:)
//   String : Plottable (macOS 26 SDK conformance)

import Foundation
import SwiftUI

public protocol Plottable { }
extension Double: Plottable { }
extension String: Plottable { }
extension Date: Plottable { }
extension Int: Plottable { }

public struct PlottableValue<Value> {
    public static func value(_ name: SwiftUI.LocalizedStringKey,
                             _ value: Value) -> PlottableValue<Value> { fatalError() }
    public static func value(_ name: String,
                             _ value: Value) -> PlottableValue<Value> { fatalError() }
}

public enum MarkDimension {
    case fixed(SwiftUI.CGFloat)
    case ratio(Double)
    case `automatic`
}

public enum MarkStackingMethod {
    case forward
    case center
    case automatic
}

public protocol ChartContent { }

public struct AnyChartContent: ChartContent {
    public init(@ChartContentBuilder _ content: () -> some ChartContent) { fatalError() }
}

@resultBuilder
public enum ChartContentBuilder {
    public static func buildBlock<Content: ChartContent>(_ content: Content) -> Content { content }
    public static func buildOptional<Content: ChartContent>(_ content: Content?) -> _OptionalChartContent<Content> { _OptionalChartContent() }
    public static func buildEither<TrueContent: ChartContent, FalseContent: ChartContent>(
        first: TrueContent) -> _ConditionalChartContent<TrueContent, FalseContent> { fatalError() }
    public static func buildEither<TrueContent: ChartContent, FalseContent: ChartContent>(
        second: FalseContent) -> _ConditionalChartContent<TrueContent, FalseContent> { fatalError() }
    public static func buildExpression<Content: ChartContent>(_ content: Content) -> Content { content }
    public static func buildBlock<each Content: ChartContent>(
        _ content: repeat each Content) -> some ChartContent { _ZeroChartContent() }
}

public struct _ConditionalChartContent<TrueContent: ChartContent, FalseContent: ChartContent>: ChartContent { }

public struct _ZeroChartContent: ChartContent { }
public struct _OptionalChartContent<Content: ChartContent>: ChartContent { }

public struct BarMark: ChartContent {
    public init(x: PlottableValue<String>, y: PlottableValue<Double>,
                width: MarkDimension = .automatic,
                height: MarkDimension = .automatic,
                stacking: MarkStackingMethod = .automatic) { fatalError() }
    public init(x: PlottableValue<Date>, y: PlottableValue<Double>,
                width: MarkDimension = .automatic,
                height: MarkDimension = .automatic,
                stacking: MarkStackingMethod = .automatic) { fatalError() }
}

public struct RuleMark: ChartContent {
    public init(xStart: PlottableValue<Date>, xEnd: PlottableValue<Date>,
                y: PlottableValue<Int>) { fatalError() }
    public init(xStart: PlottableValue<Date>, xEnd: PlottableValue<Date>,
                y: PlottableValue<Double>) { fatalError() }
    public init(y: PlottableValue<Double>) { fatalError() }
}

public struct PointMark: ChartContent {
    public init(x: PlottableValue<Date>, y: PlottableValue<Double>) { fatalError() }
    public init(x: PlottableValue<String>, y: PlottableValue<Double>) { fatalError() }
}

public struct LineMark: ChartContent {
    public init(x: PlottableValue<Date>, y: PlottableValue<Double>) { fatalError() }
}

public enum AnnotationPosition {
    case top, bottom, leading, trailing, overlay, point
}

public struct AnnotationOverflowResolution {
    public struct Boundary { }
    public struct Strategy { }
    public init(boundary: Boundary, strategy: Strategy) { fatalError() }
    public init(boundary: Boundary, strategy: Strategy, limit: SwiftUI.CGFloat) { fatalError() }
    public static var automatic: AnnotationOverflowResolution { fatalError() }
}

public enum AxisMarkPreset { case automatic, extended, relaxed, integer }
public enum AxisMarkPosition { case automatic, top, trailing, leading, bottom }
public struct AxisMarkValues {
    public static var automatic: AxisMarkValues { fatalError() }
    public static func automatic(desiredCount: Int?,
                                 roundLowerBound: Bool? = nil,
                                 roundUpperBound: Bool? = nil) -> AxisMarkValues { fatalError() }
    public static func integers() -> AxisMarkValues { fatalError() }
    public static func integers(by: Double) -> AxisMarkValues { fatalError() }
}

public struct AxisValue {
    public func `as`<P: Plottable>(_ type: P.Type) -> P? { fatalError() }
}

public protocol AxisMark { }

public struct AxisGridLine: AxisMark {
    public init() { fatalError() }
    public func foregroundStyle(_ color: SwiftUI.Color) -> some AxisMark { _ZeroAxisMark() }
}

public struct AxisValueLabel<Label>: AxisMark {
    public init(centered: Bool? = nil,
                anchor: SwiftUI.UnitPoint? = nil,
                multiLabelAlignment: SwiftUI.Alignment? = nil,
                collisionResolution: AnnotationOverflowResolution? = nil,
                offsetsMarks: Bool? = nil,
                orientation: AxisValueLabelOrientation = .automatic,
                horizontalSpacing: SwiftUI.CGFloat? = nil,
                verticalSpacing: SwiftUI.CGFloat? = nil,
                @SwiftUI.ViewBuilder content: () -> Label) { fatalError() }
}

public struct AxisValueLabelOrientation {
    public static var automatic: AxisValueLabelOrientation { fatalError() }
    public static var horizontal: AxisValueLabelOrientation { fatalError() }
    public static var vertical: AxisValueLabelOrientation { fatalError() }
}

public struct AxisValueLabelCollisionResolution {
    public static var automatic: AxisValueLabelCollisionResolution { fatalError() }
    public static var gzip: AxisValueLabelCollisionResolution { fatalError() }
    public static var hide: AxisValueLabelCollisionResolution { fatalError() }
    public static func local(disabled: Bool) -> AxisValueLabelCollisionResolution { fatalError() }
    public static func rotate(degrees: Double) -> AxisValueLabelCollisionResolution { fatalError() }
    public static func truncate(prefix: String = "", suffix: String = "…",
                               maxLength: Int?) -> AxisValueLabelCollisionResolution { fatalError() }
}

@resultBuilder
public enum AxisMarkBuilder {
    public static func buildBlock<Content: AxisMark>(_ content: Content) -> Content { content }
    public static func buildBlock<each Content: AxisMark>(
        _ content: repeat each Content) -> some AxisMark { _ZeroAxisMark() }
}

public struct AxisMarks<Content>: AxisContent {
    public init(preset: AxisMarkPreset = .automatic,
                position: AxisMarkPosition = .automatic,
                values: AxisMarkValues = .automatic,
                @AxisMarkBuilder content: (AxisValue) -> Content) { fatalError() }
}

public protocol AxisContent { }

public struct Chart<Content>: SwiftUI.View {
    public init(@ChartContentBuilder content: () -> Content) { fatalError() }
    public var body: SwiftUI.EmptyView { SwiftUI.EmptyView() }
}

// MARK: - ChartContent modifiers

extension ChartContent {
    public func annotation<Overlay: SwiftUI.View>(
        position: AnnotationPosition,
        alignment: SwiftUI.Alignment = .center,
        spacing: SwiftUI.CGFloat? = nil,
        overflowResolution: AnnotationOverflowResolution = .automatic,
        @SwiftUI.ViewBuilder content: () -> Overlay
    ) -> some ChartContent { _ZeroChartContent() }
    public func foregroundStyle(_ color: SwiftUI.Color) -> some ChartContent { _ZeroChartContent() }
    public func lineStyle(_ strokeStyle: SwiftUI.StrokeStyle) -> some ChartContent { _ZeroChartContent() }
    public func clipShape<S: SwiftUI.Shape>(_ shape: S, style: SwiftUI.FillStyle = SwiftUI.FillStyle()) -> some ChartContent { _ZeroChartContent() }
}

extension SwiftUI.ForEach: ChartContent where Content: ChartContent {
    public init(_ data: Data, @ChartContentBuilder content: (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { fatalError() }
}

// MARK: - View modifiers

extension SwiftUI.View {
    public func chartXSelection<P: Plottable>(value: SwiftUI.Binding<P?>) -> some SwiftUI.View { fatalError() }
    public func chartYSelection<P: Plottable>(value: SwiftUI.Binding<P?>) -> some SwiftUI.View { fatalError() }
    public func chartXAxis<Axis: AxisContent>(@AxisContentBuilder content: () -> Axis) -> some SwiftUI.View { fatalError() }
    public func chartYAxis<Axis: AxisContent>(@AxisContentBuilder content: () -> Axis) -> some SwiftUI.View { fatalError() }
    public func chartOverlay<Overlay: SwiftUI.View>(@SwiftUI.ViewBuilder overlay: () -> Overlay) -> some SwiftUI.View { fatalError() }
    public func chartBackground<Background: SwiftUI.View>(@SwiftUI.ViewBuilder background: () -> Background) -> some SwiftUI.View { fatalError() }
}

@resultBuilder
public enum AxisContentBuilder {
    public static func buildBlock<Content: AxisContent>(_ content: Content) -> Content { content }
    public static func buildOptional<Content: AxisContent>(_ content: Content?) -> Content? { content }
    public static func buildEither<TrueContent: AxisContent, FalseContent: AxisContent>(
        first: TrueContent) -> _ConditionalAxisContent<TrueContent, FalseContent> { fatalError() }
    public static func buildEither<TrueContent: AxisContent, FalseContent: AxisContent>(
        second: FalseContent) -> _ConditionalAxisContent<TrueContent, FalseContent> { fatalError() }
    public static func buildExpression<Content: AxisContent>(_ content: Content) -> Content { content }
    public static func buildBlock<each Content: AxisContent>(
        _ content: repeat each Content) -> some AxisContent { _ZeroAxisContent() }
}

public struct _ZeroAxisContent: AxisContent { }
public struct _ConditionalAxisContent<TrueContent: AxisContent, FalseContent: AxisContent>: AxisContent { }

public struct _ZeroAxisMark: AxisMark { }
