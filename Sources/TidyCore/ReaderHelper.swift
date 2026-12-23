import CoreGraphics
import Foundation
import ImageIO

// TidyCore/ReaderHelper.swift — talking to the FloristReader helper process:
// frames go in one end, OCR readings come back out the other.
// Evidence: __swift5_fieldmd (executable/lock/process/input/buffer/pending/
// nextID/restartCount/ready/isReady/folder; Answer id/lines/heights/tops/
// lefts/rights/confidence/error) + demangled symbols (init(executable:),
// read(_:orientation:quick:languages:seconds:), start/restart/received/ended).

/// The FloristReader subprocess: one long-lived reader, fed frames as JSON.
public final class ReaderHelper: @unchecked Sendable {
    /// The answer that comes back from the helper for one ask.
    public struct Answer: Codable, Sendable {
        public var id: Int
        public var lines: [String]?
        public var heights: [Double]?
        public var tops: [Double]?
        public var lefts: [Double]?
        public var rights: [Double]?
        public var confidence: Double?
        public var error: String?
    }

    /// Where the helper executable sits.
    let executable: URL
    /// One ask at a time.
    let lock = NSLock()
    /// The helper itself, while it runs.
    var process: Process?
    /// What is written to the helper.
    var input: FileHandle?
    /// What has come back but not been parsed yet.
    var buffer = Data()
    /// The asks in flight, by id.
    var pending: [Int: CheckedContinuation<Answer?, Never>] = [:]
    /// The next ask's id.
    var nextID = 0
    /// How many times the helper has been brought back up.
    var restartCount = 0
    /// Who is waiting for the helper to be ready.
    var ready: [CheckedContinuation<Bool, Never>] = []
    /// Whether the helper is up.
    var isReady = false
    /// The folder the asks are about, sent with every frame.
    var folder: URL

    /// Point the helper at its executable.
    public init(executable: URL) {
        self.executable = executable
        self.folder = executable.deletingLastPathComponent()
    }

    /// Read one image's lines through the helper, or nil when it can't be read.
    public func read(_ image: CGImage, orientation: CGImagePropertyOrientation,
                     quick: Bool, languages: [String]?, seconds: Double) async -> Eyes.Reading? {
        guard let answer = await ask(image, orientation: orientation, quick: quick,
                                     languages: languages, seconds: seconds) else { return nil }
        guard let lines = answer.lines, let error = answer.error, error.isEmpty else {
            return nil
        }
        return Eyes.Reading(lines: lines,
                            heights: answer.heights ?? [],
                            tops: answer.tops ?? [],
                            lefts: answer.lefts ?? [],
                            rights: answer.rights ?? [],
                            confidence: answer.confidence ?? 0)
    }

    /// One ask, paired with its answer by id.
    func ask(_ image: CGImage, orientation: CGImagePropertyOrientation,
             quick: Bool, languages: [String]?, seconds: Double) async -> Answer? {
        await withCheckedContinuation { (continuation: CheckedContinuation<Answer?, Never>) in
            lock.lock()
            let id = nextID
            nextID += 1
            pending[id] = continuation
            lock.unlock()
            // The ask itself: the frame's size and shape, and how to read it.
            send(["id": id, "width": image.width, "height": image.height,
                  "orientation": orientation.rawValue, "quick": quick,
                  "languages": languages ?? [], "seconds": seconds] as [String: Any])
        }
    }

    /// Write one line to the helper, bringing it up first if needed.
    func send(_ ask: [String: Any]) {
        guard let input, let data = try? JSONSerialization.data(withJSONObject: ask),
              let line = String(data: data, encoding: .utf8) else { return }
        try? input.write(contentsOf: Data((line + "\n").utf8))
    }

    /// Bring the helper up, ready for its first ask.
    func start() async -> Bool {
        lock.lock()
        if isReady {
            lock.unlock()
            return true
        }
        guard FileManager.default.isExecutableFile(atPath: executable.path) else {
            lock.unlock()
            return false
        }
        let process = Process()
        process.executableURL = executable
        let pipeIn = Pipe()
        let pipeOut = Pipe()
        process.standardInput = pipeIn
        process.standardOutput = pipeOut
        process.standardError = FileHandle.nullDevice
        pipeOut.fileHandleForReading.readabilityHandler = { [weak self] handle in
            self?.received(handle.availableData)
            if handle.availableData.isEmpty {
                handle.readabilityHandler = nil
            }
        }
        process.terminationHandler = { [weak self] finished in
            self?.ended(finished)
        }
        do {
            try process.run()
        } catch {
            lock.unlock()
            return false
        }
        self.process = process
        self.input = pipeIn.fileHandleForWriting
        isReady = true
        let waiting = ready
        ready = []
        lock.unlock()
        for continuation in waiting { continuation.resume(returning: true) }
        return true
    }

    /// Bring the helper back up after it fell over.
    func restart() {
        lock.lock()
        restartCount += 1
        isReady = false
        process = nil
        input = nil
        lock.unlock()
        Task { _ = await start() }
    }

    /// Bytes back from the helper: split into lines, each one an answer.
    func received(_ data: Data) {
        guard !data.isEmpty else { return }
        lock.lock()
        buffer.append(data)
        var answers: [Answer] = []
        while let end = buffer.firstIndex(of: UInt8(ascii: "\n")) {
            let line = buffer.subdata(in: buffer.startIndex..<end)
            buffer.removeSubrange(buffer.startIndex...end)
            if let answer = try? JSONDecoder().decode(Answer.self, from: line) {
                answers.append(answer)
            }
        }
        lock.unlock()
        for answer in answers {
            lock.lock()
            let continuation = pending.removeValue(forKey: answer.id)
            lock.unlock()
            continuation?.resume(returning: answer)
        }
    }

    /// The helper ended: answer what's left with nothing, then bring it back.
    func ended(_ process: Process) {
        lock.lock()
        let left = pending
        pending = [:]
        isReady = false
        self.process = nil
        input = nil
        lock.unlock()
        for (_, continuation) in left { continuation.resume(returning: nil) }
        restart()
    }
}
