import Foundation
import Compression

// TidyCore/ZipReader.swift — reading inside a zip archive, without third-party code

public struct ZipReader {

    /// One entry of a zip's central directory.
    public struct Entry: Sendable {
        public let name: String
        public let method: UInt16
        public let compressedSize: Int
        public let size: Int
        public let localOffset: Int

        public init(name: String, method: UInt16, compressedSize: Int, size: Int, localOffset: Int) {
            self.name = name
            self.method = method
            self.compressedSize = compressedSize
            self.size = size
            self.localOffset = localOffset
        }
    }

    let data: Data
    let entries: [Entry]

    /// Read a zip from a file, or nil when there is no central directory to parse.
    public init?(url: URL) {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return nil }
        self.init(data: data)
    }

    /// Read a zip from bytes already in hand.
    public init?(data: Data) {
        guard let directory = ZipReader.directory(of: data) else { return nil }
        self.data = data
        self.entries = directory
    }

    /// The names of everything inside, in directory order.
    public var names: [String] { entries.map(\.name) }

    /// The bytes of the first entry with this name.
    public func read(_ name: String) -> Data? {
        entries.first { $0.name == name }.flatMap(read)
    }

    /// The bytes of one entry, inflated or stored as they were.
    public func read(_ entry: Entry) -> Data? {
        let local = data.count
        guard entry.localOffset + 30 < local else { return nil }
        let start = data.startIndex + entry.localOffset
        guard data[start..<data.index(start, offsetBy: 4)] == Data([0x50, 0x4B, 0x03, 0x04]) else { return nil }
        let nameLength = Int(Self.u16(data, entry.localOffset + 26))
        let extraLength = Int(Self.u16(data, entry.localOffset + 28))
        let body = entry.localOffset + 30 + nameLength + extraLength
        guard body + entry.compressedSize <= data.count else { return nil }
        let blob = data.subdata(in: data.startIndex + body..<(data.startIndex + body + entry.compressedSize))
        guard entry.size > 0 else { return nil }
        switch entry.method {
        case 0: return blob
        case 8: return ZipReader.inflate(blob, size: entry.size)
        default: return nil
        }
    }

    /// The central directory of a zip's bytes, entry by entry.
    static func directory(of data: Data) -> [Entry]? {
        guard let end = endOfCentralDirectory(in: data) else { return nil }
        var entries: [Entry] = []
        var cursor = end.directoryOffset
        for _ in 0..<end.count {
            guard cursor + 46 < data.count, u32(data, cursor) == 0x02014b50 else { break }
            let method = u16(data, cursor + 10)
            let compressedSize = Int(u32(data, cursor + 20))
            let size = Int(u32(data, cursor + 24))
            let nameLength = Int(u16(data, cursor + 28))
            let extraLength = Int(u16(data, cursor + 30))
            let commentLength = Int(u16(data, cursor + 32))
            let localOffset = Int(u32(data, cursor + 42))
            guard cursor + 46 + nameLength <= data.count else { break }
            let name = String(data: data.subdata(in: (data.startIndex + cursor + 46)..<(data.startIndex + cursor + 46 + nameLength)), encoding: .utf8)
                ?? String(data: data.subdata(in: (data.startIndex + cursor + 46)..<(data.startIndex + cursor + 46 + nameLength)), encoding: .ascii)
                ?? ""
            entries.append(Entry(name: name, method: method, compressedSize: compressedSize, size: size, localOffset: localOffset))
            cursor += 46 + nameLength + extraLength + commentLength
        }
        return entries
    }

    /// The end-of-central-directory record: where entries begin and how many there are.
    static func endOfCentralDirectory(in data: Data) -> (count: Int, directoryOffset: Int)? {
        guard data.count >= 22 else { return nil }
        let stop = max(0, data.count - 65557)
        var index = data.count - 22
        while index >= stop {
            if u32(data, index) == 0x06054b50 {
                return (Int(u16(data, index + 10)), Int(u32(data, index + 16)))
            }
            index -= 1
        }
        return nil
    }

    /// Inflate deflated bytes to a given size, through Apple's Compression library.
    static func inflate(_ input: Data, size: Int) -> Data? {
        guard size > 0, !input.isEmpty else { return nil }
        var output = NSDataManager.data(size: size)
        let written = output.withUnsafeMutableBytes { raw -> Int? in
            input.withUnsafeBytes { (source: UnsafeRawBufferPointer) -> Int? in
                guard let from = source.baseAddress, let into = raw.bindMemory(to: UInt8.self).baseAddress else { return nil }
                let status = compression_decode_buffer(into, size,
                                                       from, input.count,
                                                       nil, COMPRESSION_ZLIB)
                return Int(status)
            }
        }
        guard let count = written, count > 0 else { return nil }
        return output.subdata(in: 0..<count)
    }

    /// A little-endian 32-bit word at an offset, straight from raw bytes.
    static func u32(_ data: Data, _ offset: Int) -> UInt32 {
        let start = data.startIndex + offset
        guard offset + 4 <= data.count else { return 0 }
        let b0 = UInt32(data[start])
        let b1 = UInt32(data[data.index(start, offsetBy: 1)])
        let b2 = UInt32(data[data.index(start, offsetBy: 2)])
        let b3 = UInt32(data[data.index(start, offsetBy: 3)])
        return b0 | b1 << 8 | b2 << 16 | b3 << 24
    }

    /// A little-endian 16-bit word at an offset, straight from raw bytes.
    static func u16(_ data: Data, _ offset: Int) -> UInt16 {
        let start = data.startIndex + offset
        guard offset + 2 <= data.count else { return 0 }
        let b0 = UInt16(data[start])
        let b1 = UInt16(data[data.index(start, offsetBy: 1)])
        return b0 | b1 << 8
    }
}

/// Data allocated once for inflation output, so the result needs no second copy.
enum NSDataManager {
    static func data(size: Int) -> Data {
        Data(count: size)
    }
}
