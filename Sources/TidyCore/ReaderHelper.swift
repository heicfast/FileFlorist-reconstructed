import CoreGraphics
import Foundation
import ImageIO

// TidyCore/ReaderHelper.swift — talking to the FloristReader helper process:
// frames go in one end, readings come back out the other.
// Evidence: fieldmd (executable/lock/process/input/buffer/pending/nextID/
// restartCount/ready/isReady/folder) + demangled symbols:
//   init(executable:), read(_:orientation:quick:languages:seconds:) async,
//   private start() async -> Bool, private restart(), private received(Data),
//   private ended(Process), static shared (optional), static onWhite(CGImage).
// Closure shapes from symbols: read has $defer #1 + continuation body (closure #2)
// with a nested @Sendable Task (closure #2); start has closure #1 () -> Bool
// wrapping the lock work, the two process handlers inside it, and a readiness
// continuation (closure #3) with a nested @Sendable retry Task; ended/restart/
// received each drain state through one synchronous closure.
// onWhite is specialized with Arg[1] = Dead in the original: it never reads
// the image it is handed.

/// The FloristReader subprocess: one long-lived reader, fed frames as JSON.
public final class ReaderHelper: @unchecked Sendable {
    /// The answer that comes back from the helper for one ask.
    public struct Answer: Codable {
        public let id: Int
        public var lines: [String]?
        public var heights: [Double]?
        public var tops: [Double]?
        public var lefts: [Double]?
        public var rights: [Double]?
        public var confidence: Double?
        public var error: String?
    }

    /// The one helper the app uses, when its executable is present.
    public static let shared: ReaderHelper? = { () -> ReaderHelper? in
        var candidates: [URL] = []
        if let bundled = Bundle.main.url(forAuxiliaryExecutable: "FloristReader") {
            candidates.append(bundled)
        }
        candidates.append(URL(fileURLWithPath: CommandLine.arguments.first ?? "")
            .resolvingSymlinksInPath()
            .deletingLastPathComponent()
            .appendingPathComponent("FloristReader"))
        guard let executable = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) }) else {
            return nil
        }
        return ReaderHelper(executable: executable)
    }()

    /// Where the helper executable sits.
    private let executable: URL
    /// One look at the helper at a time.
    private let lock = NSLock()
    /// The helper itself, while it runs.
    private var process: Process?
    /// What is written to the helper.
    private var input: FileHandle?
    /// What has come back but not been parsed yet.
    private var buffer = Data()
    /// The asks in flight, by id.
    private var pending: [Int: CheckedContinuation<Answer?, Never>] = [:]
    /// The next ask's id.
    private var nextID = 0
    /// How many times the helper has been brought back up.
    private var restartCount = 0
    /// Who is waiting for the helper to be ready.
    private var ready: [CheckedContinuation<Bool, Never>] = []
    /// Whether the helper is up.
    private var isReady = false
    /// The folder the asks are about.
    private let folder: URL = { () -> URL in
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("florist-reader-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()

    /// Point the helper at its executable.
    public init(executable: URL) {
        self.executable = executable
    }

    /// Read one image's lines through the helper, or nil when it can't be read.
    public func read(_ image: CGImage, orientation: CGImagePropertyOrientation,
                     quick: Bool, languages: [String]?, seconds: Double) async -> Eyes.Reading? {
        defer { restartCount = 0 }
        // The frame as the helper sees it (closure #1; folded away in Release).
        let frame = { () -> (Int, Int, UInt32) in
            (image.width, image.height, orientation.rawValue)
        }()
        let tongues = languages ?? []
        // One ask, one id, one answer.
        let answer = await withCheckedContinuation { (continuation: CheckedContinuation<Answer?, Never>) in
            // Register the ask under one look (closure #1, inlined in Release).
            let (id, up) = { () -> (Int, Bool) in
                lock.lock()
                let id = nextID
                nextID += 1
                pending[id] = continuation
                let up = isReady
                lock.unlock()
                return (id, up)
            }()
            // Off it goes: bring the helper up if it is down, then ask it.
            Task { @Sendable in
                if !up { _ = await self.start() }
                guard let input = self.input,
                      let data = try? JSONSerialization.data(withJSONObject: [
                          "id": id, "width": frame.0, "height": frame.1,
                          "orientation": frame.2, "quick": quick,
                          "languages": tongues, "seconds": seconds] as [String: Any]),
                      let line = String(data: data, encoding: .utf8) else { return }
                try? input.write(contentsOf: Data((line + "\n").utf8))
            }
        }
        guard let answer else { return nil }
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

    /// A plain white card, whatever frame is handed in.
    public static func onWhite(_ image: CGImage) -> CGImage {
        let width = 64
        let height = 64
        let context = CGContext(data: nil, width: width, height: height,
                                bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceGray(),
                                bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    /// Bring the helper up, ready for its first ask.
    private func start() async -> Bool {
        // All of the bringing-up under one look (closure #1; the lock is only
        // ever touched from inside this synchronous closure).
        let up = { () -> Bool in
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
                let data = handle.availableData
                self?.received(data)
                if data.isEmpty { handle.readabilityHandler = nil }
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
            input = pipeIn.fileHandleForWriting
            isReady = true
            lock.unlock()
            return true
        }()
        if up { return true }
        // Another start may already be under way: wait for that one.
        return await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            lock.lock()
            if isReady {
                lock.unlock()
                continuation.resume(returning: true)
                return
            }
            ready.append(continuation)
            lock.unlock()
            Task { @Sendable in _ = await self.start() }
        }
    }

    /// Bring the helper back after it fell over.
    private func restart() {
        // Forget the old helper and everything it still owes (closure #1).
        let (old, left) = { () -> (Process?, [CheckedContinuation<Answer?, Never>]) in
            lock.lock()
            let old = process
            let held = Array(pending.values)
            pending = [:]
            restartCount += 1
            isReady = false
            process = nil
            input = nil
            lock.unlock()
            return (old, held)
        }()
        if let old { old.terminate() }
        for continuation in left { continuation.resume(returning: nil) }
    }

    /// Bytes back from the helper: split into lines, each one an answer.
    private func received(_ data: Data) {
        guard !data.isEmpty else { return }
        var answers: [Answer] = []
        // Whole lines only (closure #1; the lock lives inside it).
        let _: Void = { () -> () in
            lock.lock()
            buffer.append(data)
            while let end = buffer.firstIndex(of: UInt8(ascii: "\n")) {
                let line = buffer.subdata(in: buffer.startIndex..<end)
                buffer.removeSubrange(buffer.startIndex...end)
                if let answer = try? JSONDecoder().decode(Answer.self, from: line) {
                    answers.append(answer)
                }
            }
            lock.unlock()
        }()
        for answer in answers {
            lock.lock()
            let continuation = pending.removeValue(forKey: answer.id)
            lock.unlock()
            continuation?.resume(returning: answer)
        }
    }

    /// The helper ended: answer what's left with nothing, then bring it back.
    private func ended(_ process: Process) {
        // Everything still waiting is answered with nothing (closure #1).
        let left = { () -> [CheckedContinuation<Answer?, Never>] in
            lock.lock()
            let held = Array(pending.values)
            pending = [:]
            isReady = false
            self.process = nil
            input = nil
            lock.unlock()
            return held
        }()
        for continuation in left { continuation.resume(returning: nil) }
        restart()
    }
}
