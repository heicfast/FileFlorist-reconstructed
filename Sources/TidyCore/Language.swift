// TidyCore/Language.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Language: Codable, Equatable, Sendable {
    public let locale: Foundation.Locale
    public let name: String
    public let installed: Bool
    public init(locale: Foundation.Locale, name: String, installed: Bool) {
        self.locale = locale
        self.name = name
        self.installed = installed
    }
}
