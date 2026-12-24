// CryptoKit stub (local typecheck harness only — never shipped).
import Foundation

public struct SHA256: Hashable {
    public init() {}
    public static func hash(data: Data) -> Data { Data() }
    public mutating func update(data: Data) {}
    public func final() -> Data { Data() }
}
public struct SHA512: Hashable {
    public init() {}
    public static func hash(data: Data) -> Data { Data() }
}
public struct Insecure {
    public struct MD5: Hashable {
        public init() {}
        public static func hash(data: Data) -> Data { Data() }
    }
    public struct SHA1: Hashable {
        public init() {}
        public static func hash(data: Data) -> Data { Data() }
    }
}
public struct SymmetricKey: Sendable {
    public init(data: Data) {}
    public var withUnsafeBytes: Data { Data() }
}
public struct HMAC<HF> {
    public static func authenticationCode(for data: Data, using key: SymmetricKey) -> Data { Data() }
}
public struct AES {
    public struct GCM {
        public struct SealedBox {
            public var ciphertext: Data { Data() }
            public var tag: Data { Data() }
            public init(combined: Data?) {}
            public var combined: Data? { nil }
        }
        public static func seal(_ plaintext: Data, using key: SymmetricKey) throws -> SealedBox { SealedBox(combined: nil) }
        public static func open(_ box: SealedBox, using key: SymmetricKey) throws -> Data { Data() }
    }
}

// Curve25519 signing (evidence: original binds PrivateKey.signature(for:),
// PublicKey.isValidSignature(_:for:), PublicKey(rawRepresentation:)).
public enum Curve25519 {
    public enum Signing {
        public struct PrivateKey {
            public init() {}
            public init(rawRepresentation: some DataProtocol) throws {}
            public var rawRepresentation: Data { Data() }
            public var publicKey: PublicKey { PublicKey() }
            public func signature(for data: some DataProtocol) throws -> Data { Data() }
        }
        public struct PublicKey {
            public init() {}
            public init(rawRepresentation: some DataProtocol) throws {}
            public var rawRepresentation: Data { Data() }
            public func isValidSignature<S: DataProtocol, D: DataProtocol>(_ signature: S, for data: D) -> Bool { false }
        }
    }
}
