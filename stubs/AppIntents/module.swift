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
    public init(title: LocalizedStringResource, default: ValueType? = nil,
                requestValueDialog: IntentDialog? = nil, inputOptions: String? = nil) {}
    public init(title: LocalizedStringResource, default: ValueType? = nil,
                requestValueDialog: IntentDialog? = nil) {}
}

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

public struct ReturnsValue<Value: _IntentValue>: IntentResult {
    public static func result(_ value: Value) -> ReturnsValue<Value> { ReturnsValue<Value>() }
    public init() {}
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
