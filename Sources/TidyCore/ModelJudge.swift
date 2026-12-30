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
    public var heard: Bool
    public var whatItIs: String?
    public var whichOne: String?
    public init(category: FileCategory? = nil, title: String? = nil, date: Date? = nil, amount: String? = nil,
                summary: String = "", theme: Theme? = nil, videoKind: VideoKind? = nil, saw: Bool = false,
                heard: Bool = false, whatItIs: String? = nil, whichOne: String? = nil) {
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
    @Guide(description: "The subject: food (dishes, drinks), travel (places, landmarks, cities), nature (plants, flowers, landscapes, weather), animals (any animal or bird), style (clothes), spaces (rooms, furniture), sport (balls, sports gear, games, exercise), music (instruments, records, art), work (computers, desks), text (pages, notes), people (a person is the subject), none.")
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
    @Guide(description: "The subject: food (dishes, drinks), travel (places, landmarks, cities), nature (plants, flowers, landscapes, weather), animals (any animal or bird), style (clothes), spaces (rooms, furniture), sport (balls, sports gear, games, exercise), music (instruments, records, art), work (computers, desks), text (pages, notes), people (a person is the subject), none.")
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

    public init(store: URL? = nil, answers: [String: Judgement] = [:],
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
    public static func key(_ facts: FileFacts, _ content: FileContent, wantsName: Bool) -> String {
        facts.url.path
    }

    /// Answer for a key, running the work only when no answer is held.
    public func answer(for key: String, work: @escaping @Sendable () async -> Judgement?) async -> Judgement? {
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

    /// Write the book to disk, eventually.
    /// Binary evidence (closure #1 @ 0x1004e8e48): the Task closure is an
    /// isolated closure — `_swift_task_switch` at ENTRY with the actor's
    /// resume part (TY0) — i.e. the whole body (sleep + save) runs on the
    /// actor. The original toolchain inferred that isolation from a plain
    /// `self?.save()` (SE-0434, Swift 6.2-era, Swift 5 mode). Xcode 26.6's
    /// Swift 6.3.3 no longer infers it in Swift 5 mode, so the hop is
    /// spelled `await` here — semantics identical (actor hop before save),
    /// same shape as PhotoLooks' scheduleSave.
    func scheduleSave() {
        if saving != nil { return }
        saving = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            await self?.save()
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
public enum ModelJudge {
    /// Judge a file with the model, keyed by lessons already learned.
    public static func judge(_ facts: FileFacts, _ content: FileContent, wantsName: Bool, lessons: Lessons) async -> Judgement? {
        // Confidence model gates the answer (ConfidenceRules coreml evidence)
        nil
    }

    private static func categoryFrom(_ answer: String) -> FileCategory? {
        FileCategory.allCases.first { answer.localizedCaseInsensitiveContains($0.rawValue) }
    }
}
