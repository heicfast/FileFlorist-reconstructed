// CoreServices stub (local typecheck harness only — never shipped). Only what
// Tidy.SpotlightSearch.files(containing:in:) (0x1002618f8) calls: the Metadata query
// functions and kMDItemPath. Linux's Foundation has no CoreFoundation types, so the
// CF spellings stand in for their Swift-side shapes; Linux has no Spotlight index
// either, so the shim answers nothing.
import Foundation

public typealias MDQuery = AnyObject
public typealias MDItem = OpaquePointer
public typealias CFOptionFlags = UInt64
/// SDK shape: kMDQuerySynchronous is an MDQueryOptionFlags (CI 53042200425: "cannot
/// convert value of type 'MDQueryOptionFlags' to expected argument type
/// 'CFOptionFlags'"), so SpotlightSearch passes its rawValue.
public struct MDQueryOptionFlags: RawRepresentable, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
}
public let kMDQuerySynchronous = MDQueryOptionFlags(rawValue: 1)
public let kCFAllocatorDefault: UnsafeMutableRawPointer? = nil
public let kMDItemPath: NSString = "kMDItemPath"

public func MDQueryCreate(_ allocator: UnsafeMutableRawPointer?, _ queryString: NSString?, _ sortingAttributes: NSArray?, _ valueListAttributes: NSArray?) -> MDQuery? { nil }
public func MDQuerySetSearchScope(_ query: MDQuery, _ scope: NSArray?, _ optionFlags: CFOptionFlags) {}
public func MDQuerySetMaxCount(_ query: MDQuery, _ maxCount: Int) {}
public func MDQueryExecute(_ query: MDQuery, _ flags: CFOptionFlags) -> Bool { false }
public func MDQueryStop(_ query: MDQuery) {}
public func MDQueryGetResultCount(_ query: MDQuery) -> Int { 0 }
public func MDQueryGetResultAtIndex(_ query: MDQuery, _ idx: Int) -> UnsafeMutableRawPointer? { nil }
public func MDItemCopyAttribute(_ item: MDItem, _ name: NSString) -> AnyObject? { nil }   // CFTypeRef? on macOS
