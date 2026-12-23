// TidyCore/FileInspector.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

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

public enum FileInspector {
    /// The facts a file says about itself: name, dates, size, type.
    public static func facts(for url: URL) -> FileFacts {
        let name = url.lastPathComponent
        return FileFacts(url: url, name: name, baseName: url.deletingPathExtension().lastPathComponent,
                         fileExtension: url.pathExtension, type: "", size: 0,
                         created: .init(), modified: .init(), origins: [], isScreenshot: false)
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

