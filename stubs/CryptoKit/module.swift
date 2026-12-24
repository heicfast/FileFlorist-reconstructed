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
