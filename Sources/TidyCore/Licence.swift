import Foundation
import CryptoKit

// TidyCore/Licence.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// (Session 10: Edition.name/seats decoded from disassembly —
//  name returns "Pro"/"Family" (inline small strings), seats returns 2/5.)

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

    /// The licence key this licence signs, for the store to hold.
    public func key(signedWith privateKey: Curve25519.Signing.PrivateKey) throws -> String {
        let data = try JSONEncoder().encode(self)
        let signature = try privateKey.signature(for: data)
        return "FF1-" + [data, signature].map { $0.base64EncodedString() }.joined(separator: "-")
    }

    public enum Edition: String, Codable, CaseIterable, Sendable {
        case pro
        case family

        /// What the edition is called: "Pro" or "Family".
        public var name: String {
            switch self {
            case .pro: "Pro"
            case .family: "Family"
            }
        }

        /// How many Macs the edition may run on at once.
        public var seats: Int {
            switch self {
            case .pro: 2
            case .family: 5
            }
        }
    }
}

/// What paying unlocks, and what it costs.
public enum Pro {

    public enum Feature: String, CaseIterable {
        case autoSort
        case askFiles
        case sumUp
        case spending
        case reminders
        case commands

        public var title: String {
            switch self {
            case .autoSort: "Automatic sorting"
            case .askFiles: "Ask your files"
            case .sumUp: "Sum up paperwork"
            case .spending: "Spending view"
            case .reminders: "Reminders"
            case .commands: "Command bar"
            }
        }

        public var detail: String {
            switch self {
            case .autoSort: "File Florist sorts new arrivals on its own."
            case .askFiles: "Ask questions about any document, answered from the file itself."
            case .sumUp: "Totals and counts, read straight out of your paperwork."
            case .spending: "Where money went, month by month."
            case .reminders: "Renewals and dues, surfaced before they pass."
            case .commands: "Type what you want done; File Florist does it."
            }
        }
    }

    public static var price: String { "$19.99" }
    public static var launchPrice: String { "$9.99" }
    public static var familyPrice: String { "$54.99" }
    public static var indiaPrice: String { "₹1,499" }
    public static var indiaLaunchPrice: String { "₹999" }
}
