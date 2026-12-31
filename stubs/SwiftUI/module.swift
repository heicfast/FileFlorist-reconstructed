// SwiftUI stub (local typecheck harness only — never shipped).
// API surface guided by the original binary's demangled GOT imports plus the
// standard SwiftUI API the reconstructed views use.
import Accessibility
import Observation
@_exported import Foundation
@_exported import CoreGraphics
@_exported import CoreImage
@_exported import ImageIO

// MARK: - Core protocol

@resultBuilder
public struct ViewBuilder {
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<Content: View>(_ content: Content) -> Content { content }
    public static func buildBlock<C0: View, C1: View>(_ c0: C0, _ c1: C1) -> TupleView<(C0, C1)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleView<(C0, C1, C2)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TupleView<(C0, C1, C2, C3)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> TupleView<(C0, C1, C2, C3, C4)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> TupleView<(C0, C1, C2, C3, C4, C5)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> TupleView<(C0, C1, C2, C3, C4, C5, C6)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View, C8: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7, C8)> { fatalError() }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View, C8: View, C9: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)> { fatalError() }
    public static func buildOptional<Content: View>(_ content: Content?) -> Content? { content }
    public static func buildEither<TrueContent: View, FalseContent: View>(first: TrueContent) -> _ConditionalContent<TrueContent, FalseContent> { fatalError() }
    public static func buildEither<TrueContent: View, FalseContent: View>(second: FalseContent) -> _ConditionalContent<TrueContent, FalseContent> { fatalError() }
    public static func buildIf<Content: View>(_ content: Content?) -> Content? { content }
    public static func buildLimitedAvailability<Content: View>(_ content: Content) -> AnyView { AnyView(content) }
    public static func buildExpression<Content: View>(_ expression: Content) -> Content { expression }
}

public protocol View {
    associatedtype Body: View
    @ViewBuilder var body: Body { get }
}

public struct EmptyView: View {
    public init() {}
    public var body: Never { fatalError() }
}
extension Never: View { public var body: EmptyView { EmptyView() } }

public struct TupleView<T>: View { public init(_ value: T) {}; public var body: EmptyView { EmptyView() } }
public struct _ConditionalContent<A: View, B: View>: View { public var body: EmptyView { EmptyView() } }
extension Optional: View where Wrapped: View { public var body: some View { fatalError() } }
public struct ModifiedContent<Content: View, Modifier>: View {
    public var body: EmptyView { EmptyView() }
}

public struct GridItem: Sendable {
    public enum Size { case flexible(minimum: CGFloat? = nil, maximum: CGFloat? = nil), fixed(CGFloat), adaptive(minimum: CGFloat, maximum: CGFloat? = nil) }
    public var size: Size
    public var spacing: CGFloat?
    public var alignment: Alignment?
    public init(_ size: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) { self.size = size; self.spacing = spacing; self.alignment = alignment }
    public static func adaptive(minimum: CGFloat, maximum: CGFloat? = nil) -> GridItem { GridItem(.adaptive(minimum: minimum, maximum: maximum)) }
    public static func fixed(_ value: CGFloat) -> GridItem { GridItem(.fixed(value)) }
    public static func flexible() -> GridItem { GridItem(.flexible()) }
}
public struct LazyVGrid: View {
    public init(columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> any View) {}
    public var body: EmptyView { EmptyView() }
}
public struct AnyView: View {
    public init<V: View>(_ view: V) {}
    public var body: EmptyView { EmptyView() }
}

// MARK: - Layout containers

public struct VStack<Content: View>: View {
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct HStack<Content: View>: View {
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct ZStack<Content: View>: View {
    public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct ScrollViewReader<Content: View>: View {
    public init(@ViewBuilder content: (ScrollViewProxy) -> Content) { fatalError() }
    public var body: EmptyView { EmptyView() }
}
public struct ScrollViewProxy {
    public func scrollTo(_ id: some Hashable, anchor: UnitPoint? = nil) { fatalError() }
}
public struct ScrollView<Content: View>: View {
    public func scrollBounceBehavior(_ behavior: ScrollBounceBehavior, axes: Axis.Set = [.vertical]) -> ScrollView<Content> { self }
    public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct LazyVStack<Content: View>: View {
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct LazyHStack<Content: View>: View {
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct List<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
    public init<S: Hashable>(selection: Binding<S>?, @ViewBuilder content: () -> Content) {}
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) where Content == Text {}
    public init<Data: RandomAccessCollection, RowContent: View>(_ data: Data, @ViewBuilder rowContent: (Data.Element) -> RowContent) where Content == RowContent {}
    public var body: EmptyView { EmptyView() }
}
public struct ForEach<Data: RandomAccessCollection, ID, Content> where ID: Hashable {
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: (Data.Element) -> Content) where Content: View {}
    /// ForEach($items) — a binding to a collection hands each row a Binding to its element.
    public init(_ data: Binding<Data>, @ViewBuilder content: @escaping (Binding<Data.Element>) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID, Content: View {}
    public init(_ data: Range<Int>, @ViewBuilder content: (Int) -> Content) where Data == Range<Int>, ID == Int, Content: View {}
    public init(_ data: Data, @ViewBuilder content: (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID, Content: View {}
}
extension ForEach: View where Content: View {
    public var body: EmptyView { EmptyView() }
}

public struct Group<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct GroupBox<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
    public init(titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct Section<Parent: View, Content: View, Footer: View>: View {
    public init(@ViewBuilder content: () -> Content) where Parent == EmptyView, Footer == EmptyView {}
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) where Parent == EmptyView, Footer == EmptyView {}
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) where Footer == EmptyView {}
    public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) where Parent == EmptyView {}
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent, @ViewBuilder footer: () -> Footer) {}
    public var body: EmptyView { EmptyView() }
}
public struct Form<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
// SDK shape (macOS 13+): FormStyle / GroupedFormStyle + View.formStyle(_:) —
// ProPane's `.formStyle(.grouped)` (binary: GroupedFormStyle.metadataAccessor + formStyle stub call).
public protocol FormStyle {}
public struct GroupedFormStyle: FormStyle { public init() {} }
public extension FormStyle where Self == GroupedFormStyle { static var grouped: GroupedFormStyle { GroupedFormStyle() } }
public extension View { func formStyle<S: FormStyle>(_ style: S) -> some View { self } }

// --- Blossom session: split view visibility (local typecheck surface) ---
public enum NavigationSplitViewVisibility: Sendable, Equatable {
    case automatic, detailOnly, all, doubleDetail
}

public struct NavigationSplitView<Sidebar: View, Detail: View>: View {
    public init(@ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) {}
    public var body: EmptyView { EmptyView() }
}
public struct GlassAlias { public static let regular = GlassAlias(); public static let clear = GlassAlias()
    public func interactive() -> GlassAlias { self }
    public func clear() -> GlassAlias { self } }
public protocol TransferableAlias {}
/// The .title toolbar kind for toolbar(removing:).
public struct ToolbarTitleAlias: Sendable { public static var title: ToolbarTitleAlias { ToolbarTitleAlias() } }

/// How a scroll view bounces. macOS 26 API shape.
public enum ScrollBounceBehavior: Sendable {
    case automatic
    case always
    case basedOnSize
}
public struct SettingsLink<Label: View>: View {
    public init(@ViewBuilder label: () -> Label) {}
    public var body: EmptyView { EmptyView() }
}
public struct NavigationStack<Content: View>: View {
    public init(@ViewBuilder path: () -> Content) {}
    public init(path: Binding<[Any]>, @ViewBuilder root: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
/// macOS 15+ TabView API: `TabView(selection:) { Tab(…) { … } … }` — the
/// TabContentBuilder chain ties each Tab's SelectionValue to the TabView's
/// (the real API's shape; only the type-checking skeleton is stubbed).
public protocol TabContent {
    associatedtype TabValue: Hashable
}
public struct Tab<SelectionValue: Hashable, Content: View>: View, TabContent {
    public typealias TabValue = SelectionValue
    public init(_ title: LocalizedStringKey, systemImage: String, value: SelectionValue, @ViewBuilder content: () -> Content) {}
    public init(_ title: LocalizedStringKey, image: String, value: SelectionValue, @ViewBuilder content: () -> Content) {}
    public init(_ title: LocalizedStringKey, value: SelectionValue, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
@resultBuilder
public struct TabContentBuilder<SelectionValue: Hashable> {
    public static func buildBlock<C: TabContent>(_ c: C) -> C where C.TabValue == SelectionValue { c }
    public static func buildBlock<A: TabContent, B: TabContent>(_ a: A, _ b: B) -> TupleView<(A, B)> where A.TabValue == SelectionValue, B.TabValue == SelectionValue { TupleView((a, b)) }
    public static func buildBlock<A: TabContent, B: TabContent, C: TabContent>(_ a: A, _ b: B, _ c: C) -> TupleView<(A, B, C)> where A.TabValue == SelectionValue, B.TabValue == SelectionValue, C.TabValue == SelectionValue { TupleView((a, b, c)) }
    public static func buildBlock<A: TabContent, B: TabContent, C: TabContent, D: TabContent>(_ a: A, _ b: B, _ c: C, _ d: D) -> TupleView<(A, B, C, D)> where A.TabValue == SelectionValue, B.TabValue == SelectionValue, C.TabValue == SelectionValue, D.TabValue == SelectionValue { TupleView((a, b, c, d)) }
    public static func buildBlock<A: TabContent, B: TabContent, C: TabContent, D: TabContent, E: TabContent>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E) -> TupleView<(A, B, C, D, E)> where A.TabValue == SelectionValue, B.TabValue == SelectionValue, C.TabValue == SelectionValue, D.TabValue == SelectionValue, E.TabValue == SelectionValue { TupleView((a, b, c, d, e)) }
    public static func buildBlock<A: TabContent, B: TabContent, C: TabContent, D: TabContent, E: TabContent, F: TabContent>(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F) -> TupleView<(A, B, C, D, E, F)> where A.TabValue == SelectionValue, B.TabValue == SelectionValue, C.TabValue == SelectionValue, D.TabValue == SelectionValue, E.TabValue == SelectionValue, F.TabValue == SelectionValue { TupleView((a, b, c, d, e, f)) }
}
public struct TabView<SelectionValue: Hashable, Content: View>: View {
    public init(selection: Binding<SelectionValue>?, @TabContentBuilder<SelectionValue> content: () -> Content) { fatalError("stub") }
    public init(@ViewBuilder content: () -> Content) where SelectionValue == Never { fatalError("unused") }
    public var body: EmptyView { EmptyView() }
}
public extension ForEach where Content: View {
    func onMove(perform action: ((IndexSet, Int) -> ())?) -> some View { self }
}
public extension MutableCollection {
    func move(fromOffsets source: IndexSet, toOffset destination: Int) {}
}
public struct Divider: View {
    public init() {}
    public var body: EmptyView { EmptyView() }
}
public struct Spacer: View {
    public init(minLength: CGFloat? = nil) {}
    public init() {}
    public var body: EmptyView { EmptyView() }
}
public struct GeometryReader<Content: View>: View {
    public init(@ViewBuilder content: @escaping (GeometryProxy) -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct GeometryProxy {
    public var size: CGSize { fatalError() }
    public var safeAreaInsets: EdgeInsets { fatalError() }
    public func frame(in coordinateSpace: CoordinateSpace) -> CGRect { fatalError() }
}
public struct OverlayAlignment {}

// MARK: - Text, images, colors

public struct Text: View {
    /// (iOS 18 / macOS 15) draws the text through a TextRenderer (GlyphReveal 0x1002e36ac): View.textRenderer(_:).
    public func textRenderer<R: TextRenderer>(_ renderer: R) -> some View { self }
    public init(_ key: LocalizedStringKey) {}
    public init<S: StringProtocol>(_ content: S) {}
    public init(_ content: AttributedString) {}
    public init(verbatim: String) {}
    public init(_ date: Date, style: Text.DateStyle) {}
    public init<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatOutput == String {}
    public var body: EmptyView { EmptyView() }
    public func font(_ font: Font?) -> Text { self }
    public func fontWeight(_ weight: Font.Weight?) -> Text { self }
    public func foregroundStyle<S: ShapeStyle>(_ style: S) -> Text { self }
    public func foregroundColor(_ color: Color?) -> Text { self }
    public func multilineTextAlignment(_ alignment: TextAlignment) -> Text { self }
    public func lineLimit(_ limit: Int?) -> Text { self }
    public func truncationMode(_ mode: Text.TruncationMode) -> Text { self }
    public func strikethrough(_ active: Bool = true, color: Color? = nil) -> Text { self }
    public func underline(_ active: Bool = true, color: Color? = nil) -> Text { self }
    public func monospacedDigit() -> Text { self }
    public func tracking(_ tracking: CGFloat) -> Text { self }
    public func textCase(_ value: TextCase?) -> Text { self }
    public typealias Case = TextCase
    public func kerning(_ kerning: CGFloat) -> Text { self }
    public static func + (lhs: Text, rhs: Text) -> Text { lhs }
    public func italic(_ active: Bool = true) -> Text { self }
    public func bold(_ active: Bool = true) -> Text { self }
    public struct LineStyle: Sendable, Hashable {
        public struct Pattern: Sendable, Hashable { public init() {} }
        public static let single = LineStyle()
        public init(pattern: Pattern = Pattern(), color: Color? = nil, lineWidth: CGFloat? = nil) {}
    }
    public enum TruncationMode { case head, middle, tail }
    public enum DateStyle { case time, date, relative, offset, timer, complete }
}
public enum ContentMode { case fill, fit }
public struct Image: View {
    public func imageScale(_ scale: Image.Scale) -> Image { self }
    public enum Scale { case small, medium, large }
    // Real SwiftUI Image modifiers (they keep the Image type).
    public func resizable(capInsets: EdgeInsets = EdgeInsets(), resizingMode: Image.ResizingMode = .stretch) -> Image { self }
    public enum ResizingMode { case tile, stretch }
    public func scale(_ scale: CGFloat) -> Image { self }
    public func orientation(_ orientation: Image.Orientation) -> Image { self }
    public init(decorative name: String, scale: CGFloat = 1.0, orientation: Image.Orientation = .up) {}
    public func aspectRatio(_ aspectRatio: CGFloat? = nil, contentMode: ContentMode) -> Image { self }

    public init(_ name: String, bundle: Bundle? = nil) {}
    public init(systemName: String) {}
    public init(uiImage: Any) {}
    public init(nsImage: Any) {}
    // real API (macOS 12+): decorative CGImage with a scale factor
    public init(decorative cgImage: CGImage, scale: CGFloat) {}
    public init(decorative cgImage: CGImage, scale: CGFloat, orientation: Image.Orientation) {}
    public enum Orientation { case up, down, left, right, upMirrored, downMirrored, leftMirrored, rightMirrored }
    public var body: EmptyView { EmptyView() }
    public func resizable() -> Image { self }
    public func renderingMode(_ mode: Image.TemplateRenderingMode?) -> Image { self }
    public func interpolation(_ quality: Image.Interpolation) -> Image { self }
    public enum TemplateRenderingMode { case template, original }
    public enum Interpolation { case none, low, medium, high }
}
public struct Label<Title: View, Icon: View>: View {
    public init(@ViewBuilder title: () -> Title, @ViewBuilder icon: () -> Icon) {}
    public var body: EmptyView { EmptyView() }
}

public struct Color: Hashable, Sendable {
    public init() {}
    public enum RGBColorSpace: Sendable, Hashable { case sRGB, sRGBLinear, displayP3 }
    public init(_ colorSpace: Color.RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) {}
    public init(hue: Double, saturation: Double, brightness: Double, opacity: Double = 1) {}
    public init(_ colorSpace: Color.RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) {}  // SeasonVignette's snow (0x1002679e8: …5white7opacity…)
    public init(_ name: String, bundle: Bundle? = nil) {}
    /// macOS 26 SDK accepts any ShapeStyle (Color is one) — keeps
    /// `Color(Studio.x)` call sites compiling like the real SDK does.
    public init(_ style: some ShapeStyle) {}
    public init(_ color: Color) {}
    public static let red = Color()
    public static let orange = Color()
    public static let yellow = Color()
    public static let green = Color()
    public static let mint = Color()
    public static let teal = Color()
    public static let cyan = Color()
    public static let blue = Color()
    public static let indigo = Color()
    public static let purple = Color()
    public static let pink = Color()
    public static let brown = Color()
    public static let white = Color()
    public static let gray = Color()
    public static let black = Color()
    public static let clear = Color()
    public static let primary = Color()
    public static let secondary = Color()
    public static let accentColor = Color()
    public func opacity(_ opacity: Double) -> Color { self }
}


public struct Font: Hashable, Sendable {
    public static let largeTitle = Font()
    public static let title = Font()
    public static let title2 = Font()
    public static let title3 = Font()
    public static let headline = Font()
    public static let subheadline = Font()
    public static let body = Font()
    public static let callout = Font()
    public static let footnote = Font()
    public static let caption = Font()
    public static let caption2 = Font()
    public static let system = Font()
    public static func system(size: CGFloat, weight: Font.Weight? = nil, design: Font.Design? = nil) -> Font { Font() }
    public static func custom(_ name: String, size: CGFloat) -> Font { Font() }
    public static func custom(_ name: String, fixedSize: CGFloat) -> Font { Font() }
    public func weight(_ weight: Font.Weight) -> Font { self }
    public func monospacedDigit() -> Font { self }
    public func bold() -> Font { self }
    public func italic() -> Font { self }
    public struct Weight: Hashable, Sendable {
        public static let ultraLight = Weight()
        public static let thin = Weight()
        public static let light = Weight()
        public static let regular = Weight()
        public static let medium = Weight()
        public static let semibold = Weight()
        public static let bold = Weight()
        public static let heavy = Weight()
        public static let black = Weight()
    }
    public struct Design: Hashable, Sendable {
        public static let `default` = Design()
        public static let serif = Design()
        public static let rounded = Design()
        public static let monospaced = Design()
    }
}

// MARK: - Alignment & layout auxiliaries

public struct HorizontalAlignment: Sendable {
    public static let leading = HorizontalAlignment()
    public static let center = HorizontalAlignment()
    public static let trailing = HorizontalAlignment()
    public init(_ID: Int = 0) {}
}
public struct VerticalAlignment: Sendable {
    public static let top = VerticalAlignment()
    public static let center = VerticalAlignment()
    public static let bottom = VerticalAlignment()
    public static let firstTextBaseline = VerticalAlignment()
    public static let lastTextBaseline = VerticalAlignment()
}
public struct Alignment: Sendable {
    public static let center = Alignment(horizontal: .center, vertical: .center)
    public static let leading = Alignment(horizontal: .leading, vertical: .center)
    public static let trailing = Alignment(horizontal: .trailing, vertical: .center)
    public static let top = Alignment(horizontal: .center, vertical: .top)
    public static let bottom = Alignment(horizontal: .center, vertical: .bottom)
    public static let topLeading = Alignment(horizontal: .leading, vertical: .top)
    public static let topTrailing = Alignment(horizontal: .trailing, vertical: .top)
    public static let bottomLeading = Alignment(horizontal: .leading, vertical: .bottom)
    public static let bottomTrailing = Alignment(horizontal: .trailing, vertical: .bottom)
    public init(horizontal: HorizontalAlignment, vertical: VerticalAlignment) {}
}
public struct TextAlignment: Sendable {
    public static let leading = TextAlignment()
    public static let center = TextAlignment()
    public static let trailing = TextAlignment()
}
public struct Axis: Sendable {
    public struct Set: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let horizontal = Set(rawValue: 1)
        public static let vertical = Set(rawValue: 2)
    }
}
public enum CoordinateSpace: Hashable, Sendable {
    case local, global, named(AnyHashable)
    public struct NamedCoordinateSpace: Hashable, Sendable { public init(_ name: String) {} }
}
public struct EdgeInsets: Sendable {
    public var top: CGFloat = 0, leading: CGFloat = 0, bottom: CGFloat = 0, trailing: CGFloat = 0
    public init(_all: CGFloat) {}
    public init(top: CGFloat = 0, leading: CGFloat = 0, bottom: CGFloat = 0, trailing: CGFloat = 0) {}
    public init() {}
}
public struct PinnedScrollableViews: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let sectionHeaders = PinnedScrollableViews(rawValue: 1)
    public static let sectionFooters = PinnedScrollableViews(rawValue: 2)
}
public enum Visibility: Hashable, Sendable { case automatic, visible, hidden, gone }
public struct ProposedViewSize: Sendable {
    public var width: CGFloat?, height: CGFloat?
    public init(width: CGFloat?, height: CGFloat?) { self.width = width; self.height = height }
    public static let unspecified = ProposedViewSize(width: nil, height: nil)
    public static let zero = ProposedViewSize(width: 0, height: 0)
    public static let infinity = ProposedViewSize(width: .infinity, height: .infinity)
}

// MARK: - LocalizedStringKey

public struct LocalizedStringKey: ExpressibleByStringLiteral, Hashable, Sendable {
    public init(_ value: String) {}
    public init(stringLiteral value: String) {}
}
extension LocalizedStringKey: ExpressibleByStringInterpolation {
    public struct StringInterpolation: StringInterpolationProtocol {
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) {}
        public mutating func appendInterpolation(_ value: String) {}
        public mutating func appendInterpolation(_ value: Int) {}
        public mutating func appendInterpolation(_ value: Double) {}
        public mutating func appendInterpolation(_ value: any CustomStringConvertible) {}
    }
    public init(stringInterpolation: StringInterpolation) {}
}

// MARK: - Property wrappers

@propertyWrapper
public struct State<Value> {
    public init(wrappedValue value: Value) { fatalError() }
    /// real API: the spelling a custom init uses to seed a @State
    /// (`_thumbnail = State(initialValue:)`, FileTile.init 0x1002dc2b8)
    public init(initialValue value: Value) { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set { fatalError() } }
    public var projectedValue: Binding<Value> { fatalError() }
}
@propertyWrapper
public struct LazyState<Value> {
    public init(wrappedValue value: Value) { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set { fatalError() } }
    public var projectedValue: Binding<Value> { fatalError() }
}
@propertyWrapper
@dynamicMemberLookup
public struct Binding<Value> {
    public static func constant(_ value: Value) -> Binding<Value> { fatalError() }
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set { fatalError() } }
    public var projectedValue: Binding<Value> { self }
    public func animation(_ animation: Animation? = .default) -> Binding<Value> { self }
    public subscript<Subject>(dynamicMember keyPath: WritableKeyPath<Value, Subject>) -> Binding<Subject> { fatalError() }
}
/// SwiftUI: an @Observable instance's `$self` (what `$session.items` expands to).
public extension Observable { var projectedValue: Bindable<Self> { Bindable(wrappedValue: self) } }
@propertyWrapper
@dynamicMemberLookup
public struct Bindable<Value> {
    public var wrappedValue: Value
    public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
    public init(_ value: Value) { wrappedValue = value }
    public init(_ value: Value?) { fatalError() }
    public var projectedValue: Bindable<Value> { self }
    public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>) -> Binding<Subject> { fatalError() }
}
@propertyWrapper
@dynamicMemberLookup
public struct Environment<Value>: DynamicProperty {
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) { fatalError() }
    public init(_ objectType: Value.Type) { fatalError() }
    public init(wrappedValue: Value) { fatalError() }
    public subscript<T>(dynamicMember keyPath: KeyPath<Value, T>) -> T { fatalError() }
    public var wrappedValue: Value { fatalError() }
}
@propertyWrapper
public struct ObservedObject<ObjectType: ObservableObject>: DynamicProperty {
    public init(wrappedValue objectType: ObjectType) { fatalError() }
    public var wrappedValue: ObjectType { fatalError() }
    public var projectedValue: ObservedObject.Wrapper { fatalError() }
    @dynamicMemberLookup public struct Wrapper {
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> { fatalError() }
    }
}
@propertyWrapper
public struct StateObject<ObjectType: ObservableObject>: DynamicProperty {
    public init(wrappedValue thunk: @autoclosure @escaping () -> ObjectType) { fatalError() }
    public var wrappedValue: ObjectType { fatalError() }
    public var projectedValue: ObservedObject<ObjectType>.Wrapper { fatalError() }
}
@propertyWrapper
public struct EnvironmentObject<ObjectType: ObservableObject>: DynamicProperty {
    public init() { fatalError() }
    public var wrappedValue: ObjectType { fatalError() }
}
@propertyWrapper
public struct SceneStorage<Value>: DynamicProperty {
    public init(wrappedValue value: Value) { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set { fatalError() } }
}
@propertyWrapper
public struct AppStorage<Value>: DynamicProperty {
    public init(wrappedValue value: Value) { fatalError() }
    public init(_ key: String) { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set { fatalError() } }
}
@propertyWrapper
public struct FocusedValue<Value>: DynamicProperty {
    public init() { fatalError() }
    public var wrappedValue: Value? { get { fatalError() } set { fatalError() } }
}
@propertyWrapper
public struct Namespace<ID>: DynamicProperty {
    public init() { fatalError() }
    public var wrappedValue: Namespace.ID { fatalError() }
    public struct ID: Hashable { public init() {} }
}
@propertyWrapper
public struct ScaledMetric<Value> {
    public init(wrappedValue value: Value) { fatalError() }
    public var wrappedValue: Value { fatalError() }
}

public protocol DynamicProperty {}
public protocol ObservableObject: AnyObject {
    associatedtype ObjectWillChangePublisher: Publisher where ObjectWillChangePublisher.Failure == Never
    var objectWillChange: ObjectWillChangePublisher { get }
}
public protocol Publisher {
    associatedtype Output
    associatedtype Failure: Error
}

// --- Combine (the harness has no Combine module; what the sources use) ---
public protocol ConnectablePublisher: Publisher {
    func connect() -> AnyCancellable
}
public struct AnyCancellable {
    public func cancel() {}
}
public enum Publishers {}
public extension Publishers {
    struct Autoconnect<Upstream: Publisher>: Publisher where Upstream.Failure == Never {
        public typealias Output = Upstream.Output
        public typealias Failure = Never
        public var upstream: Upstream
        public init(_ upstream: Upstream) { self.upstream = upstream }
        public func connect() -> AnyCancellable { AnyCancellable() }
    }
}
public extension Publisher where Failure == Never {
    func autoconnect() -> Publishers.Autoconnect<Self> { Publishers.Autoconnect(self) }
}
public struct NotificationPublisher: Publisher {
    public typealias Output = Foundation.Notification
    public typealias Failure = Never
    public init(center: Foundation.NotificationCenter, name: Foundation.Notification.Name, object: Any? = nil) {}
    public func connect() -> AnyCancellable { AnyCancellable() }
}
public extension Foundation.NotificationCenter {
    func publisher(for name: Foundation.Notification.Name, object: Any? = nil) -> NotificationPublisher { NotificationPublisher(center: self, name: name, object: object) }
}
public struct TimerPublisher: Publisher {
    public typealias Output = Foundation.Date
    public typealias Failure = Never
    public init(interval: Double, tolerance: Double? = nil, runLoop: Foundation.RunLoop = .main, mode: Foundation.RunLoop.Mode = .default, options: Foundation.RunLoop.SchedulerOptions? = nil) {}
    public func connect() -> AnyCancellable { AnyCancellable() }
}
public extension Foundation.RunLoop {
    struct SchedulerOptions {}
}
public extension Foundation.Timer {
    static func publish(every interval: Double, tolerance: Double? = nil, on runLoop: Foundation.RunLoop = .main, in mode: Foundation.RunLoop.Mode = .common, options: Foundation.RunLoop.SchedulerOptions? = nil) -> TimerPublisher {
        TimerPublisher(interval: interval, tolerance: tolerance, runLoop: runLoop, mode: mode, options: options)
    }
}

// --- TextSelectability (macOS 13+): .textSelection(.enabled) ---
public protocol TextSelectability: Sendable {
    static var enabled: EnabledTextSelectability { get }
    static var disabled: DisabledTextSelectability { get }
}
public struct EnabledTextSelectability: TextSelectability {
    public static var enabled: EnabledTextSelectability { EnabledTextSelectability() }
    public static var disabled: DisabledTextSelectability { DisabledTextSelectability() }
}
public struct DisabledTextSelectability: TextSelectability {
    public static var enabled: EnabledTextSelectability { EnabledTextSelectability() }
    public static var disabled: DisabledTextSelectability { DisabledTextSelectability() }
}
public extension View {
    func textSelection<S: TextSelectability>(_ selectability: S) -> some View { self }
    func textSelection<S: TextSelectability>(_ selectability: S?) -> some View { self }
}
public extension ObservableObject where ObjectWillChangePublisher == ObservableObjectPublisher {
    var objectWillChange: ObservableObjectPublisher { ObservableObjectPublisher() }
}
public class ObservableObjectPublisher: Publisher {
    public typealias Output = Void
    public typealias Failure = Never
    public func send() {}
}

public struct EnvironmentValues {
    public var font: Font? { get { fatalError() } set { fatalError() } }
    public var foregroundColor: Color? { get { fatalError() } set { fatalError() } }
    public var colorScheme: ColorScheme { get { fatalError() } set { fatalError() } }
    public var controlActiveState: ControlActiveState { get { fatalError() } set { fatalError() } }
    public var widgetFamily: WidgetFamily { get { fatalError() } set { fatalError() } }
    public var isEnabled: Bool { get { fatalError() } set { fatalError() } }
    public var lineLimit: Int? { get { fatalError() } set { fatalError() } }
    public var truncationMode: Text.TruncationMode { get { fatalError() } set { fatalError() } }
    public var multilineTextAlignment: TextAlignment { get { fatalError() } set { fatalError() } }
    public var dismiss: DismissAction { fatalError() }
    public var openWindow: OpenWindowAction { fatalError() }
    public var openSettings: OpenSettingsAction { fatalError() }
    public var scenePhase: ScenePhase { fatalError() }
    public var animation: Animation? { get { fatalError() } set { fatalError() } }
    public var displayScale: CGFloat { fatalError() }
    public var timeZone: TimeZone { get { fatalError() } set { fatalError() } }
    public var calendar: Calendar { get { fatalError() } set { fatalError() } }
    public var locale: Locale { get { fatalError() } set { fatalError() } }
    public var reduction: Bool { fatalError() }
    public var accessibilityReduceMotion: Bool { fatalError() }
    public var accessibilityDifferentiateWithoutColor: Bool { fatalError() }
    public var contentTransition: ContentTransition { get { fatalError() } set { fatalError() } }
    public subscript<K: EnvironmentKey>(key: K.Type) -> K.Value { get { fatalError() } set { fatalError() } }
}
public protocol EnvironmentKey {
    associatedtype Value
    static var defaultValue: Value { get }
}
public enum ColorScheme: Sendable, Hashable { case light, dark }
public enum ScenePhase: Sendable, Hashable { case active, inactive, background }

public struct DismissAction {
    public func callAsFunction() {}
}
public struct OpenWindowAction {
    public func callAsFunction(id: String) {}
    public func callAsFunction(value: any Hashable) {}
}
public struct OpenSettingsAction {
    public func callAsFunction() {}
}

// MARK: - Shapes & styles

public protocol ShapeStyle { }
public extension ShapeStyle {
    // iOS 17 / macOS 14+: some ShapeStyle.opacity(_:)
    func opacity(_ opacity: Double) -> some ShapeStyle { self }
}
// macOS 26: GlassEffectContainer(spacing:) { … }
public struct GlassEffectContainer<Content: View>: View {
    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
    public var body: some View { EmptyView() }
}
public extension ShapeStyle where Self == Color { static var rectangle: Color { Color() } }
extension Color: ShapeStyle {}
public struct HierarchicalShapeStyle: ShapeStyle {
    public static let primary = HierarchicalShapeStyle()
    public static let secondary = HierarchicalShapeStyle()
    public static let tertiary = HierarchicalShapeStyle()
    public static let quaternary = HierarchicalShapeStyle()
}
extension ShapeStyle where Self == Color {
    public static var green: Color { Color() }
    public static var orange: Color { Color() }
    public static var yellow: Color { Color() }
    public static var mint: Color { Color() }
    public static var teal: Color { Color() }
    public static var indigo: Color { Color() }
    public static var brown: Color { Color() }
    public static var purple: Color { Color() }
}
extension ShapeStyle where Self == HierarchicalShapeStyle {
    public static var primary: HierarchicalShapeStyle { HierarchicalShapeStyle() }
    public static var secondary: HierarchicalShapeStyle { HierarchicalShapeStyle() }
    public static var tertiary: HierarchicalShapeStyle { HierarchicalShapeStyle() }
    public static var quaternary: HierarchicalShapeStyle { HierarchicalShapeStyle() }
    public static var quinary: HierarchicalShapeStyle { HierarchicalShapeStyle() }
}
extension ShapeStyle where Self == Material {
    public static var regularMaterial: Material { Material() }
    public static var thinMaterial: Material { Material() }
    public static var thickMaterial: Material { Material() }
    public static var ultraThinMaterial: Material { Material() }
    public static var barMaterial: Material { Material() }
}
public struct Material: ShapeStyle { public init() {} }
extension ShapeStyle where Self == Color {
    public static var pink: Color { Color() }
    public static var red: Color { Color() }
    public static var gray: Color { Color() }
    public static var white: Color { Color() }
    public static var black: Color { Color() }
    public static var clear: Color { Color() }
}
extension ShapeStyle where Self == LinearGradient {
    public static func linear(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) -> LinearGradient { LinearGradient(colors: colors, startPoint: startPoint, endPoint: endPoint) }
}
public struct ForegroundStyle: ShapeStyle { public init(_ style: any ShapeStyle) {} }
public struct LinearGradient: ShapeStyle {
    public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) {}
    public init(gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) {}
    public init(stops: [Gradient.Stop] = [], startPoint: UnitPoint = .zero, endPoint: UnitPoint = .zero) {}
    public init(_ gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) {}
}
public struct AngularGradient: ShapeStyle {
    public init(colors: [Color], center: UnitPoint) {}
}
public struct RadialGradient: ShapeStyle {
    public init(colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) {}
    public init(gradient: Gradient, center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) {}
}
public struct AnyShapeStyle: ShapeStyle { public init(_ style: any ShapeStyle) {} }
// contentShape(.rect) & co (Welcome.swift SortChoice buttons; without this the
// local checker resolves `.rect` against AnyShapeStyle and fails)
public struct ContentShapeKinds: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let rect = ContentShapeKinds(rawValue: 1)
    public static let ellipse = ContentShapeKinds(rawValue: 2)
    public static let interaction = ContentShapeKinds(rawValue: 4)
    public static let text = ContentShapeKinds(rawValue: 8)
}
extension LinearGradient: View { public var body: some View { fatalError() } }
extension RadialGradient: View { public var body: some View { fatalError() } }
extension AngularGradient: View { public var body: some View { fatalError() } }
extension Color: View { public var body: some View { fatalError() } }
public struct Gradient: Sendable {
    public init(colors: [Color]) {}
    public init(stops: [Stop]) {}
    public struct Stop: Sendable { public init(color: Color, location: CGFloat) {} }
    public var stops: [Stop] { fatalError() }
}
public struct UnitPoint: Sendable, Hashable {
    public var x: CGFloat, y: CGFloat
    public static let zero = UnitPoint(x: 0, y: 0)
    public static let center = UnitPoint(x: 0.5, y: 0.5)
    public init(x: CGFloat, y: CGFloat) { self.x = x; self.y = y }
    public static let top = UnitPoint(x: 0.5, y: 0)
    public static let bottom = UnitPoint(x: 0.5, y: 1)
    public static let leading = UnitPoint(x: 0, y: 0.5)
    public static let trailing = UnitPoint(x: 1, y: 0.5)
    public static let topLeading = UnitPoint(x: 0, y: 0)
    public static let topTrailing = UnitPoint(x: 1, y: 0)
    public static let bottomLeading = UnitPoint(x: 0, y: 1)
    public static let bottomTrailing = UnitPoint(x: 1, y: 1)
    public init() { x = 0.5; y = 0.5 }
}
public protocol Shape: View {
    func path(in rect: CGRect) -> Path
}
extension Shape {
    public var body: EmptyView { EmptyView() }
    public func fill<S: ShapeStyle>(_ content: S, style: FillStyle = FillStyle()) -> some View { EmptyView() }
    public func stroke<S: ShapeStyle>(_ style: S, lineWidth: CGFloat = 1) -> some View { EmptyView() }
    public func stroke<S: ShapeStyle>(_ content: S, style: StrokeStyle) -> some View { EmptyView() }
    public func strokeBorder<S: ShapeStyle>(_ style: S, lineWidth: CGFloat = 1) -> some View { EmptyView() }
    public func strokeBorder<S: ShapeStyle>(_ style: S, style stroke: StrokeStyle) -> some View { EmptyView() }
}
/// Shape.trim(from:to:) wraps the shape (binary: SwiftUI._TrimmedShape<SwiftUI.Circle>).
public struct _TrimmedShape<Content: Shape>: Shape {
    public var content: Content
    public var startFraction: CGFloat
    public var endFraction: CGFloat
    public func path(in rect: CGRect) -> Path { content.path(in: rect) }
}
extension Shape {
    public func trim(from startFraction: CGFloat = 0, to endFraction: CGFloat = 1) -> some Shape {
        _TrimmedShape(content: self, startFraction: startFraction, endFraction: endFraction)
    }
}
public struct Path: Shape, Sendable {
    public init() {}
    public init(_ rect: CGRect) {}
    public init(roundedRect rect: CGRect, cornerRadius: CGFloat) {}
    public init(roundedRect rect: CGRect, cornerRadius: CGFloat, style: RoundedCornerStyle) {}
    public init(roundedRect rect: CGRect, cornerSize: CGSize) {}
    public init(ellipseIn rect: CGRect) {}
    public init(_ callback: (inout Path) -> Void) {}
    public init(_ path: CGPath) {}
    public mutating func addPath(_ path: Path) {}
    public static func ellipse(in rect: CGRect) -> Path { Path() }
    public static func circle(radius: CGFloat, center: CGPoint) -> Path { Path() }
    public var isEmpty: Bool { fatalError() }
    public var boundingBox: CGRect { fatalError() }
    public func path(in rect: CGRect) -> Path { self }
    public mutating func move(to point: CGPoint) {}
    public mutating func addLine(to point: CGPoint) {}
    public mutating func addCurve(to point: CGPoint, control1: CGPoint, control2: CGPoint) {}
    public mutating func addQuadCurve(to point: CGPoint, control: CGPoint) {}
    public mutating func addRect(_ rect: CGRect) {}
    public mutating func addRoundedRect(in rect: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous, transform: CGAffineTransform = .identity) {}
    public mutating func addPath(_ path: Path, transform: CGAffineTransform = .identity) {}
    public mutating func addEllipse(in rect: CGRect) {}
    public mutating func closeSubpath() {}
    public func union(_ other: Path) -> Path { self }
    public func intersection(_ other: Path) -> Path { self }
    public func subtracting(_ other: Path) -> Path { self }
    public func applying(_ transform: CGAffineTransform) -> Path { self }
    public func inset(by amount: CGFloat) -> Path { self }
    public func strokedPath(_ style: StrokeStyle) -> Path { self }
    public func trimmedPath(from: CGFloat, to: CGFloat) -> Path { self }
    public func contains(_ point: CGPoint) -> Bool { false }
}
public extension Shape where Self == Rectangle { static var rectangle: Rectangle { Rectangle() } }
// macOS 14: `.rect` in `.contentShape(.rect)` (Welcome.swift)
public extension ShapeStyle where Self == Rectangle { static var rect: Rectangle { Rectangle() } }
public struct Rectangle: Shape, ShapeStyle {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path() }
}
public struct RoundedRectangle: Shape {
    public init(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) {}
    public init(cornerSize: CGSize, style: RoundedCornerStyle = .continuous) {}
    public func path(in rect: CGRect) -> Path { Path() }
}
public struct UnevenRoundedRectangle: Shape {
    public init(cornerRadii: CornerRadii, style: RoundedCornerStyle = .continuous) {}
    public init(topLeadingRadius: CGFloat = 0, bottomLeadingRadius: CGFloat = 0, bottomTrailingRadius: CGFloat = 0, topTrailingRadius: CGFloat = 0, style: RoundedCornerStyle = .continuous) {}
    public struct CornerRadii: Sendable { public init(topLeading: CGFloat = 0, bottomLeading: CGFloat = 0, bottomTrailing: CGFloat = 0, topTrailing: CGFloat = 0) {} }
    public func path(in rect: CGRect) -> Path { Path() }
}
public struct Circle: Shape {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path() }
}
public struct Capsule: Shape {
    public init(style: RoundedCornerStyle = .continuous) {}
    public func path(in rect: CGRect) -> Path { Path() }
}
public struct Ellipse: Shape {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path() }
}
public enum RoundedCornerStyle: Sendable, Hashable { case circular, continuous }
public struct BlendMode: Hashable, Sendable {
    public static let normal = BlendMode()
    public static let multiply = BlendMode()
    public static let screen = BlendMode()
    public static let overlay = BlendMode()
    public static let plusLighter = BlendMode()
    public static let plusDarker = BlendMode()
}
public struct StrokeStyle: Hashable, Sendable {
    public var lineWidth: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat, dash: [CGFloat], dashPhase: CGFloat
    public init(lineWidth: CGFloat = 1, lineCap: CGLineCap = .butt, lineJoin: CGLineJoin = .miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0) {
        self.lineWidth = lineWidth; self.lineCap = lineCap; self.lineJoin = lineJoin
        self.miterLimit = miterLimit; self.dash = dash; self.dashPhase = dashPhase
    }
}
public enum CGLineCap: Sendable { case butt, round, square }
public enum CGLineJoin: Sendable { case miter, round, bevel }

// MARK: - Animation

public struct Animation: Sendable, Equatable {
    public static let `default` = Animation()
    public static func spring(duration: TimeInterval = 0.5, bounce: Double = 0) -> Animation { Animation() }
    public static func smooth(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation() }
    public static func snappy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation() }
    public static func bouncy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation() }
    public static func easeIn(duration: TimeInterval) -> Animation { Animation() }
    public static func easeOut(duration: TimeInterval) -> Animation { Animation() }
    public static func easeInOut(duration: TimeInterval) -> Animation { Animation() }
    public static func linear(duration: TimeInterval) -> Animation { Animation() }
    public static func spring(response: Double = 0.5, dampingFraction: Double = 0.825, blendDuration: TimeInterval = 0) -> Animation { Animation() }
    public static func interactiveSpring() -> Animation { Animation() }
    public func repeatForever(autoreverses: Bool = true) -> Animation { self }
    public func repeatCount(_ count: Int, autoreverses: Bool = true) -> Animation { self }
    public func delay(_ delay: TimeInterval) -> Animation { self }
    public func speed(_ speed: Double) -> Animation { self }
}
/// Stand-in for SwiftUI.BlurReplaceTransition (macOS 15+).
public struct BlurReplaceTransition {
    public struct Configuration {
        public static let downUp = Configuration()
    }
}

public struct AnyTransition: Sendable {
    public static let identity = AnyTransition()
    public static let opacity = AnyTransition()
    public static let slide = AnyTransition()
    public static let scale = AnyTransition()
    public static let push = AnyTransition()
    public static let move = AnyTransition()
    public static let offset = AnyTransition()
    public static let blur = AnyTransition()
    /// The real API is AnyTransition.blurReplace(_ config: BlurReplaceTransition.Configuration)
    /// (macOS 15+); mirror it so sources compile identically here and on CI.
    public static func blurReplace(_ config: BlurReplaceTransition.Configuration = .downUp) -> AnyTransition { AnyTransition() }
    public static func asymmetric(insertion: AnyTransition, removal: AnyTransition) -> AnyTransition { AnyTransition() }
    public static func modifier<M: ViewModifier>(active: M, identity: M) -> AnyTransition { AnyTransition() }
    public static func move(edge: Edge) -> AnyTransition { AnyTransition() }
    public static func scale(scale: CGFloat = 0.1, anchor: UnitPoint = .center) -> AnyTransition { AnyTransition() }
    public static func offset(x: CGFloat = 0, y: CGFloat = 0) -> AnyTransition { AnyTransition() }
    public func combined(with other: AnyTransition) -> AnyTransition { self }
    public func animation(_ animation: Animation?) -> AnyTransition { self }
}
extension AttributedString {
    public var foregroundColor: Color? {
        get { fatalError() } set { }
    }
    public var strikethroughStyle: Text.LineStyle? {
        get { fatalError() } set { }
    }
}
public struct ContentTransition: Sendable, Hashable {
    public static let identity = ContentTransition()
    public static let opacity = ContentTransition()
    public static let numericTextCountsDown = ContentTransition()
    public static let interpolate = ContentTransition()
    public static func numericText(countsDown: Bool) -> ContentTransition { ContentTransition() }
    public static func numericText() -> ContentTransition { ContentTransition() }
    public static func numericText(value: Double) -> ContentTransition { ContentTransition() }
    // macOS 26: ContentTransition.symbolEffect(_:options:isEnabled:) over
    // DiscreteSymbolEffect & Replaceable — the app uses .symbolEffect(.replace)
    public static func symbolEffect(_ effect: ReplaceEffect) -> ContentTransition { ContentTransition() }
    // macOS 26: the binary's call is ContentTransition.symbolEffect(_:options:)
    // (0x1005f7c1c) with SymbolEffectOptions.default (0x1001e0490).
    public static func symbolEffect(_ effect: ReplaceEffect, options: SymbolEffectOptions = .default) -> ContentTransition { ContentTransition() }
    // the bolt's on/off swap animates through a bounce transition
    public static func symbolEffect(_ effect: BounceSymbolEffect) -> ContentTransition { ContentTransition() }
}
public protocol SymbolEffectMarker {}
public struct ReplaceEffect: SymbolEffectMarker, Sendable, Hashable {
    public static let replace = ReplaceEffect()
}
// BounceSymbolEffect with the .down / .byLayer property chain (macOS 14+):
// `.bounce.down.byLayer` — a bounce on tap, each layer separately.
public struct BounceSymbolEffect: SymbolEffectMarker, Sendable, Hashable {
    public static let bounce = BounceSymbolEffect()
    public var down: BounceSymbolEffect { self }
    public var up: BounceSymbolEffect { self }
    public var byLayer: BounceSymbolEffect { self }
    public var wholeSymbol: BounceSymbolEffect { self }
}
// PulseSymbolEffect (macOS 14+), an indefinite effect driven by isActive.
public struct PulseSymbolEffect: SymbolEffectMarker, Sendable, Hashable {
    public static let pulse = PulseSymbolEffect()
}
public struct SymbolEffectOptions: Sendable, Hashable {
    public static let nonRepeating = SymbolEffectOptions()
    public static let repeating = SymbolEffectOptions()
    public static let `default` = SymbolEffectOptions()
    public static func speed(_ speed: Double) -> SymbolEffectOptions { SymbolEffectOptions() }
}
public enum Edge: Sendable, Hashable {
    case top, leading, bottom, trailing
    public struct Set: OptionSet, Sendable {
        public static let top = Set(rawValue: 1)
        public static let leading = Set(rawValue: 2)
        public static let bottom = Set(rawValue: 4)
        public static let trailing = Set(rawValue: 8)
        public static let all = Set(rawValue: 15)
        public static let horizontal = Set(rawValue: 10)
        public static let vertical = Set(rawValue: 5)
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
    }
}
public struct Angle: Sendable, Hashable {
    public var radians: Double
    public init(radians: Double) { self.radians = radians }
    public init(degrees: Double) { self.radians = degrees * .pi / 180 }
    public var degrees: Double { radians * 180 / .pi }
    public static func degrees(_ d: Double) -> Angle { Angle(degrees: d) }
    public static func radians(_ r: Double) -> Angle { Angle(radians: r) }
    // real API: Angle is SignedNumeric — the arithmetic operators
    public static prefix func - (a: Angle) -> Angle { Angle(radians: -a.radians) }
    public static func + (l: Angle, r: Angle) -> Angle { Angle(radians: l.radians + r.radians) }
    public static func - (l: Angle, r: Angle) -> Angle { Angle(radians: l.radians - r.radians) }
    public static func * (a: Angle, m: Double) -> Angle { Angle(radians: a.radians * m) }
    public static func * (m: Double, a: Angle) -> Angle { Angle(radians: a.radians * m) }
    public static func / (a: Angle, m: Double) -> Angle { Angle(radians: a.radians / m) }
}
public struct CGAffineTransformAlias {}
public struct WithAnimationResult {}
public func withAnimation<Result>(_ animation: Animation? = .default, _ body: () throws -> Result) rethrows -> Result { try body() }

// MARK: - Controls

// real API (macOS 13+): the two-dimensional layout RuleRow's editor uses
public struct Grid<Content: View>: View {
    public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct GridRow<Content: View>: View {
    public init(alignment: Alignment? = nil, @ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}

public struct Button<Label: View>: View {
    public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {}
    public init(@ViewBuilder label: () -> Label, action: @escaping @MainActor () -> Void) { self.init(action: action, label: label) }
    public init(_ titleKey: LocalizedStringKey, action: @escaping @MainActor () -> Void) where Label == Text {}
    public init<S: StringProtocol>(_ title: S, action: @escaping () -> Void) where Label == Text {}
    public init(_ titleKey: LocalizedStringKey, role: ButtonRole? = nil, action: @escaping () -> Void) where Label == Text {}
    public init(role: ButtonRole?, action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label) {}
    public var body: EmptyView { EmptyView() }
}
public enum ButtonRole: Sendable, Hashable { case destructive, cancel }
public struct Toggle<Label: View>: View {
    public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {}
    public init(_ titleKey: LocalizedStringKey, isOn: Binding<Bool>) where Label == Text {}
    public init<S: StringProtocol>(_ title: S, isOn: Binding<Bool>) where Label == Text {}
    public var body: EmptyView { EmptyView() }
}
public struct Slider<Label: View>: View {
    public init(value: Binding<Double>, in range: ClosedRange<Double> = 0...1, step: Double? = nil, @ViewBuilder label: () -> Label) {}
    public init(value: Binding<Double>, in range: ClosedRange<Double> = 0...1, step: Double? = nil, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where Label == EmptyView {}
    public var body: EmptyView { EmptyView() }
}
public struct Picker<Label: View, SelectionValue: Hashable, Content: View>: View {
    public init(selection: Binding<SelectionValue>, @ViewBuilder label: () -> Label, @ViewBuilder content: () -> Content) {}
    public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
    public init(_ titleKey: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) where Label == Text {}
    public init<S: StringProtocol>(_ title: S, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) where Label == Text {}
    public var body: EmptyView { EmptyView() }
}
public struct PickerStyleLabel {}
public func segmentedPickerStyle() -> Int { 0 }
public struct TextField<Label: View>: View {
    // No default for onEditingChanged: real SwiftUI keeps the two overloads
    // distinguishable (the plain "TextField(_, text:)" form compiles there).
    public init<S: StringProtocol>(_ title: S, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void) where Label == Text {}
    public init(_ titleKey: LocalizedStringKey, text: Binding<String>) where Label == Text {}
    public init(text: Binding<String>, prompt: Text? = nil, @ViewBuilder label: () -> Label) {}
    public init<S: StringProtocol>(_ title: S, text: Binding<String>, axis: Axis.Set = .vertical) where Label == Text {}
    public init(_ titleKey: LocalizedStringKey, text: Binding<String>, prompt: Text?) where Label == Text {}
    public var body: EmptyView { EmptyView() }
}
public struct SecureField<Label: View>: View {
    public init(_ titleKey: LocalizedStringKey, text: Binding<String>) where Label == Text {}
    public var body: EmptyView { EmptyView() }
}
public struct TextEditor: View {
    public init(text: Binding<String>) {}
    public var body: EmptyView { EmptyView() }
}
public struct Stepper<Label: View>: View {
    public init(value: Binding<Int>, in range: ClosedRange<Int>, step: Int = 1, @ViewBuilder label: () -> Label) {}
    public init(onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, @ViewBuilder label: () -> Label) {}
    public var body: EmptyView { EmptyView() }
}
public struct DatePicker<Label: View>: View {
    public init(selection: Binding<Date>, displayedComponents: DatePicker.Components = [.date, .hourAndMinute], @ViewBuilder label: () -> Label) {}
    public init(_ titleKey: LocalizedStringKey, selection: Binding<Date>, displayedComponents: DatePicker.Components = [.date, .hourAndMinute]) where Label == Text {}
    public struct Components: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static var hourAndMinute: Components { Components(rawValue: 1) }
        public static var date: Components { Components(rawValue: 2) }
        public static var calendar: Components { Components(rawValue: 4) }
    }
    public var body: EmptyView { EmptyView() }
}
public struct ProgressView<Label: View>: View {
    public init(value: Double, total: Double = 1, @ViewBuilder label: () -> Label = { EmptyView() }) {}
    public init() where Label == EmptyView {}
    public init(@ViewBuilder label: () -> Label) where Label == EmptyView, Label: View {}
    public var body: EmptyView { EmptyView() }
}
public struct Menu<Label: View, Content: View>: View {
    // macOS API order: content first, label last — so `Menu { … } label: { … }`
    // resolves its unlabeled trailing closure to the content builder.
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) where Label == Text {}
    public init(_ titleKey: LocalizedStringKey, action: @escaping () -> Void) where Content == EmptyView {}
    public var body: EmptyView { EmptyView() }
}
public protocol AXChartDescriptorRepresentable {
    func makeChartDescriptor() -> AXChartDescriptor
    func updateChartDescriptor(_ descriptor: AXChartDescriptor)
}

public protocol Animatable {
    associatedtype AnimatableData
    var animatableData: AnimatableData { get set }
}
extension Double: Animatable {
    public var animatableData: Double { get { self } set { } }
}

public protocol ViewModifier {
    associatedtype Body: View
    @ViewBuilder func body(content: _ViewModifier_Content<Self>) -> Self.Body
}
public struct _ViewModifier_Content<M>: View {
    public init() {}
    public var body: EmptyView { EmptyView() }
}
extension ViewModifier { public typealias Content = _ViewModifier_Content<Self> }
public struct ShareLink<Item: SharePreviewable, Label: View>: View {
    public init(item: Item, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) {}
    public init(_ titleKey: LocalizedStringKey, item: Item) where Label == Text {}
    public var body: EmptyView { EmptyView() }
}
public protocol SharePreviewable {}
extension String: SharePreviewable {}
extension URL: SharePreviewable {}
extension URL: TransferableAlias {}
extension String: TransferableAlias {}
public struct Link<Label: View>: View {
    public init(destination: URL, @ViewBuilder label: () -> Label) {}
    public init(_ titleKey: LocalizedStringKey, destination: URL) where Label == Text {}
    public var body: EmptyView { EmptyView() }
}
public struct ControlGroup<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
    public var body: EmptyView { EmptyView() }
}

// MARK: - App & Scene

public protocol App {
    associatedtype Body: Scene
    @MainActor init()
    @SceneBuilder @MainActor var body: Body { get }
}
// @main needs a static main on Linux (the real SwiftUI provides one).
public extension App {
    @MainActor static func main() { } 
}
public extension Scene {
    // macOS 13+: Window.defaultSize(width:height:)
    func defaultSize(width: CGFloat, height: CGFloat) -> some Scene { self }
    func commands<C: Commands>(@CommandsBuilder content: () -> C) -> some Scene { self }
}
public protocol Scene {
    associatedtype Body: Scene
    @SceneBuilder var body: Body { get }
}
// Real SwiftUI's SceneBuilder (arity 1-5) + TupleScene.
@resultBuilder public struct SceneBuilder {
    public static func buildBlock<Content: Scene>(_ content: Content) -> Content { content }
    public static func buildBlock<C0: Scene, C1: Scene>(_ c0: C0, _ c1: C1) -> TupleScene<(C0, C1)> { fatalError() }
    public static func buildBlock<C0: Scene, C1: Scene, C2: Scene>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleScene<(C0, C1, C2)> { fatalError() }
    public static func buildBlock<C0: Scene, C1: Scene, C2: Scene, C3: Scene>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TupleScene<(C0, C1, C2, C3)> { fatalError() }
}
public struct TupleScene<Content>: Scene {
    public var body: some Scene { EmptyScene() }
}
public struct WindowGroup<Content: View>: Scene {
    public init(id: String? = nil, @ViewBuilder content: () -> Content) {}
    public init(_ title: String, id: String? = nil, @ViewBuilder content: () -> Content) {}
    public var body: EmptyScene { EmptyScene() }
}
public struct Settings<Content: View>: Scene {
    public init(@ViewBuilder content: () -> Content) {}
    public var body: EmptyScene { EmptyScene() }
}
public struct Window<Content: View>: Scene {
    public init(id: String, @ViewBuilder content: () -> Content) {}
    public init(_ title: String, id: String, @ViewBuilder content: () -> Content) {}
    public var body: EmptyScene { EmptyScene() }
    // macOS 11+: Window.windowToolbarStyle(_:) with WindowToolbarStyle.unified…
    public func windowToolbarStyle<S: WindowToolbarStyle>(_ style: S) -> some Scene { self }
}
public protocol WindowToolbarStyle {}
public struct AutomaticWindowToolbarStyle: WindowToolbarStyle { public init() {} }
public struct ExpandedWindowToolbarStyle: WindowToolbarStyle { public init() {} }
public struct UnifiedWindowToolbarStyle: WindowToolbarStyle { public init() {} }
public struct UnifiedCompactWindowToolbarStyle: WindowToolbarStyle { public init(showsTitle: Bool) {} }
public extension WindowToolbarStyle where Self == AutomaticWindowToolbarStyle { static var automatic: AutomaticWindowToolbarStyle { AutomaticWindowToolbarStyle() } }
public extension WindowToolbarStyle where Self == ExpandedWindowToolbarStyle { static var expanded: ExpandedWindowToolbarStyle { ExpandedWindowToolbarStyle() } }
public extension WindowToolbarStyle where Self == UnifiedWindowToolbarStyle { static var unified: UnifiedWindowToolbarStyle { UnifiedWindowToolbarStyle() } }
public extension WindowToolbarStyle where Self == UnifiedCompactWindowToolbarStyle { static func unifiedCompact(showsTitle: Bool) -> UnifiedCompactWindowToolbarStyle { UnifiedCompactWindowToolbarStyle(showsTitle: showsTitle) } }
// Real signature: MenuBarExtra<Content, Label> with content:/label: builders.
public struct MenuBarExtra<Content: View, Label: View>: Scene {
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
    public init(content: () -> Content, label: () -> Label) {}
    public var body: EmptyScene { EmptyScene() }
    public func menuBarExtraStyle<S: MenuBarExtraStyle>(_ style: S) -> some Scene { self }
}
public protocol MenuBarExtraStyle {}
public struct WindowMenuBarExtraStyle: MenuBarExtraStyle { public init() {} }
public struct PullDownMenuBarExtraStyle: MenuBarExtraStyle { public init() {} }
public extension MenuBarExtraStyle where Self == WindowMenuBarExtraStyle { static var window: WindowMenuBarExtraStyle { WindowMenuBarExtraStyle() } }
public extension MenuBarExtraStyle where Self == PullDownMenuBarExtraStyle { static var menu: PullDownMenuBarExtraStyle { PullDownMenuBarExtraStyle() } }
// macOS: @NSApplicationDelegateAdaptor(AppDelegate.self)
@propertyWrapper public struct NSApplicationDelegateAdaptor<DelegateType>: DynamicProperty {
    public init(_ delegateType: DelegateType.Type) {}
    public var wrappedValue: DelegateType { fatalError() }
}
public struct EmptyScene: Scene {
    public var body: EmptyScene { self }
}
public struct SceneStorageKey {}
public struct CommandsContent {}
public struct SettingsScene {}

// MARK: - Canvas

public struct Canvas<Content>: View {
    public init(colorMode: ColorRenderingMode = .nonLinear, opaque: Bool = false, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void, symbols: () -> Content = { EmptyView() }) {}
    public var body: EmptyView { EmptyView() }
}
public enum ColorRenderingMode: Sendable, Hashable { case nonLinear, linear, direct, extendedLinear }
public struct GraphicsContext {
    public func translateBy(x: CGFloat, y: CGFloat) {}
    public func rotate(by angle: Angle) {}
    public func scaleBy(x: CGFloat, y: CGFloat) {}
    public func clip(to path: Path, style: FillStyle = FillStyle()) {}
    public func clipToLayer(options: GraphicsContext.ClipOptions = ClipOptions(), body: (inout GraphicsContext) -> Void) {}
    public func draw(_ text: Text, at point: CGPoint, anchor: UnitPoint = .center) {}
    public func draw(_ image: Image, in rect: CGRect, style: FillStyle = FillStyle()) {}
    public func fill(_ path: Path, with shading: GraphicsContext.Shading, style: FillStyle = FillStyle()) {}
    public func stroke(_ path: Path, with shading: GraphicsContext.Shading, style: StrokeStyle) {}
    public func stroke(_ path: Path, with shading: GraphicsContext.Shading, lineWidth: CGFloat = 1) {}
    public func strokeLayer(options: GraphicsContext.StrokeOptions = StrokeOptions(), body: (inout GraphicsContext) -> Void) {}
    public func resolve(_ text: Text) -> Text.Resolved { Text.Resolved() }
    public func addFilter(_ filter: GraphicsContext.Filter, options: GraphicsContext.FilterOptions = FilterOptions()) {}
    public func withCGContext(body: (inout Int) -> Void) {}
    public func draw(_ slice: Text.Layout.RunSlice, options: Text.Layout.DrawingOptions = Text.Layout.DrawingOptions()) {}
    public func draw(_ line: Text.Layout.Line, options: Text.Layout.DrawingOptions = Text.Layout.DrawingOptions()) {}
    public var opacity: Double { get { fatalError() } set { fatalError() } }
    public var clipBoundingRect: CGRect { fatalError() }
    public struct Shading {
        public static func color(_ color: Color) -> Shading { Shading() }
        public static func linearGradient(_ gradient: Gradient, startPoint: CGPoint, endPoint: CGPoint, options: GraphicsContext.GradientOptions = GradientOptions()) -> Shading { Shading() }
        public static func radialGradient(_ gradient: Gradient, center: CGPoint, startRadius: CGFloat, endRadius: CGFloat, options: GraphicsContext.GradientOptions = GradientOptions()) -> Shading { Shading() }
    }
    public struct Filter {
        public static func blur(radius: CGFloat, options: GraphicsContext.BlurOptions = BlurOptions()) -> Filter { Filter() }
        public static func saturation(_ amount: Double) -> Filter { Filter() }
        public static func brightness(_ amount: Double) -> Filter { Filter() }
        public static func colorMultiply(_ color: Color) -> Filter { Filter() }
        public static func grayscale(_ amount: Double) -> Filter { Filter() }
    }
    public struct FilterOptions { public init() {} }
    public struct BlurOptions { public init() {} }
    public struct GradientOptions { public init() {} }
    public struct ClipOptions { public init() {} }
    public struct StrokeOptions { public init() {} }
}
public struct FillStyle: Sendable, Hashable {
    public init(eoFill: Bool = false, antialiased: Bool = true) {}
}
public struct ResolvedText {}
extension Text {
    public struct Resolved {}
    public struct Layout: RandomAccessCollection {
        public struct RunSlice {}
        public struct DrawingOptions { public init() {} }
        public typealias Element = Line
        public var startIndex: Int { 0 }
        public var endIndex: Int { 0 }
        public subscript(position: Int) -> Line { Line() }
        public struct Line: RandomAccessCollection {
            public typealias Element = Run
            public var startIndex: Int { 0 }
            public var endIndex: Int { 0 }
            public subscript(position: Int) -> Run { Run() }
        }
        public struct Run: RandomAccessCollection {
            public typealias Element = RunSlice
            public var startIndex: Int { 0 }
            public var endIndex: Int { 0 }
            public subscript(position: Int) -> RunSlice { RunSlice() }
        }
    }
}
// TimelineView.Context is one concrete struct for every schedule in the SDK
// (TimelineView<EveryMinuteTimelineSchedule, Never>.Context); spelled as a
// standalone type here so a Canvas closure can capture it inside the generic
// TimelineView's content closure.
public struct TimelineViewContext {
    public var date: Date { fatalError() }
    public var cadence: TimelineViewCadence { fatalError() }
}
public enum TimelineViewCadence { case live, seconds, minutes }
public struct TimelineView<Content: View, Schedule: TimelineSchedule>: View {
    public typealias Context = TimelineViewContext
    public typealias Cadence = TimelineViewCadence
    public init(schedule: Schedule, @ViewBuilder content: (TimelineView.Context) -> Content) {}
    // real signature: init(_ schedule: Schedule, content: (TimelineView<..>.Context) -> Content)
    public init(_ schedule: Schedule, @ViewBuilder content: @escaping (TimelineView.Context) -> Content) {}
    public var body: EmptyView { EmptyView() }
}
public struct AnimationSchedule {}
public struct EveryMinuteTimelineSchedule: TimelineSchedule {
    public init(startingFrom: Date? = nil) {}
}
// real API: the schedule protocol EveryMinute/Periodic/EverySecond/Explicit/Animation conform to
public protocol TimelineSchedule {}
// macOS 14+: .animation(minimumInterval:paused:) — TimelineView(.animation(minimumInterval: 1 / 120, paused:)) in Blossom.swift
public struct AnimationTimelineSchedule: TimelineSchedule {
    public init(minimumInterval: Double?, paused: Bool = false) {}
}
public extension TimelineSchedule where Self == AnimationTimelineSchedule {
    static func animation(minimumInterval: Double?, paused: Bool = false) -> AnimationTimelineSchedule { AnimationTimelineSchedule(minimumInterval: minimumInterval, paused: paused) }
}

// MARK: - View modifiers (protocol extension surface)

extension View {
    // view modifiers
    public func modifier<M: ViewModifier>(_ modifier: M) -> some View { self }
    // sizing & layout
    public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public func fixedSize(horizontal: Bool = true, vertical: Bool = true) -> some View { self }
    public func padding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View { self }
    public func padding(_ inset: EdgeInsets) -> some View { self }
    public func padding(_ length: CGFloat) -> some View { self }
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public func position(x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public func alignmentGuide(_ guide: HorizontalAlignment, _ computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { self }
    public func zIndex(_ value: Double) -> some View { self }
    public func layoutPriority(_ value: Double) -> some View { self }
    public func ignoresSafeArea(_ regions: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View { self }
    public func coordinateSpace(_ name: NamedCoordinateSpace) -> some View { self }
    public func transformEffect(_ t: CGAffineTransform) -> some View { self }
    public func perspectiveRotationEffect(angle: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center, anchorZ: CGFloat = 0, perspective: CGFloat = 1) -> some View { self }
    public func safeAreaInset(edge: Edge, alignment: Alignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> some View) -> some View { self }
    public func gridCellColumns(_ count: Int) -> some View { self }
    public func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center) -> some View { self }

    // foreground, background, overlay
    public func foregroundStyle<S: ShapeStyle>(_ style: S) -> some View { self }
    public func foregroundStyle<S1: ShapeStyle, S2: ShapeStyle>(_ s1: S1, _ s2: S2) -> some View { self }
    public func foregroundColor(_ color: Color?) -> some View { self }
    public func background<S: ShapeStyle>(_ style: S, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { self }
    public func background<S: ShapeStyle>(_ style: S, alignment: Alignment = .center, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { self }
    public func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }
    public func background<V: View>(_ view: V) -> some View { self }
    public func background<V: View>(_ view: V, alignment: Alignment = .center) -> some View { self }
    public func background(ignoresSafeAreaEdges: Edge.Set = .all) -> some View { self }
    public func background<S: ShapeStyle, T: Shape>(_ style: S, in shape: T, fillStyle: FillStyle = FillStyle()) -> some View { self }
    public func accessibilityChartDescriptor<A: AXChartDescriptorRepresentable>(_ representable: A) -> some View { self }
    public func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }
    public func overlay<V: View>(_ overlay: V, alignment: Alignment = .center) -> some View { self }
    public func overlay<S: Shape>(_ shape: S, fillStyle: FillStyle = FillStyle()) -> some View { self }
    public func clipShape<S: Shape>(_ shape: S, style: FillStyle = FillStyle()) -> some View { self }
    public func clipped(antialiased: Bool = false) -> some View { self }
    public func border<S: ShapeStyle>(_ style: S, width: CGFloat = 1) -> some View { self }
    public func mask<Mask: View>(alignment: Alignment = .center, @ViewBuilder _ mask: () -> Mask) -> some View { self }
    // the older (deprecated but present) value form
    public func mask<Mask: View>(_ mask: Mask) -> some View { self }
    @available(*, deprecated)
    public func mask<Mask: View>(_ mask: Mask, alignment: Alignment = .center) -> some View { self }
    public func shadow(color: Color = .black, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some View { self }
    public func blur(radius: CGFloat, opaque: Bool = false) -> some View { self }
    public func opacity(_ opacity: Double) -> some View { self }
    public func hidden() -> some View { self }
    public func grayscale(_ amount: Double) -> some View { self }
    public func saturation(_ amount: Double) -> some View { self }
    public func brightness(_ amount: Double) -> some View { self }
    public func colorInvert() -> some View { self }
    public func colorMultiply(_ color: Color) -> some View { self }
    public func blendedEffect() -> some View { self }
    public func tint(_ color: Color?) -> some View { self }
    public func tint<S: ShapeStyle>(_ style: S) -> some View { self }
    public func containerBackground(for container: ContainerBackgroundPlacement, alignment: Alignment = .center, @ViewBuilder content: () -> some View) -> some View { self }
    public func containerShape<S: Shape>(_ shape: S) -> some View { self }

    // text
    public func font(_ font: Font?) -> some View { self }
    public func fontWeight(_ weight: Font.Weight?) -> some View { self }
    public func fontDesign(_ design: Font.Design) -> some View { self }
    public func multilineTextAlignment(_ alignment: TextAlignment) -> some View { self }
    public func lineLimit(_ limit: Int?) -> some View { self }
    public func lineLimit(_ limit: Range<Int>) -> some View { self }
    public func lineSpacing(_ spacing: CGFloat) -> some View { self }
    public func minimumScaleFactor(_ factor: CGFloat) -> some View { self }
    public func truncationMode(_ mode: Text.TruncationMode) -> some View { self }
    public func textSelection(_ enabled: Bool) -> some View { self }
    public func monospacedDigit() -> some View { self }
    public func strikethrough(_ active: Bool = true, color: Color? = nil) -> some View { self }
    public func underline(_ active: Bool = true, color: Color? = nil) -> some View { self }
    public func kerning(_ kerning: CGFloat) -> some View { self }
    public func tracking(_ tracking: CGFloat) -> some View { self }
    public func italic(_ active: Bool = true) -> some View { self }
    public func bold(_ active: Bool = true) -> some View { self }
    public func allowsTightening(_ flag: Bool) -> some View { self }

    // transforms
    public func rotationEffect(_ angle: Angle, anchor: UnitPoint = .center) -> some View { self }
    public func aspectRatio(_ aspectRatio: CGFloat? = nil, contentMode: ContentMode) -> some View { self }
    public func aspectRatio(contentMode: ContentMode) -> some View { self }
    public func rotation3DEffect(_ angle: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center, anchorZ: CGFloat = 0, perspective: CGFloat = 1) -> some View { self }
    public func scaleEffect(_ scale: CGFloat, anchor: UnitPoint = .center) -> some View { self }
    public func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some View { self }
    public func blendMode(_ mode: BlendMode) -> some View { self }
    public func scaledToFit() -> some View { self }
    public func scaledToFill() -> some View { self }
    public func flippedForRightToLeftLayout(direction: LayoutDirection) -> some View { self }

    // interaction
    public func onTapGesture(count: Int = 1, perform action: @escaping @MainActor () -> Void) -> some View { self }
    public func onTapGesture(count: Int = 1, coordinateSpace: CoordinateSpace = .local, perform action: @escaping (CGPoint) -> Void) -> some View { self }
    public func onHover(perform action: @escaping @MainActor (Bool) -> Void) -> some View { self }
    public func gesture<G: Gesture>(_ gesture: G, including mask: GestureMask = .all) -> some View { self }
    public func highPriorityGesture<G: Gesture>(_ gesture: G, including mask: GestureMask = .all) -> some View { self }
    public func simultaneousGesture<G: Gesture>(_ gesture: G, including mask: GestureMask = .all) -> some View { self }
    public func onLongPressGesture(minimumDuration: Double = 0.5, perform action: @escaping () -> Void) -> some View { self }
    public func onDrag(_ data: @escaping () -> NSItemProvider) -> some View { self }
    public func draggable<T>(_ payload: @autoclosure @escaping () -> T) -> some View { self }
    public func onDrop(of supportedTypes: [UTTypeAlias], isTargeted: ((Bool) -> Void)? = nil, perform: ([NSItemProviderAlias]) -> Bool) -> some View { self }
    public func focusable(_ isFocusable: Bool = true, interactions: FocusInteractionsAlias = .automatic) -> some View { self }
    public func focusEffectDisabled(_ disabled: Bool = true) -> some View { self }
    public func focused(_ condition: FocusStateAlias<Bool>.BindingAlias) -> some View { self }
    public func onSubmit(of triggers: SubmitTriggersAlias = .text, _ action: @escaping @MainActor () -> Void) -> some View { self }
    public func onSubmit(_ action: @escaping @MainActor () -> Void) -> some View { self }
    public func keyboardShortcut(_ shortcut: KeyEquivalent, modifiers: EventModifiers = .command) -> some View { self }
    public func textSelection(_ select: TextSelection) -> some View { self }
    public func keyboardType(_ type: Int) -> some View { self }
    public func defaultFocus<_F>(_ focus: _F, priority: Int = 0) -> some View { self }

    // state & presentation
    public func sheet<Content: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: () -> Content) -> some View { self }
    public func sheet<Item: Identifiable, Content: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: (Item) -> Content) -> some View { self }
    public func fullScreenCover<Content: View>(isPresented: Binding<Bool>, @ViewBuilder content: () -> Content) -> some View { self }
    /// Evidence: TilePeek.body 0x100132290 calls the five-parameter overload
    /// `popover(isPresented:attachmentAnchor:arrowEdge:isDetachable:content:)`
    /// (stub 0x1005f87d4) with .rect(.bounds), an Edge and a Bool?.
    public func popover<Content: View>(isPresented: Binding<Bool>, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge = .top, isDetachable: Bool? = true, @ViewBuilder content: () -> Content) -> some View { self }
    public func alert<A: View>(_ titleKey: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> some View { self }
    public func alert<A: View, M: View>(_ titleKey: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    public func alert(_ titleKey: LocalizedStringKey, isPresented: Binding<Bool>, actions: () -> EmptyView) -> some View { self }
    public func confirmationDialog<A: View>(_ titleKey: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { self }
    public func confirmationDialog<A: View, M: View>(_ titleKey: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    public func confirmationDialog<S: StringProtocol, A: View>(_ title: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> some View { self }
    public func confirmationDialog<S: StringProtocol, A: View, M: View>(_ title: S, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { self }
    public func fileImporter(isPresented: Binding<Bool>, allowedContentTypes: [UTTypeAlias], allowsMultipleSelection: Bool = false, onCompletion: (Result<[URL], ErrorAlias>) -> Void) -> some View { self }
    public func interactiveDismissDisabled(_ disabled: Bool = true) -> some View { self }
    public func presentationDetents(_ detents: Set<PresentationDetent>) -> some View { self }
    public func presentationDragIndicator(_ visibility: Visibility = .automatic) -> some View { self }
    public func presentationBackgroundInteraction(enabledUpThrough: PresentationDetent = .large) -> some View { self }

    // lists & tables
    public func listRowBackground<V: View>(_ view: V?) -> some View { self }
    public func listRowInsets(_ insets: EdgeInsets?) -> some View { self }
    public func listRowSeparator(_ visibility: Visibility) -> some View { self }
    public func listStyle<S: ListStyle>(_ style: S) -> some View { self }
    public func scrollContentBackground(_ visibility: Visibility) -> some View { self }
    public func scrollDisabled(_ disabled: Bool) -> some View { self }
    public func scrollIndicators(_ visibility: Visibility) -> some View { self }
    public func scrollPosition(_ position: Binding<ScrollPosition>, anchor: UnitPoint? = nil) -> some View { self }
    public func defaultScrollAnchor(_ anchor: UnitPoint?, for edges: Edge.Set = .all) -> some View { self }

    // navigation
    public func navigationTitle(_ title: LocalizedStringKey) -> some View { self }
    public func navigationTitle(_ title: String) -> some View { self }
    public func navigationTitle(_ title: Text) -> some View { self }
    public func navigationSubtitle(_ subtitle: LocalizedStringKey) -> some View { self }
    public func navigationBarTitleDisplayMode(_ mode: Int) -> some View { self }
    public func navigationSplitViewColumnWidth(min: CGFloat? = nil, ideal: CGFloat, max: CGFloat? = nil) -> some View { self }
    public func navigationSplitViewVisibility(_ visibility: NavigationSplitViewVisibility) -> some View { self }
    public func toolbar<T: ToolbarContent>(@ToolbarContentBuilder _ content: () -> T) -> some View { self }
    public func toolbar(_ visibility: Visibility) -> some View { self }
    public func toolbar(_ visibility: Visibility, for bars: ToolbarPlacementAlias = .automatic) -> some View { self }
    public func toolbarBackgroundAlias(_ visibility: Visibility) -> some View { self }
    /// macOS 26: removes a named toolbar item group.
    public func toolbar(removing kind: ToolbarTitleAlias) -> some View { self }
    public func badge(_ count: Int) -> some View { self }
    public func badge(_ key: LocalizedStringKey) -> some View { self }
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey? = nil) -> some View { self }
    public func searchSuggestions<S: View>(@ViewBuilder _ suggestions: () -> S) -> some View { self }
    public func searchToolbarBehavior(_ behavior: Int) -> some View { self }
    public func windowStyle(_ style: Int) -> some View { self }
    public func windowResizability(_ resizability: Int) -> some View { self }
    public func defaultSize(width: CGFloat, height: CGFloat) -> some View { self }

    // effects & animation
    public func animation(_ animation: Animation?, value: some Equatable) -> some View { self }
    public func animation(_ animation: Animation?) -> some View { self }
    public func transition(_ transition: AnyTransition) -> some View { self }
    public func onGeometryChange<T>(for type: T.Type, of transform: @escaping (GeometryProxy) -> T, action: @escaping (T) -> Void) -> some View { self }
    public func contentShape<S: Shape>(_ shape: S, eoFill: Bool = false) -> some View { self }
    // macOS 26 form: the action takes the items and the drop point, with
    // isTargeted as the second trailing closure.
    /// macOS 26 form: trailing `action` closure (payloads, dropLocation) plus
    /// `isTargeted:` — used by MainView's drop-to-sort hint.
    public func dropDestination<T: TransferableAlias>(for payloadType: T.Type, action: @escaping ([T], CGPoint) -> Bool, isTargeted: @escaping (Bool) -> Void) -> some View { self }
    public func glassEffect(_ glass: GlassAlias? = nil, in shape: some Shape = RoundedRectangle(cornerRadius: 16)) -> some View { self }
    // macOS 14 form: any ShapeStyle (`.rect` = Rectangle static, a Color, an
    // AnyShapeStyle…) — generic like the SDK (the former `AnyShapeStyle`
    // parameter made `.contentShape(.rect)` a member lookup on AnyShapeStyle).
    // (marked @_disfavoredOverload like the SDK so `Rectangle()` picks the
    // Shape overload — CleanupView/InsightsView pass a Shape).
    @_disfavoredOverload public func contentShape<S: ShapeStyle>(_ style: S, eoFill: Bool = false) -> some View { self }
    public func contentShape(_ kind: ContentShapeKinds) -> some View { self }
    public func contentTransition(_ effect: ContentTransition) -> some View { self }
    public func allowsHitTesting(_ enabled: Bool) -> some View { self }
    public func drawingGroup(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear) -> some View { self }
    public func compositingGroup() -> some View { self }
    public func blurReplaceTransition() -> some View { self }
    public func keyframeAnimator<Value: Equatable, Trigger: Equatable>(initialValue: Value, trigger: Trigger, @ViewBuilder content: (PlaceholderContentView<Value>, Value) -> some View, keyframes: (Value) -> KeyframeTrack) -> some View { self }
    /// macOS 14 API as the binary uses it (Island.swift WorkingEars): the placeholder wraps the
    /// view the modifier is applied to (`PlaceholderContentView<Self>`), phases is a Sequence.
    public func phaseAnimator<Phase: Equatable, Content: View>(_ phases: some Sequence<Phase>, @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> Content, animation: @escaping (Phase) -> Animation? = { _ in .default }) -> some View { self }

    // lifecycle
    public func task(priority: TaskPriority = .userInitiated, _ action: @escaping @Sendable @MainActor () async -> Void) -> some View { self }
    public func task(id value: some Equatable, priority: TaskPriority = .userInitiated, _ action: @escaping @Sendable @MainActor () async -> Void) -> some View { self }
    public func onAppear(perform action: (() -> Void)? = nil) -> some View { self }
    public func onDisappear(perform action: (() -> Void)? = nil) -> some View { self }
    public func onChange<V: Equatable>(of value: V, perform action: @escaping (V) -> Void) -> some View { self }
    public func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping (V, V) -> Void) -> some View { self }
    public func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping () -> Void) -> some View { self }
    public func onChange<V: Equatable>(of value: V, _ action: @escaping () -> Void) -> some View { self }
    public func onReceive<P: Publisher>(_ publisher: P, perform action: @escaping (P.Output) -> Void) -> some View { self }
    public func onKeyPress(characters: CharacterSet, phases: KeyPress.Phases = .all, action: (KeyPress) -> KeyPress.Result) -> some View { self }
    public func onKeyPress(keys: Set<KeyEquivalent>, phases: KeyPress.Phases = .all, action: (KeyPress) -> KeyPress.Result) -> some View { self }
    public func onKeyPress(_ key: KeyEquivalent, action: @escaping @MainActor () -> KeyPress.Result) -> some View { self }
    public func onExitCommand(perform action: (() -> Void)?) -> some View { self }
    public func onMoveCommand(perform action: ((Edge) -> Void)?) -> some View { self }
    public func onPlayPauseCommand(perform action: (() -> Void)?) -> some View { self }
    public func onCommand(_ selector: Selector, perform action: (() -> Void)?) -> some View { self }
    public func keyboardShortcutAlias() -> some View { self }

    // environment & values
    public func environmentObject(_ object: some ObservableObject) -> some View { self }
    public func environment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, _ value: V) -> some View { self }
    // The SDK's one-argument `environment(_:)` takes an @Observable object
    // (iOS 17 / macOS 14) only — there is NO one-argument key-path form, so
    // the harness must reject `.environment(\.key)` (CI 52481939380: "instance
    // method 'environment' requires that 'KeyPath<Root, Value>' conform to
    // 'Observable'"); the original writes the key with an explicit value
    // (`_EnvironmentKeyWritingModifier<Bool>(keyPath:value:)`, MainView.detail).
    public func environment<T: Observable>(_ object: T?) -> some View { self }
    public func environment<V: EnvironmentKey>(_ key: V.Type, _ value: V.Value) -> some View { self }
    public func preferredColorScheme(_ colorScheme: ColorScheme?) -> some View { self }
    public func transaction(_ transform: (inout TransactionAlias) -> Void) -> some View { self }

    // accessibility
    public func accessibilityLabel(_ labelKey: LocalizedStringKey) -> some View { self }
    public func accessibilityLabel(_ label: Text) -> some View { self }
    public func accessibilityLabel<S: StringProtocol>(_ label: S) -> some View { self }
    public func accessibilityHint(_ hintKey: LocalizedStringKey) -> some View { self }
    public func accessibilityHidden(_ hidden: Bool) -> some View { self }
    public func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View { self }
    public func accessibilityAddTraits(_ traits: AccessibilityTraits) -> some View { self }
    public func accessibilityIdentifier(_ identifier: String) -> some View { self }
    public func accessibilityValue(_ valueKey: LocalizedStringKey) -> some View { self }
    public func accessibilityAction(named: LocalizedStringKey, _ handler: @escaping () -> Void) -> some View { self }
    /// Evidence: TilePeek.body 0x100132618 — the `(.default) { … }` overload (AccessibilityActionKind.default 0x1005f824c).
    public func accessibilityAction(_ kind: AccessibilityActionKind = .default, _ handler: @escaping () -> Void) -> some View { self }

    // misc
    public func help(_ textKey: LocalizedStringKey) -> some View { self }
    public func help(_ text: Text) -> some View { self }
    public func help<S: StringProtocol>(_ text: S) -> some View { self }
    public func labelsHidden() -> some View { self }
    public func labelStyle<S: LabelStyle>(_ style: S) -> some View { self }
    public func buttonStyle<S: PrimitiveButtonStyle>(_ style: S) -> some View { self }
    public func buttonStyle<S: ButtonStyle>(_ style: S) -> some View { self }
    /// SDK shape (session 39): View.menuStyle(_:) — the original HistoryView's Tax Pack menu uses .menuStyle(.button).
    public func menuStyle<S: MenuStyle>(_ style: S) -> some View { self }
    public func toggleStyle<S: ToggleStyle>(_ style: S) -> some View { self }
    public func pickerStyle<S: PickerStyle>(_ style: S) -> some View { self }
    public func textFieldStyle<S: TextFieldStyle>(_ style: S) -> some View { self }
    public func controlSize(_ size: ControlSize) -> some View { self }
    public func disabled(_ disabled: Bool) -> some View { self }
    public func contextMenu<M: View>(@ViewBuilder menuItems: () -> M) -> some View { self }
    public func swipesActions() -> some View { self }
    public func widgetBackground() -> some View { self }
    public func id(_ id: some Hashable) -> some View { self }
    public func equatable() -> some View { self }
    public func tag<V: Hashable>(_ value: V) -> some View { self }
    public func tag<V: Hashable>(_ value: V, includeOptional: Bool) -> some View { self }
    public func tags(_ value: some Hashable) -> some View { self }
    public func previewInterfaceOrientationAlias() -> some View { self }
    public func previewDeviceAlias() -> some View { self }
    public func symbolRenderingMode(_ mode: Int) -> some View { self }
    public func symbolEffect() -> some View { self }
    public func symbolEffect(_ effect: BounceSymbolEffect, options: SymbolEffectOptions = .default, value: some Equatable & Sendable) -> some View { self }
    public func symbolEffect(_ effect: BounceSymbolEffect, options: SymbolEffectOptions = .default, isActive: Bool = true) -> some View { self }
    public func symbolEffect(_ effect: PulseSymbolEffect, options: SymbolEffectOptions = .default, isActive: Bool = true) -> some View { self }
    public func indicatorVisibility() -> some View { self }
    public func badgeVisibility() -> some View { self }
    public func statusBarHidden(_ hidden: Bool = true) -> some View { self }
    public func pointerStyle(_ style: Int) -> some View { self }
    public func pointerVisibility(_ visibility: Visibility) -> some View { self }
    public func continuousView() -> some View { self }
    public func visualEffectAlias() -> some View { self }
    public func scrollTargetBehaviorAlias() -> some View { self }
    public func tableStyle(_ style: Int) -> some View { self }
    public func tabItem(@ViewBuilder _ label: () -> some View) -> some View { self }
    public func tabViewStyle(_ style: Int) -> some View { self }
    public func scenePadding(_ edges: Edge.Set = .all) -> some View { self }
    public func itemProviderAlias(_ action: (() -> NSItemProviderAlias?)?) -> some View { self }
    public func defaultHoverEffectAlias() -> some View { self }
    public func cursorAlias() -> some View { self }
    public func spatialTapGestureAlias() -> some View { self }
    public func bindAlias() -> some View { self }
}

// MARK: - Auxiliary types used by modifiers

public struct ViewDimensions {
    public var width: CGFloat { fatalError() }
    public var height: CGFloat { fatalError() }
    public subscript(guide: HorizontalAlignment) -> CGFloat { fatalError() }
    public subscript(guide: VerticalAlignment) -> CGFloat { fatalError() }
}
public struct SafeAreaRegions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let all = SafeAreaRegions(rawValue: 7)
    public static let container = SafeAreaRegions(rawValue: 1)
    public static let keyboard = SafeAreaRegions(rawValue: 2)
    public static let system = SafeAreaRegions(rawValue: 4)
}
public struct NamedCoordinateSpace: Hashable, Sendable {
    public init(_ name: String) {}
    public static func named(_ name: some Hashable) -> NamedCoordinateSpace { NamedCoordinateSpace("\(name)") }
}
public enum ControlActiveState: Sendable { case key, active, inactive }
public struct ScrollPosition: Hashable, Sendable {
    public init() {}
    public init(id: (some Hashable)? = nil) {}
    public init(point: CGPoint) {}
    public var point: CGPoint? { fatalError() }
    public var isPositionedByUser: Bool { fatalError() }
    public func viewport(id: some Hashable) -> ScrollPosition { self }
}
public enum SearchFieldPlacement: Sendable, Hashable {
    case automatic, sidebar, navigationBarDrawer, field
    case toolbar
    static func toolbar(find: Bool) -> SearchFieldPlacement { .toolbar }
}
public enum LayoutDirection: Sendable, Hashable { case leftToRight, rightToLeft }
public enum FocusInteractionsAlias: Sendable { case automatic, activate, edit }
public struct SubmitTriggersAlias: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let text = SubmitTriggersAlias(rawValue: 1)
    public static let search = SubmitTriggersAlias(rawValue: 2)
}
public typealias ErrorAlias = Error
public typealias Selector = Int
public typealias UTTypeAlias = Int
public enum AccessibilityActionKind: Sendable { case `default` }
public enum PopoverAttachmentAnchor { case rect(Anchor<CGRect>.Source) }
public struct Anchor<Value> {
    public struct Source {
        public static var bounds: Anchor<CGRect>.Source { Anchor<CGRect>.Source() }
    }
}
public typealias NSItemProviderAlias = Int
public class NSItemProvider { public init() {}; public init?(contentsOf url: URL) { nil }; public init(object: Any) {} }
public typealias ToolbarAlias = Int
public struct ToolbarPlacementAlias: Sendable, Hashable {
    public static let automatic = ToolbarPlacementAlias()
    public static let principal = ToolbarPlacementAlias()
    public static let primaryAction = ToolbarPlacementAlias()
    public static let windowToolbar = ToolbarPlacementAlias()
    public static let cancellationAction = ToolbarPlacementAlias()
    public static let confirmationAction = ToolbarPlacementAlias()
    public static let navigationBar = ToolbarPlacementAlias()
    public static let bottomBar = ToolbarPlacementAlias()
    public static let accessoryBar = ToolbarPlacementAlias()
    public static let auxiliary = ToolbarPlacementAlias()
    public static let tabBar = ToolbarPlacementAlias()
}
extension ToolbarPlacementAlias { public func matches(_ other: ToolbarPlacementAlias) -> Bool { true } }
public typealias TransactionAlias = Int
/// The view handed to keyframeAnimator's and phaseAnimator's content closures (binary:
/// SwiftUI.PlaceholderContentView<Tidy.Bloom> in Island, <Double> in FolderCard — the
/// generic is the animated value, so it carries no View constraint).
public struct PlaceholderContentView<Value>: View {
    public var body: some View { EmptyView() }
}
public struct Spring: Sendable {
    public var duration: Double
    public var bounce: Double
    public init(duration: Double, bounce: Double) { self.duration = duration; self.bounce = bounce }
}
public struct SpringKeyframe {
    public var value: Double
    public var duration: Double
    public var spring: Spring?
    public var startVelocity: Double?
    public init(_ value: Double, duration: Double = 0.5, spring: Spring? = nil, startVelocity: Double? = nil) {
        self.value = value; self.duration = duration; self.spring = spring; self.startVelocity = startVelocity
    }
}
@resultBuilder public struct KeyframesBuilder {
    public static func buildBlock(_ keyframes: SpringKeyframe...) -> [SpringKeyframe] { keyframes }
}
public struct KeyframeTrack {
    public var keyframes: [SpringKeyframe]
    public init(@KeyframesBuilder _ content: () -> [SpringKeyframe]) { keyframes = content() }
}
public typealias PresentationDetentAlias = Int
public struct PresentationDetent: Hashable, Sendable {
    public static let medium = PresentationDetent()
    public static let large = PresentationDetent()
    public static func height(_ h: CGFloat) -> PresentationDetent { PresentationDetent() }
}
public struct KeyPress: Sendable {
    public var key: KeyEquivalent { KeyEquivalent("a") }
    public struct Phases: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let down = Phases(rawValue: 1)
        public static let up = Phases(rawValue: 2)
        public static let repeating = Phases(rawValue: 4)
        public static let all = Phases(rawValue: 7)
    }
    public enum Result: Sendable {
        case handled, ignored
        public static let `continue`: Result = .handled
    }
    public var characters: CharacterSet { fatalError() }
    public var modifiers: EventModifiers { fatalError() }
}
public struct KeyEquivalent: Hashable, Sendable {
    public static var downArrow: KeyEquivalent { KeyEquivalent("\u{2193}") }
    public static var upArrow: KeyEquivalent { KeyEquivalent("\u{2191}") }
    public static var leftArrow: KeyEquivalent { KeyEquivalent("\u{2190}") }
    public static var rightArrow: KeyEquivalent { KeyEquivalent("\u{2192}") }
    public static var `return`: KeyEquivalent { KeyEquivalent("\r") }
    public static var space: KeyEquivalent { KeyEquivalent(" ") }
    public static var delete: KeyEquivalent { KeyEquivalent("\u{8}") }
    public static var escape: KeyEquivalent { KeyEquivalent("\u{1b}") }
    public static let defaultAction = KeyEquivalent("\r")
    /// The Escape key. macOS shape: keyboardShortcut(.cancelAction).
    public static var cancelAction: KeyEquivalent { KeyEquivalent("\u{1b}") }
    public var character: Character
    public init(_ character: Character) { self.character = character }
    public init(_ key: LocalizedStringKey) { character = "a" }
}
extension KeyEquivalent: ExpressibleByUnicodeScalarLiteral, ExpressibleByExtendedGraphemeClusterLiteral, ExpressibleByStringLiteral {
    public init(unicodeScalarLiteral value: Character) { character = value }
    public init(extendedGraphemeClusterLiteral value: Character) { character = value }
    public init(stringLiteral value: String) { character = Character(value) }
}
public struct EventModifiers: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let command = EventModifiers(rawValue: 1)
    public static let control = EventModifiers(rawValue: 2)
    public static let option = EventModifiers(rawValue: 4)
    public static let shift = EventModifiers(rawValue: 8)
    public static let all = EventModifiers(rawValue: 15)
    public static let capsLock = EventModifiers(rawValue: 16)
    public static let numericPad = EventModifiers(rawValue: 32)
}
public enum ControlSize: Sendable, Hashable {
    case mini, small, regular, large, extraLarge
}
public enum AccessibilityChildBehavior: Sendable { case combine, contain, ignore }
public struct AccessibilityTraits: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let isButton = AccessibilityTraits(rawValue: 1)
    public static let isSelected = AccessibilityTraits(rawValue: 2)
    public static let isHeader = AccessibilityTraits(rawValue: 4)
}
/// The real ButtonStyle shape: Body + makeBody(configuration:) + the
/// Configuration alias, as the macOS SDK declares it.
public protocol ButtonStyle {
    associatedtype Body : View
    func makeBody(configuration: Self.Configuration) -> Self.Body
    typealias Configuration = ButtonStyleConfiguration
}
public struct ButtonStyleConfiguration {
    public struct Label: View {
        public init() {}
        public var body: EmptyView { EmptyView() }
    }
    public let label: Label
    public let isPressed: Bool
    public init(label: Label = Label(), isPressed: Bool = false) {
        self.label = label
        self.isPressed = isPressed
    }
}
public struct PrimitiveButtonStyleConfiguration { public init() {} }
public protocol PrimitiveButtonStyle {
    associatedtype Body : View
    func makeBody(configuration: PrimitiveButtonStyleConfiguration) -> Self.Body
}
extension PrimitiveButtonStyle where Self.Body == EmptyView {
    public func makeBody(configuration: PrimitiveButtonStyleConfiguration) -> EmptyView { EmptyView() }
}
extension Label where Title == Text, Icon == Image {
    public init(_ titleKey: LocalizedStringKey, systemImage: String) {}
    public init<S: StringProtocol>(_ title: S, systemImage: String) {}

}
public struct BorderedButtonStyle: PrimitiveButtonStyle { public init() {} }
public struct BorderlessButtonStyle: PrimitiveButtonStyle { public init() {} }
public protocol MenuStyle { }
public struct BorderlessButtonMenuStyle: MenuStyle {}
public struct BorderlessMenuStyle: MenuStyle {}
public struct ButtonMenuStyle: MenuStyle {
    public init() {}
}
extension MenuStyle where Self == ButtonMenuStyle { public static var button: ButtonMenuStyle { ButtonMenuStyle() } }
extension MenuStyle where Self == BorderlessButtonMenuStyle { public static var borderlessButton: BorderlessButtonMenuStyle { BorderlessButtonMenuStyle() } }
extension MenuStyle where Self == BorderlessMenuStyle { public static var borderless: BorderlessMenuStyle { BorderlessMenuStyle() } }
public struct PlainButtonStyle: PrimitiveButtonStyle { public init() {} }
public struct LinkButtonStyle: PrimitiveButtonStyle { public init() {} }
public struct AccessoryBarActionStyle: PrimitiveButtonStyle { public init() {} }
public protocol ToggleStyle {}
public struct SwitchToggleStyle: ToggleStyle { public init() {} }
public struct CheckboxToggleStyle: ToggleStyle { public init() {} }
public struct ButtonToggleStyle: ToggleStyle { public init() {} }
public extension ToggleStyle where Self == SwitchToggleStyle { static var `switch`: SwitchToggleStyle { SwitchToggleStyle() } }
public extension ToggleStyle where Self == CheckboxToggleStyle { static var checkbox: CheckboxToggleStyle { CheckboxToggleStyle() } }
public extension ToggleStyle where Self == ButtonToggleStyle { static var button: ButtonToggleStyle { ButtonToggleStyle() } }
public protocol PickerStyle {}
public protocol LabelStyle {}
public struct TitleAndIconLabelStyle: LabelStyle { public init() {} }
public struct TitleOnlyLabelStyle: LabelStyle { public init() {} }
public struct IconOnlyLabelStyle: LabelStyle { public init() {} }
public extension LabelStyle where Self == TitleAndIconLabelStyle { static var titleAndIcon: TitleAndIconLabelStyle { TitleAndIconLabelStyle() } }
public extension LabelStyle where Self == TitleOnlyLabelStyle { static var titleOnly: TitleOnlyLabelStyle { TitleOnlyLabelStyle() } }
public extension LabelStyle where Self == IconOnlyLabelStyle { static var iconOnly: IconOnlyLabelStyle { IconOnlyLabelStyle() } }
public struct DefaultPickerStyle: PickerStyle { public init() {} }
public struct SegmentedPickerStyle: PickerStyle { public init() {} }
public extension PickerStyle where Self == SegmentedPickerStyle { static var segmented: SegmentedPickerStyle { SegmentedPickerStyle() } }
public struct InlinePickerStyle: PickerStyle { public init() {} }
public struct MenuPickerStyle: PickerStyle { public init() {} }
public extension PickerStyle where Self == MenuPickerStyle { static var menu: MenuPickerStyle { MenuPickerStyle() } }
public extension PickerStyle where Self == InlinePickerStyle { static var inline: InlinePickerStyle { InlinePickerStyle() } }
public struct RadioGroupPickerStyle: PickerStyle { public init() {} }
public extension PickerStyle where Self == RadioGroupPickerStyle { static var radioGroup: RadioGroupPickerStyle { RadioGroupPickerStyle() } }
public protocol TextFieldStyle {}
public struct PlainTextFieldStyle: TextFieldStyle { public init() {} }
public struct RoundedBorderTextFieldStyle: TextFieldStyle { public init() {} }
extension TextFieldStyle where Self == PlainTextFieldStyle {
    // the real SDK's member spelling of PlainTextFieldStyle (macOS 26 SDK
    // has no `.plainTextField` — CI 52231764957)
    public static var plain: PlainTextFieldStyle { PlainTextFieldStyle() }
}
extension TextFieldStyle where Self == RoundedBorderTextFieldStyle {
    public static var roundedBorder: RoundedBorderTextFieldStyle { RoundedBorderTextFieldStyle() }
}
public protocol Gesture { associatedtype Value = Void }
public struct GestureMask: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let none = GestureMask(rawValue: 0)
    public static let all = GestureMask(rawValue: 15)
    public static let gestures = GestureMask(rawValue: 1)
    public static let subviews = GestureMask(rawValue: 2)
}
public struct DragGesture: Gesture {
    public struct Value: Sendable {
        public var location: CGPoint { fatalError() }
        public var startLocation: CGPoint { fatalError() }
        public var translation: CGSize { fatalError() }
        public var predictedTranslation: CGSize { fatalError() }
        public var time: Date { fatalError() }
    }
    public init(minimumDistance: CGFloat = 10) {}
    public func onChanged(_ action: @escaping (DragGesture.Value) -> Void) -> DragGesture { self }
    public func onEnded(_ action: @escaping (DragGesture.Value) -> Void) -> DragGesture { self }
    public func updating<Value>(_ state: GestureStateAlias<Value>, body: @escaping (DragGesture.Value, inout Value, inout TransactionAlias) -> Void) -> DragGesture { self }
}
public struct TapGesture: Gesture {
    public init(count: Int = 1) {}
    public func onEnded(perform action: @escaping () -> Void) -> TapGesture { self }
}
public struct LongPressGesture: Gesture {
    public init(minimumDuration: Double = 0.5) {}
    public func onEnded(perform action: @escaping (Bool) -> Void) -> LongPressGesture { self }
}
public struct MagnifyGesture: Gesture {}
public struct RotateGesture: Gesture {}
public protocol GestureStateAliasProtocol {}
public struct GestureStateAlias<Value>: GestureStateAliasProtocol {
    public init(initialValue: Value) { fatalError() }
    public var wrappedValue: Value { fatalError() }
}
public struct SpatialTapGesture: Gesture {}
public struct ExclusiveGesture: Gesture {}
public struct SequenceGesture: Gesture {}
@propertyWrapper
public struct FocusStateAlias<Value> {
    public struct BindingAlias { public init() { fatalError() } }
    public init() { fatalError() }
    public var wrappedValue: Value { get { fatalError() } nonmutating set { fatalError() } }
    public var projectedValue: FocusStateAlias<Value>.BindingAlias { fatalError() }
}
public enum ContainerBackgroundPlacement: Sendable, Hashable {
    case widget, navigation, tabBar, toolBar, content
}
public enum SymbolVariants: Sendable, Hashable {}
public enum Indicators: Sendable, Hashable { case automatic, visible, hidden, never }
public struct SharePreview {}
public protocol ToolbarContentAlias {}
public struct EmptyToolbarContent: ToolbarContentAlias, ToolbarContent { public init() {} }
public protocol ToolbarContent {}

public struct ToolbarItem: ToolbarContentAlias, ToolbarContent { public init(placement: ToolbarPlacementAlias = .automatic, @ViewBuilder content: () -> some View) {} }
public struct ToolbarItemGroup: ToolbarContentAlias, ToolbarContent { public init(placement: Int = 0, @ViewBuilder content: () -> EmptyView = { EmptyView() }) {} }
public struct ToolbarSpacer: ToolbarContentAlias, ToolbarContent {
    public init(_ kind: ToolbarSpacerKind? = nil, placement: ToolbarPlacementAlias = .automatic) {}
    public init(placement: ToolbarPlacementAlias) {}
}
public struct ToolbarSpacerKind: Sendable, Hashable {
    public static let fixed = ToolbarSpacerKind()
    public static let flexible = ToolbarSpacerKind()
}
@resultBuilder
public struct ToolbarContentBuilder {
    public static func buildOptional<C: ToolbarContent>(_ c: C?) -> C { c! }
    public static func buildEither<C: ToolbarContent>(first: C) -> C { first }
    public static func buildEither<C: ToolbarContent>(second: C) -> C { second }

    public static func buildBlock() -> EmptyToolbarContent { EmptyToolbarContent() }
    public static func buildBlock<C0: ToolbarContent>(_ c0: C0) -> C0 { c0 }
    public static func buildBlock<C0: ToolbarContent, C1: ToolbarContent>(_ c0: C0, _ c1: C1) -> ToolbarItemGroup { ToolbarItemGroup() }
    public static func buildBlock<C0: ToolbarContent, C1: ToolbarContent, C2: ToolbarContent>(_ c0: C0, _ c1: C1, _ c2: C2) -> ToolbarItemGroup { ToolbarItemGroup() }
    public static func buildBlock<C0: ToolbarContent, C1: ToolbarContent, C2: ToolbarContent, C3: ToolbarContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> ToolbarItemGroup { ToolbarItemGroup() }
    public static func buildBlock<C0: ToolbarContent, C1: ToolbarContent, C2: ToolbarContent, C3: ToolbarContent, C4: ToolbarContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> ToolbarItemGroup { ToolbarItemGroup() }
}
@resultBuilder
public struct SceneContentBuilder {
    public static func buildBlock() -> EmptyScene { EmptyScene() }
}

public enum WidgetFamily: Hashable, Sendable {
    case systemSmall
    case systemMedium
    case systemLarge
    case systemExtraLarge
    case accessoryCorner
    case accessoryCircular
    case accessoryInline
    case accessoryRectangular
}

// MARK: - Commands (menu bar)

public protocol Commands {
    associatedtype Body: Commands
    @CommandsBuilder var body: Body { get }
}

@resultBuilder
public struct CommandsBuilder {
    public static func buildBlock() -> EmptyCommands { EmptyCommands() }
    public static func buildBlock<C0: Commands>(_ c0: C0) -> C0 { c0 }
    public static func buildBlock<C0: Commands, C1: Commands>(_ c0: C0, _ c1: C1) -> TupleCommands<C0, C1> { TupleCommands() }
    public static func buildBlock<C0: Commands, C1: Commands, C2: Commands>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleCommands<C0, TupleCommands<C1, C2>> { TupleCommands() }
    public static func buildBlock<C0: Commands, C1: Commands, C2: Commands, C3: Commands>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TupleCommands<C0, TupleCommands<C1, TupleCommands<C2, C3>>> { TupleCommands() }
}
public struct TupleCommands<A: Commands, B: Commands>: Commands {
    public var body: EmptyCommands { EmptyCommands() }
}

public struct EmptyCommands: Commands {
    public init() {}
    public var body: EmptyCommands { EmptyCommands() }
}

public struct CommandGroupPlacement: Sendable, Hashable {
    public static let checkForUpdates = CommandGroupPlacement()
    public static let appInfo = CommandGroupPlacement()
    public static let newItem = CommandGroupPlacement()
    public static let toolbar = CommandGroupPlacement()
    public static let pasteboard = CommandGroupPlacement()
    public static let textEditing = CommandGroupPlacement()
    public static let textFormatting = CommandGroupPlacement()
    public static let toolbarAddRemove = CommandGroupPlacement()
    public static let sidebar = CommandGroupPlacement()
    public static let share = CommandGroupPlacement()
    public static let services = CommandGroupPlacement()
    public static let windowArrangement = CommandGroupPlacement()
    public static let singleWindowList = CommandGroupPlacement()
    public static let help = CommandGroupPlacement()
    public static let saveItem = CommandGroupPlacement()
    public static let importExport = CommandGroupPlacement()
    public static let print = CommandGroupPlacement()
    public static let undoRedo = CommandGroupPlacement()
    public static let toolbarTextEditing = CommandGroupPlacement()
    public static let view = CommandGroupPlacement()
    public static let windowSize = CommandGroupPlacement()
    public static let attribute = CommandGroupPlacement()
}

public struct CommandMenu<Content: View>: Commands {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {}
    public var body: EmptyCommands { EmptyCommands() }
}

public struct CommandGroup<Content: View>: Commands {
    public init(after placement: CommandGroupPlacement, @ViewBuilder content: () -> Content) {}
    public init(before placement: CommandGroupPlacement, @ViewBuilder content: () -> Content) {}
    public init(replacing placement: CommandGroupPlacement, @ViewBuilder content: () -> Content) {}
    public var body: EmptyCommands { EmptyCommands() }
}

public enum TextSelection: Sendable, Hashable {
    case enabled
    case disabled
}

// MARK: - AppKit interop
public protocol NSViewRepresentable: View {
    associatedtype NSViewType: AnyObject
    func makeNSView(context: Context) -> NSViewType
    func updateNSView(_ nsView: NSViewType, context: Context)
}
extension NSViewRepresentable {
    public func makeNSView(context: Context) -> NSViewType { fatalError() }
    public func updateNSView(_ nsView: NSViewType, context: Context) {}
}
extension NSViewRepresentable where Body == EmptyView {
    public var body: EmptyView { EmptyView() }
}
public struct Context {}

extension PrimitiveButtonStyle where Self == BorderlessButtonStyle {
    public static var borderless: BorderlessButtonStyle { BorderlessButtonStyle() }
}
extension PrimitiveButtonStyle where Self == BorderedButtonStyle {
    public static var bordered: BorderedButtonStyle { BorderedButtonStyle() }
    public static var borderedProminent: BorderedButtonStyle { BorderedButtonStyle() }
}
extension PrimitiveButtonStyle where Self == PlainButtonStyle {
    public static var plain: PlainButtonStyle { PlainButtonStyle() }
}
extension PrimitiveButtonStyle where Self == LinkButtonStyle {
    public static var link: LinkButtonStyle { LinkButtonStyle() }
}

// The named list styles (.sidebar and friends).
public protocol ListStyle {}
public struct SidebarListStyle: ListStyle { public init() {} }
extension ListStyle where Self == SidebarListStyle {
    public static var sidebar: SidebarListStyle { SidebarListStyle() }
}
public struct InsetListStyle: ListStyle { public init() {} }
extension ListStyle where Self == InsetListStyle {
    public static var inset: InsetListStyle { InsetListStyle() }
}

// MARK: - Scroll edge effect (macOS 26)
public enum ScrollEdgeEffectStyle { case automatic, hard, soft }
public struct ScrollEdgeEffect: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let top = ScrollEdgeEffect(rawValue: 1 << 0)
    public static let bottom = ScrollEdgeEffect(rawValue: 1 << 1)
    public static let all = ScrollEdgeEffect(rawValue: 0b11)
}
extension View {
    public func scrollEdgeEffectStyle(_ style: ScrollEdgeEffectStyle, for edges: ScrollEdgeEffect) -> some View { self }
    public func toolbarBackgroundVisibility(_ visibility: Visibility, for placements: ToolbarPlacementAlias...) -> some View { self }
}

// Table (macOS): the FileMap page's spreadsheet.
public struct Table<RowValue, Content>: View where RowValue: Identifiable, Content: TableContent {
    public init(_ data: [RowValue], selection: Binding<Set<RowValue.ID>>? = nil, sortOrder: Binding<[KeyPathComparator<RowValue>]>? = nil, @TableContentBuilder content: () -> Content) {
        _data = State(wrappedValue: data)
        _selection = selection
        _sortOrder = sortOrder
        _content = State(wrappedValue: content())
    }
    @State private var data: [RowValue]
    @State private var content: Content?
    private var _selection: Binding<Set<RowValue.ID>>?
    private var _sortOrder: Binding<[KeyPathComparator<RowValue>]>?
    public var body: some View { EmptyView() }
}

public protocol TableContent {}
public struct TableColumnContent<RowValue, Sort>: TableContent {}
public struct TableForEachContent<RowValue>: TableContent {}
public struct TableHeaderContent: TableContent {}

@resultBuilder public struct TableContentBuilder {
    public static func buildBlock() -> TableHeaderContent { TableHeaderContent() }
    public static func buildBlock<Content: TableContent>(_ content: Content) -> Content { content }
    public static func buildBlock<C0: TableContent, C1: TableContent>(_ c0: C0, _ c1: C1) -> TableHeaderContent { TableHeaderContent() }
    public static func buildBlock<C0: TableContent, C1: TableContent, C2: TableContent>(_ c0: C0, _ c1: C1, _ c2: C2) -> TableHeaderContent { TableHeaderContent() }
    public static func buildBlock<C0: TableContent, C1: TableContent, C2: TableContent, C3: TableContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TableHeaderContent { TableHeaderContent() }
    public static func buildBlock<C0: TableContent, C1: TableContent, C2: TableContent, C3: TableContent, C4: TableContent>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> TableHeaderContent { TableHeaderContent() }
}

public struct TableColumn<RowValue, Content: View>: TableContent, TableColumnContentProtocol {
    public init(_ title: String, @ViewBuilder content: @escaping (RowValue) -> Content) {
        _title = title
        _content = content
    }
    public init(_ title: String, value: KeyPath<RowValue, String>? = nil, @ViewBuilder content: @escaping (RowValue) -> Content) {
        _title = title
        _content = content
    }

    let _title: String
    let _content: (RowValue) -> Content
    public func width(min: CGFloat? = nil, max: CGFloat? = nil, ideal: CGFloat? = nil) -> some TableContent { self }
}

public protocol TableColumnContentProtocol {}

extension View {
    public func tableStyle(_ style: InsetTableStyle) -> some View { self }
    public func contextMenu(forSelectionType type: UUID.Type, @ViewBuilder menu: @escaping (Set<UUID>) -> some View, primaryAction: ((Set<UUID>) -> Void)? = nil) -> some View { self }
}

public protocol TableStyle {}
public struct InsetTableStyle: TableStyle {
    public init() {}
}
public struct AnyTableStyle: TableStyle {}
extension InsetTableStyle {
    public static var inset: InsetTableStyle { InsetTableStyle() }
}

public enum TextCase: Sendable { case uppercase, lowercase }

// real API (macOS 13+): the offscreen renderer. Not @MainActor in this
// stub: the real NSView is @MainActor (so BranchView.build() is too and
// may call the MainActor render(into:)); the stub NSView is not, which
// made Washi.swift:114 a false Linux-only error.
public struct ImageRenderer<Content> {
    public init(content: Content) { self.content = content }
    public var content: Content
    // real SDK accepts `let r = ImageRenderer(…); r.scale = 2` (CI 52449840487 compiled Washi.swift) — nonmutating setters
    public var scale: CGFloat { get { 1 } nonmutating set { } }
    public var proposedSize: ProposedViewSize { get { .zero } nonmutating set { } }
    public var isOpaque: Bool { get { false } nonmutating set { } }
    public var cgImage: CGImage? { nil }
    public func render<R>(of type: R.Type = CGImage.self, _ renderer: (CGImage) -> R) -> R? { nil }
}

/// (iOS 18 / macOS 15) a custom text renderer: draw(layout:in:) on the main actor.
public protocol TextRenderer {
    func draw(layout: Text.Layout, in context: inout GraphicsContext)
}
