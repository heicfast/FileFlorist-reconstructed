import Foundation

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

    /// How much each clue about a file is worth, when choosing what to read first.
    struct Weights {
        var pdf: Int
        var picture: Int
        var recording: Int
        var big: Int
        var fresh: Int

        static let current = Weights(pdf: 4, picture: 3, recording: 2, big: 3, fresh: 2)
    }

    /// The order to read files in: the ones that are cheapest and surest first.
    public static func readingOrder(_ urls: [URL]) -> [URL] {
        urls.map { url -> (url: URL, cost: Int, date: Date) in
            let facts = try? FileManager.default.attributesOfItem(atPath: url.path)
            let date = (facts?[.creationDate] as? Date) ?? .distantPast
            let size = (facts?[.size] as? Int) ?? 0
            let plain = url.pathExtension.lowercased()
            var cost = Weights.current.pdf
            if ["jpg", "jpeg", "png", "heic", "tiff"].contains(plain) { cost = Weights.current.picture }
            if ["mp3", "m4a", "wav", "aiff"].contains(plain) { cost = Weights.current.recording }
            if size > 1_000_000 { cost += Weights.current.big }
            if -date.timeIntervalSinceNow < 3_600 { cost += Weights.current.fresh }
            return (url: url, cost: cost, date: date)
        }
        .sorted { $0.cost != $1.cost ? $0.cost < $1.cost : $0.date < $1.date }
        .map(\.url)
    }

    // MARK: - Kinds, known documents, moments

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
        let rename = settings.renameFiles
            && (!settings.onlyUnclearNames || facts.isScreenshot || NameQuality.isUnclear(facts.name))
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

    /// A second, closer look at a file the first answer was unsure about.
    /// Evidence: sharpened 0x1005ba6d0 + 16 resumes: (1) 0x1005ba9a8 calls
    /// FileInspector.facts(for: proposal.original) 0x1005ba9d8 and ContentReader.read
    /// 0x1005baa80; (2) 0x1005bac3c tail-calls ContentReader.deepen on the reading; the
    /// rest reaches spokenTitle 0x1005bad10, known 0x1005bad70, modelReady 0x1005bafc8,
    /// FileContent.isEmpty 0x1005bafd4, canLook(at:) 0x1005bafe0, wordsDisagree
    /// 0x1005bb078, build 0x1005bb0bc, Classifier.judge 0x1005bb110, doubts 0x1005bb168,
    /// moment 0x1005bb1a8, following 0x1005bb204 and ModelJudge.judge (closure 0x1005bc910)
    /// — the middle is still the repo's invented shape: OPEN.
    public func sharpened(_ proposal: Proposal, in folder: URL) async -> Proposal {
        var changed = proposal
        changed.sharpens = true
        let facts = FileInspector.facts(for: proposal.original)
        let deeper = await ContentReader.deepen(facts, await ContentReader.read(facts))
        if modelReady, let judged = await ModelJudge.judge(facts, deeper, wantsName: wantsName(facts), lessons: lessons) {
            changed = build(facts, deeper, judged: judged, folder: folder)
            changed.sharpens = true
        }
        return changed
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

    /// The proposal to make from what a file is and what it said, without asking anything more.
    func build(_ facts: FileFacts, _ content: FileContent,
                      judged: Judgement?, folder: URL) -> Proposal {
        let known = Self.known(facts, content)
        let category = judged?.category ?? known?.category ?? Self.certainKind(facts, content) ?? .other
        var name = judged?.title ?? known?.title ?? facts.baseName
        if wantsName(facts), name == facts.baseName {
            name = facts.baseName
        }
        let date = Self.printedDate(judged?.date, content, category: category)
        _ = date
        let place = destination(for: category, in: folder, theme: judged?.theme, kind: judged?.videoKind)
        let taught = lessons.taught.first(where: { $0.category == category })?.word
        let why = Self.reasons(facts, content, judged: judged, taught: taught)
        var doubts: [String] = []
        if Self.wordsDisagree(with: judged, facts, content) { doubts.append("Its name says one thing, its words another") }
        Self.trace?.note("\(facts.name) — \(category.label)")
        if let judged {
            Self.trace?.note("Model said \(judged.category?.label ?? category.label)")
            Self.trace?.keepSignals([category.label: judged.saw ? 1 : 0.5])
        }
        return Proposal(original: facts.url, newName: name, destinationFolder: place,
                        category: category, summary: judged?.summary ?? name,
                        source: judged != nil ? .appleIntelligence : .basicRules, sure: judged?.saw ?? false,
                        why: why, doubts: doubts)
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
    func spokenTitle(_ facts: FileFacts, _ content: FileContent) -> Judgement? {
        guard let title = content.documentTitle, !title.isEmpty else { return nil }
        let category = Self.certainKind(facts, content) ?? .other
        return Judgement(category: category, title: title, date: content.taken,
                         summary: title, saw: false)
    }

    /// Whether a file deserves a second, closer reading before it is placed.
    func wantsCloserLook(_ facts: FileFacts, _ content: FileContent) -> Bool {
        guard modelReady else { return false }
        if content.text.isEmpty && content.imageLabels.isEmpty { return true }
        return Self.wordsDisagree(with: nil, facts, content)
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
