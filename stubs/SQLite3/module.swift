// SQLite3 stub (local typecheck harness only — never shipped).
// The C API surface HistoryDatabase uses, with real sqlite3 signatures.

public let SQLITE_OK: Int32 = 0
public let SQLITE_ROW: Int32 = 100
public let SQLITE_DONE: Int32 = 101
public let SQLITE_NULL: Int32 = 5
public let SQLITE_INTEGER: Int32 = 1
public let SQLITE_FLOAT: Int32 = 2
public let SQLITE_TEXT: Int32 = 3
public let SQLITE_BLOB: Int32 = 4
public let SQLITE_OPEN_READWRITE: Int32 = 0x00000002
public let SQLITE_OPEN_CREATE: Int32 = 0x00000004
public let SQLITE_OPEN_FULLMUTEX: Int32 = 0x00010000
public let SQLITE_CHECKPOINT_PASSIVE: Int32 = 0
public let SQLITE_CHECKPOINT_FULL: Int32 = 1
public let SQLITE_CHECKPOINT_RESTART: Int32 = 2
public typealias sqlite3_destructor_type = @convention(c) (UnsafeMutableRawPointer?) -> Void

public func sqlite3_open_v2(_ filename: UnsafePointer<CChar>, _ ppDb: UnsafeMutablePointer<OpaquePointer?>,
                            _ flags: Int32, _ zVfs: UnsafePointer<CChar>?) -> Int32 { 0 }
@discardableResult
public func sqlite3_close(_ db: OpaquePointer?) -> Int32 { 0 }
@discardableResult
public func sqlite3_exec(_ db: OpaquePointer?, _ sql: UnsafePointer<CChar>,
                         _ callback: (@convention(c) (UnsafeMutableRawPointer?, Int32, UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32)?,
                         _ arg: UnsafeMutableRawPointer?, _ errmsg: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 { 0 }
@discardableResult
public func sqlite3_prepare_v2(_ db: OpaquePointer?, _ sql: UnsafePointer<CChar>, _ nByte: Int32,
                               _ ppStmt: UnsafeMutablePointer<OpaquePointer?>?,
                               _ pzTail: UnsafePointer<UnsafePointer<CChar>?>?) -> Int32 { 0 }
@discardableResult
public func sqlite3_step(_ stmt: OpaquePointer?) -> Int32 { 0 }
@discardableResult
public func sqlite3_finalize(_ stmt: OpaquePointer?) -> Int32 { 0 }
@discardableResult
public func sqlite3_reset(_ stmt: OpaquePointer?) -> Int32 { 0 }
@discardableResult
public func sqlite3_bind_int(_ stmt: OpaquePointer?, _ index: Int32, _ value: Int32) -> Int32 { 0 }
@discardableResult
public func sqlite3_bind_int64(_ stmt: OpaquePointer?, _ index: Int32, _ value: Int64) -> Int32 { 0 }
@discardableResult
public func sqlite3_bind_double(_ stmt: OpaquePointer?, _ index: Int32, _ value: Double) -> Int32 { 0 }
@discardableResult
public func sqlite3_bind_null(_ stmt: OpaquePointer?, _ index: Int32) -> Int32 { 0 }
@discardableResult
public func sqlite3_bind_text(_ stmt: OpaquePointer?, _ index: Int32, _ value: UnsafePointer<CChar>,
                              _ n: Int32, _ destructor: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?) -> Int32 { 0 }
@discardableResult
public func sqlite3_bind_blob(_ stmt: OpaquePointer?, _ index: Int32, _ value: UnsafeRawPointer?,
                              _ n: Int32, _ destructor: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?) -> Int32 { 0 }
public func sqlite3_column_count(_ stmt: OpaquePointer?) -> Int32 { 0 }
public func sqlite3_column_type(_ stmt: OpaquePointer?, _ index: Int32) -> Int32 { 0 }
public func sqlite3_column_int(_ stmt: OpaquePointer?, _ index: Int32) -> Int32 { 0 }
public func sqlite3_column_int64(_ stmt: OpaquePointer?, _ index: Int32) -> Int64 { 0 }
public func sqlite3_column_double(_ stmt: OpaquePointer?, _ index: Int32) -> Double { 0 }
public func sqlite3_column_text(_ stmt: OpaquePointer?, _ index: Int32) -> UnsafePointer<UInt8>? { nil }
public func sqlite3_column_blob(_ stmt: OpaquePointer?, _ index: Int32) -> UnsafeRawPointer? { nil }
public func sqlite3_column_bytes(_ stmt: OpaquePointer?, _ index: Int32) -> Int32 { 0 }
public func sqlite3_column_name(_ stmt: OpaquePointer?, _ index: Int32) -> UnsafePointer<CChar>? { nil }
@discardableResult
public func sqlite3_wal_checkpoint_v2(_ db: OpaquePointer?, _ zDb: UnsafePointer<CChar>?, _ mode: Int32,
                                     _ pnLog: UnsafeMutablePointer<Int32>?, _ pnCkpt: UnsafeMutablePointer<Int32>?) -> Int32 { 0 }
public func sqlite3_errmsg(_ db: OpaquePointer?) -> UnsafePointer<CChar>? { nil }
public func sqlite3_free(_ p: UnsafeMutableRawPointer?) {}
