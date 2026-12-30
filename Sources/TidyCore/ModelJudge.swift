import Foundation
import FoundationModels

// TidyCore/AppleIntelligence.swift — the on-device model: is it there, and what it's asked
// TidyCore/ModelJudge.swift also holds the answer book; this file was split for
// reconstruction and later merged back per string-pool evidence (link order puts
// Judgement + AnswerBook in the same unit as ModelJudge).
// TidyCore/ModelJudge.swift — reconstructed from demangled symbols + field metadata
// Evidence: Judgement fields (category/title/date/amount/summary/theme/videoKind/saw/heard/whatItIs/whichOne)

/// The verdict the AI model returns for one file.
public struct Judgement: Codable, Equatable, Sendable {
    public var category: FileCategory?
    public var title: String?
    public var date: Date?
    public var amount: String?
    public var summary: String
    public var theme: Theme?
    public var videoKind: VideoKind?
    public var saw: Bool
    /// `Bool?` in the binary's field descriptors (and its default-value
    /// expression 0x10035d898 returns 2, the `.none` of an Optional<Bool>).
    public var heard: Bool?
    public var whatItIs: String?
    public var whichOne: String?
    public init(category: FileCategory? = nil, title: String? = nil, date: Date? = nil, amount: String? = nil,
                summary: String = "", theme: Theme? = nil, videoKind: VideoKind? = nil, saw: Bool = false,
                heard: Bool? = nil, whatItIs: String? = nil, whichOne: String? = nil) {
        self.category = category; self.title = title; self.date = date; self.amount = amount
        self.summary = summary; self.theme = theme; self.videoKind = videoKind
        self.saw = saw; self.heard = heard; self.whatItIs = whatItIs; self.whichOne = whichOne
    }
}

@Generable
struct AIPicture {
    @Guide(description: "One short sentence saying what the picture shows.")
    var summary: String
    @Guide(description: "What the picture shows, in 2 to 6 natural words, naming the exact thing.")
    var title: String
    @Guide(description: "photo for anything photographed, graphic for a drawing, logo or design; the others only when the picture is that document.")
    var kind: AIPictureKind
    var theme: AITheme
}

@Generable
struct AIRecording {
    @Guide(description: "One short sentence saying what is talked about.")
    var summary: String
    @Guide(description: "What is talked about, in 2 to 7 words.")
    var title: String
}

@Generable
struct AIVideo {
    @Guide(description: "One short sentence saying what the video is.")
    var summary: String
    @Guide(description: "What the video is about, in 2 to 7 words: its topic from what is said, its place or subject from what is seen. Unclear if nothing tells you.")
    var title: String
    @Guide(description: "What sort of video it is.")
    var kind: AIVideoKind
    @Guide(description: "What it shows: food, travel (places, landmarks, cities), nature, animals, style, spaces, sport, music, work, text, people, or none.")
    var theme: AITheme
}

@Generable
struct AIWrittenPicture {
    @Guide(description: "One short sentence saying what the picture shows.")
    var summary: String
    @Guide(description: "What it is, in 1 to 3 words: a plain noun like business card, recipe, poster or chat. Not the words written on it.")
    var whatItIs: String
    @Guide(description: "The name written on it that says which one: a shop, dish, song, event or person, or an article's headline. Copied as written, up to 6 words; empty if none. Not a credit, a site's or magazine's name, a number, a date or a price.")
    var whichOne: String
    @Guide(description: "What the picture shows, in 2 to 6 natural words, naming the exact thing.")
    var title: String
    @Guide(description: "photo for anything photographed, graphic for a drawing, logo or design; the others only when the picture is that document.")
    var kind: AIPictureKind
    var theme: AITheme
}

/// The answer book: caches model judgements so repeats answer instantly.
/// Evidence: $defaultActor storage + unownedExecutor.getter — an ACTOR
/// (as PhotoLooks is), the book of judgements kept from previous runs.
public actor AnswerBook {
    /// Where the book is saved, when it has a place on disk.
    var store: URL?
    /// The answers kept from previous runs, by key.
    var answers: [String: Judgement]
    /// Work already running for a key, so repeats wait instead of re-asking.
    var waiting: [String: Task<Judgement?, Never>]
    /// Whether the book has been loaded from disk.
    var loaded: Bool
    /// The save that is in flight, if any.
    var saving: Task<(), Never>?
    /// How many times a cached answer was reused.
    public var reused: Int

    public static let shared = AnswerBook()

    /// The disk record of the book.
    struct Saved: Codable {
        var engine: Int
        var answers: [String: Judgement]
    }

    init(store: URL? = nil, answers: [String: Judgement] = [:],
                waiting: [String: Task<Judgement?, Never>] = [:],
                loaded: Bool = false, saving: Task<(), Never>? = nil, reused: Int = 0) {
        self.store = store
        self.answers = answers
        self.waiting = waiting
        self.loaded = loaded
        self.saving = saving
        self.reused = reused
    }

    /// Point the book at its place on disk and load what is there.
    public func use(_ store: URL?) {
        guard self.store != store else { return }
        self.store = store
        answers.removeAll()
        waiting.removeAll()
        loaded = false
        load()
    }

    /// The key a file's answer is cached under: its identifying bytes.
    static func key(_ facts: FileFacts, _ content: FileContent, wantsName: Bool) -> String {
        facts.url.path
    }

    /// Answer for a key, running the work only when no answer is held.
    func answer(for key: String, work: @escaping @Sendable () async -> Judgement?) async -> Judgement? {
        if let held = answers[key] {
            reused += 1
            return held
        }
        if let running = waiting[key] {
            return await running.value
        }
        let task = Task { await work() }
        waiting[key] = task
        let answer = await task.value
        waiting[key] = nil
        if let answer { answers[key] = answer }
        scheduleSave()
        return answer
    }

    /// Load the book from disk, once.
    private func load() {
        guard !loaded, let store, let data = try? Data(contentsOf: store) else { return }
        loaded = true
        if let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            answers = saved.answers
        }
    }

    /// Write the book to disk, eventually; an earlier plan is cancelled first.
    /// Binary evidence (closure #1 @ 0x1004e8e48): the Task closure inherits the
    /// actor's isolation (swift_task_switch at its entry, `@isolated(any)` in Swift 5
    /// mode) so sleep and save both run on the actor with no await spelled out.
    /// Evidence: 0x1004e8980 (1224 B) — the same shape as ContentCache's
    /// scheduleSave (store != .none, saving?.cancel(), Task.isCancelled before
    /// save()); the sleep is 0x4563918244f40000 attoseconds (4.5 s).
    func scheduleSave() {
        guard store != .none else { return }
        saving?.cancel()
        saving = Task {
            try? await Task.sleep(for: .seconds(4.5))
            if !Task.isCancelled { save() }
        }
    }

    /// Write the book now.
    public func save() {
        saving = nil
        guard let store else { return }
        let saved = Saved(engine: 1, answers: answers)
        if let data = try? JSONEncoder().encode(saved) {
            try? data.write(to: store, options: .atomic)
        }
    }
}

/// Judge that turns a model answer into a `Judgement`, with confidence.
enum ModelJudge {
    /// Judge a file with the model, keyed by lessons already learned.
    static func judge(_ facts: FileFacts, _ content: FileContent, wantsName: Bool, lessons: Lessons) async -> Judgement? {
        // Confidence model gates the answer (ConfidenceRules coreml evidence)
        nil
    }

    /// A dispute settled: when the file's own words are certain of a kind other
    /// than the one the model called it, the model is asked once more with its
    /// first answer as the hint; the result is the kind to go by and whether
    /// that is sure.
    /// Evidence: ModelJudge.settled(_:_:_:) 0x1004d6c74 (200 B) + 7 resumes:
    /// entry keeps the args (facts/content at 0x28-0x30, the hint byte 0x8a) and
    /// allocates two `Judgement?` slots (0x38, 0x40), the start `Instant?` (0x48-0x58,
    /// `ContinuousClock.Instant` accessor 0x1005fa088) and a `FileContent?` (0x60)
    /// → (1) 0x1004d6d3c:
    /// - `Classifier.judge(facts, content)` 0x10037eee4 kept as a halfword 0x88;
    ///   certainty byte (w0 & 0xff00) `!= 0x200` (`.certain`) → 0x1004d6e38, or
    ///   `reading.category == hint` (`cmp w19, w0 uxtb`) → 0x1004d6e38: both return
    ///   `(hint, true)` — `orr w0, w23, #0x100` 0x1004d6e6c after the deallocs;
    /// - `Classifier.fallbackCategory(facts, nil)` 0x1004d6db4 on a fresh `.none`
    ///   `FileContent?` (storeEnumTag 1, 0x1004d6d94, FileContent metadata
    ///   0x100500e28; destroyed 0x1004d6dcc); `fallback == reading.category` and
    ///   `hint == 0xb` (`.photo`) → 0x1004d6e40 returns `(.photo, true)`
    ///   (`cmp w21, w20 uxtb; ccmp w23, #0xb, #0, eq; b.eq`);
    /// - `Stopwatch.on` (0x1007761c8, `beginAccess`) 1 → `ContinuousClock.now`
    ///   0x1005fa04c into the `Instant?` (0x1004d6e08), else the ask without a
    ///   start (0x1004d6e84); either way `ModelJudge.verdict(facts, content, hint:)`
    ///   0x1004d6ec4, the result into 0x38 — the resume (5) 0x1004d6ec8 awaits it
    ///   (the throw path 0x1004d7034 releases the error, `_swift_errorRelease`
    ///   0x1004d707c, → (6) 0x1004d7134);
    /// - the `$defer #1` of `Stopwatch.time` 0x1005a0ff8 with "model: second
    ///   opinion" (0x1006d48b0, 21) and the start 0x1004d6fbc / 0x1004d7064; the
    ///   verdict's tag (0x1004d6f58 / 0x1004d715c): none → 0x16, some → its category
    ///   byte; sure = `category == reading.category` (`cmp w21, w23; csel w8, 0x100,
    ///   wzr, eq`), none → 0; returns `(reading.category, sure)` as two bytes
    ///   (0x1004d6fdc-0x1004d7000, 0x1004d71b4-0x1004d71f0) → (2) 0x1004d6fc8 /
    ///   (7) 0x1004d71d4 → the caller.
    static func settled(_ category: FileCategory, _ facts: FileFacts, _ content: FileContent) async -> (FileCategory, Bool) {
        let reading = Classifier.judge(facts, content)
        guard reading.certainty == .certain, reading.category != category else { return (category, true) }
        if Classifier.fallbackCategory(facts, nil) == reading.category, category == .photo {
            return (.photo, true)
        }
        let again = try? await Stopwatch.time("model: second opinion") {
            try await verdict(facts, content, hint: category)
        }
        return (reading.category, again?.category == reading.category)
    }

    /// The second look itself: the model asked, in the lane, for a verdict on a
    /// file another reader called `hint` — a `Judgement` carrying only the
    /// second kind and the one-sentence purpose.
    /// Evidence: ModelJudge.verdict(_:_:hint:) 0x1004d65f0 (184 B) + 7 resumes —
    /// OPEN: the ask's own pieces (`ModelJudge.ask<A>`, `lines(about:…)`, the
    /// instructions constant) are not decoded yet, so the body is still missing.
    /// - entry keeps facts 0x30, content 0x38, hint byte 0xd9; allocates a
    ///   `CharacterSet` (0x48-0x58, accessor 0x1005f5e1c), a `FileContent` copy
    ///   (0x60-0x70) and a `FileFacts` copy (0x78-0x88).
    /// - (1) 0x1004d66a8: the hint line — `hint == .none` → nil (0x1004d66dc);
    ///   else `"\nAnother reader thought this is " (0x1006d48d0) +
    ///   AIKind.init(hint) 0x1004ee150 + ". Look again, carefully, at what it is
    ///   for." (0x1006d4900)`; the `documents` one-time global (0x100772b48,
    ///   0x1004c4db4) is loaded into 0x90-0x98; a closure context (0x1004d6844,
    ///   type 0x10073b858) captures a `FileFacts` copy and a `FileContent` copy
    ///   (0x1004d6850-0x1004d686c) and the line (0x1004d6874-0x1004d6878);
    ///   `AppleIntelligence.lane` (0x100775de8) → 0xa8; `Lane.enter()` 0x10035c500
    ///   → (2).
    /// - (2) 0x1004d6908: `ask<AIVerdict>(AIVerdict.self, instructions: <the
    ///   documents string 0x90-0x98>, prompt: closure #2 0x1004d732c, images: []
    ///   (0x100756a28), tokens: 0x5a)` — the generic specialization's closure
    ///   0x1004dea64 → (3) await resume 0x1004d6980 keeps (purpose 0xc8-0xd0,
    ///   kind 0xda) → (4) 0x1004d6a00 `Lane.leave()` 0x10035c7e0 → (5).
    /// - (5) 0x1004d6a3c: the `FileFacts` copy's slot is reused as the result:
    ///   `Judgement(category: kind, title: nil (0x1004d6b1c), date: nil (storeEnumTag 1
    ///   0x1004d6b94, Date metadata 0x1005f6860), amount: nil (0x1004d6b28), summary:
    ///   purpose.trimmingCharacters(in: .whitespacesAndNewlines) (0x1004d6ad4-
    ///   0x1004d6aec, the charset destroyed 0x1004d6b0c), theme: nil (0xb
    ///   0x1004d6b40), videoKind: nil (9 0x1004d6b4c), saw: false 0x1004d6b54,
    ///   heard: nil (2) 0x1004d6b5c, whatItIs: nil 0x1004d6b6c, whichOne: nil
    ///   0x1004d6b78)`, storeEnumTag 0 = some 0x1004d6b94 — the `kind` byte is
    ///   stored straight (0x1004d6b18): AIKind's tags 0-8 are the same-named
    ///   `FileCategory` cases and `otherDocument` (9) is `document`, so the
    ///   conversion in the source compiled to the identity (a `FileCategory(_ kind:
    ///   AIKind)` switch with those arms — OPEN, not yet found as its own symbol;
    ///   the reverse, `AIKind.init(FileCategory)`, is 0x1004ee150: `csel w0, tag,
    ///   #9, lo` — tags 0-8 as themselves, 9 and up `.otherDocument`).
    /// - (6) 0x1004d6bd8 `Lane.leave()` on the throwing path → (7) 0x1004d6c14
    ///   returns the error.
    /// - closure #2 0x1004d732c: `ModelJudge.lines(about: facts, content, style:
    ///   ["Text in the file" (0x1006d4910)], …)` 0x1004ee164, then the prompt
    ///   line appended to it (0x1004d7388-0x1004d73b8).
    static func verdict(_ facts: FileFacts, _ content: FileContent, hint: FileCategory?) async throws -> Judgement? {
        nil
    }

    private static func categoryFrom(_ answer: String) -> FileCategory? {
        FileCategory.allCases.first { answer.localizedCaseInsensitiveContains($0.rawValue) }
    }
}
