// stub module AppIntents (local typecheck harness only — never shipped)
// Surface from the original app's Metadata.appintents + bound symbols:
//   AppIntent{title, description, perform()}, IntentDescription,
//   @Parameter(title:), LocalizedStringResource, IntentResult / ReturnsValue,
//   IntentDialog, ShowsSnippetView, RequestPermissionIntent etc.
@_exported import Foundation

public struct LocalizedStringResource: ExpressibleByStringLiteral, Sendable {
    public init(_ value: String) {}
    public init(stringLiteral value: String) {}
}

public struct IntentDescription {
    public init(_ description: LocalizedStringResource, categoryName: LocalizedStringResource? = nil,
                resultValueName: LocalizedStringResource? = nil, searchKeywords: [LocalizedStringResource] = []) {}
}

public protocol AppIntent {
    associatedtype PerformResult: IntentResult
    static var title: LocalizedStringResource { get }
    static var description: IntentDescription? { get }
    @MainActor func perform() async throws -> PerformResult
}

extension AppIntent {
    public static var description: IntentDescription? { nil }
}

@propertyWrapper
public struct Parameter<ValueType: _IntentValue> {
    public var wrappedValue: ValueType { fatalError() }
    /// The projected value ($name) holds the error-dialog helpers.
    public var projectedValue: Parameter<ValueType> { self }
    public init(title: LocalizedStringResource, default: ValueType? = nil,
                requestValueDialog: IntentDialog? = nil, inputOptions: String? = nil) {}
    public init(title: LocalizedStringResource, default: ValueType? = nil,
                requestValueDialog: IntentDialog? = nil) {}
    /// `$folder.needsValueError(…)` — the parameter's request-error dialog.
    public func needsValueError(_ dialog: IntentDialog) -> AppIntentError { AppIntentError() }
}

/// The error type AppIntent.perform throws (needsValueError lives here).
public struct AppIntentError: Error { public init() {} }

public protocol _IntentValue {}

extension Int: _IntentValue {}
extension Int64: _IntentValue {}
extension Double: _IntentValue {}
extension String: _IntentValue {}
extension Bool: _IntentValue {}
extension URL: _IntentValue {}
extension Date: _IntentValue {}

public struct IntentDialog: ExpressibleByStringLiteral {
    public init(_ value: LocalizedStringResource) {}
    public init(stringLiteral value: String) {}
}

public protocol IntentResult {}

public struct EmptyIntentResult: IntentResult {
    public init() {}
    public static func result() -> EmptyIntentResult { EmptyIntentResult() }
}

// macOS AppIntents: ReturnsValue is a PROTOCOL (composable with & in opaque
// result types: `some IntentResult & ReturnsValue<IntentFile>`).
public protocol ReturnsValue<ValueType>: IntentResult {
    associatedtype ValueType
}

extension ReturnsValue where ValueType: _IntentValue {
    public static func result(value: ValueType) -> _ResultValue<ValueType> { _ResultValue(value: value) }
    public static func result(value: ValueType, dialog: IntentDialog) -> _ResultValue<ValueType> { _ResultValue(value: value) }
}
public struct _ResultValue<V: _IntentValue>: IntentResult, ReturnsValue {
    public var value: V
    public init(value: V) { self.value = value }
    public typealias ValueType = V
}

public struct ReturnsValueAndDialog<Value: _IntentValue>: IntentResult {
    public static func result(_ value: Value, dialog: IntentDialog) -> ReturnsValueAndDialog<Value> {
        ReturnsValueAndDialog<Value>()
    }
    public init() {}
}

public struct ShowsSnippetView<View>: IntentResult {
    public static func result(view: View, dialog: IntentDialog) -> ShowsSnippetView { ShowsSnippetView() }
    public init() {}
}

extension IntentResult where Self == EmptyIntentResult {
    public static func result() -> EmptyIntentResult { EmptyIntentResult() }
}
public enum AppShortcutAdditionalPhrases {}
extension AppShortcutsProvider {
    public static var applicationName: String { "File Florist" }
}

public enum IntentParameterOption {}

@resultBuilder
public struct AppShortcutsBuilder {
    public static func buildBlock(_ shortcuts: AppShortcut...) -> [AppShortcut] { shortcuts }
    public static func buildOptional(_ shortcuts: [AppShortcut]?) -> [AppShortcut] { shortcuts ?? [] }
    public static func buildEither(first: [AppShortcut]) -> [AppShortcut] { first }
    public static func buildEither(second: [AppShortcut]) -> [AppShortcut] { second }
}
public protocol AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] { get }
}

public struct AppShortcut {
    public init(intent: some AppIntent, phrases: [AppShortcutPhrase], shortTitle: LocalizedStringResource,
                systemImageName: String, inAppLaunchContext: String? = nil) {}
}

@_documentation(visibility: internal)
public struct AppShortcutPhrase: ExpressibleByStringInterpolation, ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {}
    public init(stringInterpolation: AppShortcutPhraseInterpolation) {}
}

public struct AppShortcutPhraseInterpolation: StringInterpolationProtocol {
    public init(literalCapacity: Int, interpolationCount: Int) {}
    public mutating func appendLiteral(_ literal: String) {}
    public mutating func appendInterpolation(_ value: some CustomStringConvertible) {}
    public mutating func appendInterpolation(_ token: ApplicationName) {}
}

/// The token `\(.applicationName)` inside an App Shortcut phrase.
public struct ApplicationName {
    public static let applicationName = ApplicationName()
    public init() {}
}

extension AppShortcutsProvider {
    public static var applicationNamePlaceholder: String { "File Florist" }
}

/// A file the Shortcuts app hands over. (macOS AppIntents: IntentFile with
/// fileURL — used by SortFolderIntent's @Parameter.)
public struct IntentFile: _IntentValue, Sendable {
    public var fileURL: URL?
    public init(url: URL) { self.fileURL = url }
    public init() { self.fileURL = nil }
}


/// Local-harness concrete stand-in for `some IntentResult & ReturnsValue<IntentFile>`
/// (the transform in typecheck.sh rewrites the macOS source's opaque return).
public struct _IntentResultFile: IntentResult, ReturnsValue {
    public var value: IntentFile
    public init(value: IntentFile) { self.value = value }
    public typealias ValueType = IntentFile
}
