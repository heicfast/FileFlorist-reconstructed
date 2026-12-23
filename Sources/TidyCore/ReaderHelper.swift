// TidyCore/ReaderHelper.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public final class ReaderHelper: Codable, Equatable, Sendable {
    public var executable: String
    public var lock: NSLock
    public var process: So6NSTaskCSg
    public var input: So12NSFileHandleCSg
    public var buffer: String
    public var pending: String
    public var nextID: Int
    public var restartCount: Int
    public var ready: String
    public var isReady: Bool
    public var folder: URL
    public init(executable: String, lock: NSLock, process: So6NSTaskCSg, input: So12NSFileHandleCSg, buffer: String, pending: String, nextID: Int, restartCount: Int, ready: String, isReady: Bool, folder: URL) {
        self.executable = executable
        self.lock = lock
        self.process = process
        self.input = input
        self.buffer = buffer
        self.pending = pending
        self.nextID = nextID
        self.restartCount = restartCount
        self.ready = ready
        self.isReady = isReady
        self.folder = folder
    }
}

public final class ReaderHelper: Codable, Equatable, Sendable {
    public var executable: String
    public var lock: NSLock
    public var process: So6NSTaskCSg
    public var input: So12NSFileHandleCSg
    public var buffer: String
    public var pending: String
    public var nextID: Int
    public var restartCount: Int
    public var ready: String
    public var isReady: Bool
    public var folder: URL
    public init(executable: String, lock: NSLock, process: So6NSTaskCSg, input: So12NSFileHandleCSg, buffer: String, pending: String, nextID: Int, restartCount: Int, ready: String, isReady: Bool, folder: URL) {
        self.executable = executable
        self.lock = lock
        self.process = process
        self.input = input
        self.buffer = buffer
        self.pending = pending
        self.nextID = nextID
        self.restartCount = restartCount
        self.ready = ready
        self.isReady = isReady
        self.folder = folder
    }
}


enum ReadingHelperStatus: String, Codable {
    case idle, reading, done, failed
}

