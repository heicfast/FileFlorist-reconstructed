// Compression stub (local typecheck harness only — never shipped).
import Foundation

public typealias compression_algorithm = UInt32
public let COMPRESSION_ZLIB: compression_algorithm = 5
public let COMPRESSION_LZMA: compression_algorithm = 0x86
public let COMPRESSION_LZ4: compression_algorithm = 0x101
public let COMPRESSION_L4Z = COMPRESSION_LZ4

public func compression_encode_buffer(_ destination: UnsafeMutableRawPointer, _ dst_size: Int,
                                      _ source: UnsafeRawPointer, _ src_size: Int,
                                      _ scratch: UnsafeMutableRawPointer?, _ algorithm: compression_algorithm) -> Int { 0 }
public func compression_decode_buffer(_ destination: UnsafeMutableRawPointer, _ dst_size: Int,
                                      _ source: UnsafeRawPointer, _ src_size: Int,
                                      _ scratch: UnsafeMutableRawPointer?, _ algorithm: compression_algorithm) -> Int { 0 }
