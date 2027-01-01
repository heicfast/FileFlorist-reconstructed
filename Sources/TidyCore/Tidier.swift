import Foundation
import FoundationModels

// TidyCore/Cleanup.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Tidier.swift — turns files into proposals: reads, names, places

/// The sorter itself: settings and lessons in, proposals out.
public struct Tidier {

    public var settings: TidySettings
    public var lessons: Lessons

    public init(settings: TidySettings, lessons: Lessons) {
        self.settings = settings
        self.lessons = lessons
    }

    // MARK: - What happened, and what to redo

    /// What the model answered once, kept so a rerun can replay it.
    public struct ModelAnswer: Codable {
        public var judged: Judgement?
        public var said: FileCategory?
        public var sure: Bool

        public init(judged: Judgement? = nil, said: FileCategory? = nil, sure: Bool = false) {
            self.judged = judged
            self.said = said
            self.sure = sure
        }
    }

    /// A recorded answer, replayed instead of asking again.
    public final class Replay: @unchecked Sendable {
        public let answer: ModelAnswer?
        public let modelOn: Bool

        public init(_ answer: ModelAnswer?, modelOn: Bool) {
            self.answer = answer
            self.modelOn = modelOn
        }
    }

    /// What one run noted, for the Why This Name pane.
    public final class Trace: @unchecked Sendable {
        let lock = NSLock()
        var noted: [String] = []
        var answered: ModelAnswer?
        var kept: [String: Double]?

        public init() {}

        func note(_ line: String) {
            lock.lock()
            noted.append(line)
            lock.unlock()
        }

        func keepSignals(_ signals: [String: Double]) {
            lock.lock()
            kept = signals
            lock.unlock()
        }

        public var lines: [String] {
            lock.lock()
            defer { lock.unlock() }
            return noted
        }

        public var signals: [String: Double]? {
            lock.lock()
            defer { lock.unlock() }
            return kept
        }

        public var model: ModelAnswer? {
            lock.lock()
            defer { lock.unlock() }
            return answered
        }
    }

    @TaskLocal public static var replay: Replay?
    @TaskLocal public static var trace: Trace?

    // MARK: - Model state

    /// Whether the model takes part in this run.
    var modelOn: Bool { Self.replay?.modelOn ?? settings.useAppleIntelligence }

    /// Whether the model is there and ready to be asked.
    var modelReady: Bool { modelOn && AppleIntelligence.canSee }

    // MARK: - Reading order

    /// How much each vote about a file is worth in `weigh` — eight Doubles,
    /// overridable through FLORIST_WEIGHTS=name=value,… Evidence: the one-time
    /// initialiser of `current` (token 0x1007753d8 → swift_once 0x1005ca244 →
    /// 0x1005c5738 → closure 0x1005c5770, 2224 B): `ProcessInfo.processInfo.environment[
    /// "FLORIST_WEIGHTS"]` split on "," then "=", each `Double(value)` matched by
    /// name; the names are the environment's (the type is not reflected):
    /// certain 2.5, likely 0.5, weak 0.25 (the reading's weight by certainty),
    /// s9 2.0 / s7 1.0 (a second opinion's weight at ≥ 0.9 / ≥ 0.7), model 1.0
    /// (the model's category), margin 1.25 (the doubt threshold), always 1.0.
    struct Weights {
        var certain: Double = 2.5
        var likely: Double = 0.5
        var weak: Double = 0.25
        var s9: Double = 2.0
        var s7: Double = 1.0
        var model: Double = 1.0
        var margin: Double = 1.25
        var always: Double = 1.0

        static let current: Weights = {
            var weights = Weights()
            for pair in (ProcessInfo.processInfo.environment["FLORIST_WEIGHTS"] ?? "").split(separator: ",") {
                let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
                guard parts.count == 2, let value = Double(parts[1]) else { continue }
                switch parts[0] {
                case "certain": weights.certain = value
                case "likely": weights.likely = value
                case "weak": weights.weak = value
                case "s9": weights.s9 = value
                case "s7": weights.s7 = value
                case "model": weights.model = value
                case "margin": weights.margin = value
                case "always": weights.always = value
                default: break
                }
            }
            return weights
        }()
    }

    /// The order to read files in: the cheapest and surest first. Evidence:
    /// TidyCore.Tidier.readingOrder(_:) 0x1005c6254 (1016 B): `urls.map` with
    /// closure #1 (0x1005c664c) → `[(url: URL, cost: Int, date: Date)]`
    /// (0x1005c633c tuple), `_stableSortImpl` with `Date.<` (0x1005c7644), `map(\.url)`.
    /// Closure #1: `try? url.resourceValues(forKeys: [.contentTypeKey, .addedToDirectoryDateKey,
    /// .contentModificationDateKey])` (0x1005c6848; keys 0x100752c08/c18/c20);
    /// `contentType` (0x1005c68e4) conforming to `.movie` → cost 3 (0x1005c6938),
    /// `.audio` → 2 (0x1005c69f4), `.image` → 1 (0x1005c6aa8), `.pdf` → 1 (0x1005c6b58),
    /// else 0; the date = `addedToDirectoryDate ?? contentModificationDate ??
    /// .distantPast` (0x1005c6c20, 0x1005c6ce8, 0x1005c6d30). The earlier
    /// FileManager-attributes shape with five Int weights was invented.
    public static func readingOrder(_ urls: [URL]) -> [URL] {
        let keys: Set<URLResourceKey> = [.contentTypeKey, .addedToDirectoryDateKey, .contentModificationDateKey]
        let ranked: [(url: URL, cost: Int, date: Date)] = urls.map { url in
            let values: URLResourceValues? = try? url.resourceValues(forKeys: keys)
            var cost = 0
            if let type = values?.contentType {
                if type.conforms(to: .movie) { cost = 3 }
                else if type.conforms(to: .audio) { cost = 2 }
                else if type.conforms(to: .image) { cost = 1 }
                else if type.conforms(to: .pdf) { cost = 1 }
            }
            let added: Date? = values?.addedToDirectoryDate
            let modified: Date? = values?.contentModificationDate
            let date: Date = added ?? modified ?? .distantPast
            return (url, cost, date)
        }
        let ordered = ranked.sorted { lhs, rhs in
            lhs.cost != rhs.cost ? lhs.cost < rhs.cost : lhs.date < rhs.date
        }
        return ordered.map { $0.url }
    }

    /// The kind a file certainly is: what a known document says it is, or
    /// what the rules' own reading says with certainty. Evidence:
    /// Tidier.certainKind(_:FileContent:) 0x1005c611c (312 B) — the invented
    /// extension switch is gone:
    /// - `known(facts, content)` (0x1005c61b8); a nil result
    ///   (`getEnumTagSinglePayload` == 1, 0x1005c61cc-0x1005c61d4) destroys the
    ///   optional (0x1005c61ec) and falls to the rules; otherwise the payload is
    ///   taken out (`outlined init with take` 0x1005c6224) and its category byte
    ///   read (`ldrb w19, [x22]` 0x1005c6228) — `known.category`, the Known's
    ///   first field — and the copy destroyed (0x1005c6234).
    /// - `Classifier.judge(facts, content)` (0x1005c61f8) returns (category,
    ///   certainty) packed in w0: `and w8, w0, #0xff00; cmp w8, #0x200; csel w19,
    ///   w0, #0x16, eq` (0x1005c61fc-0x1005c6208) — the category only when the
    ///   certainty byte is 2 (`.certain`), else 0x16, the `.none` of FileCategory?.
    public static func certainKind(_ facts: FileFacts, _ content: FileContent) -> FileCategory? {
        if let known = known(facts, content) { return known.category }
        let (category, certainty) = Classifier.judge(facts, content)
        return certainty == .certain ? category : nil
    }

    /// A document File Florist knows the shape of: statements, boarding passes
    /// and the like. Evidence: static TidyCore.Tidier.known(_:FileContent:)
    /// 0x1005b8d90 (408 bytes):
    /// - `content.text` (FileContent's first field, `ldp x22, x23, [x20]`)
    ///   empty → nil (0x1005b8df4-0x1005b8e04: the inlined count, `cbz`);
    ///   `facts.type` nil → nil (field-offset vector entry +0x20 — the entries
    ///   are 4 bytes, so +0x10 url, +0x14 name, +0x18 baseName, +0x1c
    ///   fileExtension, +0x20 type; `getEnumTagSinglePayload` 0x1005b8e28).
    /// - `UTType.movie.conforms(to:)` true → nil (0x1005b8e44, `tbnz`
    ///   0x1005b8e5c), then `UTType.audio.conforms(to:)` true → nil (0x1005b8e70,
    ///   `tbz` 0x1005b8e84 → 0x1005b8ecc when false): audio never reaches the
    ///   recognizer whatever its length.
    /// - `UTType.image.conforms(to:)` (0x1005b8edc) true and `content.text.count`
    ///   below 41 (`String.count` 0x1005b8efc, `cmp x0, #0x29; b.lt`) → nil.
    /// - `KnownDocuments.recognize(content.text, name: facts.baseName)` — the
    ///   name is the +0x18 entry, `baseName` (`ldrsw x8, [x26, #0x18]`
    ///   0x1005b8f08, the call 0x1005b8f20).
    static func known(_ facts: FileFacts, _ content: FileContent) -> KnownDocuments.Known? {
        guard !content.text.isEmpty, let type = facts.type else { return nil }
        if type.conforms(to: .movie) || type.conforms(to: .audio) { return nil }
        if type.conforms(to: .image), content.text.count < 41 { return nil }
        return KnownDocuments.recognize(content.text, name: facts.baseName)
    }

    /// The moment a photo or video captures, for occasions and their covers.
    /// Evidence: static TidyCore.Tidier.moment(_:_:) 0x1005c3cc4 (832 B):
    /// - `facts.type` nil (entry +0x20, tag 0x1005c3d84) → nil; `conforms(to:
    ///   .image)` (0x1005c3da0) or `conforms(to: .movie)` (0x1005c3dcc), neither
    ///   → nil (0x1005c3de0); `facts.isScreenshot` (entry +0x34, 0x1005c3de8)
    ///   set → nil (0x1005c3dec).
    /// - `content.taken` (entry +0x34) nil → `Capture.inName(facts.baseName)`
    ///   (0x1005c3e80; the +0x18 entry), some → the copy (0x1005c3e94).
    /// - `labels`: `content.imageLabels` (raw +0x20) with `Array.append(contentsOf:)`
    ///   of `String(content.text.prefix(300))` in a one-element array (0x1005c3ef4:
    ///   `<String, [String]>`, `prefix(0x12c)` 0x1005c3f1c, `String(Substring)`
    ///   0x1005c3f48).
    /// - `Moment(taken:latitude:longitude:labels:faces:text:)` written field by
    ///   field: the `Date?` taken at offset 0 (assign-with-take 0x1005c3fa4),
    ///   latitude/longitude from `content.latitude`/`longitude` (entries +0x38,
    ///   +0x3c; 9 bytes each: Double + tag), faces = `content.faceCount` (raw
    ///   +0x68), text = `String(facts.baseName.prefix(300))` (0x1005c3f1c-0x1005c3f48,
    ///   stored 0x1005c3fe4).
    static func moment(_ facts: FileFacts, _ content: FileContent) -> Moment? {
        guard let type = facts.type, type.conforms(to: .image) || type.conforms(to: .movie),
              !facts.isScreenshot else { return nil }
        let taken = content.taken ?? Capture.inName(facts.baseName)
        var labels = content.imageLabels
        labels += [String(content.text.prefix(300))]
        return Moment(taken: taken, latitude: content.latitude, longitude: content.longitude,
                      labels: labels, faces: content.faceCount, text: String(facts.baseName.prefix(300)))
    }

    /// The date a proposal carries: the model's own date when the kind is dated
    /// by its creation (photos, videos, screenshots — unchanged, NOT
    /// `content.taken`), otherwise the model's date again when the text prints a
    /// date on the same day, else the first date the text prints, else the
    /// model's. Evidence: Tidier.printedDate(_:FileContent:category:) 0x1005c4c10
    /// (780 B):
    /// - `category.datedByCreation` (0x1005c4cf0) true → the `Date?` argument is
    ///   copied to the result (0x1005c4d10) and returned (0x1005c4ef8).
    /// - `TextClues.dates(in: content.text, now: Date.now, first: false)`
    ///   (`Date.now` 0x1005c4d24, `dates` 0x1005c4d3c with `w3 = 0`); the
    ///   `date` argument is tested for nil (0x1005c4d78) and the array for empty
    ///   (0x1005c4d88); otherwise the loop 0x1005c4d90-0x1005c4de8 calls
    ///   `Calendar.current` (0x1005c4db8) and `isDate(printed[i], inSameDayAs:
    ///   date)` (0x1005c4dc4); a hit destroys the array and stores the argument
    ///   with tag `.some` (0x1005c4ec0-0x1005c4ef4) — `return date`.
    /// - exhausted: the array destroyed, `Date.now` again (0x1005c4df8),
    ///   `TextClues.firstDate(in: content.text, now:)` (0x1005c4e0c); nil → the
    ///   argument copied to the result (0x1005c4e40, tag test 0x1005c4e38);
    ///   non-nil → `assignWithCopy` of it into the result (0x1005c4ea4) and tag
    ///   `.some` (0x1005c4eb0) — `?? date`.
    static func printedDate(_ date: Date?, _ content: FileContent, category: FileCategory) -> Date? {
        if category.datedByCreation { return date }
        let printed = TextClues.dates(in: content.text, now: .now, first: false)
        if let date, printed.contains(where: { Calendar.current.isDate($0, inSameDayAs: date) }) {
            return date
        }
        return TextClues.firstDate(in: content.text, now: .now) ?? date
    }

    // MARK: - Proposals

    /// The first pass for one file: facts, a fixed category, and — when the name must
    /// come from the file — a reading; then the rules.
    /// Evidence: firstAnswer 0x1005b9ce0 + resumes 0x1005b9e5c (facts 0x1005b9e8c,
    /// fixedCategory 0x1005b9ed4 with nil = tag 0x16, the rename test on settings bytes
    /// 0x00 / 0x28 / 0x27 = renameFiles / onlyUnclearNames / sortIntoFolders (the
    /// toolchain's 46-byte TidySettings layout), isScreenshot and NameQuality.isUnclear
    /// 0x1005ba2c4, ReadingGuard.isSuspect inlined -> waiting 0x1005b9fbc,
    /// Eyes.$waitsForWarmUp.withValue(false) around closure #1 0x1005bdca0 =
    /// ContentReader.read) and 0x1005ba4ec (heard -> spokenTitle 0x1005ba56c, build
    /// 0x1005ba5c8, sharpens = wantsCloserLook 0x1005ba5ec, following 0x1005ba608); the
    /// quick path builds the Proposal in place (0x1005ba070 for a fixed category,
    /// 0x1005ba0f0 with fallbackCategory(facts, nil) 0x1005ba138): source 2 = unchanged,
    /// sure, empty why and doubts, nil videoKind/amount/rule/moment/occasion, then
    /// following(rulesFor:in:).
    public func firstAnswer(for url: URL, in folder: URL) async -> Proposal {
        let facts = FileInspector.facts(for: url)
        let fixed = Classifier.fixedCategory(facts)
        // The name asked about is the one without its extension: the original
        // renames "Report final.docx" and "untitled.txt" (runs 53121713542,
        // 53123587981), which "docx" or "txt" as a clear word would stop.
        let rename = settings.renameFiles
            && (!settings.onlyUnclearNames || facts.isScreenshot || NameQuality.isUnclear(facts.baseName))
        if fixed == nil || (Classifier.namedFromContent(fixed!)
                            && (rename || (fixed == .video && settings.sortIntoFolders))) {
            if let guard_ = ReadingGuard.shared, guard_.isSuspect(url) { return waiting(url, in: folder) }
            if rename || settings.sortIntoFolders {
                let content = await Eyes.$waitsForWarmUp.withValue(false) { await ContentReader.read(facts) }
                let judged = content.heard ? spokenTitle(facts, content) : nil
                var made = build(facts, content, judged: judged, folder: folder)
                made.sharpens = wantsCloserLook(facts, content)
                return following(rulesFor: made, in: folder)
            }
        }
        let category = fixed ?? Classifier.fallbackCategory(facts, nil)
        let made = Proposal(original: facts.url, newName: facts.name,
                            destinationFolder: settings.sortIntoFolders
                                ? settings.folderName(for: category).map { folder.appendingPathComponent($0, isDirectory: true) }
                                : nil,
                            category: category, summary: category.label, source: .unchanged, sure: true,
                            why: [], doubts: [], sharpens: false, videoKind: nil, amount: nil, rule: nil,
                            moment: nil, occasion: nil)
        SortLog.note("quick \(facts.name) -> \(made.newName) | \(category) to \(made.destinationFolder?.path ?? "-")")
        return following(rulesFor: made, in: folder)
    }

    /// The first pass within a time limit; a file that is still being read when the
    /// time is up gets its waiting proposal.
    /// Evidence: 0x1005c4004 + resume 0x1005c40ac (withTimeout <Proposal> 0x1003e9f70
    /// around closure #1 0x1005c4348 -> firstAnswer 0x1005b9ce0), (3) 0x1005c4264 returns
    /// the answer, (4) 0x1005c42e4 the error path -> waiting 0x1005bd938.
    public func firstAnswer(for url: URL, in folder: URL, within seconds: Double) async -> Proposal {
        (try? await withTimeout(seconds: seconds) { await firstAnswer(for: url, in: folder) })
            ?? waiting(url, in: folder)
    }

    /// The full proposal for one file: the first answer, sharpened when it asks to be.
    /// Evidence: proposal 0x1005b8b98 -> firstAnswer 0x1005b9ce0; resume (2) 0x1005b8c74
    /// reads field 9 (sharpens) and tail-calls sharpened 0x1005ba6d0, else returns made.
    public func proposal(for url: URL, in folder: URL) async -> Proposal {
        let made = await firstAnswer(for: url, in: folder)
        if made.sharpens { return await sharpened(made, in: folder) }
        return made
    }

    /// The first answer within a time limit; nil when the time ran out.
    /// Evidence: 0x1005b869c + resume 0x1005b8718 (withTimeout <Proposal> around closure
    /// #1 0x1005c4784 -> firstAnswer), (3) 0x1005b88d0 storeEnumTag 0 = some, (4)
    /// 0x1005b893c storeEnumTag 1 = none.
    public func proposal(for url: URL, in folder: URL, within seconds: Double) async -> Proposal? {
        try? await withTimeout(seconds: seconds) { await firstAnswer(for: url, in: folder) }
    }

    /// A second, closer look at a file the first answer was unsure about: the
    /// reading deepened, the model asked once more through the answer book (or
    /// the recorded answer replayed), the answer settled against the rules, and
    /// the proposal rebuilt.
    /// Evidence: sharpened 0x1005ba6d0 + 16 resumes (context slots 0x108-0x250:
    /// result buffer, proposal, folder, self, then Moment?/Proposal/Instant?/Instant×2/
    /// ModelAnswer?×2/ModelAnswer×2/Known×2/(Known?, Known?)/Known?×2/Judgement/
    /// Judgement?×4/FileContent×2/FileFacts×2):
    /// - entry 0x1005ba6d0 allocates and switches → (1) 0x1005ba9a8:
    ///   `FileInspector.facts(for: proposal.original)` 0x1005ba9d8,
    ///   `FileManager.default.fileExists(atPath: proposal.original.path)` 0x1005baa18 (a
    ///   miss returns a copy of the proposal, 0x1005baaa8), tail-call
    ///   `ContentReader.read(facts)` 0x1005baa80 → (2) 0x1005bac3c tail-calls
    ///   `ContentReader.deepen(facts, content)` → (3) 0x1005bac40 → (4).
    /// - (4) 0x1005bac88: the deeper reading moved into the first reading's slot
    ///   (0x1005bacd4-0x1005bace4; the outlined copy/take helpers are (src x0, dest x1,
    ///   metadata x2) — they end in `vwt.initializeWithTake(x1, x0, …)`); `heard` = none
    ///   (storeEnumTag 1, 0x1005bacfc); `spokenTitle(facts, deeper)` 0x1005bad10 — some →
    ///   `heard = spoken` (0x1005bae6c-0x1005baeb4, storeEnumTag 0) and the tail; none →
    ///   `known(facts, deeper) == .none` (the inlined `Optional.==` builds `(Known?, Known?)`
    ///   0x1005bad74-0x1005baf24 with a fresh `.none` rhs; some → the no-model exit
    ///   0x1005bb01c), `modelReady` 0x1005bafc8, `!deeper.isEmpty || canLook(at: facts)`
    ///   0x1005bafd4/0x1005bafe0, then `$replay` 0x1005bb004.
    /// - replay 0x1005bb38c: `heard = answer.judged` (0x1005bb410), `said = answer.said`,
    ///   `sure = answer.sure` (bytes +0x14/+0x18, 0x1005bb3fc-0x1005bb404); the note
    ///   "model said: …, agrees: …" (0x1005bb4dc-0x1005bb628) and "model, asked again: …"
    ///   when `!(heard?.category == said && sure)` (0x1005bb6ac-0x1005bb6e0, 0x1005bb718-
    ///   0x1005bb7e8); `trace.answered = ModelAnswer(judged: heard, said: said, sure: sure)`
    ///   (0x1005bb8d0-0x1005bb9a0) → the tail.
    /// - model: (5) 0x1005bba98 reads `health.trouble` on the actor (offset global
    ///   0x100775de0) → (6) 0x1005bbafc `wantsName(facts)` inlined (renameFiles byte 0,
    ///   onlyUnclearNames 0x28, isScreenshot +0x34, isUnclear 0x1005bbb90) → (7)
    ///   0x1005bbb9c `health.restingUntil` (+0x248), `ContinuousClock.now` 0x1005bbc54
    ///   `<` 0x1005bbc60: resting → (8) 0x1005bbcc0 `health.trouble += 1` in one on-actor
    ///   hop (an inlined actor method — `troubled()` here; overflow trap brk #1), (9) 0x1005bbcf0
    ///   `heard = nil`, (10) 0x1005bbd5c reads `health.trouble`
    ///   again; else → (12) 0x1005bc76c: `ModelJudge.judge(…)` inlined — its
    ///   `AnswerBook.key(facts, deeper, wantsName:)` 0x1005bc7a8, `Classifier.judge`
    ///   0x1005bc7bc → `lessons.exampleTitles(for:)` 0x1005bc7c4, its
    ///   `AnswerBook.shared.answer(for: key, work:)` 0x1005bc940 with the closure
    ///   capturing facts, deeper, wantsName and lessons (0x1005bc884) → (13) →
    ///   (14) 0x1005bc9bc: an answer whose title, lowercased, is an example title gets
    ///   `title = nil` (0x1005bca3c-0x1005bca9c), `heard = answer` 0x1005bca14 → (10).
    /// - (11) 0x1005bbd80: `troubled = heard == nil && troubleBefore < troubleAfter`
    ///   (0x1005bbdbc-0x1005bbdd0); the note "model said: … | title: … | summary: …"
    ///   (0x1005bbe24-0x1005bbf90); `said = heard?.category` (0x1005bc01c-0x1005bc030);
    ///   `if let category = said, Classifier.fixedCategory(facts) == nil` (0x1005bc040-
    ///   0x1005bc068) → `ModelJudge.settled(category, facts, deeper)` 0x1005bc0b4 → (15)
    ///   0x1005bcaa0 keeps (category, sure) as a halfword → (16) 0x1005bcaf0: `heard?.
    ///   category = settled` (0x1005bcc8c), "model, asked again: …" when the settled kind
    ///   is the model's and not sure (0x1005bcb14-0x1005bcc04), `sure = settledSure`
    ///   (0x1005bcdd4), `trace.answered = ModelAnswer(judged: heard, said: said, sure:)`
    ///   (0x1005bccf4-0x1005bcdc4); without a category: `trace.answered = ModelAnswer(
    ///   judged: heard, said: said, sure: true)` (0x1005bc0e0-0x1005bc1b0).
    /// - the tail, three copies (0x1005bb02c, 0x1005bc1b4, 0x1005bcdc8): `build(facts,
    ///   deeper, judged: heard, folder:)`, `wordsDisagree(with: heard, …)`, `sure = sure &&
    ///   !disagree && settledSure` (the +0x28 field, 0x1005bb0d0-0x1005bb0ec); `if troubled,
    ///   made.sure, made.rule == nil` (+0x40 field, 0x1005bc288-0x1005bc29c): `sure =
    ///   false`, `doubts.append("Apple Intelligence couldn’t answer this time, so this file
    ///   waits for you to check.")` (0x1006d9550), `trace.note("model had trouble: waits")`
    ///   (0x1006d95d0); `if made.doubts.isEmpty` (+0x30): `doubts(facts, deeper, reading:
    ///   Classifier.judge(facts, deeper), judged: said ?? heard?.category, lessonDoubt: nil)`
    ///   (0x1005bb0f8-0x1005bb168; x5-x7 zero); `made.moment = moment(facts, deeper)` (+0x44),
    ///   `made.occasion = proposal.occasion` (+0x48); `following(rulesFor:in:)` 0x1005bb204.
    public func sharpened(_ proposal: Proposal, in folder: URL) async -> Proposal {
        guard FileManager.default.fileExists(atPath: proposal.original.path) else { return proposal }
        let facts = FileInspector.facts(for: proposal.original)
        let content = await ContentReader.read(facts)
        let deeper = await ContentReader.deepen(facts, content)
        var heard: Judgement? = nil
        var said: FileCategory? = nil
        var sure = true
        var troubled = false
        if let spoken = spokenTitle(facts, deeper) {
            heard = spoken
        } else if Self.known(facts, deeper) == .none, modelReady, !deeper.isEmpty || canLook(at: facts) {
            if let replay = Self.replay, let answer = replay.answer {
                heard = answer.judged
                said = answer.said
                sure = answer.sure
                Self.trace?.note("model said: \(said?.rawValue ?? "-") | title: \(heard?.title ?? "-") | summary: \(heard?.summary ?? "-"), agrees: \(sure ? "true" : "false")")
                if !(heard?.category == said && sure) {
                    Self.trace?.note("model, asked again: \(heard?.category?.rawValue ?? "-"), agrees: \(sure ? "true" : "false")")
                }
                Self.trace?.answered = ModelAnswer(judged: heard, said: said, sure: sure)
            } else {
                let troubleBefore = await AppleIntelligence.health.trouble
                let wantsName = wantsName(facts)
                if let until = await AppleIntelligence.health.restingUntil, ContinuousClock.now < until {
                    await AppleIntelligence.health.troubled()
                    heard = nil
                } else {
                    let examples = lessons.exampleTitles(for: Classifier.judge(facts, deeper).category)
                    var answer = await ModelJudge.judge(facts, deeper, wantsName: wantsName, lessons: lessons)
                    if let title = answer?.title, examples.contains(title.lowercased()) { answer?.title = nil }
                    heard = answer
                }
                let troubleAfter = await AppleIntelligence.health.trouble
                troubled = heard == nil && troubleBefore < troubleAfter
                Self.trace?.note("model said: \(heard?.category?.rawValue ?? "-") | title: \(heard?.title ?? "-") | summary: \(heard?.summary ?? "-")")
                said = heard?.category
                if let category = said, Classifier.fixedCategory(facts) == nil {
                    let (settled, settledSure) = await ModelJudge.settled(category, facts, deeper)
                    heard?.category = settled
                    if settled == said, !settledSure {
                        Self.trace?.note("model, asked again: \(settled.rawValue), agrees: \(settledSure ? "true" : "false")")
                    }
                    sure = settledSure
                    Self.trace?.answered = ModelAnswer(judged: heard, said: said, sure: settledSure)
                } else {
                    Self.trace?.answered = ModelAnswer(judged: heard, said: said, sure: true)
                }
            }
        }
        var made = build(facts, deeper, judged: heard, folder: folder)
        let disagree = Self.wordsDisagree(with: heard, facts, deeper)
        made.sure = made.sure && !disagree && sure
        if troubled, made.sure, made.rule == nil {
            made.sure = false
            made.doubts.append("Apple Intelligence couldn’t answer this time, so this file waits for you to check.")
            Self.trace?.note("model had trouble: waits")
        }
        if made.doubts.isEmpty {
            made.doubts = Self.doubts(facts, deeper, reading: Classifier.judge(facts, deeper),
                                     judged: said ?? heard?.category, lessonDoubt: nil)
        }
        made.moment = Self.moment(facts, deeper)
        made.occasion = proposal.occasion
        return following(rulesFor: made, in: folder)
    }

    /// The same within a time limit; the unsharpened proposal when the time ran out.
    /// Evidence: 0x1005c43f8 + resume 0x1005c449c (withTimeout <Proposal> around closure
    /// #1 0x1005c4714 -> sharpened(_:in:) 0x1005ba6d0, self and the proposal captured),
    /// (2) 0x1005c45f4 releases the error, (3) 0x1005c4668 returns the answer, (4)
    /// 0x1005c46c0 returns a copy of the proposal.
    public func sharpened(_ proposal: Proposal, in folder: URL, within seconds: Double) async -> Proposal {
        (try? await withTimeout(seconds: seconds) { await sharpened(proposal, in: folder) }) ?? proposal
    }

    /// What your rules say about a proposal, once it is made.
    func following(rulesFor proposal: Proposal, in folder: URL) -> Proposal {
        var changed = proposal
        let facts = FileInspector.facts(for: proposal.original)
        let folderName = folder.lastPathComponent
        for rule in settings.rules where rule.isOn {
            guard rule.fits(name: facts.name, about: changed.summary, category: changed.category,
                            fileExtension: facts.fileExtension, folderName: folderName) else { continue }
            changed = rule.apply(to: changed, in: folder)
        }
        return changed
    }

    /// The proposal for a file that came back with nothing: the rules' own
    /// reading, kept as it is. Evidence: Tidier.waiting(_:in:) 0x1005bd938
    /// (872 bytes) — it does NOT go through `build`:
    /// - `FileInspector.facts(for: url)` (0x1005bda58); `category =
    ///   Classifier.fixedCategory(facts) ?? Classifier.fallbackCategory(facts,
    ///   nil)` (0x1005bda60, tag 0x16 = `.none` at 0x1005bda6c, a `.none`
    ///   FileContent? stored first at 0x1005bda98, `fallbackCategory`
    ///   0x1005bdaa0) — the same two calls as `duplicate`.
    /// - `settings` is copied off self (48 bytes, 0x1005bdad0-0x1005bdadc);
    ///   `if settings.sortIntoFolders, let name = settings.folderName(for:
    ///   category)` (`tbz w20, #0` 0x1005bdae8, `TidySettings.folderName(for:)`
    ///   0x1005bdaf4, `cbz x1` 0x1005bdaf8) then `folder.appendingPathComponent(name,
    ///   isDirectory: true)` (0x1005bdb0c) — otherwise nil; the optional is
    ///   finished with `storeEnumTagSinglePayload` `.some` (0x1005bdb34) / `.none`
    ///   (0x1005bdb3c) after the copy through the URL VWT (0x1005bdb2c).
    /// - `Proposal(original: url, newName: facts.name, destinationFolder: …,
    ///   category: category, summary: category.label, source: .unchanged, …)`:
    ///   `facts.name` = the FileFacts +0x14 entry (0x1005bdac0, stored at +0x14
    ///   0x1005bdc30), `FileCategory.label` (0x1005bdb5c) stored at +0x20, the
    ///   category tag `strb` at +0x1c (0x1005bdc54), `.unchanged` = tag 2 at +0x24
    ///   (0x1005bdc6c), `sure` false (`strb wzr` 0x1005bdc7c), `why`/`doubts` empty
    ///   (`__swiftEmptyArrayStorage` 0x1005bdb9c-0x1005bdba4), `videoKind` `.none`
    ///   (tag 9, 0x1005bdbb8), `amount`/`rule` nil (`stp xzr, xzr` 0x1005bdbc8),
    ///   `moment` `.none` (0x1005bdbf0), `occasion` nil (0x1005bdbfc).
    func waiting(_ url: URL, in folder: URL) -> Proposal {
        let facts = FileInspector.facts(for: url)
        let category = Classifier.fixedCategory(facts) ?? Classifier.fallbackCategory(facts, nil)
        var place: URL? = nil
        if settings.sortIntoFolders, let name = settings.folderName(for: category) {
            place = folder.appendingPathComponent(name, isDirectory: true)
        }
        SortLog.note("waiting \(facts.name) | \(category) to \(place?.path ?? "-")")
        return Proposal(original: url, newName: facts.name, destinationFolder: place,
                        category: category, summary: category.label,
                        source: .unchanged, sure: false, why: [], doubts: [],
                        sharpens: false, videoKind: nil, amount: nil, rule: nil,
                        moment: nil, occasion: nil)
    }

    /// A copy of another file: the same file, under its own name, in the
    /// Duplicates folder. Evidence: TidyCore.Tidier.duplicate(_:of:in:)
    /// 0x1005c6e38 (872 bytes).
    /// - `FileInspector.facts(for: url)` (0x1005c6f24); `Classifier.fixedCategory(facts)`
    ///   (0x1005c6f2c) — tag 0x16 is `.none` (0x1005c6f34-0x1005c6f3c), then
    ///   `Classifier.fallbackCategory(facts, nil)` (0x1005c6f6c; a `.none`
    ///   FileContent? is stored first at 0x1005c6f5c).
    /// - `newName` is `facts.name` (the FileFacts +0x14 entry 0x1005c6f90, stored
    ///   through the Proposal entry +0x14 at 0x1005c7134); `destinationFolder` is
    ///   `folder.appendingPathComponent("Duplicates", isDirectory: true)` (the
    ///   ten-byte small string 0x1005c6fa4-0x1005c6fbc, call 0x1005c6fc4), taken
    ///   into the +0x18 entry at 0x1005c7150.
    /// - `summary` is `"Same as “\(other.lastPathComponent)”"` — the
    ///   interpolation's reserve `grow(0x10)` 0x1005c7000, the literal
    ///   "Same as “" 0x1005c700c-0x1005c7028, `other.lastPathComponent` 0x1005c7030
    ///   with `append` 0x1005c703c, the literal "”" 0x1005c7048-0x1005c7054 — stored
    ///   through the +0x20 entry (0x1005c716c).
    /// - `source` is `.unchanged` (tag 2, 0x1005c7178), `sure` true (0x1005c708c),
    ///   `why` and `doubts` empty (0x1005c709c / 0x1005c70b8), and the rest
    ///   false or nil (videoKind tag 9 0x1005c70cc, Moment? `.none` 0x1005c7104,
    ///   rule/occasion nil 0x1005c70dc/0x1005c7110, amount nil 0x1005c717c,
    ///   sharpens false 0x1005c717c). No "Copy of" anywhere in the binary.
    public func duplicate(_ url: URL, of other: URL, in folder: URL) -> Proposal {
        let facts = FileInspector.facts(for: url)
        let category = Classifier.fixedCategory(facts) ?? Classifier.fallbackCategory(facts, nil)
        return Proposal(original: url, newName: facts.name,
                         destinationFolder: folder.appendingPathComponent("Duplicates", isDirectory: true),
                         category: category, summary: "Same as “\(other.lastPathComponent)”",
                         source: .unchanged, sure: true, why: [], doubts: [])
    }

    /// The proposal to make from what a file is, what it said and what the
    /// model answered — the sorter's core (19 808 B). Decoded in three slices
    /// (reports with per-statement address tables under analysis/decode-notes/
    /// Tidier.build.slice-{A,B,C}.md); addresses below cite them:
    /// - A (0x1005bdf78–0x1005bf774): `fixedCategory` 0x1005be6e4, `judge`
    ///   0x1005be6f8, the trace note "rules: …" 0x1005be700-0x1005be7c8, `wantsName`
    ///   0x1005be7ec, `Lessons.kind` 0x1005be7f4 (kept when the kind is fixed, else
    ///   only when it agrees with `known` or the `PaperKinds` autoclosure
    ///   0x1005c4ba0: certainty `.certain`, same kind, probability ≥ 0.9), `known`
    ///   only when the kind is not fixed 0x1005be92c-0x1005be970, `formatKind`/
    ///   `formatSubject` 0x1005be978-0x1005be99c, `alternate`/`format` 0x1005be9ac-
    ///   0x1005bea6c, the `plainlyHeaded` chain 0x1005bea70-0x1005bf2a4 (every
    ///   `known == nil` is the inlined `Optional.==` on a materialised nil), `open`
    ///   0x1005bed00-0x1005befac, `weigh` 0x1005befec, the invoice/receipt
    ///   refinement 0x1005bf000-0x1005bf384, `theme` 0x1005bf398, `videoKind`
    ///   0x1005bf3d0-0x1005bf674, the `rename` gate 0x1005bf46c.
    /// - B (0x1005bf778–0x1005c0f74): the description from `known` (date = `k.date ??
    ///   TextClues.firstDate(in: content.text)`) 0x1005bf748-0x1005bf95c, "Password-
    ///   protected PDF" 0x1005bf4b0-0x1005bf5e0, `BasicNamer.describe` + `category`
    ///   0x1005bf7c4-0x1005bf828, the name path `withoutRecipient(spelledAsPrinted(
    ///   judged.title, withSender))` 0x1005bff1c-0x1005bff74, `NamePicker.best`
    ///   0x1005c0400-0x1005c04e0 (a changed name takes the picker's description with
    ///   `printedSum` as its amount, 0x1005c1b4c-0x1005c1cdc), `printedDate`
    ///   0x1005c04e0, FLORIST_PICKER 0x1005c04fc, `FileDescription(title: shorten(
    ///   name), …)` 0x1005c05fc-0x1005c079c, the shared tail: `theme` 0x1005bf970,
    ///   `moment(facts, content)?.taken` 0x1005bf9dc, the quarantine test 0x1005bfe60,
    ///   the amount ladder 0x1005bfff0-0x1005c0170, `TitleBlock.completed` /
    ///   `NameDetails.completed` with their trace notes 0x1005c0174-0x1005c0cb8,
    ///   `NamePatterns.apply` / `ScreenApps.name` / `Versions.marked` 0x1005c0ccc,
    ///   `NameBuilder.fileName ?? facts.name` 0x1005c0e18, `Lessons.place` 0x1005c0ed4.
    /// - C (0x1005c0f78–0x1005c2cd4): `place` 0x1005c0f18-0x1005c1014, `summary`
    ///   0x1005c1018, `source` 0x1005c1070, `amount` 0x1005c1104, the `Proposal`
    ///   built in place 0x1005c1138-0x1005c12e4, "you keep these in …" 0x1005c12e8,
    ///   `settledOK` 0x1005c13bc, `sure` 0x1005c152c, the name ladder
    ///   0x1005c1570-0x1005c1d70 (FLORIST_NO_LADDER 0x1005c1a94, `weakName`
    ///   0x1005c2330, the PictureTitle rungs 0x1005c1c44-0x1005c2c10), the signals
    ///   0x1005c1d80-0x1005c1e28, the confidence gate 0x1005c1e34-0x1005c2318,
    ///   `doubts` 0x1005c1f68-0x1005c1fc8, the "Files like this one…" insert
    ///   0x1005c2024, return 0x1005c2068.
    func build(_ facts: FileFacts, _ content: FileContent,
               judged: Judgement?, folder: URL) -> Proposal {
        // ---- slice A ----
        let fixed = Classifier.fixedCategory(facts)
        let reading = Classifier.judge(facts, content)
        Self.trace?.note("rules: \(reading.category.rawValue) \(reading.certainty)")
        let rename = wantsName(facts)
        var lesson = lessons.kind(for: facts, content)
        var lessonAgrees = true
        if let taught = lesson, Classifier.fixedCategory(facts) == nil {
            let other = Self.known(facts, content)?.category ?? { () -> FileCategory? in
                guard reading.certainty == .certain else { return nil }
                guard let (kind, probability) = PaperKinds.kind(of: content.text) else { return nil }
                guard kind == reading.category, probability >= 0.9 else { return nil }
                return reading.category
            }()
            if taught.category != other { lesson = nil; lessonAgrees = false }
        }
        let known: KnownDocuments.Known? = fixed == nil ? Self.known(facts, content) : nil
        let formatKind = Classifier.formatKind(facts)
        let subject = reading.category == .document && Classifier.formatSubject(facts, content)
        var alternate = reading.category
        if formatKind == .graphic, [.invoice, .receipt].contains(reading.category), Letterhead.kindHeading(content) == nil {
            alternate = .graphic
        }
        let format: FileCategory? = reading.certainty == .certain && !subject ? alternate : formatKind
        let plainlyHeaded = fixed == nil && known == nil && Classifier.plainlyHeaded(facts, content)
        let plainOther: FileCategory? = plainlyHeaded ? .document : nil
        var candidate: FileCategory? = nil
        if let taught = lesson {
            candidate = taught.category
        } else if fixed != nil {
            candidate = fixed
        } else if plainlyHeaded {
            candidate = known?.category ?? .document
        } else {
            // OPEN (slice A, OPEN-6): the binary carries the chain's nil (tag
            // 0x16) into the non-optional FileDescription.category when no
            // lesson, fixed kind, plain heading or known document applies and
            // `weigh` has nothing to say (it only runs while `open`); the
            // original still files a certain reading — the practice folder's
            // Amazon Web Services invoice lands in Finance, the lease in
            // Documents (run 52878299287) — so the reading's own kind stands in.
            candidate = format ?? judged?.category ?? reading.category
        }
        let open = fixed == nil && lesson == nil && known == nil && !plainlyHeaded && format == nil
        let weighed = Self.weigh(facts, content, reading: reading, judged: judged?.category, open: open)
        SortLog.note("judge \(facts.name): reading=\(reading.category) \(reading.certainty) format=\(format.map { "\($0)" } ?? "-") kind=\(formatKind.map { "\($0)" } ?? "-") known=\(known != nil) headed=\(plainlyHeaded) open=\(open) -> weighed=\(weighed.category.map { "\($0)" } ?? "-") candidate=\(candidate)")
        candidate = weighed.category ?? candidate
        if let model = judged?.category, let weighedKind = weighed.category, model == weighedKind,
           [.invoice, .receipt].contains(weighedKind), fixed == nil, lesson == nil, known == nil,
           !plainlyHeaded, !(reading.certainty == .certain && weighedKind == reading.category),
           !Self.billLike(content) {
            candidate = reading.category
        }
        var theme = judged?.theme ?? content.theme
        var videoKind: VideoKind? = nil
        if fixed == .video {
            let (kind, certain) = VideoReader.kind(name: facts.baseName, origins: facts.origins,
                                                   content: content, screenCapture: facts.isScreenshot)
            videoKind = kind
            if !certain, let modelKind = judged?.videoKind, modelKind != .other { videoKind = modelKind }
        }
        // OPEN: the binary stores the candidate byte (0x16 when nil) straight into
        // the non-optional `FileDescription.category` with no select and no trap
        // (slice A OPEN 6); `.other` is the safe reading.
        let category = candidate ?? .other

        // ---- the description (slices A, B and the C island 0x1005c1b4c) ----
        var description: FileDescription? = nil
        var doubt: String? = nil
        var pickerChangedName = false
        if rename {
            if let k = known {
                let date: Date? = k.undated ? nil : (k.date ?? TextClues.firstDate(in: content.text))
                description = FileDescription(title: k.title, date: date, amount: k.amount, category: category,
                                              summary: category.label, undated: k.undated, settled: false, theme: nil)
            } else if content.locked == true {
                description = FileDescription(title: "Password-protected PDF", date: nil, amount: nil, category: category,
                                              summary: "Locked with a password", undated: false, settled: false, theme: nil)
            } else if judged == nil || judged?.title == nil {
                description = BasicNamer.describe(facts, content)
                description?.category = category
            } else {
                let title = judged!.title!
                var described: FileDescription? = nil
                let sent = Letterhead.withSender(title, content, category: category)
                if let type = facts.type, type.conforms(to: .image), content.paper == true {
                    // the picture rungs (slice C 0x1005c1c44-0x1005c2c10, entered from
                    // slice A 0x1005bf73c): only when the category is not a finance kind
                    // (0x1005c1958-0x1005c19ac); the doubt they raise is noted
                    if ![.invoice, .receipt, .bankStatement, .taxDocument].contains(category) {
                        doubt = Self.pictureDoubt(title, judged: judged, content: content)
                        if let doubt { Self.trace?.note("picture not sure: \(doubt)") }
                    }
                } else {
                    described = fixed == nil ? BasicNamer.describe(facts, content) : nil
                }
                let named = Letterhead.withoutRecipient(Letterhead.spelledAsPrinted(title, sent), content)
                if let d = described {
                    let picked = NamePicker.best(model: named, rules: d.title, content: content, category: category)
                    if picked == d.title, d.title != named {
                        pickerChangedName = true
                        description = d
                        description?.category = category
                        if let sum = Self.printedSum(judged?.amount, content.text) { description?.amount = sum }
                    }
                }
                if !pickerChangedName {
                    let date = Self.printedDate(judged?.date, content, category: category)
                    let picker = ProcessInfo.processInfo.environment["FLORIST_PICKER"] == "1"
                    description = FileDescription(
                        title: BasicNamer.shorten(named), date: date,
                        amount: picker ? judged?.amount : Self.printedSum(judged?.amount, content.text),
                        category: category, summary: judged?.summary ?? "", undated: false, settled: false, theme: nil)
                }
            }
        }

        // ---- slice B: the shared tail every description path rejoins (0x1005bf970) ----
        if judged != nil, let p = description { theme = p.theme ?? theme }
        if fixed == .video || [.photo, .graphic, .video].contains(category),
           let taken = Self.moment(facts, content)?.taken {
            description?.date = taken
        } else if fixed == .video || [.photo, .video].contains(category),
                  NameBuilder.dateInName(facts.baseName) == nil, facts.origins.isEmpty {
            let path = facts.url.path
            let quarantined = path.withCString { getxattr($0, "com.apple.quarantine", nil, 0, 0, 0) >= 0 }
            if !quarantined { description?.undated = true }
        }
        if category.carriesAmount, let code = content.codes?.lazy.compactMap(\.writtenAmount).first {
            description?.amount = code
        }
        if category.carriesAmount, description?.amount == nil {
            description?.amount = TextClues.totalAmount(in: content.text)
        }
        if category.carriesAmount, judged != nil {
            description?.amount = nil
        }
        if known == nil, let p = description {
            let t = TitleBlock.completed(p.title, facts, content, category: category)
            if t != p.title {
                Self.trace?.note("title block: \(t) (was \(p.title))")
                description?.title = BasicNamer.shorten(t)
            }
        }
        if known == nil || category == .photo, let p = description {
            let d = NameDetails.completed(p.title, facts, content, category: category)
            if d != p.title {
                Self.trace?.note("name detail: \(d) (was \(p.title))")
                description?.title = d
            }
        }
        if let p = description {
            var n = NamePatterns.apply(p.title, category: category, text: content.text)
            if category == .screenshot || facts.isScreenshot,
               let app = ScreenApps.name(for: content.text, title: n) {
                n = app
            }
            description?.title = Versions.marked(n, baseName: facts.baseName)
        }
        let fileName = description.flatMap { NameBuilder.fileName(for: $0, facts: facts, settings: settings) } ?? facts.name
        let placed = settings.sortIntoFolders ? lessons.place(for: facts, content, category: category) : nil
        var fromLesson: URL? = nil
        if let placed { fromLesson = folder.appendingPathComponent(placed.folder, isDirectory: true) }

        // ---- slice C ----
        let place = fromLesson ?? destination(for: category, in: folder, theme: theme, kind: videoKind)
        var summary = category.label
        if let judged, !judged.summary.isEmpty { summary = judged.summary }
        var source: Proposal.Source = .unchanged
        if let judged, judged.heard != true, !(judged.title == nil && rename) {
            source = .appleIntelligence
        } else if fileName != facts.name {
            source = .basicRules
        }
        var proposal = Proposal(original: facts.url, newName: fileName, destinationFolder: place,
                                category: category, summary: summary, source: source, sure: false,
                                why: Self.reasons(facts, content, judged: judged, taught: lesson?.because),
                                doubts: [], sharpens: false, videoKind: videoKind, amount: description?.amount,
                                rule: nil, moment: Self.moment(facts, content), occasion: nil)
        if let placed {
            proposal.why.insert(Reason(kind: .learned, text: "you keep these in \(placed.folder)"), at: 0)
        }
        let settledOK = !(fixed == nil && lesson == nil) || (known == nil
            ? (reading.certainty != .weak || (description?.settled ?? false))
            : true)
        var sure = (weighed.doubt ? false : lessonAgrees) && settledOK
        if lesson == nil, content.locked == true { sure = false }
        var renamed = false
        // the name ladder (slice C 0x1005c15e0-0x1005c1d70): with no lesson and no
        // model category, a name that differs from the file's is doubted through
        // `weakName` unless the text prints a date on the description's day —
        // switched off by FLORIST_NO_LADDER=1 (0x1005c1a94-0x1005c1b40)
        if lesson == nil, judged?.category == nil, known == nil, fileName != facts.name, let d = description {
            let sameDay = d.date.map { date in
                TextClues.dates(in: content.text, now: .now, first: false)
                    .contains(where: { Calendar.current.isDate($0, inSameDayAs: date) })
            } ?? false
            if !sameDay, ProcessInfo.processInfo.environment["FLORIST_NO_LADDER"] != "1" {
                doubt = Self.weakName(d, category: category, facts: facts, content: content)
                if let doubt { Self.trace?.note("name not sure: \(doubt)") }
            }
        }
        if doubt != nil, lesson == nil, fileName != facts.name {
            sure = false
            renamed = true
        }
        var signals: [String: Double] = [:]
        autoreleasepool {
            signals = Confidence.signals(Confidence.Inputs(
                facts: facts, content: content, category: category, reading: reading, judged: judged,
                known: known != nil, headed: plainlyHeaded, formatKind: formatKind != nil,
                pickedRules: lesson == nil, description: description, newName: fileName,
                evidenceDoubt: plainOther == nil, nameDoubt: format != nil))
            Self.trace?.keepSignals(signals)
        }
        let modelOn = self.modelOn
        if sure {
            // a sure answer waits only when nothing placed or named it and the
            // confidence model is there (0x1005c1e34-0x1005c1e5c); rules-only runs
            // return silently (0x1005c1e90 `cmp w24, #1` with w24 = !modelOn)
            guard lesson == nil, judged?.category == nil, placed == nil, Confidence.isOn else { return proposal }
            let rulesOnly = !modelOn
            if modelOn, let chance = Confidence.chance(signals, rulesOnly: rulesOnly),
               let cut = modelOn ? Confidence.cut : (Confidence.rulesModel != nil ? Confidence.rulesCut : nil),
               cut > chance {
                proposal.sure = false
                Self.trace?.note("confidence\(modelOn ? "" : " (rules only)"): \(String(format: "%.2f", chance)) below \(cut)")
            }
        }
        proposal.sure = sure
        let lessonDoubt = lessonAgrees ? nil : lessons.kind(for: facts, content)
        proposal.doubts = Self.doubts(facts, content, reading: reading, judged: judged?.category, lessonDoubt: lessonDoubt)
        if sure && !renamed {
            proposal.doubts.insert("Files like this one are often named or filed wrongly, so it waits for you to check.", at: 0)
        }
        SortLog.note("build \(facts.name) -> \(fileName) | \(category) to \(place?.path ?? "-") sure=\(sure) sharpens=\(proposal.sharpens) scanned=\(content.scanned) judged=\(judged != nil) letters=\(content.text.count) | " + proposal.why.map(\.text).joined(separator: "; "))
        SortLog.note("   text: " + SortLog.brief(content.text, to: 240))
        return proposal
    }

    /// The picture rungs of the name ladder: what the model called the picture,
    /// checked against its own description and the words written on it. Evidence:
    /// slice C 0x1005c1c44-0x1005c2c10 — `PictureTitle.sharpened(whatItIs, summary:
    /// judged.summary, content)` (0x1005c1c94; no `whatItIs` → nil 0x1005c2460),
    /// the trace "picture kind: … (the model said …)" when it differs (0x1005c264c),
    /// `PictureTitle.forModel(title:whatItIs:whichOne:summary:content:)` (0x1005c274c)
    /// with the trace "picture name: … (what: …, which: …)" (0x1005c27a4), the
    /// credit-word filter (closure #4: trims, drops "©"/"@"/"(c)" and the credit
    /// regex 0x1006cf8b0) joined with " " (0x1005c28bc-0x1005c295c), the split on
    /// non-letters (closure #5 `{ !$0.isLetter }`, 0x1005c2970) and `contains { count
    /// > 1 }` (0x1005c2988-0x1005c29bc); then `agrees` / `seen` (0x1005c2a30-
    /// 0x1005c2a74) → "Apple Intelligence called it “\(sharpened)”, but its own
    /// description doesn't say so." (0x1006d9970 + 0x1006d99a0), else `PictureTitle.
    /// printed(title, in: content)` (0x1005c2a90) → "Its name is only the words
    /// written on it; what it is wasn't clear." (0x1006d9920) / "Nothing else in it
    /// bears out Apple Intelligence's name for it." (0x1006d98c0).
    private static func pictureDoubt(_ title: String, judged: Judgement?, content: FileContent) -> String? {
        guard let whatItIs = judged?.whatItIs else { return nil }
        let summary = judged?.summary ?? ""
        let sharpened = PictureTitle.sharpened(whatItIs, summary: summary, content: content)
        if sharpened != whatItIs {
            Self.trace?.note("picture kind: \(sharpened) (the model said \(whatItIs))")
        }
        let model = PictureTitle.forModel(title: title, whatItIs: sharpened, whichOne: judged?.whichOne ?? "",
                                         summary: summary, content: content)
        if let model { Self.trace?.note("picture name: \(model) (what: \(sharpened), which: \(judged?.whichOne ?? ""))") }
        let clean = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)
            .filter { piece in
                let word = String(piece).trimmingCharacters(in: .whitespaces)
                if word.hasPrefix("©") || word.hasPrefix("@") { return false }
                let lowered = word.lowercased()
                if lowered.hasPrefix("(c)") { return false }
                return lowered.range(of: #"^(photo|photos|shot|image|picture)\s+by\b|\b(photography|studio|pictures)\b.*\b(19|20)\d{2}\b|\bnot for sale\b|\bwatermark\b"#,
                                     options: [.regularExpression, .caseInsensitive], locale: nil) == nil
            }
            .joined(separator: " ")
        let words = clean.split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter })
        guard words.contains(where: { $0.count > 1 }) else { return nil }
        if model != nil, sharpened == whatItIs {
            if !PictureTitle.agrees(sharpened, summary: summary), !PictureTitle.seen(sharpened, in: content) {
                return "Apple Intelligence called it “\(sharpened)”, but its own description doesn't say so."
            }
            return nil
        }
        return PictureTitle.printed(title, in: content) != nil
            ? "Its name is only the words written on it; what it is wasn't clear."
            : "Nothing else in it bears out Apple Intelligence's name for it."
    }

    // MARK: - Where files go

    /// The folder a kind goes into, or nil to leave it at the top level.
    /// Evidence: TidyCore.Tidier.destination(for:in:theme:kind:) 0x1005c5048 (512 B).
    /// - `settings` copied from self (0x1005c50b4-0x1005c50c0); `sortIntoFolders`
    ///   (the +0x27 byte) clear → nil (0x1005c50c8); `TidySettings.folderName(for:)`
    ///   (0x1005c50d4) nil → nil (0x1005c50d8) — a custom folder is required, there
    ///   is no `FileCategory.folderName` fallback; else `folder.appendingPathComponent(
    ///   custom, isDirectory: true)` (0x1005c50ec) into [x22].
    /// - `category == .video` (0x13, 0x1005c50f8): `kind` in {nil(9), .camera(0),
    ///   .other(8)} — one mask `1 << kind & 0x301` (0x1005c5110-0x1005c5120) — skips
    ///   to the theme test; otherwise `VideoKind.folderName` (0x1005c51dc), nil →
    ///   theme test, some → `appendingPathComponent` on the base (0x1005c51f4) and
    ///   return `.some` (0x1005c5204) — kinds named by the getter never get a theme.
    /// - theme test: `sortByTheme` (+0x2c byte) and on the video path `theme ∉ {nil,
    ///   .text}` (`(theme & ~1) == 0xa`, 0x1005c512c-0x1005c5138), on every other
    ///   path `theme != nil` and `category ∈ {.photo 0xb, .graphic 0xc}` (0x1005c5190-
    ///   0x1005c51a8) → `Theme.folderName` (0x1005c51b0), `appendingPathComponent`
    ///   (0x1005c51f4) and return `.some`.
    /// - back on the video path with kind `.camera` (0x1005c513c: zero tag only):
    ///   `VideoKind.folderName(kind)` (0x1005c5148) some → append, nil → the base;
    ///   `.other`/nil → the base (0x1005c51c0 `assignWithCopy`, `.some` 0x1005c5210).
    public func destination(for category: FileCategory, in folder: URL,
                            theme: Theme?, kind: VideoKind?) -> URL? {
        guard settings.sortIntoFolders, let custom = settings.folderName(for: category) else { return nil }
        var place = folder.appendingPathComponent(custom, isDirectory: true)
        if category == .video, let kind, kind != .camera, kind != .other, let named = kind.folderName {
            return place.appendingPathComponent(named, isDirectory: true)
        }
        if settings.sortByTheme, let theme, category == .photo || category == .graphic || (category == .video && theme != .text) {
            return place.appendingPathComponent(theme.folderName, isDirectory: true)
        }
        if category == .video, kind == .camera, let named = kind?.folderName {
            place = place.appendingPathComponent(named, isDirectory: true)
        }
        return place
    }

    // MARK: - Judgements

    /// What a recording's own words say it is, when they can be heard.
    /// Evidence: Tidier.spokenTitle 0x1005bdcfc (636 B): `Classifier.fixedCategory(facts) == .video`
    /// (tag 0x13, 0x1005bdd6c), `!content.spoken.isEmpty` (FileContent field 23's count, the
    /// inlined read at 0x1005bdd80), `VideoReader.kind(name: facts.baseName, origins:
    /// facts.origins, content: content, screenCapture: facts.isScreenshot).kind == .meeting`
    /// (tag 2, 0x1005bddb8-0x1005bddc4), `SpokenTitle.title(in: content.said)` (0x1005bddd0; nil →
    /// nil); the line "A meeting or talk: \(title)." (0x1006d97d0, the "." appended 0x1005bde60);
    /// Judgement(category: nil, title: line, date: nil, amount: nil, summary: line, theme: nil,
    /// videoKind: .meeting, saw: false, heard: true, whatItIs: nil, whichOne: nil).
    func spokenTitle(_ facts: FileFacts, _ content: FileContent) -> Judgement? {
        guard Classifier.fixedCategory(facts) == .video, !content.spoken.isEmpty,
              VideoReader.kind(name: facts.baseName, origins: facts.origins, content: content,
                               screenCapture: facts.isScreenshot).kind == .meeting,
              let title = SpokenTitle.title(in: content.said) else { return nil }
        let line = "A meeting or talk: \(title)."
        return Judgement(category: nil, title: line, date: nil, amount: nil, summary: line, theme: nil,
                         videoKind: .meeting, saw: false, heard: true, whatItIs: nil, whichOne: nil)
    }

    /// Whether a file deserves a second, closer reading before it is placed.
    /// Evidence: Tidier.wantsCloserLook 0x1005c2cd8 (2548 B) —
    /// - `content.wordsMissed == true` → true (FileContent field 20, 0x1005c2d08);
    /// - an audio or movie type with nothing heard whose soundscape is mostly speech
    ///   (`conforms(to: .audio)` 0x1005c2dac / `.movie` 0x1005c2df0, field 24 `heard`, the
    ///   `sounds` nil word at +0x18 and `speech > 0.03`, 0x1005c2e28-0x1005c2e54) → true;
    /// - `known(facts, content) == nil` (the inlined `Optional.==` on `(Known?, Known?)`,
    ///   0x1005c2ebc-0x1005c305c), `[.ebook, .archive].contains(Classifier.fixedCategory(facts))`
    ///   false (the static array 0x100749ea8, 0x1005c31a0), `content.locked != true` (field 15),
    ///   `modelReady`, `!content.isEmpty || canLook(at: facts)` (0x1005c31d4-0x1005c31e8) and
    ///   `!settledWithoutModel(facts, content)` — otherwise false;
    /// - settings bytes 0x00 / 0x28 / 0x27 / 0x2c = renameFiles / onlyUnclearNames /
    ///   sortIntoFolders / sortByTheme: when the name is to come from the file (`renameFiles`,
    ///   and `!onlyUnclearNames || isScreenshot || NameQuality.isUnclear(baseName)`,
    ///   0x1005c3244-0x1005c3274 / 0x1005c3444-0x1005c3468), a picture settled by its own
    ///   writing returns false with the trace note "settled by its own writing: no model"
    ///   (0x1006d97d0) unless FLORIST_ASK_SETTLED is "1" (0x1006d97b0, 0x1005c3284-0x1005c3418);
    ///   otherwise true;
    /// - a video: `!VideoReader.kind(...).certain` (bit 8 of the pair, 0x1005c34a8); no fixed
    ///   category and an image type (or none): `Classifier.judge(facts, content).certainty != .certain`
    ///   (0x1005c3660, `tst w0, #0xfe00`); an image under sortByTheme and sortIntoFolders:
    ///   `Theme.of(...) == nil` and macOS 27 and `SystemLanguageModel.default.capabilities
    ///   .contains(.vision)` (0x1005c3534-0x1005c3650); any other category: false.
    func wantsCloserLook(_ facts: FileFacts, _ content: FileContent) -> Bool {
        if content.wordsMissed == true { return true }
        if let type = facts.type, type.conforms(to: .audio) || type.conforms(to: .movie),
           !content.heard, let sounds = content.sounds, sounds.speech > 0.03 { return true }
        guard Self.known(facts, content) == nil,
              ![FileCategory.ebook, .archive].contains(Classifier.fixedCategory(facts)),
              content.locked != true, modelReady,
              !content.isEmpty || canLook(at: facts),
              !Self.settledWithoutModel(facts, content) else { return false }
        if settings.renameFiles,
           !settings.onlyUnclearNames || facts.isScreenshot || NameQuality.isUnclear(facts.baseName) {
            if Self.settledPicture(facts, content), ProcessInfo.processInfo.environment["FLORIST_ASK_SETTLED"] != "1" {
                Self.trace?.note("settled by its own writing: no model")
                return false
            }
            return true
        }
        switch Classifier.fixedCategory(facts) {
        case .video:
            return !VideoReader.kind(name: facts.baseName, origins: facts.origins, content: content,
                                     screenCapture: facts.isScreenshot).certain
        case nil:
            if facts.type == nil || facts.type!.conforms(to: .image) {
                return Classifier.judge(facts, content).certainty != .certain
            }
            guard settings.sortByTheme, settings.sortIntoFolders,
                  Theme.of(labels: content.imageLabels, text: content.text, faces: content.faceCount,
                           largestFace: content.largestFace) == nil else { return false }
            return visionCapable()
        default:
            return false
        }
    }

    /// Whether an image can be looked at again: a recorded replay decides by its answer,
    /// otherwise macOS 27 and the system model's vision capability.
    /// Evidence: Tidier.canLook(at:) 0x1005cc690 (624 B): `facts.type` nil (tag 1) or not an
    /// image → false (0x1005cc8c0); `$replay` read (0x1005cc75c, the TaskLocal get 0x1005cc7c0)
    /// — `replay.answer == nil` is the answer (tag 1, `cset ne`, 0x1005cc7b0); no replay:
    /// `_stdlib_isOSVersionAtLeast(27, 0, 0)` and `SystemLanguageModel.default.capabilities.contains(.vision)`.
    func canLook(at facts: FileFacts) -> Bool {
        guard let type = facts.type, type.conforms(to: .image) else { return false }
        if let replay = Self.replay { return replay.answer == nil }
        return visionCapable()
    }

    /// Whether the system model can look at pictures: macOS 27 and its vision capability.
    /// Evidence: `_stdlib_isOSVersionAtLeast(27, 0, 0)` (0x1005c3570 in wantsCloserLook,
    /// 0x1005cc7d8 in canLook) then `SystemLanguageModel.default.capabilities.contains(.vision)`
    /// (0x1005c3578-0x1005c3624 / 0x1005cc7e4-0x1005cc8b4). The original was built against an
    /// SDK that declares `capabilities`; the macOS 26 SDK on the CI runner does not (run
    /// 52748900345: "value of type 'SystemLanguageModel' has no member 'capabilities'"), so
    /// the ask is only made where the compiler pairs with an SDK that declares the
    /// symbol (`#if compiler(>=6.4)`, see visionCapable()).
    func visionCapable() -> Bool {
        // The ask needs an SDK that declares `capabilities`. `#if hasSymbol(...)` is
        // the exact condition but the CI's Xcode 26 rejects it (run 52757136266,
        // "invalid conditional compilation expression"), so the gate is the first
        // compiler version that could ship such an SDK: the CI's Swift 6.3.3 takes
        // the `false` path here (`compiler(>=6.3)` would be true there and compile
        // the macOS 27 API against the macOS 26 SDK — run 52748900345's error), and
        // the Linux gate's 6.4.4 takes it only because its FoundationModels stub
        // declares `capabilities`. OPEN: the SDK condition itself (REMAINING P0).
        #if compiler(>=6.4)
        if #available(macOS 27, *) {
            return SystemLanguageModel.default.capabilities.contains(.vision)
        }
        #endif
        return false
    }

    /// Whether the rules alone settled a page: no fixed category or format, a photographed
    /// (not scanned) paper or no image at all, 60 characters or more, judged certain, the
    /// page kind agreeing at 0.9 or more (never a ticket), and a letterhead with a sender and
    /// a kind heading.
    /// Evidence: Tidier.settledWithoutModel 0x1005ce620 (440 B): `fixedCategory == nil` (tag 0x16)
    /// and `formatKind == nil` (0x1005ce678-0x1005ce698); an image type needs `content.paper == true`
    /// (field 16, 0x1005ce6f8); `text.count >= 60` (0x3c, 0x1005ce714); `Classifier.judge`
    /// with certainty 2 (0x1005ce728); `PaperKinds.kind(of: text)` (0x1005ce740) non-nil, the
    /// judged category not 6 (ticket, 0x1005ce778), `kind.category == judged.category`
    /// (0x1005ce784), `kind.probability >= 0.9` (0x3feccccccccccccd, 0x1005ce79c);
    /// `Letterhead.sender(content)` (0x1005ce7ac) and `Letterhead.kindHeading(content)`
    /// (0x1005ce7c0) both non-nil.
    static func settledWithoutModel(_ facts: FileFacts, _ content: FileContent) -> Bool {
        guard Classifier.fixedCategory(facts) == nil, Classifier.formatKind(facts) == nil else { return false }
        if let type = facts.type, type.conforms(to: .image), content.paper != true { return false }
        guard content.text.count >= 60 else { return false }
        let judged = Classifier.judge(facts, content)
        guard judged.certainty == .certain, let kind = PaperKinds.kind(of: content.text),
              judged.category != .ticket, kind.category == judged.category, kind.probability >= 0.9,
              Letterhead.sender(content) != nil, Letterhead.kindHeading(content) != nil else { return false }
        return true
    }

    /// Whether a photographed, scanned paper's description already says it is settled.
    /// Evidence: Tidier.settledPicture 0x1005ce7d8 (412 B): `facts.type` nil → false, not an image
    /// → false, `content.paper == true` (field 16, 0x1005ce8cc) and `content.scanned == true`
    /// (field 12, 0x1005ce8d8) required; `BasicNamer.describe(facts, content)` (0x1005ce8ec)
    /// nil → false; the FileDescription field at +6 (0x1005ce954), `settled`, is returned.
    static func settledPicture(_ facts: FileFacts, _ content: FileContent) -> Bool {
        guard let type = facts.type, type.conforms(to: .image), content.paper == true,
              content.scanned == true else { return false }
        guard let described = BasicNamer.describe(facts, content) else { return false }
        return described.settled
    }

    /// Whether a file's own name is unclear and needs a new one.
    /// Evidence: TidyCore.Tidier.wantsName(_:) 0x1005bd364 (100 B): `renameFiles`
    /// (the first settings byte, 0x1005bd370) clear → false; `onlyUnclearNames`
    /// (the +0x28 byte, 0x1005bd378) clear → true (0x1005bd398); otherwise
    /// `facts.isScreenshot` (the 10th FileFacts field, entry +0x34, 0x1005bd38c)
    /// set → true, clear → tail call `NameQuality.isUnclear(facts.baseName)` (the
    /// +0x18 entry, 0x1005bd3b0, specialization 0x1005252d0). No word list of
    /// its own — the "vague name" words live in NameQuality.
    func wantsName(_ facts: FileFacts) -> Bool {
        guard settings.renameFiles else { return false }
        if settings.onlyUnclearNames, !facts.isScreenshot {
            return NameQuality.isUnclear(facts.baseName)
        }
        return true
    }

    /// Whether the rules' reading of a file disagrees with what the model
    /// called it — `sharpened` asks this before trusting a judgement.
    /// Evidence: TidyCore.Tidier.wordsDisagree(with:_:_:) 0x1005c36cc (1092 B),
    /// called from the three resume functions of `sharpened` (0x1005bb078,
    /// 0x1005bc204, 0x1005bce24) and nowhere else.
    /// - `getEnumTagSinglePayload` on `judged` (nil → false 0x1005c384c); the
    ///   category tag byte `== 0x16` (`.none`, 0x1005c3854) → false; `heard` (the
    ///   9th field offset entry 0x1005c385c) `== true` → false (`tbnz` 0x1005c3864;
    ///   the field is `Bool?`, its `.none` is 2); `Classifier.fixedCategory(facts)`
    ///   nil → false (0x1005c3874-0x1005c3880). The category tag is kept in
    ///   [x29-0x6c] (0x1005c3868).
    /// - `known(facts, content)` (0x1005c3890 → [x26]) is compared with a nil of
    ///   its own type: the tuple `(lhs, rhs)` of the inlined `Optional.==` is
    ///   built in [x22] (the type instantiation 0x1005c3798 is the mangled
    ///   `(Known?, Known?)` — `Sg_ABt`, the same shape `_mangledTypeName` gives
    ///   `(K?, K?)` on Linux: `Sg_AFt`), `rhs` written `.none` first
    ///   (`storeEnumTagSinglePayload` 0x1005c38a8), `lhs` copied 0x1005c38d0 and
    ///   `rhs` copied into the tuple 0x1005c38e4; `lhs` nil → 0x1005c3904 (both
    ///   temporaries destroyed, falls through to the `.document` test); `lhs`
    ///   non-nil and `rhs` nil (always, nothing else writes it) → 0x1005c3970 →
    ///   `return false` (0x1005c39b0); the `__derived_struct_equals` path
    ///   (0x1005c3a04) is the inlined `l == r` arm, equal → falls through,
    ///   otherwise `tbz` → false. So: a recognized known document is never a
    ///   disagreement. Spelled against `.none` (a `Known?`-typed nil: `== nil`
    ///   would select the `_OptionalNilComparisonType` overload and build no
    ///   tuple); `nil as Known?` compiles identically.
    /// - `judged.category == .document` (tag 9, 0x1005c3a68) and
    /// - `judged.category == .document` (tag 9, 0x1005c3a68) and
    ///   `Classifier.callsItselfPlain(facts, content)` (0x1005c3a80) → false.
    /// - `Classifier.judge(facts, content)` (0x1005c3a90) packs (category,
    ///   certainty) in x0: certainty byte `== 1` (`.likely`, 0x1005c3a9c) else
    ///   false; the same category as the model (0x1005c3aac) → false; the answer
    ///   is `Classifier.fallbackCategory(facts, nil) != category` (0x1005c3ae4,
    ///   `cset ne` 0x1005c3b08).
    static func wordsDisagree(with judged: Judgement?, _ facts: FileFacts, _ content: FileContent) -> Bool {
        guard let judged, judged.category != nil, judged.heard != true,
              Classifier.fixedCategory(facts) != nil else { return false }
        if known(facts, content) != .none { return false }
        if judged.category == .document, Classifier.callsItselfPlain(facts, content) { return false }
        let (category, certainty) = Classifier.judge(facts, content)
        guard certainty == .likely, judged.category != category else { return false }
        return Classifier.fallbackCategory(facts, nil) != category
    }

    // MARK: - Private

    /// Whether a text bears a category out: the money, tax, ticket and identity
    /// words, or a long text for a contract. Evidence: static TidyCore.Tidier.
    /// plausible(_: Swift.String) 0x1005c9010 (1012 B; `<Arg[2] = Dead>`), every
    /// `range(of:options:locale:)` with 0x401 = [.regularExpression, .caseInsensitive]
    /// and `locale: nil` (tag 1): tags 0-3 → the money pattern (83 B, 0x1006d9a30)
    /// and, when that misses, the tax pattern (42 B, 0x1006d9a90) — the result is
    /// the second test (0x1005c913c-0x1005c91a4, `cset ne` 0x1005c93dc); `.contract`
    /// → `split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).count > 19`
    /// (0x1005c9308-0x1005c9334, `cmp x19, #0x13; cset hi`); `.idDocument` → the
    /// identity pattern (96 B, 0x1006d9b40; 0x1005c933c-0x1005c93d8); `.ticket` →
    /// the ticket pattern (131 B, 0x1006d9bb0) and then, inside the match's range,
    /// the multi-language seat words (208 B, non-ASCII flags 0x1000, 0x1006d9c60;
    /// x2/x3 = the first match's bounds 0x1005c92fc); everything else false
    /// (0x1005c93e0).
    static func plausible(_ category: FileCategory, _ text: String) -> Bool {
        switch category {
        case .invoice, .receipt, .bankStatement, .taxDocument:
            if text.range(of: #"([$€£₹¥]|\b(rs|inr|usd|eur)\.?)\s?\d|\d[\d,]*\.\d{2}\b|\b\d{1,3}(,\d{2,3})+\b"#,
                          options: [.regularExpression, .caseInsensitive], locale: nil) != nil {
                return true
            }
            return text.range(of: #"\b(form|itr|pan|tds|gst|assessment year)\b"#,
                              options: [.regularExpression, .caseInsensitive], locale: nil) != nil
        case .contract:
            return text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).count > 19
        case .idDocument:
            return text.range(of: #"\b[A-Z]{5}\d{4}[A-Z]\b|\b\d{4}\s\d{4}\s\d{4}\b|\b[A-Z]{1,3}\d{6,}\b|passport|licen[cs]e|identity"#,
                              options: [.regularExpression, .caseInsensitive], locale: nil) != nil
        case .ticket:
            guard let found = text.range(of: #"\b\d{1,2}[/ .-](\d{1,2}|jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)\w*[/ .-]\d{2,4}\b|\b(pnr|booking|seat|gate|flight|train)\b"#,
                                          options: [.regularExpression, .caseInsensitive], locale: nil) else {
                return false
            }
            return text.range(of: #"(19|20)\d{2}\s*[年년.]\s*\d{1,2}|搭乗|乗車|座席|登机|车票|座位|탑승|승차|좌석|билет|место|bilet|billet|billete|biglietto|bilhete|fahrkarte|bordkarte|tiket|تذكرة|المقعد"#,
                              options: [.regularExpression, .caseInsensitive], range: found, locale: nil) != nil
        default:
            return false
        }
    }

    /// Weighs what a file is when nothing is settled: the reading, a second
    /// opinion (the paper-kind reader, else the page kind) and the model.
    /// Evidence: static TidyCore.Tidier.weigh(_:reading:judged:open:) 0x1005c9404
    /// (3916 B; result packed `category | doubt << 8` 0x1005c9fe4). The full
    /// address table is in analysis/decode-notes/Tidier.helpers-1.md:
    /// `guard open` (0x1005c9484); an image type that is not paper → (nil, false)
    /// (0x1005c948c-0x1005c94ec); the eight weights (0x1005c94f0-0x1005c9514);
    /// `content.pageKind` as a `FileCategory` with `pageKindProbability ?? 0`
    /// (0x1005c951c-0x1005c9580); `shape = PaperKinds.kind(of: content.text)`, else
    /// the page kind when its probability ≥ 0.7 (0x1005c9584-0x1005c95c0); the
    /// trace lines (0x1005c964c-0x1005c9758); a plausible shape with no model
    /// answer decides alone by certainty (0x1005c981c-0x1005ca228: weak ≥ 0.9 →
    /// shape / ≥ 0.7 → shape + doubt; likely → nil when it equals the reading,
    /// else shape at ≥ 0.9 with doubt; certain → doubt at ≥ 0.9); otherwise
    /// `always <= 0 || judged == nil` → (nil, false) (0x1005c9868-0x1005c9884); the
    /// three dictionary updates (0x1005c9898-0x1005c9ab8); `Array(scores).sorted`
    /// with closure #6 0x1005c6020 (value descending, ties by closure #5
    /// 0x1005cec68: judged 0 / the reading 1 / else 2, then rawValue); `top =
    /// ranked.first`, runner-up value or 0, margin = difference (0x1005c9b8c-
    /// 0x1005c9bd0); the trace line (0x1005c9bd8-0x1005ca17c, its "%.2f" is the
    /// second opinion's probability, d9); the answer `(top.key == judged ? nil :
    /// top.key, margin < weights.margin)` (0x1005ca184-0x1005ca1c8).
    static func weigh(_ facts: FileFacts, _ content: FileContent,
                      reading: (category: FileCategory, certainty: Classifier.Certainty),
                      judged: FileCategory?, open: Bool) -> (category: FileCategory?, doubt: Bool) {
        guard open else { return (nil, false) }
        if let type = facts.type, type.conforms(to: .image), content.paper != true {
            return (nil, false)
        }
        let weights = Tidier.Weights.current

        var pageKind: FileCategory? = nil
        var pageProbability: Double = 0
        if let page = content.pageKind, let kind = FileCategory(rawValue: page) {
            pageKind = kind
            pageProbability = content.pageKindProbability ?? 0
        }

        var shape: FileCategory? = nil
        var probability: Double = 0
        if let (paperKind, paperProbability) = PaperKinds.kind(of: content.text) {
            shape = paperKind
            probability = paperProbability
        } else if pageProbability >= 0.7 {
            shape = pageKind
            probability = pageProbability
        }

        if let trace = Self.trace {
            if let shape = shape {
                trace.note("second opinion: \(shape.rawValue) \(String(format: "%.2f", probability))"
                           + (Self.plausible(shape, content.text) ? "" : " (not borne out)"))
            } else {
                trace.note("second opinion: none")
            }
        }

        var second = reading.category
        var secondProbability: Double = 0
        if let shape = shape, Self.plausible(shape, content.text) {
            if judged == nil {
                switch reading.certainty {
                case .weak:
                    if probability >= 0.9 { return (shape, false) }
                    if probability >= 0.7 { return (shape, true) }
                    return (nil, false)
                case .likely:
                    if reading.category == shape { return (nil, false) }
                    return (probability >= 0.9 ? shape : nil, true)
                case .certain:
                    if reading.category == shape { return (nil, false) }
                    return (nil, probability >= 0.9)
                }
            }
            second = shape
            secondProbability = probability
        } else if weights.always <= 0 || judged == nil {
            return (nil, false)
        }

        var scores: [FileCategory: Double] = [:]
        scores[reading.category, default: 0] += reading.certainty == .certain ? weights.certain
                                             : reading.certainty == .likely ? weights.likely : weights.weak
        scores[second, default: 0] += secondProbability >= 0.9 ? weights.s9
                                  : secondProbability >= 0.7 ? weights.s7 : 0
        // every path here has a model answer: the switch above returns, and the
        // branch below returns when `judged` is nil (0x1005c9884) — the binary
        // emits no trap for the unwrap
        scores[judged!, default: 0] += weights.model

        let order: (FileCategory) -> (Int, String) = { category in
            (category == judged ? 0 : category != reading.category ? 2 : 1, category.rawValue)
        }
        let ranked = Array(scores).sorted { lhs, rhs in
            lhs.value != rhs.value ? lhs.value > rhs.value : order(lhs.key) < order(rhs.key)
        }
        guard let top = ranked.first else { return (nil, false) }
        let runnerUp = ranked.count > 1 ? ranked[1].value : 0
        let margin = top.value - runnerUp
        if let trace = Self.trace {
            trace.note("paper model: \(top.key.rawValue) \(String(format: "%.2f", secondProbability)) | votes: \(ranked.map { "\($0.key.rawValue) \($0.value)" }.joined(separator: ", "))| margin \(margin)")
        }
        return (top.key == judged ? nil : top.key, margin < weights.margin)
    }

    /// The model's amount, kept only when the text prints it. Evidence: static
    /// TidyCore.Tidier.printedSum(_:_:) 0x1005ca600 (1264 B; tables in
    /// analysis/decode-notes/Tidier.helpers-3.md): a nil amount → nil; the amount
    /// filtered to digits, "." and "," then `TextClues.amount` (nil → nil); the
    /// pattern `\d[\d.,]*\d|\d` (options 0) over the text, every match through
    /// `TextClues.amount`; a value within 0.005 of the model's → the ORIGINAL
    /// amount string (never the normalised one); a `try?` failure → the amount as is.
    static func printedSum(_ amount: String?, _ text: String) -> String? {
        guard let amount else { return nil }
        let digits = amount.filter { $0.isNumber || $0 == "." || $0 == "," }
        guard let model = TextClues.amount(digits) else { return nil }
        guard let re = try? NSRegularExpression(pattern: #"\d[\d.,]*\d|\d"#, options: []) else { return amount }
        var values: [Double] = []
        for m in re.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let r = Range(m.range, in: text) else { continue }
            if let v = TextClues.amount(String(text[r])) { values.append(v) }
        }
        if values.contains(where: { abs($0 - model) < 0.005 }) { return amount }
        return nil
    }

    /// Whether a text reads like a bill. Evidence: static TidyCore.Tidier.billLike(_:)
    /// 0x1005ca350 (688 B): a "prescription" heading → false (`Letterhead.kindHeading`);
    /// the money pattern (the same 83-byte pattern as `plausible`, options 0x401)
    /// over `content.text` → true; then a second `range(of:)` with the tax
    /// pattern whose result is never tested (its `range:` is the nil just
    /// established — dead, kept because the binary makes the call); the answer is
    /// the bill words (plus four Hindi words) `range(of:)` ≠ nil.
    static func billLike(_ content: FileContent) -> Bool {
        if let heading = Letterhead.kindHeading(content), heading == "prescription" { return false }
        let amount = content.text.range(of: #"([$€£₹¥]|\b(rs|inr|usd|eur)\.?)\s?\d|\d[\d,]*\.\d{2}\b|\b\d{1,3}(,\d{2,3})+\b"#,
                                         options: [.regularExpression, .caseInsensitive], range: nil, locale: nil)
        if amount != nil { return true }
        _ = content.text.range(of: #"\b(form|itr|pan|tds|gst|assessment year)\b"#,
                               options: [.regularExpression, .caseInsensitive], range: amount, locale: nil)
        return content.text.range(of: #"\b(total|subtotal|amount|paid|payment|cash|change|balance|due|bill|invoice|receipt|gst|vat|tax|upi|rs|inr)\b|कुल|राशि|रसीद|बिल"#,
                                   options: [.regularExpression, .caseInsensitive], range: nil, locale: nil) != nil
    }

    /// The lines that explain a proposal: what was read, shown, heard, or taught.
    /// Evidence: static TidyCore.Tidier.reasons(_:judged:taught:) 0x1005caca4
    /// (1332 B; `Reason.Kind` tags heard 0, seen 1, read 2, from 3, record 4,
    /// learned 5; the full address table is in analysis/decode-notes/Tidier.helpers-2.md):
    /// `taught` non-nil → `learned` first (0x1005cacd0 `cbz x4` — an empty string
    /// still yields it); `!content.spoken.isEmpty` (entry +0x6c, 0x1005cad48) →
    /// `heard` = `excerpt(content.said, length: 90)` (0x1005cad58 `w2 = 0x5a`);
    /// `judged.saw` (entry +0x2c == 1) and a non-empty `judged.summary` (entry +0x20)
    /// → `seen` = the summary, otherwise `PictureWords.subject(content.imageLabels)`
    /// (0x1005cae0c) → `seen`; `content.spoken.isEmpty` (0x1005cae50) and
    /// `!content.text.isEmpty` → the first `TextClues.titleLikeLines(in:limit: 25)`
    /// (0x1005caff4) → `read` = `excerpt(line, length: 90)`; `content.camera` (entry
    /// +0x94) → `record` (not gated on spoken or text); the first `facts.origins`
    /// element for which `"/".contains(origin)` is false and `".".contains(origin)`
    /// is true (0x1005caf28/0x1005caf50 — the literal is the receiver, the generic
    /// `StringProtocol` overload) → `from` = `SiteNames.name(ofHost: origin)`, then
    /// stop (0x1005cafac). No fallback reason when nothing matches.
    static func reasons(_ facts: FileFacts, _ content: FileContent,
                        judged: Judgement?, taught: String?) -> [Reason] {
        var why: [Reason] = []
        if let taught {
            why.append(Reason(kind: .learned, text: taught))
        }
        if !content.spoken.isEmpty {
            why.append(Reason(kind: .heard, text: excerpt(content.said, length: 90)))
        }
        if let judged, judged.saw, !judged.summary.isEmpty {
            why.append(Reason(kind: .seen, text: judged.summary))
        } else if let subject = PictureWords.subject(content.imageLabels) {
            why.append(Reason(kind: .seen, text: subject))
        }
        if content.spoken.isEmpty, !content.text.isEmpty {
            if let line = TextClues.titleLikeLines(in: content.text, limit: 25).first {
                why.append(Reason(kind: .read, text: excerpt(line, length: 90)))
            }
        }
        if let camera = content.camera {
            why.append(Reason(kind: .record, text: camera))
        }
        if !facts.origins.isEmpty {
            for origin in facts.origins where !"/".contains(origin) && ".".contains(origin) {
                why.append(Reason(kind: .from, text: SiteNames.name(ofHost: origin)))
                break
            }
        }
        return why
    }

    /// A line cut to `length` characters, stepped back to the last space inside
    /// the cut, with an ellipsis. Evidence: Tidier.excerpt(_:length:) 0x1005caaf0
    /// (436 B): `String.count` 0x1005cab1c, `cmp; b.ge → return s` 0x1005cab2c;
    /// `prefix(length)` 0x1005cab40; a backward walk (`Substring.index(before:)`
    /// 0x1005cab90, `Substring[i]` 0x1005f9e0c, `cmp x0, #0x20` / compare) to the
    /// first space → `head[..<i]` (0x1005cabe4) + "…" (U+2026, 0x1005cac5c,
    /// `String.append` 0x1005cac6c); start reached → `String(head)` + "…"
    /// (0x1005cac28).
    static func excerpt(_ s: String, length: Int) -> String {
        if length >= s.count { return s }
        let head = s.prefix(length)
        if let cut = head.lastIndex(of: " ") { return head[..<cut] + "…" }
        return head + "…"
    }

    /// Words that say only that a file is a file. Evidence: the one-time
    /// initialiser 0x1005c56ac (140 B) — `NamePicker.vague` (static 0x100776090)
    /// `.formUnion` (0x1005c56ec) with the outlined 49-element array at
    /// 0x100749ed0 (elements at 0x100749ef0; `swift_arrayDestroy` count 0x31),
    /// stored at 0x100776200.
    static let vagueNameWords: Set<String> = NamePicker.vague.union([
        "text", "texts", "written", "with", "details", "detail", "personal",
        "financial", "legal", "official", "letter", "page", "pages", "in", "it",
        "a", "an", "the", "of", "and", "own", "person", "persons", "showing",
        "containing", "some", "various", "account", "printed", "handwritten",
        "words", "writing", "content", "contents", "hindi", "korean", "japanese",
        "chinese", "arabic", "german", "french", "spanish", "english", "turkish",
        "italian", "portuguese", "dutch", "russian", "s"
    ])

    /// The doubts that make a sure answer wait. Evidence: static
    /// TidyCore.Tidier.doubts(_:reading:judged:lessonDoubt:) 0x1005cba48 (2140 B):
    /// `content.locked == true` (bit 0 of the `Bool?`, entry +0x4c) → `[]`
    /// (0x1005cbad4; the static empty array 0x100749e78); `onPaper` = type nil or
    /// `conforms(to: .image)` false → true (0x1005cbafc `w22 = 1`), else the
    /// `content.paper` byte (entry +0x50, read only for image types); `onPaper` and
    /// `split(omittingEmptySubsequences: true,
    /// whereSeparator: \.isWhitespace).count < 6` (0x1005cbb7c) → `[]`; the certainty switch (0x1005cbb90 `ands; b.eq`,
    /// 0x1005cbb98 `cmp #1`) appends "Its words don't say much about what it is."
    /// (42 B, 0x1006d9610) / "Its words point to \(label.lowercased())." (19 B,
    /// 0x1006d9700) / "Its words say \(…)." (small, 14 B); `onPaper` and
    /// `PaperKinds.kind(of: content.text)` (0x1005cbcf0) → "The paper-kind reader
    /// leans to \(label.lowercased()) (\(Int((probability * 100).rounded()))%)." (31 B,
    /// 0x1006d96e0, `fmul` 100.0, `frinta`, `fcvtzs`); `judged` non-nil (0x1005cbe3c,
    /// never compared with the reading) → "Apple Intelligence read it as
    /// \(label.lowercased())." (30 B, 0x1006d96c0); `content.pageKind` (entry +0x54)
    /// as a `FileCategory` with `pageKindProbability >= 0.85` (0x1005cbf34,
    /// 0x3feb333333333333) → "It's shaped like an ID card." (28 B, 0x1006d9670) /
    /// "It's shaped like a till receipt." (32 B, 0x1006d9690) / "It looks like
    /// \(label.lowercased())."; `lessonDoubt` → "You said “\(because)”files are
    /// \(category.plural.lowercased()), but this one reads as something else." (the
    /// missing space after `”` is in the bytes: x0 = 0x656c6966209d80e2; "You said “"
    /// 12 B, "”files are " 14 B, the tail 39 B at 0x1006d9640).
    static func doubts(_ facts: FileFacts, _ content: FileContent,
                       reading: (category: FileCategory, certainty: Classifier.Certainty),
                       judged: FileCategory?,
                       lessonDoubt: (category: FileCategory, because: String)?) -> [String] {
        if content.locked == true { return [] }
        let onPaper = facts.type?.conforms(to: .image) != true || content.paper == true
        if onPaper, content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isWhitespace).count < 6 {
            return []
        }
        var doubts: [String] = []
        switch reading.certainty {
        case .weak:
            doubts.append("Its words don't say much about what it is.")
        case .likely:
            doubts.append("Its words point to \(reading.category.label.lowercased()).")
        default:
            doubts.append("Its words say \(reading.category.label.lowercased()).")
        }
        if onPaper, let lean = PaperKinds.kind(of: content.text) {
            doubts.append("The paper-kind reader leans to \(lean.category.label.lowercased()) (\(Int((lean.probability * 100).rounded())))%.")
        }
        if let judged {
            doubts.append("Apple Intelligence read it as \(judged.label.lowercased()).")
        }
        if let pageKind = content.pageKind, let kind = FileCategory(rawValue: pageKind),
           let probability = content.pageKindProbability, probability >= 0.85 {
            switch kind {
            case .idDocument:
                doubts.append("It's shaped like an ID card.")
            case .receipt:
                doubts.append("It's shaped like a till receipt.")
            default:
                doubts.append("It looks like \(kind.label.lowercased()).")
            }
        }
        if let lessonDoubt {
            doubts.append("You said “\(lessonDoubt.because)”files are \(lessonDoubt.category.plural.lowercased()), but this one reads as something else.")
        }
        return doubts
    }

    /// The "ladder" that doubts a name it cannot place — gated in `build` by the
    /// environment FLORIST_NO_LADDER. Evidence: static TidyCore.Tidier.weakName(
    /// _:category:facts:content:) 0x1005cb1d8 (2160 B; `facts` is never read):
    /// `Classifier.plain(about.title)` (0x1005cb248) `.split(separator: " ",
    /// maxSplits: Int.max, omittingEmptySubsequences: true)` (0x1005cb254-68: x2 =
    /// 0x7fffffffffffffff, w3 = 1) `.map(String.init)` (0x1005cb278-0x1005cb2dc);
    /// `held = words.filter { $0.contains { $0.isLetter } }` (loop 0x1005cb368-
    /// 0x1005cb41c, `Character.isLetter` 0x1005f9374).
    /// - rung 1: `!held.isEmpty` (0x1005cb444 — plain `allSatisfy` would be vacuously
    ///   true) and every word in `vagueNameWords` (lookup loop 0x1005cb4a0-0x1005cb54c,
    ///   static 0x100776200) → "Its name says only that it's a document; what it is
    ///   wasn't clear." (65 B, 0x1006d9d70, 0x1005cb970).
    /// - rung 2: category tag `< 4` (0x1005cb560: invoice, receipt, bankStatement,
    ///   taxDocument) and `held.contains("rent")` (0x1005cb570-0x1005cb580):
    ///   `(Letterhead.kindHeading(content) ?? "")` (0x1005cb5b8-cc) split and
    ///   mapped the same way; `Set(headings)` (0x1005cb6b0) `.union` with
    ///   `kindNouns.union(kindQualifiers).union(vagueNameWords).union(genericWords)
    ///   .union(companyEnds)` (formUnion 0x1005cb708/0x1005cb730/0x1005cb758/
    ///   0x1005cb784, then 0x1005cb788); `trimmed = Classifier.plain(about.title)
    ///   .trimmingCharacters(in: .whitespaces)` (0x1005cb798-0x1005cb7c8); every
    ///   held word of `count < 2` or in the set (0x1005cb7ec, empty → the string)
    ///   → "Its name doesn't say who it's from." (35 B, 0x1006d9d40, 0x1005cb948);
    ///   `Letterhead.worldHeadings.contains(trimmed)` (0x1005cb918) → nil; else the
    ///   same string.
    /// - otherwise nil (0x1005cb590).
    static func weakName(_ about: FileDescription, category: FileCategory,
                         facts: FileFacts, content: FileContent) -> String? {
        let words = Classifier.plain(about.title)
            .split(separator: " ", maxSplits: Int.max, omittingEmptySubsequences: true)
            .map(String.init)
        let held = words.filter { $0.contains { $0.isLetter } }
        if !held.isEmpty, held.allSatisfy({ Tidier.vagueNameWords.contains($0) }) {
            return "Its name says only that it's a document; what it is wasn't clear."
        }
        if category == .invoice || category == .receipt || category == .bankStatement || category == .taxDocument,
           held.contains("rent") {
            let headings = (Letterhead.kindHeading(content) ?? "")
                .split(separator: " ", maxSplits: Int.max, omittingEmptySubsequences: true)
                .map(String.init)
            let boring = Set(headings).union(Letterhead.kindNouns.union(Letterhead.kindQualifiers)
                .union(Tidier.vagueNameWords).union(NameQuality.genericWords)
                .union(Letterhead.companyEnds))
            let trimmed = Classifier.plain(about.title).trimmingCharacters(in: .whitespaces)
            if held.allSatisfy({ $0.count < 2 || boring.contains($0) }) {
                return "Its name doesn't say who it's from."
            }
            if Letterhead.worldHeadings.contains(trimmed) { return nil }
            return "Its name doesn't say who it's from."
        }
        return nil
    }
}

/// One first answer at a time: the ask in flight, and whether it has landed.
final class FirstAnswer: @unchecked Sendable {
    let lock = NSLock()
    var continuation: CheckedContinuation<Proposal, Never>?
    var answered: Bool

    init() {
        self.answered = false
    }
}


/// Run work under a deadline, throwing if it runs past.
func withTimeout<T: Sendable>(seconds: Double, _ work: @escaping @Sendable () async throws -> T) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await work() }
        group.addTask {
            try await Task.sleep(for: .seconds(seconds))
            throw TidyError.timedOut
        }
        guard let result = try await group.next() else {
            throw TidyError.timedOut
        }
        group.cancelAll()
        return result
    }
}

// TidyCore/Tidier.swift — the numbers that tell a saved file from an older build.
// Evidence: TidyCore.Engine.version.unsafeMutableAddressor 0x1005b8a70 and
// TidyCore.Engine.reading.unsafeMutableAddressor 0x1005b84b0 (no once function: the
// globals hold their value in the data section), getters 0x1005b9094/0x1005b909c —
// `mov w0, #8` each; property descriptors for both; the unit is Tidier.o. Every use
// folds to the immediate 8, so which constant a site named is not recoverable: the
// content caches (ContentCache.Saved.engine) read as `Engine.reading`.

/// The versions a saved file carries, so a newer build can tell an older one's work.
public enum Engine {
    /// The build's own version.
    public static let version = 8

    /// The version of the way files are read, stamped on every cached reading.
    public static let reading = 8
}
