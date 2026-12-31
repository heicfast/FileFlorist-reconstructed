import Accelerate
import Foundation
import FoundationModels

// TidyCore/FileQuestions.swift — asking a question, answered from the files themselves.
// Evidence: __swift5_fieldmd (FileQuestions.Source{url: URL, text: String},
// FileQuestions.Answer{text: String, sources: [URL]}; TidyCore.Streamed (empty enum) and
// Streamed.Progress<A> {lock: NSLock (private, "(lock in _9D7BEA2C…)"), value: A?, updated:
// ContinuousClock.Instant, done: Bool}) + demangled symbols:
//   static FileQuestions.ask(_: String, in: [URL]) async -> Answer   0x1004141e4 (+ partial 0x100414244)
//   static FileQuestions.ask(_: String, among: [SearchItem], meaning: MeaningSearch) async -> Answer
//     0x100414714, specialization <Arg[3] = Dead> 0x10041c010-0x10041d224 (partials 1-9)
//   static FileQuestions.answer(_: String, from: [Source]) async -> Answer?   0x10040f294, specialization
//     <Arg[2] = Dead> 0x10041a0e0, partials 0x10041a324 / 0x10041aa54 / 0x10041aae4 / 0x10041b134
//   static FileQuestions.checked(_: String, cited: [Source], all: [Source]) -> Answer   0x100419b44
//   static Streamed.answer<A: Generable>(_: LanguageModelSession, prompt: String, generating: A.Type,
//     maximumTokens: Int, stall: Duration, firstWord: Duration) async -> A.PartiallyGenerated? — closure #1
//     specializations 0x10040fa14 (AIAnswer) / 0x1004101a0 (AISummary) / 0x100410870 (AIOutline), the
//     polling loop inlined into every caller.

public enum FileQuestions {

    /// One place an answer can come from: a file, and the words read out of it.
    public struct Source: Equatable, Sendable {
        public var url: URL
        public var text: String

        public init(url: URL, text: String) {
            self.url = url
            self.text = text
        }
    }

    /// The answer to one question, with the files it came from.
    public struct Answer: Equatable, Sendable {
        public var text: String
        public var sources: [URL]

        init(text: String, sources: [URL] = []) {
            self.text = text
            self.sources = sources
        }
    }

    /// Ask a plain-language question about the given files: read each one, then ask
    /// through the search index.
    /// Evidence: 0x100414270 SearchIndex.files(in:), then one SearchIndex.read(_:root:insides:)
    /// per listing (insides: true, 0x1004142ec / 0x1004145f4) appended to a fresh
    /// [SearchItem], then MeaningSearch() (its init inlined: sentenceEmbedding(for:),
    /// two empty dictionary literals, NSLock()) and a tail call into
    /// ask(_:among:meaning:) (0x10041461b2e0).
    public static func ask(_ question: String, in files: [URL]) async -> Answer {
        var items: [SearchItem] = []
        for listed in SearchIndex.files(in: files) {
            items.append(await SearchIndex.read(listed.url, root: listed.root, insides: true))
        }
        return await ask(question, among: items, meaning: MeaningSearch())
    }

    /// Ask using the search index, where the words were already found.
    /// Evidence: specialization 0x10041c02c — MeaningSearch.related(_:to:now:limit: 5), then per
    /// hit: FileInspector.facts(for: hit.item.id), ContentCache.shared.content(for:) and, when
    /// that is nil (tag test 0x10041c2f0), ContentReader.readFresh(facts) kept with
    /// ContentCache.shared.keep unless FileContent.wordsMissed (metadata offset 0x60 byte,
    /// 0x10041c81c); the text is the content's, or [summary, text].joined(separator: "\n") when
    /// that is empty (0x10041c3bc-0x10041c4b8); finally answer(_:from:) and, when it answers
    /// nil (text word 0, 0x10041d118), Answer(text: "", sources: sources.map(\.url)).
    public static func ask(_ question: String, among items: [SearchItem],
                           meaning: MeaningSearch) async -> Answer {
        let hits = meaning.related(items, to: question, now: .now, limit: 5)
        var sources: [Source] = []
        for hit in hits {
            let facts = FileInspector.facts(for: hit.item.id)
            let content: FileContent
            if let cached = await ContentCache.shared.content(for: hit.item.id) {
                content = cached
            } else {
                content = await ContentReader.readFresh(facts)
                if !content.wordsMissed { await ContentCache.shared.keep(content, for: hit.item.id) }
            }
            let text = content.text.isEmpty ? [hit.item.summary, hit.item.text].joined(separator: "\n") : content.text
            sources.append(Source(url: hit.item.id, text: text))
        }
        if let answer = await answer(question, from: sources) { return answer }
        return Answer(text: "", sources: sources.map(\.url))
    }

    /// Ask the on-device model over a handful of passages, stopping at a stall.
    /// Evidence: specialization 0x10041a0e0 / partial 1 — availability must be .available
    /// (enum tag 1 at 0x10041a39c, anything else returns nil through 0x10041a77c); the prompt
    /// is "Question: \(question)\n\nFiles:\n" then "[i] lastPathComponent\n\"\"\"\npassage\n\"\"\"\n" per
    /// source with i counting from 1; LanguageModelSession(model: SystemLanguageModel(useCase:
    /// .general, guardrails: .permissiveContentTransformations), tools: [], instructions: — the
    /// 325-character string at 0x1006d1b30); Streamed.answer(…, generating: AIAnswer.self,
    /// maximumTokens: 160 (0x10041a734), stall: .seconds(6), firstWord: Duration(secondsComponent:
    /// 1, attosecondsComponent: 553255926290448384)); the partial's answer is trimmed with
    /// .whitespacesAndNewlines (0x10041adb0), its files pick sources[$0 - 1] while that index is
    /// in range (overflow trap 0x10041ae5c, unsigned bound 0x10041ae68), and checked(_:cited:all:)
    /// returns the Answer. A nil partial answers nil (0x10041ad08).
    public static func answer(_ question: String, from sources: [Source]) async -> Answer? {
        guard SystemLanguageModel.default.availability == .available else { return nil }
        var prompt = "Question: \(question)\n\nFiles:\n"
        for (i, source) in sources.enumerated() {
            prompt += "[\(i + 1)] \(source.url.lastPathComponent)\n\"\"\"\n\(passage(of: source.text, about: question, length: 900))\n\"\"\"\n"
        }
        let session = LanguageModelSession(
            model: SystemLanguageModel(useCase: .general, guardrails: .permissiveContentTransformations),
            tools: [],
            instructions: "You answer questions about the user's own files, using only the text given from them. Answer in one or two short sentences. Copy amounts, dates and names exactly as they are written. Say which numbered files the answer comes from. If the files don't contain the answer, the answer is exactly: Not in these files. Never guess.")
        guard let partial = await Streamed.answer(session, prompt: prompt, generating: AIAnswer.self,
                                                 maximumTokens: 160, stall: .seconds(6),
                                                 firstWord: Duration(secondsComponent: 1, attosecondsComponent: 553255926290448384))
        else { return nil }
        let text = (partial.answer ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let cited = (partial.files ?? []).compactMap { number -> Source? in
            let index = number - 1
            return sources.indices.contains(index) ? sources[index] : nil
        }
        return checked(text, cited: cited, all: sources)
    }

    /// Keep an answer only when every number it prints is one of the files' own.
    /// Evidence: 0x100419b44 — an empty text or one that localizedCaseInsensitiveContains
    /// "not in these files" (needle 0x1006d1c80) answers Answer(text: "", sources: []); the
    /// cited sources stand in for all of them when cited is empty (csel 0x100419c0c); the
    /// numbers of each source's text + " " + lastPathComponent are gathered with figures(in:)
    /// into a Set (0x100419dd8); every figure of the answer must be in it (hash lookup loop
    /// 0x100419e1c-0x100419ed4) for the text to survive, otherwise "" — with the sources'
    /// urls either way (two map(\.url) loops 0x100419f34 / 0x10041a030).
    static func checked(_ text: String, cited: [Source], all: [Source]) -> Answer {
        guard !text.isEmpty, !text.localizedCaseInsensitiveContains("not in these files") else {
            return Answer(text: "", sources: [])
        }
        let pool = cited.isEmpty ? all : cited
        var numbers: [String] = []
        for source in pool {
            numbers += figures(in: source.text + " " + source.url.lastPathComponent)
        }
        let known = Set(numbers)
        let sources = pool.map(\.url)
        return Answer(text: figures(in: text).allSatisfy { known.contains($0) } ? text : "", sources: sources)
    }

    /// Sum a file up in three points, in the user's language.
    /// Evidence: 0x100410f40 / partial 1 0x100411138 — availability must be .available and
    /// text.count at least 41 (0x1004111bc) or the answer is nil; the instructions are the two
    /// literals at 0x1006d17a0 (99 chars) and 0x1006d1810 (101 chars) around the language; the
    /// prompt is "File: \(name)\n\"\"\"\n\(text.prefix(2400))\n\"\"\"" (2400 = 0x960, the
    /// literal ends "\n\"\"\"" with no newline); the file's own numbers are the Set of
    /// figures(in: text + " " + name) (0x1004113d4-0x1004113e8); Streamed.answer(…, generating:
    /// AISummary.self, maximumTokens: 200 (0x1004114f0), stall: .seconds(6), firstWord: as in
    /// answer(_:from:)); checked #1 trims and keeps the points (0x10041b8f4) and at most three
    /// are returned — Array(points.prefix(3)) (count 0 → nil 0x100412af4, below 4 the buffer
    /// is reused, otherwise _copyCollectionToContiguousArray copies three), nil when empty.
    public static func summary(of text: String, name: String,
                               in language: String = Locale.current.localizedString(
                                   forLanguageCode: Locale.current.language.languageCode?.identifier ?? "en") ?? "English") async -> [String]? {
        guard SystemLanguageModel.default.availability == .available else { return nil }
        guard text.count >= 41 else { return nil }
        let session = LanguageModelSession(
            model: SystemLanguageModel(useCase: .general, guardrails: .permissiveContentTransformations),
            tools: [],
            instructions: "You sum up one of the user's files in three short points, using only its text. Write the points in \(language), even when the file is in another language. Keep names and amounts exactly as they are. No opinions.")
        let prompt = "File: \(name)\n\"\"\"\n\(text.prefix(2400))\n\"\"\""
        let known = Set(figures(in: text + " " + name))
        let partial = await Streamed.answer(session, prompt: prompt, generating: AISummary.self,
                                            maximumTokens: 200, stall: .seconds(6),
                                            firstWord: Duration(secondsComponent: 1, attosecondsComponent: 553255926290448384))
        let picked = Array(checked(partial, known: known).prefix(3))
        return picked.isEmpty ? nil : picked
    }

    /// The summary points worth keeping: trimmed, not empty, and printing only numbers
    /// the file itself contains.
    /// Evidence: 0x10041b8f4 — partial?.points ?? [] (tag test 0x10041b988, the empty array
    /// literal otherwise), one trimmingCharacters(.whitespacesAndNewlines) per point into a
    /// buffer of the same count (0x10041b9ac-0x10041ba4c), then for each point: skip when
    /// empty (0x10041bae4), figures(in:) and a Set lookup per figure (0x10041bb3c-0x10041bbe8);
    /// a figure that is missing drops the point, otherwise it is appended to a fresh array
    /// (0x10041bc18-0x10041bc78).
    static func checked(_ partial: AISummary.PartiallyGenerated?, known: Set<String>) -> [String] {
        (partial?.points ?? []).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && figures(in: $0).allSatisfy { known.contains($0) } }
    }

    /// The words a question can open with.
    /// Evidence: static TidyCore.FileQuestions.openers : Set<String> at 0x100775ed8,
    /// built once from the twelve-string static array 0x100734e50 (isQuestion's
    /// swift_once 0x10040f1f8-0x10040f204).
    static let openers: Set<String> = [
        "what", "what's", "whats", "when", "how", "who", "whose", "which", "did", "do", "does", "why"
    ]

    /// The words that make a name a question without carrying its subject.
    /// Evidence: static TidyCore.FileQuestions.questionWords : Set<String> at 0x100775ee0,
    /// from the static array 0x100734d50; related(_:to:) filters them out of the
    /// query's words (0x1004136c0-0x100413840, a question word drops the element).
    static let questionWords: Set<String> = [
        "much", "many", "long", "often", "cost", "costs", "total", "i", "my"
    ]

    /// Whether a string is asking something: three words or more that end in a
    /// question mark or open with a question word.
    /// Evidence: static FileQuestions.isQuestion(String) -> Bool 0x10040f014 —
    /// trimmingCharacters(in: .whitespaces), lowercased, split(omittingEmptySubsequences:
    /// true, whereSeparator: closure #1 { !$0.isLetter && $0 != "'" } (0x10040e3a4))
    /// into Strings; count > 2 (0x10040f1b4) answers hasSuffix("?") (0x10040f1cc) or
    /// openers.contains(words[0]) (0x10040f238); otherwise false.
    public static func isQuestion(_ text: String) -> Bool {
        let lowered = text.trimmingCharacters(in: .whitespaces).lowercased()
        let words = lowered.split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter && $0 != "'" }).map(String.init)
        guard words.count > 2 else { return false }
        return lowered.hasSuffix("?") || openers.contains(words[0])
    }

    /// The numbers written in a text.
    /// Evidence: static FileQuestions.figures(in: String) -> [String].
    static func figures(in text: String) -> [String] {
        text.split(whereSeparator: { $0.isWhitespace || $0 == "," || $0 == "\n" })
            .filter { $0.contains(where: { $0.isNumber }) }
            .map(String.init)
    }

    /// The words that carry a text's meaning.
    /// Evidence: static FileQuestions.keywords(String) -> [String].
    static func keywords(_ text: String) -> [String] {
        let stops: Set<String> = ["the", "a", "of", "and", "to", "in", "is", "it", "was", "for"]
        return text
            .split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .map { $0.lowercased() }
            .filter { $0.count > 2 && !stops.contains($0) }
            .map { String($0) }
    }

    /// The stretch of text around a word, for showing where an answer came from.
    /// Evidence: static FileQuestions.passage(of: String, about: String, length: Int) -> String.
    public static func passage(of text: String, about subject: String, length: Int) -> String {
        guard let range = text.range(of: subject, options: .caseInsensitive) else {
            return String(text.prefix(length))
        }
        let start = text.index(range.lowerBound, offsetBy: -length / 2, limitedBy: text.startIndex) ?? text.startIndex
        let end = text.index(range.upperBound, offsetBy: length / 2, limitedBy: text.endIndex) ?? text.endIndex
        return String(text[start..<end])
    }
}
// TidyCore/FileQuestions.swift — @Generable answer shapes (the model's
// generationSchema getters at 0x100416eac / 0x10040f30c / 0x41677c give
// the properties, their descriptions and the guide constraints verbatim).
@Generable
struct AISummary {
    @Guide(description: "Three short points about what the file says, each under 20 words.", .count(3))
    var points: [String]
}

@Generable
struct AIAnswer {
    @Guide(description: "The answer, in one or two short sentences, or exactly: Not in these files.")
    var answer: String
    @Guide(description: "The numbers of the files the answer comes from, like [2].")
    var files: [Int]
}

@Generable
struct AIOutline {
    @Guide(description: "A title for the whole recording, 2 to 6 words.")
    var title: String
    @Guide(description: "One title for each part, in order, 2 to 6 words each.")
    var parts: [String]
}


/// An answer that arrives in pieces, handed over as it grows.
/// Evidence: TidyCore.Streamed is an empty enum (field descriptor 0x1006bfde8); Progress<A>'s
/// four fields in declaration order (0x1006bfcac), `lock` private to the file ("(lock in _9D7BEA2C…)" field
/// offset symbol), its allocating init 0x100628d6c -> Progress<A> and deinit 0x10040f974.
enum Streamed {

    /// What the model has produced so far, and when it last moved.
    final class Progress<Partial>: @unchecked Sendable {
        fileprivate let lock = NSLock()
        var value: Partial?
        var updated = ContinuousClock.now
        var done = false
    }

    /// Streams a `generating` answer into a progress box while polling it: waits `firstWord`
    /// for the first piece and `stall` between pieces, then cancels the stream and hands
    /// over the last piece. Polls every 150 ms.
    /// Evidence: the closure #1 specializations (e.g. 0x10040fa14-0x1004101a0) — GenerationOptions
    /// (sampling: .greedy, temperature: nil, maximumResponseTokens: maximumTokens) in both
    /// SDK spellings (isOSVersionAtLeastOrVariantVersion(27, 0, 0 / 27, 0, 0) at 0x10040fb28), streamResponse(to:generating:
    /// includeSchemaInPrompt: true, options:), makeAsyncIterator and next(isolation:) in a
    /// do/catch whose catch drops the error (swift_errorRelease 0x100410110); per snapshot the
    /// lock is taken, value = snapshot.content (enum tag store 0x10040ff40), updated =
    /// ContinuousClock.now (0x10040ffac), and done = true after the loop (0x10040fe54 / 0x100410178).
    /// The caller side (inlined, e.g. 0x10041a8a8-0x10041b67c): Task(priority: nil) created with
    /// the (generating, session, prompt, maximumTokens, progress) captures; loop: try? await
    /// ContinuousClock.continuous.sleep(until: ContinuousClock.continuous.now.advanced(by:
    /// .milliseconds(150))) (tolerance nil, 0x10041a96c), then under progress.lock: value =
    /// progress.value, since = progress.updated.duration(to: ContinuousClock.now), done =
    /// progress.done; done breaks (0x10041abf8), otherwise since > (value == nil ? firstWord :
    /// stall) or Task.isCancelled cancels the task and breaks (0x10041ac8c); the loop repeats
    /// from 0x10041b00c / 0x10041b67c. Returns value.
    static func answer<A: Generable>(_ session: LanguageModelSession, prompt: String, generating: A.Type,
                                    maximumTokens: Int, stall: Duration, firstWord: Duration) async -> A.PartiallyGenerated?
        where A.PartiallyGenerated: Sendable {
        let progress = Progress<A.PartiallyGenerated>()
        let task = Task {
            let options = GenerationOptions(sampling: .greedy, temperature: nil, maximumResponseTokens: maximumTokens)
            let stream = session.streamResponse(to: prompt, generating: generating, includeSchemaInPrompt: true, options: options)
            do {
                for try await snapshot in stream {
                    progress.lock.withLock {
                        progress.value = snapshot.content
                        progress.updated = ContinuousClock.now
                    }
                }
            } catch {
            }
            progress.lock.withLock { progress.done = true }
        }
        let clock = ContinuousClock.continuous
        var value: A.PartiallyGenerated?
        while true {
            try? await clock.sleep(until: clock.now.advanced(by: .milliseconds(150)))
            let (current, since, done) = progress.lock.withLock {
                (progress.value, progress.updated.duration(to: ContinuousClock.now), progress.done)
            }
            value = current
            if done { break }
            if since > (value == nil ? firstWord : stall) || Task.isCancelled {
                task.cancel()
                break
            }
        }
        return value
    }
}

// TidyCore/RecordingOutline.swift — the titled outline of a recording.
// Evidence: __swift5_fieldmd —
//   RecordingOutline { title: String?, chapters: [Chapter] }
//   RecordingOutline.Chapter { start: Double, title: String, text: String }
// demangled symbols:
//   RecordingOutline.title.getter/setter, .chapters.getter/setter
//   Chapter.start/.title/.text getters+setters (all var-backed stored props),
//   Chapter.id : Double (property descriptor + Identifiable witness —
//   property descriptor for TidyCore.RecordingOutline.Chapter.id : Swift.Double,
//   protocol witness for Swift.Identifiable.id.getter in conformance
//   TidyCore.RecordingOutline.Chapter : Swift.Identifiable) — id is a
//   COMPUTED var returning `start` (the ForEach at the RecordingCard uses
//   ForEach<..., Double, …> keyed by Chapter.ID == Double).
//   static FileQuestions.outline(_ pieces: [SpokenPiece], duration: Double)
//     async -> RecordingOutline (TidyCore.FileQuestions.outline)

/// One chapter of a recording: where it starts, its title, and its words.
public struct RecordingOutline: Sendable, Equatable {

    public struct Chapter: Identifiable, Sendable, Equatable, Hashable {
        /// Where in the recording this chapter begins (seconds).
        public var start: Double
        public var title: String
        public var text: String

        init(start: Double, title: String, text: String) {
            self.start = start
            self.title = title
            self.text = text
        }

        /// The ForEach key. Evidence: property descriptor
        /// TidyCore.RecordingOutline.Chapter.id : Swift.Double — a var, so the
        /// chapter's identity is its start time.
        public var id: Double { start }
    }

    /// The recording's overall title, when one was worked out.
    public var title: String?
    public var chapters: [Chapter]

    init(title: String? = nil, chapters: [Chapter] = []) {
        self.title = title
        self.chapters = chapters
    }

    /// Every chapter's text, separated by a blank line.
    /// Evidence: TidyCore.RecordingOutline.transcript.getter 0x1004149ec —
    /// an inlined map over the 40-byte chapters taking the String at +0x18
    /// (`text`), then joined(separator: "\n\n") (0x0a0a).
    public var transcript: String { chapters.map(\.text).joined(separator: "\n\n") }
}

extension FileQuestions {

    /// Turn a transcription into a titled outline: slices of about two minutes, each
    /// titled by its first words, then named by the model when it is available.
    /// Evidence: 0x100414bf4 / partial 1 0x100414dd4 — parts = min(8, max(1, Int((duration /
    /// 120).rounded()))) (fdiv by 120, frinta, fcvtzs, csinc/csel 0x100414e08-0x100414e64); step
    /// = duration / Double(parts); a piece joins the last group with " " while groups.count ==
    /// parts or piece.start < step * Double(groups.count) (fcmp/ccmp 0x100414ec8), otherwise
    /// it opens a group of (start: piece.start, text: piece.text); each group becomes a
    /// Chapter whose title is text.split(separator: " ").prefix(6).joined(separator: " ") plus
    /// "…" when more than six words (0x1004150f0). Without the model (0x100415604) that is the
    /// outline, title nil. With it: the 108-character instructions at 0x1006d18e0, prompt "The
    /// recording has N part[s].\n" + "Part i:\n\""\"\n\(text.prefix(500))\n\""\"\n" per
    /// chapter (i from 1) + the 76-character request at 0x1006d1950; Streamed.answer(…,
    /// generating: AIOutline.self, maximumTokens: 200 (0x1004155b8), stall/firstWord as
    /// answer(_:from:)); the partial's trimmed title names a lone chapter (0x100416344) and,
    /// when parts.count == chapters.count, each trimmed part names its chapter
    /// (0x1004163e8-0x1004164d4); the outline keeps the title.
    public static func outline(_ pieces: [SpokenPiece],
                               duration: Double) async -> RecordingOutline {
        let parts = min(8, max(1, Int((duration / 120).rounded())))
        let step = duration / Double(parts)
        var groups: [(start: Double, text: String)] = []
        for piece in pieces {
            if groups.count < parts, piece.start >= step * Double(groups.count) {
                groups.append((start: piece.start, text: piece.text))
            } else {
                groups[groups.count - 1].text += " " + piece.text
            }
        }
        var chapters: [RecordingOutline.Chapter] = []
        for group in groups {
            let words = group.text.split(separator: " ")
            let title = words.prefix(6).joined(separator: " ") + (words.count > 6 ? "…" : "")
            chapters.append(RecordingOutline.Chapter(start: group.start, title: title, text: group.text))
        }
        guard SystemLanguageModel.default.availability == .available else {
            return RecordingOutline(title: nil, chapters: chapters)
        }
        let session = LanguageModelSession(
            model: SystemLanguageModel(useCase: .general, guardrails: .permissiveContentTransformations),
            tools: [],
            instructions: "You name the parts of a recording from what is said in each. Titles are 2 to 6 words, plain, never invented.")
        var prompt = "The recording has \(chapters.count) part\(chapters.count == 1 ? "" : "s").\n"
        for (i, chapter) in chapters.enumerated() {
            prompt += "Part \(i + 1):\n\"\"\"\n\(chapter.text.prefix(500))\n\"\"\"\n"
        }
        prompt += "Give a title for the whole recording, and one title for each part, in order."
        let partial = await Streamed.answer(session, prompt: prompt, generating: AIOutline.self,
                                            maximumTokens: 200, stall: .seconds(6),
                                            firstWord: Duration(secondsComponent: 1, attosecondsComponent: 553255926290448384))
        let title = partial?.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        if chapters.count == 1, let title { chapters[0].title = title }
        if let parts = partial?.parts, parts.count == chapters.count {
            for i in chapters.indices {
                chapters[i].title = parts[i].trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return RecordingOutline(title: title, chapters: chapters)
    }
}

// The two MeaningSearch members the debug map places in this unit:
//   TidyCore.MeaningSearch.related(_: [TidyCore.SearchItem], to: Swift.String, now: Foundation.Date,
//     limit: Swift.Int) -> [TidyCore.SearchHit]            0x100413508 (2,924 bytes)
//   TidyCore.MeaningSearch.vector(forQuestion: Swift.String) -> [Swift.Float]?
//                                                           0x100414074
extension MeaningSearch {

    /// The files related to a name: the name read as a query, its question words
    /// dropped, then every file scored by how much of it the words touch.
    /// Evidence: related 0x100413508 — QueryReader.read(name, now:, calendar: .current)
    /// (0x100413680, Calendar.current 0x100413668); query.words filtered by
    /// !questionWords.contains (0x1004136c0-0x100413840) and stored back (0x100413860);
    /// vector(forQuestion: words.joined(separator: " ")) (0x1004138bc-0x1004138cc);
    /// per item: passes (0x100413970) rejects, prepared(item) (0x1004139b0); score 0
    /// (d11 = 0, 0x100413a24) takes each asked word's field weight from find
    /// (0x1004139f8-0x100413a14), +2 and a match when item.category is in
    /// query.looseKinds (0x100413a4c, d10), +1 per loose word find holds (0x100413a94,
    /// d9), + Double(vDSP.dot(unit, own)) * 2 when both units exist with equal counts
    /// (0x100413adc-0x100413b2c; a count mismatch adds 0, 0x100413b80); the match
    /// count (x27) is kept as matchedAny = matchedAny || matched > 0 (cset 0x100413bbc,
    /// orr 0x100413c34) and adds Double(matched) * 3 (d8, 0x100413bdc-0x100413be4);
    /// SearchHit(item:score:reasons:moment: nil) appended (0x100413bd8-0x100413c10);
    /// afterwards, when anything matched (w28, 0x100413cf4), hits under 3 go
    /// (fcmp d1, 3.0 at 0x100413d48); sorted by score (closure #4, 0x10040e780) and
    /// prefix(limit) (0x100413e18).
    public func related(_ items: [SearchItem], to name: String, now: Date, limit: Int) -> [SearchHit] {
        var query = QueryReader.read(name, now: now, calendar: .current)
        query.words = query.words.filter { !FileQuestions.questionWords.contains($0) }
        let unit = vector(forQuestion: query.words.joined(separator: " "))
        var hits: [SearchHit] = []
        var matchedAny = false
        for item in items {
            guard let reasons = Self.passes(item, query) else { continue }
            let ready = prepared(item)
            var score = 0.0
            var matched = 0
            for word in query.words {
                if let found = Self.find(word, in: ready.fields) {
                    score += found.weight
                    matched += 1
                }
            }
            if let category = item.category, query.looseKinds.contains(category) {
                score += 2
                matched += 1
            }
            for word in query.looseWords where Self.find(word, in: ready.fields) != nil {
                matched += 1
                score += 1
            }
            if let unit, let own = ready.unit, unit.count == own.count {
                score += Double(vDSP.dot(unit, own)) * 2
            }
            matchedAny = matchedAny || matched > 0
            score += Double(matched) * 3
            hits.append(SearchHit(item: item, score: score, reasons: reasons, moment: nil))
        }
        if matchedAny {
            hits.removeAll { $0.score < 3 }
        }
        return Array(hits.sorted { $0.score > $1.score }.prefix(limit))
    }

    /// A question's words as one unit-length vector, remembered for next time.
    /// Evidence: vector(forQuestion:) 0x100414074 (124 bytes) — an empty question
    /// answers nil before anything else (count test 0x100414088-0x100414098);
    /// vector(for: question, remember: true) (0x1004140a4) through closure #1
    /// (0x1004140f0, each Double narrowed to Float and unit applied); nil stays nil.
    func vector(forQuestion question: String) -> [Float]? {
        guard !question.isEmpty else { return nil }
        return vector(for: question, remember: true).map { Self.unit($0.map { Float($0) }) }
    }
}
