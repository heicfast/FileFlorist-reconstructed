// TidyCore/ModelJudge.swift also holds the answer book; this file was split for
// reconstruction and later merged back per string-pool evidence (link order puts
// Judgement + AnswerBook in the same unit as ModelJudge).
import Foundation

/// The answer book: caches model judgements so repeats answer instantly.
public final class AnswerBook {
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
    public func answer(for key: String, work: @Sendable () async -> Judgement?) async -> Judgement? {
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
    func scheduleSave() {
        if saving != nil { return }
        saving = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            self?.save()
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
