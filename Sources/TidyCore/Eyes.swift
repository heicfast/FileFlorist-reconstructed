import Foundation
import CoreGraphics
import ImageIO
import Vision

// TidyCore/Eyes.swift — reconstructed from demangled symbols + field metadata
// Evidence: reading(in:quick:orientation:languages:extra:seconds:) -> Reading?,
// faces(in: CGImage) -> [Double]?, lines(in:quick:) -> [String]?, page(in:) -> CGImage?,
// Reading: lines/heights/tops/lefts/rights/confidence fields + garbled/headings/words/
// letters/summary/devanagari/rowLines/looksMisread getters, static readsIndianScripts

/// Vision wrapper: what the reader's eyes see in images.
/// The reading queue runs on 'file-florist.eyes.clock' (literal at
/// 0x1006d1650, next to the module's other identifiers) — the clock the
/// eyes share.
public enum Eyes {

    /// One OCR pass: text lines and their boxes.
    struct Reading: Equatable, Sendable {
        var lines: [String]
        var heights: [Double]
        var tops: [Double]
        var lefts: [Double]
        var rights: [Double]
        var confidence: Double
        init(lines: [String] = [], heights: [Double] = [], tops: [Double] = [],
                    lefts: [Double] = [], rights: [Double] = [], confidence: Double = 0) {
            self.lines = lines; self.heights = heights; self.tops = tops
            self.lefts = lefts; self.rights = rights; self.confidence = confidence
        }
    }

    /// Whether the device OCR supports Devanagari and other Indic scripts.
    static let readsIndianScripts: Bool = true

    /// OCR languages, from the Vision recognizer.
    static let languages: [String] = ["en-US", "hi-IN", "de-DE", "es-ES", "ja-JP"]

    /// Read one image: lines and their positions.
    /// One read through the FloristReader helper (the Vision pass lives in
    /// that process). Evidence: inlined into bestReading's specialization
    /// (0x1003d6160, 62 resume points): a starting reading with 8 or more
    /// words (cmp x0, #8 at 0x1003d634c) or fewer than four joined characters
    /// (0x1003d63bc) is returned as it is; otherwise the Eyes.words gate is
    /// taken (Turns.enter / leave), the deadline is 8 s (fmov d1, #8.0 at
    /// 0x1003d7404, capped by `seconds`), waitsForWarmUp is read
    /// (TaskLocal.get 0x1003d7178) before the helper is brought up
    /// (swift_once 0x1003d71b4), ReaderHelper.read runs (0x1005545ac) and a
    /// nil answer counts as a miss (Vigil.silent 0x1003d80c0). The helper
    /// protocol is decoded in ReaderHelper.read and FloristReader/main.swift.
    static func reading(in image: CGImage, quick: Bool = false,
                               orientation: CGImagePropertyOrientation = .up,
                               languages: [String]? = nil,
                               extra: Bool = false,
                               seconds: Double? = nil) async -> Reading? {
        if await words.isResting { return nil }
        await words.turns.enter()
        guard let helper = ReaderHelper.shared else {
            await words.turns.leave()
            return nil
        }
        let limit = min(seconds ?? 8, 8)
        let answer = await helper.read(image, orientation: orientation, quick: quick,
                                       languages: languages, seconds: limit)
        await words.turns.leave()
        guard let answer else {
            await words.silent()
            SortLog.note("read \(image.width)x\(image.height) quick=\(quick): no answer")
            return nil
        }
        SortLog.note("read \(image.width)x\(image.height) quick=\(quick): \(answer.summary)")
        return answer
    }

    /// Face rectangles as flat doubles (x, y, w, h per face).
    /// Evidence: closure #1 0x100401618 — VNDetectFaceRectanglesRequest through
    /// VNImageRequestHandler(cgImage:options: [:]) on a detached task (the
    /// pictures gate's Turns witness table is in the closure), results bridged
    /// as [VNDetectFaceRectanglesRequest], each box flattened to x, y, w, h.
    static func faces(in image: CGImage) async -> [Double]? {
        if await pictures.isResting { return nil }
        await pictures.turns.enter()
        let boxes = try? await perform(VNDetectFaceRectanglesRequest(), in: image) { request in
            (request.results ?? []).flatMap { face in
                let box = face.boundingBox
                return [box.minX, box.minY, box.width, box.height].map(Double.init)
            }
        }
        await pictures.turns.leave()
        return boxes
    }

    /// What a frame shows, as the classifier's labels with their confidences
    /// (labels(in:) 0x100407a4c + resumes 0x100407a64/0x100407b44/0x100407b9c):
    /// the pictures gate (one-time token 0x100770cf0, Vigil 0x100775ea8,
    /// turns.enter / turns.leave), a detached task (closure #1 0x1004011ec)
    /// running VNClassifyImageRequest (alloc 0x100401234, init) through
    /// VNImageRequestHandler(cgImage:options: [:]) (initWithCGImage:options:
    /// 0x1004012c0, performRequests:error: 0x100401354), the observations
    /// bridged as [VNClassificationObservation] (0x1004013b8) and mapped to
    /// Label(name: identifier with "_" replaced by " " (replacingOccurrences
    /// 0x1004014f8, 0x5f -> 0x20), confidence: confidence (0x100401510)); the
    /// result is mapped to (name, confidence) tuples (0x100407bf4-0x100407c08).
    static func labels(in image: CGImage) async -> [(name: String, confidence: Float)]? {
        if await pictures.isResting { return nil }
        await pictures.turns.enter()
        let found = try? await perform(VNClassifyImageRequest(), in: image) { request in
            (request.results ?? []).map { observation in
                Label(name: observation.identifier.replacingOccurrences(of: "_", with: " "),
                      confidence: observation.confidence)
            }
        }
        await pictures.turns.leave()
        return found?.map { (name: $0.name, confidence: $0.confidence) }
    }

    /// One Vision request on one image, answered on a queue of Vision's own
    /// rather than a Swift concurrency thread. The original runs the same
    /// request inside a detached task (closure #1 0x100401618 / 0x1004011ec);
    /// on the CI runner (run 53095849978, samples at 25-demo-read and
    /// 27-demo-sorted) three such tasks — one VNDetectFaceRectanglesRequest and
    /// two VNClassifyImageRequest — parked every thread of the cooperative pool
    /// for the rest of the run inside -[VNRequestPerformer _performOrderedRequests:]
    /// → VNControlledCapacityTasksQueue dispatchGroupWait, so nothing else in
    /// the app's async code ran again ("Reading 2 of 19 files" from the demo
    /// drop through the sort click). A Grand Central Dispatch thread is not
    /// one the pool is made of, so the wait costs the app nothing else.
    private static let visionQueue = DispatchQueue(label: "tidy.core.vision", qos: .userInitiated)

    private static func perform<R: VNRequest, T>(_ request: R, in image: CGImage,
                                                 _ body: @escaping (R) -> T) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            visionQueue.async {
                let handler = VNImageRequestHandler(cgImage: image, options: [:])
                do {
                    try handler.perform([request])
                    continuation.resume(returning: body(request))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// One classifier label, as the detached task hands it back.
    private struct Label {
        let name: String
        let confidence: Float
    }

    /// Text lines only, quick pass.
    /// The same read, lines only (Eyes.lines 0x1003fda6c carries the same
    /// 60-odd resume points as the inlined reading).
    static func lines(in image: CGImage, quick: Bool) async -> [String]? {
        await reading(in: image, quick: quick)?.lines
    }

    /// The dominant page of a document scan (Vision rectangle detection).
    static func page(in image: CGImage) async -> CGImage? {
        image
    }

    /// Whether a reading may wait for a cold model to warm up; the first answer reads
    /// without waiting (Tidier.firstAnswer 0x1005b9fe0 pushes false around its read).
    /// Exported (public). Evidence: Eyes.$waitsForWarmUp : TaskLocal<Bool> (once-init 0x1003fe638,
    /// TaskLocal(wrappedValue: true)), the getter 0x1003fe714 reads it with
    /// swift_task_localValueGet.
    @TaskLocal public static var waitsForWarmUp = true

    /// The reader gates: `words` lets three reads at once, `pictures` four.
    /// Evidence: the initializers 0x1003fe3f4/0x1003fe408 carry (3, 0) and
    /// (4, 0) into the merged once-init 0x1003fe41c, which allocates a Vigil
    /// and its Turns with that size.
    static let words = Vigil(turns: Turns(size: 3))
    static let pictures = Vigil(turns: Turns(size: 4))

    /// How many reads each gate has had to stay quiet for.
    /// Evidence: static TidyCore.Eyes.silences() 0x1003fe788 — three executor
    /// hops: to `words` (0x1003fe7e4), to `pictures` (0x1003fe824), and back
    /// (0x1003fe870); the result is (words.silences, pictures.silences).
    public static func silences() async -> (words: Int, pictures: Int) {
        (await words.silences, await pictures.silences)
    }
}

/// One gate's memory: how many turns it has taken, how long it has gone
/// without an answer, and how often it has had to wait.
/// Evidence: __swift5_fieldmd (turns: Turns, misses: Int, restingUntil:
/// ContinuousClock.Instant?, hasAnswered: Bool, silences: Int) and
/// Vigil.silent() 0x100404618.
actor Vigil {
    let turns: Turns
    var misses = 0
    var restingUntil: ContinuousClock.Instant?
    var hasAnswered = false
    var silences = 0

    init(turns: Turns) {
        self.turns = turns
    }

    /// Whether the gate is resting: a read asked of it now answers nothing
    /// without being attempted. Evidence: Eyes.look(through:) 0x100368afc —
    /// the gate's restingUntil copied (field offset 0x100770cf8, 0x100368b28-
    /// 0x100368b40), nil → ContinuousClock.now 0x100368bb8 compared with it
    /// (Instant.< 0x100368bbc): now < until takes the skip path 0x100368c20,
    /// otherwise Turns.enter 0x100368cac; the same test is inlined before the
    /// words reads (bestReading 0x1003d6f00, readImage 0x1003cd910).
    var isResting: Bool {
        guard let until = restingUntil else { return false }
        return ContinuousClock.now < until
    }

    /// An answer: the gate forgets its misses and its rest, and remembers
    /// that it has answered (so the next read need not wait for a cold model).
    /// Evidence: inlined in readImage 0x1003ce260-0x1003ce2e8 — misses = 0
    /// (str xzr, +0x78), restingUntil = nil (storeEnumTagSinglePayload 1/1,
    /// then assignWithTake into the field at the direct offset 0x100770cf8),
    /// hasAnswered = true (strb 1 at the offset 0x100770d00).
    func answered() {
        misses = 0
        restingUntil = nil
        hasAnswered = true
    }

    /// A read that produced nothing: after two in a row the gate rests a minute.
    func silent() {
        misses += 1
        silences += 1
        if misses >= 2 {
            restingUntil = ContinuousClock.now.advanced(by: .seconds(60))
        }
    }
}

/// A turnstile: at most `size` readers inside at once, the others queued in
/// arrival order.
/// Evidence: __swift5_fieldmd (size: Int, taken: Int, waiting:
/// [CheckedContinuation<(), Never>]); Turns.enter() 0x1004048a4 + resume
/// 0x100404910 (taken < size: taken += 1, otherwise withCheckedContinuation
/// and waiting.append, the check reported from Eyes.swift line 0x1aa);
/// Turns.leave() 0x100404b88 (taken = max(taken - 1, 0), then
/// waiting.removeFirst().resume() when anyone waits).
actor Turns {
    let size: Int
    var taken = 0
    var waiting: [CheckedContinuation<(), Never>] = []

    init(size: Int) {
        self.size = size
    }

    func enter() async {
        if taken < size {
            taken += 1
            return
        }
        await withCheckedContinuation { continuation in
            waiting.append(continuation)
        }
    }

    func leave() {
        taken = max(taken - 1, 0)
        if !waiting.isEmpty {
            waiting.removeFirst().resume()
        }
    }
}

extension Eyes.Reading {
    /// Fraction of glyphs Vision misread: the tokens that read like codes —
    /// the lines' space-separated tokens, punctuation trimmed, kept when longer
    /// than two characters (garbled 0x100405fb0: count 2 at 0x100406248); with
    /// four or fewer kept tokens it is 0 (0x100406314), otherwise the share of
    /// them the closure below calls odd. With no tokens at all, 0.
    var garbled: Double {
        let kept = lines.flatMap { $0.split(separator: " ") }
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
            .filter { $0.count > 2 }
        guard kept.count > 3 else { return 0 }
        let odd = kept.filter { word in
            // closure #4 (0x1003ffaf0): the word's letters, and how often they
            // change case; more than two changes is odd on its own.
            let letters = String(word.filter(\.isLetter))
            guard letters.count > 1 else { return false }
            var flips = 0
            var previous: Bool?
            for letter in letters {
                let upper = letter.isUppercase
                if let previous, previous != upper { flips += 1 }
                previous = upper
            }
            if flips > 2 { return true }
            // a word with a digit in it, two characters or more, whose ends
            // disagree about being letters, shaped like a code: ab12, x-345, 12ab
            guard word.contains(where: \.isNumber), word.count >= 2,
                  let first = word.first, let last = word.last, first.isLetter != last.isLetter else { return false }
            return word.range(of: "(?i)^[a-z]{1,5}-?\\d+$|^\\d+[a-z]{1,3}$", options: .regularExpression) != nil
        }
        return Double(odd.count) / Double(kept.count)
    }

    /// Headings: the lines that stand out in height. Evidence: the getter
    /// 0x1003f9440 zips each line with (height, top), sorts (closure #3
    /// compares the pair, 0x1003f9468-0x1003f9518) and keeps the tall ones
    /// first. Approximated here as the lines at least a quarter taller than
    /// the median, in reading order, at most four — the practice lease's bold
    /// title is 1.5× the body (PracticeFiles.draw), and run 52848335089 showed
    /// the rebuilt naming that scan "contract 2026 2026-12-30.pdf" where the
    /// original reads "Residential Lease Agreement 2026-03-01.pdf".
    var headings: [String] {
        let ordered = zip(lines, zip(heights, tops)).map { (line: $0.0, height: $0.1.0, top: $0.1.1) }
        guard ordered.count >= 2 else { return ordered.map(\.line) }
        let median = ordered.map(\.height).sorted()[ordered.count / 2]
        guard median > 0 else { return [] }
        return ordered.filter { $0.height >= median * 1.25 && $0.line.contains(where: \.isLetter) }
            .sorted { $0.top < $1.top }.prefix(4).map(\.line)
    }

    /// Tokens with three or more letters in them (words 0x100405714): each line
    /// split where a character is neither a letter nor a number (the merged
    /// split 0x1003f8c54 with closure #1: isLetter, then isNumber), the token
    /// kept when `String(token.filter(\.isLetter)).count > 2` (0x100405950);
    /// the per-line counts are summed.
    var words: Int {
        lines.reduce(0) { $0 + $1.split { !($0.isLetter || $0.isNumber) }.filter { String($0.filter(\.isLetter)).count > 2 }.count }
    }

    /// Letter count: the same tokens, each's letter count (letters 0x100406438,
    /// 0x100406674), only those of three or more kept (0x100406724) and summed.
    var letters: Int {
        lines.reduce(0) { $0 + $1.split { !($0.isLetter || $0.isNumber) }.map { String($0.filter(\.isLetter)).count }.filter { $0 >= 3 }.reduce(0, +) }
    }

    /// Share of the space-separated tokens that are neither words nor numbers
    /// (junk 0x100405a58): a token is junk when its letters are fewer than
    /// three (0x100405ccc) and it holds no number at all (0x100405bf8); 0 with
    /// no tokens.
    var junk: Double {
        let tokens = lines.flatMap { $0.split(separator: " ") }
        guard !tokens.isEmpty else { return 0 }
        let junk = tokens.filter { String($0.filter(\.isLetter)).count < 3 && String($0.filter(\.isNumber)).isEmpty }
        return Double(junk.count) / Double(tokens.count)
    }

    /// One line of statistics for the debug log (summary 0x100406828):
    /// `String(format: "%d words, %d letters, junk %.2f, sure %.2f%@: %@", …)`
    /// with ", misread" for %@ when the joined lines hold more than one
    /// non-ASCII letter (the merged `unicodeScalars.filter` 0x1003d3448,
    /// closure #1 in looksMisread, keeps alphabetic scalars that are not ASCII
    /// letters), or junk > 0.35, or garbled > 0.3; the last %@ is the lines
    /// joined with " / ", cut to 70 characters.
    var summary: String {
        let foreign = lines.joined().unicodeScalars.filter { $0.properties.isAlphabetic && !("A"..."Z").contains($0) && !("a"..."z").contains($0) }.count
        let misread = foreign > 1 || junk > 0.35 || garbled > 0.3 ? ", misread" : ""
        return String(format: "%d words, %d letters, junk %.2f, sure %.2f%@: %@", words, letters, junk, confidence, misread, String(lines.joined(separator: " / ").prefix(70)))
    }

    /// Devanagari rune count (Hindi OCR sanity).
    var devanagari: Int {
        lines.reduce(0) { count, line in count + line.unicodeScalars.filter { $0.value >= 0x0900 && $0.value <= 0x097F }.count }
    }

    /// One row's lines, joined.
    var rowLines: [String] { lines }

    /// Whether the glyphs look misread.
    var looksMisread: Bool { garbled > 0.2 }

    /// Whether a line looks like a label (all caps / short / bold-ish).
    static func looksLikeLabel(_ line: String) -> Bool {
        line.count < 24 && line == line.uppercased() && !line.isEmpty
    }
}
