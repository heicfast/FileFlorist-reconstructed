// TidyCore/Licence.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct LicenceField: Codable, Equatable, Sendable {
    public let _model: String
    public let __key: String
    public let __problem: String
    public let __checking: String
    public let __moving: String
    public init(_model: String, __key: String, __problem: String, __checking: String, __moving: String) {
        self._model = _model
        self.__key = __key
        self.__problem = __problem
        self.__checking = __checking
        self.__moving = __moving
    }
}

public enum LicenceProblem: String, Codable, CaseIterable, Sendable {
    case notFound
    case turnedOff
    case tooManyMacs
    case offline
    case server
}

public enum LicenceServer { /* members from spec */ }

public enum Edition: String, Codable, CaseIterable, Sendable {
    case pro
    case family
}

public struct Licence: Codable, Equatable, Sendable {
    public let name: String
    public let email: String
    public let edition: Edition
    public let issued: Date
    public init(name: String, email: String, edition: Edition, issued: Date) {
        self.name = name
        self.email = email
        self.edition = edition
        self.issued = issued
    }
}

public struct Licence: Codable, Equatable, Sendable {
    public let name: String
    public let email: String
    public let edition: Edition
    public let issued: Date
    public init(name: String, email: String, edition: Edition, issued: Date) {
        self.name = name
        self.email = email
        self.edition = edition
        self.issued = issued
    }
}
