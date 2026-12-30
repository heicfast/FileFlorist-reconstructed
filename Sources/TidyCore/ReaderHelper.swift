import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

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
final class ReaderHelper: @unchecked Sendable {
    /// The answer that comes back from the helper for one ask.
    struct Answer: Codable {
        let id: Int
        var lines: [String]?
        var heights: [Double]?
        var tops: [Double]?
        var lefts: [Double]?
        var rights: [Double]?
        var confidence: Double?
        var error: String?
    }

    /// The one helper the app uses, when its executable is present.
    static let shared: ReaderHelper? = { () -> ReaderHelper? in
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
    /// One look at the helper at a time (fileprivate: the status line reads the counter under it).
    fileprivate let lock = NSLock()
    /// The helper itself, while it runs.
    private var process: Process?
    /// What is written to the helper.
    private var input: FileHandle?
    /// What has come back but not been parsed yet.
    private var buffer = Data()
    /// The asks in flight, by id.
    private var pending: [Int: CheckedContinuation<Answer?, Never>] = [:]
    /// The next ask's id.
    private var nextID = 1   // id 0 is the helper's greeting; asks start at 1
    /// How many times the helper has been brought back up.
    fileprivate var restartCount = 0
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
    init(executable: URL) {
        self.executable = executable
    }

    /// Read one image's lines through the helper, or nil when it can't be read.
    func read(_ image: CGImage, orientation: CGImagePropertyOrientation,
                     quick: Bool, languages: [String]?, seconds: Double) async -> Eyes.Reading? {
        defer { restartCount = 0 }
        // The frame as the helper sees it (closure #1; folded away in Release).
        let frame = { () -> (Int, Int, UInt32) in
            (image.width, image.height, orientation.rawValue)
        }()
        let tongues = languages ?? []
        // One ask, one id, one answer. The picture goes over as a PNG file
        // (resume (2) 0x100554818: folder/\(id).png through
        // CGImageDestinationCreateWithURL with UTType.png, onWhite standing in
        // for a picture that will not encode) and the JSON line names it:
        // {"id", "image": the path, "orientation", "quick", "languages"} —
        // the helper's Request has exactly those keys (FloristReader
        // Request.init(from:) 0x1000048e0). A miss after `seconds` resumes
        // nil (DispatchQueue.global().asyncAfter, 0x1005550e4).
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
                guard let input = self.input else { return }
                let picture = folder.appendingPathComponent("\(id).png")
                let drawn = image
                guard let destination = CGImageDestinationCreateWithURL(picture as CFURL, UTType.png.identifier as CFString, 1, nil) else {
                    self.resume(id, with: nil)
                    return
                }
                CGImageDestinationAddImage(destination, drawn, nil)
                _ = CGImageDestinationFinalize(destination)
                guard                       let data = try? JSONSerialization.data(withJSONObject: [
                          "id": id, "image": picture.path,
                          "orientation": Int(frame.2), "quick": quick,
                          "languages": tongues] as [String: Any]),
                      var line = String(data: data, encoding: .utf8) else {
                    self.resume(id, with: nil)
                    return
                }
                line += "\n"
                do {
                    try self.send(Data(line.utf8))
                } catch {
                    self.resume(id, with: nil)
                    return
                }
                if seconds > 0 {
                    DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { [weak self] in
                        self?.resume(id, with: nil)
                    }
                }
            }
        }
        guard let answer, let lines = answer.lines, (answer.error ?? "").isEmpty else {
            return nil
        }
        return Eyes.Reading(lines: lines,
                            heights: answer.heights ?? [],
                            tops: answer.tops ?? [],
                            lefts: answer.lefts ?? [],
                            rights: answer.rights ?? [],
                            confidence: answer.confidence ?? 0)
    }

    /// Write under the lock, failing the ask when the pipe is gone.
    private func send(_ data: Data) throws {
        lock.lock()
        defer { lock.unlock() }
        try input?.write(contentsOf: data)
    }

    /// Hand an answer (or a miss) to whoever waits for `id`, once.
    private func resume(_ id: Int, with answer: Answer?) {
        lock.lock()
        let continuation = pending.removeValue(forKey: id)
        lock.unlock()
        continuation?.resume(returning: answer)
    }

    /// A plain white card, whatever frame is handed in.
    static func onWhite(_ image: CGImage) -> CGImage {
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

// TidyCore/ReaderHelper.swift — one line about the reader helper, for the settings.

/// Whether the reader helper answers at all, in one line.
public enum ReadingHelperStatus {
    /// Evidence: static describe() 0x100557e38 — without a helper, "no reading helper
    /// found beside " + (CommandLine.arguments.first ?? ""); otherwise a
    /// DispatchSemaphore(value: 0), a box holding the text and a Task (closure #1
    /// 0x1005580dc + partials 0x1005580f8-0x1005583dc): a 400 x 120 gray bitmap context
    /// (CGBitmapContextCreate 8 bits, filled white 1.0/1.0, 0x4079000000000000 x
    /// 0x405e000000000000), makeImage(), helper.read(image, .up, quick: false,
    /// languages: nil, seconds: 60.0) and then "helper " + ("did not answer" | "answered")
    /// + " (restarts: " + restartCount (read under helper.lock) + ")", semaphore.signal();
    /// the caller waits on the semaphore and returns the text.
    public static func describe() -> String {
        guard let helper = ReaderHelper.shared else {
            return "no reading helper found beside " + (CommandLine.arguments.first ?? "")
        }
        let semaphore = DispatchSemaphore(value: 0)
        var text = ""
        Task {
            let context = CGContext(data: nil, width: 400, height: 120, bitsPerComponent: 8, bytesPerRow: 0,
                                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!
            context.setFillColor(gray: 1, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 400, height: 120))
            let image = context.makeImage()!
            let reading = await helper.read(image, orientation: .up, quick: false, languages: nil, seconds: 60)
            let restarts = helper.lock.withLock { helper.restartCount }
            text = "helper " + (reading == nil ? "did not answer" : "answered") + " (restarts: \(restarts))"
            semaphore.signal()
        }
        semaphore.wait()
        return text
    }
}
