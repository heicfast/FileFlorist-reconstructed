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

public struct Licence: Codable, Equatable, Sendable {
    public var name: String
    public var email: String
    public var edition: Edition
    public var issued: Date
    public init(name: String, email: String, edition: Edition, issued: Date) {
        self.name = name
        self.email = email
        self.edition = edition
        self.issued = issued
    }

    /// The public half of the founder key, checked against every FF1- key.
    /// Evidence: static getter 0x1004b36e8 — immortal literal at 0x1006d3c30.
    public static let publicKey = "XcpPpkfmE9WXAexi5_fkFkb8-6VsdudNn-iV7EkEZJ8"

    /// The licence key this licence signs, for the store to hold.
    /// Evidence: 0x1004b3dc4 — "FF1-" + b64url(payload) + "." + b64url(signature),
    /// each component +""→- , /"→_ , ="→" (replacingOccurrences ×3 at 0x1004b3fec-0x1004b40a4).
    public func key(signedWith privateKey: Curve25519.Signing.PrivateKey) throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(self)
        let signature = try privateKey.signature(for: data)
        return "FF1-" + data.base64URLString + "." + signature.base64URLString
    }

    /// Reads a key back into the licence it signs, checking it with the given
    /// public key. Nil when the key isn't one File Florist signed.
    /// Evidence: 0x1004b3704 — strip whitespace, hasPrefix("FF1-"), dropFirst(4),
    /// split(separator: ".", omittingEmptySubsequences: false), [0]→payload,
    /// [1]→signature, publicKey→rawRepresentation, isValidSignature(signature,
    /// for: payload), then JSONDecoder(.iso8601).decode(Licence.self, from: payload).
    public static func read(_ key: String, publicKey: String) -> Licence? {
        let stripped = String(key.filter { !$0.isWhitespace })
        guard stripped.hasPrefix("FF1-") else { return nil }
        let parts = stripped.dropFirst(4).split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2,
              let payload = Data(base64URL: String(parts[0])),
              let signature = Data(base64URL: String(parts[1])),
              let keyData = Data(base64URL: publicKey) else { return nil }
        guard let public_key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData),
              public_key.isValidSignature(signature, for: payload) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(Licence.self, from: payload)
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

        /// Evidence: title.getter 0x1004b4934 — "Auto-sort" / "Ask your files"
        /// are small strings (x10/x9, x15/x13), the rest are the immortal
        /// literals at 0x1006d3cd0 (20), 0x1006d3cb0 (24), 0x1006d3c90 (24),
        /// 0x1006d3c70 (18); the csel chain is the declaration order.
        public var title: String {
            switch self {
            case .autoSort: "Auto-sort"
            case .askFiles: "Ask your files"
            case .sumUp: "Sum up and translate"
            case .spending: "Insights and key details"
            case .reminders: "Reminders from documents"
            case .commands: "Commands in search"
            }
        }

        /// Evidence: detail.getter 0x1004b4a08 — counts 90 (0x1006d3f00),
        /// 92 non-ASCII (0x1006d3ea0), 79 (0x1006d3e50), 150 (0x1006d3db0),
        /// 70 (0x1006d3d60), 98 non-ASCII (0x1006d3cf0); each count equals
        /// the literal's length.
        public var detail: String {
            switch self {
            case .autoSort: "New downloads and screenshots named and filed as they arrive, even with the window closed."
            case .askFiles: "“How much was the Hetzner invoice?” answered from the files themselves, figures checked."
            case .sumUp: "Any file in three points, recordings in titled parts, other languages in yours."
            case .spending: "What your files say, chosen from what's in them: bills due, spending, trips, tax papers, subjects, memories; amounts and due dates as columns and CSV."
            case .reminders: "Bills to pay and papers to renew, added to Reminders on the right day."
            case .commands: "“Move all 2025 receipts to Taxes 2025”, shown first, then done in one go and undone in one go."
            }
        }
    }

    public static var price: String { "$19.99" }
    public static var launchPrice: String { "$9.99" }
    public static var familyPrice: String { "$54.99" }
    public static var indiaPrice: String { "₹1,499" }
    public static var indiaLaunchPrice: String { "₹999" }
}

/// URL-safe base64, the way licence keys travel: no padding, - and _ in place
/// of + and /.
/// Evidence: Data extension in TidyCore (mangled 10Foundation4DataV8TidyCoreE9base64URL)
/// at 0x1004b3c60 — "-"→"+", "_"→"/", pad "=" to a multiple of four, then
/// Data(base64Encoded:).
extension Data {
    public init?(base64URL string: String) {
        let padded = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        var full = padded
        while full.count % 4 != 0 { full += "=" }
        self.init(base64Encoded: full)
    }
}

extension Data {
    /// The same conversion the other way round.
    public var base64URLString: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
