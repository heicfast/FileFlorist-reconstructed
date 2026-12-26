import Foundation

// TidyCore/FileInspector.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public struct DetailsCard: Codable, Equatable, Sendable {
    public let url: URL
    public let _model: String
    public let __details: String
    public let __reminded: String
    public init(url: URL, _model: String, __details: String, __reminded: String) {
        self.url = url
        self._model = _model
        self.__details = __details
        self.__reminded = __reminded
    }
}

public struct Listing: Codable, Equatable, Sendable {
    public let files: [Foundation.URL]
    public let unfinished: Bool
    public let removed: [Foundation.URL]?
    public let total: Int
    public init(files: [Foundation.URL], unfinished: Bool, removed: [Foundation.URL]?, total: Int) {
        self.files = files
        self.unfinished = unfinished
        self.removed = removed
        self.total = total
    }
}

enum DetailReader {
    static func read(_ facts: FileFacts) async -> [String] { [] }
}

public enum FileInspector {
    /// The facts a file says about itself: name, dates, size, type.
    public static func facts(for url: URL) -> FileFacts {
        let name = url.lastPathComponent
        return FileFacts(url: url, name: name, baseName: url.deletingPathExtension().lastPathComponent,
                         fileExtension: url.pathExtension, type: "", size: 0,
                         created: .init(), modified: .init(), origins: [], isScreenshot: false)
    }

    /// The sites a file came from — the where-froms macOS writes when
    /// something downloads it. Evidence: FileInspector.origins(of:) 0x100409e08
    /// reads the 36-char literal "com.apple.metadata:kMDItemWhereFroms"
    /// (immortal String at __cstring 0x1006ca0f0: adrp 0x1006ca000 + 0xf0,
    /// count 0x24, 0xD large-string discriminator) through the same
    /// extendedAttribute(_:of:) probe-then-read dance, then decodes the
    /// bytes with PropertyListSerialization.propertyListWithData:options:
    /// format:error: (_objc_msgSend at 0x10040bde8) into [String].
    public static func origins(of url: URL) -> [String] {
        guard let data = extendedAttribute("com.apple.metadata:kMDItemWhereFroms", of: url),
              let list = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String]
        else { return [] }
        return list
    }

    /// One extended attribute of a file, as raw bytes.
    static func extendedAttribute(_ name: String, of url: URL) -> Data? {
        url.path.withCString { path in
            name.withCString { key in
                let size = getxattr(path, key, nil, 0, 0, 0)
                guard size > 0 else { return nil }
                var data = Data(count: size)
                let read = data.withUnsafeMutableBytes { buffer -> Int in
                    getxattr(path, key, buffer.baseAddress, size, 0, 0)
                }
                guard read == size else { return nil }
                return data
            }
        }
    }

    /// Write one extended attribute of a file, as raw bytes.
    static func setExtendedAttribute(_ data: Data, of url: URL, forName name: String) -> Bool {
        url.path.withCString { path in
            name.withCString { key in
                data.withUnsafeBytes { bytes in
                    setxattr(path, key, bytes.baseAddress, data.count, 0, 0)
                }
            }
        } == 0
    }

    /// Remove one extended attribute of a file.
    static func removeExtendedAttribute(of url: URL, forName name: String) {
        _ = removexattr(url.path, name, 0)
    }
}
