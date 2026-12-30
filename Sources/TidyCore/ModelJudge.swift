import Foundation
import FoundationModels
import CoreGraphics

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
    /// The rules every ask ends with: only what is given, no invented names,
    /// no reading of faces, no file formats, never a list of words.
    /// Evidence: the tail is appended as a literal by four of the five
    /// initialisers below (same bytes, 0x1006d5170, 261) — a separate constant
    /// of the original's, inlined into each of them and then stripped, so its
    /// declared name is not recoverable; `rules` stands in (OPEN).
    static let rules = "Use only what you are given. Never invent names, places, dates or amounts. Never guess who someone is from their face: use a person's name only if it is said or written. Never mention the file format (JPEG, PNG, PDF, MP4), and never answer with a list of words."

    /// Instructions for judging a document.
    /// Evidence: one-time initialiser 0x1004c4db4 (storage 0x100775fb8, once
    /// token 0x100772b48): the 1644-byte literal 0x1006d4b00 (every line ends
    /// in `\n`, `otherDocument: everything else: …` last) then `String.append`
    /// of the rules literal 0x1006d5170 — `+ rules`, a run-time join (the
    /// compiler folds `literal + literal`, so the original's second operand was
    /// not a literal there).
    static let documents =
        """
        You sort a person's files and give them clear, short names. Decide what one file IS, by its purpose, never by words it happens to mention.
        invoice: a bill still asking to be paid, sent by a seller or provider (usage, a phone or electricity bill, freelance work).
        receipt: proof a payment already happened: a shop or online order, fuel, a food delivery, a finished ride, a payment screen or UPI confirmation, a rent receipt, anything showing a paid total, even when headed "tax invoice" or "bill".
        bankStatement: a bank, credit card or investment account's statement: transactions, balances or holdings over a period.
        taxDocument: a tax form, return or notice itself, such as Form 16, 1099, W-2, ITR, a GST notice or an annual tax statement.
        contract: a document that binds parties and is meant to be signed: a lease, an NDA, an offer letter. Not one that merely mentions an agreement or a contract, like news of a deal.
        idDocument: a personal identity document: passport, Aadhaar, PAN card, licence. Say which one in the title.
        ticket: a booking to travel, stay or attend later: a boarding pass, a train, bus or event ticket, a hotel booking. Not plans, not invitations, not a ride already taken.
        resume: one person's own CV, with their name in the title. Not an article, a job post, a cover letter or a guide about resumes.
        studyMaterial: lecture notes, assignments, exam papers, textbooks, research papers.
        otherDocument: everything else: notes, plans, drafts, newsletters, press releases, invitations, recipes, reports, medical results, letters, cover letters, job posts, notices, and any article or guide ABOUT money, tax or anything else.
        """ + rules

    /// Instructions for naming one picture. Evidence: initialiser 0x1004c4e44
    /// (storage 0x100775ff0): the 446-byte literal 0x1006d59c0 + rules.
    static let pictures =
        """
        You look at one picture and name it for its owner. Name exactly what you see, as specifically as you can: for a ball, which sport it's from; "flute" rather than "instrument"; "parrot" rather than "bird"; and the name of a place or landmark when you recognise it. Say what the thing is, not only its colours and shapes. When words are written in it, they may tell you what it is: a photo of a bill is an invoice, a photo of a paid bill a receipt.
        """ + rules

    /// Pictures with writing: the picture instructions, then how the written
    /// words name the thing. Evidence: initialiser 0x1004c4ed4 (storage
    /// 0x100776000): loads `pictures` through its once token (0x100772bc0),
    /// retains its bridge object (0x1004c4f18), appends the 160-byte literal
    /// 0x1006d5810 — `\nThe words written in a picture say which one it is…` —
    /// with `mov x0, #0xa0` (count 160) 0x1004c4f24, stores the joined string.
    static let writtenPictures = pictures + "\nThe words written in a picture say which one it is, not what it is: a card printed \"Saffron Table\" is a business card, a page headed \"Masala chai\" is a recipe."

    /// Instructions for naming a video. Evidence: initialiser 0x1004c4f70
    /// (storage 0x100775fc8): the 852-byte literal 0x1006d53f0 + rules.
    static let videos =
        """
        You name a person's video files. You get frames from one video, in order, and anything known about it. What is said tells you the topic. What is seen tells you the place or the subject. When nothing tells you what it is, answer "Unclear" as the title rather than guessing.
        camera: filmed by someone on a phone or a camera: a trip, a family moment, a vlog.
        screenRecording: a recording of a computer or phone screen.
        meeting: a meeting, a lecture, a lesson, a talk or a webinar: mostly a voice or a discussion, over slides, still pictures or a plain background.
        social: a short clip from social media or a messaging app, a reel or a forward.
        music: a music video.
        film: a film or a TV episode.
        tutorial: someone showing how to do something, step by step, often on a screen while explaining it.
        gameplay: a video game being played.
        other: none of these.
        """ + rules

    /// Instructions for naming a voice recording. Evidence: initialiser
    /// 0x1004c5000 (storage 0x100775fe0): the 62-byte literal 0x1006d5770 +
    /// rules.
    static let recordings = "You name a person's voice recordings by what is talked about. " + rules

    /// What the model is told about a file, one line each: its name, where it
    /// came from, what it is and looks like, what it sounds like, what is said
    /// in it, and — within `room` characters — the file's own words under the
    /// heading `words`, then the owner's naming style.
    /// Evidence: `function signature specialization <Arg[5] = Dead> of static
    /// TidyCore.ModelJudge.lines(about:_:style:room:words:)` 0x1004ee164
    /// (5512 B). Field offsets are loaded from the FileFacts/FileContent
    /// offset vectors (metadata + 0x10 + 4*i); `Optional` tags read as a byte
    /// (1 = nil). Order as in the code:
    /// - 0x1004ee1f8-0x1004ee268: `_ContiguousArrayStorage<String>`,
    ///   `String.append` "Current file name: " (0x1006d4950, 19) then
    ///   `facts.name` (vector slot 1) → the array's first element;
    /// - 0x1004ee270-0x1004ee364: `facts.origins` (slot 6) count 0 → skip;
    ///   `n = min(count, 2)` 0x1004ee2a4, the slice (start 0, `1 | n << 1`)
    ///   into `joined(separator: ", ")` (small string 0x202c/0xE2, generic
    ///   `_$sSKsSS7ElementRtzrlE6joined9separatorS2S_tF` 0x1004ee318); the
    ///   string "Came fro" + ("m: " = 0xEB00203A68 + 5, 11 chars) gets the
    ///   joined names and then "." (0x1004ee3d8) → second element;
    /// - 0x1004ee374-0x1004ee404: `SiteNames.site(from:)` 0x10059327c on
    ///   the origins; some → "Downloaded from " (0x1006d4ae0, 19) + site +
    ///   "." → third element;
    /// - 0x1004ee408-0x1004ee4a4: `facts.isScreenshot` (slot 9) byte 1, then
    ///   the payload's VWT `getEnumTagSinglePayload(&facts.type, 1, UTType)`
    ///   0x1004ee434 (`cmp w0, #1; b.eq` → nil skips), `UTType.image` 0x1004ee444
    ///   and `UTType.conforms(to:)` 0x1004ee450 with `to:` = &facts.type
    ///   (`add x20, x27, x20`, swiftself) → "This is a screenshot."
    ///   (0x1006d4ac0, 21);
    /// - 0x1004ee4a8-0x1004ee584: `content.duration` (slot 5) tag byte at
    ///   +0x48, 1 = nil → skip; "Length: " (small) + `BasicNamer.durationText`
    ///   0x1003658a8; `pictureSize` (slot 6) tag at +0x60 nil → jump to the
    ///   period; else `fcmp d1, d0` on width ([+0x50]) and height ([+0x58]):
    ///   width < height → ", filmed vertically" (0x1006d4aa0), otherwise ",
    ///   filmed horizontally" (0x1006d4a80); then "." 0x1004ee554;
    /// - 0x1004ee588-0x1004ee600: `documentTitle` (slot 1) nil (count word 0)
    ///   → skip; "Its own title: " (small, 16) + title;
    /// - 0x1004ee604-0x1004ee67c: `pageCount` (slot 4) tag at +0x38 →
    ///   "Pages: " + `String(describing:)` (`_$ss23CustomStringConvertibleP…`).
    /// - 0x1004ee680-0x1004ee6dc: `camera` (slot 33) → "Made with: "
    ///   ("Made wit" + "h: " = 0xEB00203A68, 11) + camera;
    /// - 0x1004ee6e4: `artist` (slot 32) → "Artist: " (small) + artist;
    /// - 0x1004ee740: `note` (slot 31) → "Its own description: " (0x1006d4a60,
    ///   21) + note;
    /// - 0x1004ee7c4: `chapters` (slot 29) non-empty → "Its chapters: " (small,
    ///   14) + `min(count, 12)` 0x1004ee81c joined with "; " (0x203b);
    /// - 0x1004ee8e4: `sounds` (slot 26): the `others` pointer at +0x18 is
    ///   the nil mark; speech (d9) and music (d8) each `>= 0.1` — the literal
    ///   0x3FC999999999999A (`b.lt` skips) → "speech" / "music";
    ///   `others.prefix(2)` appended (`Array.append(contentsOf:)`
    ///   specialization 0x10037518c); empty → "It has little sound."
    ///   (0x1006d4a40, 0x1004eebe4), else "Sounds in it: " (small) + joined
    ///   ", " + "." (0x1004eea74-0x1004eeb08);
    /// - 0x1004eeb14 (no sounds) / 0x1004eec30: `spoken` (slot 23) empty →
    ///   `facts.type?.conforms(to: .movie)` (UTType.movie 0x1005f704c) →
    ///   "It has no sound." (0x1006d4a20, 0x1004eeba0);
    /// - 0x1004eec54: spoken non-empty: movie → each piece "[" (1-char
    ///   string 0x1004eed14) + `String(format:)` "%d:%02d:%02d" (>= 3600 s,
    ///   0xe10 0x1004eed4c) or "%d:%02d" with hours / minutes / seconds by
    ///   umulh magic — `MeaningSearch.clock(Double)` 0x1004bb974's
    ///   specialization, inlined — + "] " (0x205d) + `piece.text` (second
    ///   field, stride 0x18), joined "\n" (0x1004eef70); not a movie →
    ///   `FileContent.said.getter` 0x1004f6cfc; either → `prefix(min(room,
    ///   2600))` (`mov w8, #0xa28; csel x0, x27, x8, lt` 0x1004eef88-0x1004eef90,
    ///   `String._fromSubstring`) into 'What is said in it:\n"""\n' (0x1006d4970,
    ///   24) + '\n"""' (4), then `room -= kept.count` (0x1004ef070, traps);
    /// - 0x1004ef07c: `speechUnclear` (slot 21) byte & 1 → "Someone speaks in
    ///   it, in a language that couldn't be followed." (0x1006d49e0, 62);
    /// - 0x1004ef0c4: `subtitles` (slot 30) non-empty → `prefix(min(room,
    ///   1200))` (0x4b0 0x1004ef0e4) into 'Its subtitles:\n"""\n' (0x1006d4990,
    ///   19) + '\n"""', `room -= count` (0x1004ef1d4);
    /// - 0x1004ef1e0: `text` non-empty, `room >= 0x65` (101) 0x1004ef1fc and
    ///   `words` non-empty → `words + ":\n\"\"\"\n"` (6-char small string) +
    ///   `text.prefix(room)` + '\n"""';
    /// - 0x1004ef2d0: `style` non-empty → "How the owner likes such files
    ///   named:\n" (0x1006d49b0, 38) + `min(count, 3)` joined "\n";
    /// - 0x1004ef3c0: `lines.joined(separator: "\n")` (0x1005f9398) returned.
    /// The style text is the lesson list handed in by `judge`'s callers; the
    /// caller of `verdict` passes `["Text in the file"]`.
    static func lines(about facts: FileFacts, _ content: FileContent, style: [String], room: Int, words: String) -> String {
        var lines = ["Current file name: \(facts.name)"]
        if !facts.origins.isEmpty {
            lines.append("Came from: " + facts.origins.prefix(2).joined(separator: ", ") + ".")
        }
        if let site = SiteNames.site(from: facts.origins) {
            lines.append("Downloaded from \(site).")
        }
        if facts.isScreenshot, facts.type?.conforms(to: .image) == true {
            lines.append("This is a screenshot.")
        }
        if let length = content.duration {
            var line = "Length: " + BasicNamer.durationText(length)
            if let size = content.pictureSize {
                line += size.width < size.height ? ", filmed vertically" : ", filmed horizontally"
            }
            lines.append(line + ".")
        }
        if let title = content.documentTitle {
            lines.append("Its own title: \(title)")
        }
        if let pages = content.pageCount {
            lines.append("Pages: \(pages)")
        }
        if let camera = content.camera {
            lines.append("Made with: \(camera)")
        }
        if let artist = content.artist {
            lines.append("Artist: \(artist)")
        }
        if let note = content.note {
            lines.append("Its own description: \(note)")
        }
        if !content.chapters.isEmpty {
            lines.append("Its chapters: " + content.chapters.prefix(12).joined(separator: "; "))
        }
        if let sounds = content.sounds {
            var heard: [String] = []
            if sounds.speech >= 0.1 { heard.append("speech") }
            if sounds.music >= 0.1 { heard.append("music") }
            heard.append(contentsOf: sounds.others.prefix(2))
            lines.append(heard.isEmpty ? "It has little sound." : "Sounds in it: \(heard.joined(separator: ", ")).")
        } else if content.spoken.isEmpty, facts.type?.conforms(to: .movie) == true {
            lines.append("It has no sound.")
        }
        var room = room
        if !content.spoken.isEmpty {
            let said = facts.type?.conforms(to: .movie) == true
                ? content.spoken.map { "[\(MeaningSearch.clock($0.start))] \($0.text)" }.joined(separator: "\n")
                : content.said
            let kept = String(said.prefix(min(room, 2600)))
            lines.append("What is said in it:\n\"\"\"\n\(kept)\n\"\"\"")
            room -= kept.count
        }
        if content.speechUnclear == true {
            lines.append("Someone speaks in it, in a language that couldn't be followed.")
        }
        if !content.subtitles.isEmpty {
            let kept = String(content.subtitles.prefix(min(room, 1200)))
            lines.append("Its subtitles:\n\"\"\"\n\(kept)\n\"\"\"")
            room -= kept.count
        }
        if !content.text.isEmpty, room >= 101, !words.isEmpty {
            lines.append("\(words):\n\"\"\"\n\(content.text.prefix(room))\n\"\"\"")
        }
        if !style.isEmpty {
            lines.append("How the owner likes such files named:\n" + style.prefix(3).joined(separator: "\n"))
        }
        return lines.joined(separator: "\n")
    }

    /// Judge a file with the model, by what it is: a video, a recording, a
    /// picture or a document, each asked its own way; when no name is wanted, a
    /// document only needs its kind. The answer is kept in the book.
    /// Evidence: `closure #1 @Sendable () async -> Judgement? in ModelJudge.judge`
    /// 0x1004c50d0 + resume (1) 0x1004c51b4 (1084 B) + awaits (2)-(7) 0x1004c55f0-
    /// 0x1004c5904 + resumes (8)-(15) 0x1004c5984-0x1004c5dd4; the `AnswerBook.key`
    /// call 0x1005bc7a8 and the inlined `AnswerBook.answer(for:)` sit in
    /// Tidier.sharpened's own resume (the inlining of this function there):
    /// - (1) 0x1004c51e4: `Classifier.judge(facts, content)` 0x10037eee4, then
    ///   `Lessons.styleExamples(for: its category)` 0x1004a8a70 → `style`;
    ///   `facts.type` nil (`getEnumTagSinglePayload` == 1, 0x1004c5218) → nil
    ///   (storeEnumTag 1 into the Judgement? 0x1004c524c);
    /// - `.movie` (UTType.movie 0x1004c52ac, `conforms`) → `aboutVideo(_:wantsName:style:)`
    ///   0x1004c5e60; `.audio` (0x1004c5334) → `aboutRecording(_:style:)` 0x1004c9780;
    ///   `.image` (0x1004c53b4) → `aboutPicture(_:wantsName:style:)` 0x1004cb820;
    ///   `wantsName` byte 1 (0x1004c542c) → `aboutDocument(_:style:)` 0x1004d44c0;
    ///   each resumed by (2)-(5), which release `style` and return the answer;
    /// - otherwise 0x1004c5488: `style` released, the `documents` static taken,
    ///   `AppleIntelligence.lane` 0x100775de8 → `Lane.enter` 0x10035c500 → (6)
    ///   0x1004c588c: `ask<AIVerdict>(instructions: documents, prompt: <the partial
    ///   apply forwarder of verdict's closure #2, 0x1004f6b24>, images: [], tokens:
    ///   0x5a)` → (7) 0x1004c5904 → (8) 0x1004c5984 `Lane.leave` 0x10035c7e0 → (9)
    ///   0x1004c59c0 `Judgement(category: kind, title: nil, date: nil, amount: nil,
    ///   summary: purpose.trimmingCharacters(in: .whitespacesAndNewlines), …)` — the
    ///   inlined `verdict(_:hint: nil)`; the answer flows out through (10)-(15).
    static func judge(_ facts: FileFacts, _ content: FileContent, wantsName: Bool, lessons: Lessons) async -> Judgement? {
        let key = AnswerBook.key(facts, content, wantsName: wantsName)
        return await AnswerBook.shared.answer(for: key) {
            guard let type = facts.type else { return nil }
            let style = lessons.styleExamples(for: Classifier.judge(facts, content).category)
            if type.conforms(to: .movie) {
                return try? await aboutVideo(facts, content, wantsName: wantsName, style: style)
            }
            if type.conforms(to: .audio) {
                return try? await aboutRecording(facts, content, style: style)
            }
            if type.conforms(to: .image) {
                return try? await aboutPicture(facts, content, wantsName: wantsName, style: style)
            }
            if wantsName {
                return try? await aboutDocument(facts, content, style: style)
            }
            return try? await AppleIntelligence.lane.run { try? await verdict(facts, content, hint: nil) }
        }
    }

    /// Name a video from frames and what is said in it.
    /// Evidence: `ModelJudge.(aboutVideo in _E029C7D7B3692CEA9ECE3D3443835131)(_:wantsName:style:)`
    /// 0x1004c5e60 + resumes (1)-(17) 0x1004c5e80-0x1004c9780 — OPEN: body not
    /// decoded yet (the "model: fetching frames" stopwatch 0x1004c6928, the
    /// `aboutVideo` regexes 0x1006d5280/0x1006d52e0 at 0x1004c7bac).
    static func aboutVideo(_ facts: FileFacts, _ content: FileContent, wantsName: Bool, style: [String]) async throws -> Judgement? {
        nil
    }

    /// Name a voice recording from what is talked about in it.
    /// Evidence: `ModelJudge.(aboutRecording in _E029C7D7B3692CEA9ECE3D3443835131)(_:style:)`
    /// 0x1004c9780 + resumes (1)-(13) 0x1004c9984-0x1004cb70c — the same two-ask
    /// shape as `aboutDocument`, the settle steps OPEN: (2) 0x1004c9dac
    /// `ask<AIRecording>(instructions: recordings, prompt: <forwarder 0x1004f6b2c,
    /// closure #1 in closure #1>, images: [], tokens: 0x6e = 110)` → (3) → (5)
    /// 0x1004c9ed0 (2756 B, the settle code: `content.said`, trims, `contains`, the
    /// date…) → (7) 0x1004ca9d0 the `$defer` of `Stopwatch.time("model: recording")`
    /// (0x1006d5750) → (8) 0x1004cab20 a second ask → (11) 0x1004cac44 (2700 B) → (13).
    static func aboutRecording(_ facts: FileFacts, _ content: FileContent, style: [String]) async throws -> Judgement? {
        nil
    }

    /// Name a picture from how it looks and what is written in it.
    /// Evidence: `ModelJudge.(aboutPicture in _E029C7D7B3692CEA9ECE3D3443835131)(_:wantsName:style:)`
    /// 0x1004cb820 + resumes (1)-(29) 0x1004cb848-0x1004d659c — OPEN (the "model:
    /// picture with writing" / "model: picture, exactly which" stopwatches at
    /// 0x1004cbff8 / 0x1004d09f4; `pictureRoom`/`pictureSide` read here).
    static func aboutPicture(_ facts: FileFacts, _ content: FileContent, wantsName: Bool, style: [String]) async throws -> Judgement? {
        nil
    }

    /// Name a document from its text.
    /// Evidence: `ModelJudge.(aboutDocument in _E029C7D7B3692CEA9ECE3D3443835131)(_:style:)`
    /// 0x1004d44c0 + resumes (1)-(13) 0x1004d44dc-0x1004d659c — the shape is known,
    /// the settle steps are OPEN:
    /// - (1) 0x1004d44dc: `content.scanned` (vector slot 0x40) and
    ///   `_stdlib_isOSVersionAtLeast(27, 0, 0)` 0x1004d452c and
    ///   `SystemLanguageModel.default.capabilities.contains(.vision)` 0x1004d4540-
    ///   0x1004d45b0 → `PDFDocument(url: facts.url)` (`pageAtIndex: 0`,
    ///   `thumbnailOfSize: 1024×1024, forBox: nil`, `CGImageForProposedRect:…`) → one
    ///   image, else `[]`; `Stopwatch.on` (0x1007761c8) → `ContinuousClock.now`;
    ///   `style` non-empty kept as a flag; `documents`, facts and content copied
    ///   into a context; `AppleIntelligence.lane` → `Lane.enter` 0x10035c500 → (2);
    /// - (2) 0x1004d4aac: `ask<AIDocument>(instructions: documents, prompt: <forwarder
    ///   0x1004f6b30>, images:, tokens: 0xb4 = 180)` → (3): a throw → (4) `Lane.leave`
    ///   + rethrow; an answer → (5) 0x1004d4bc0 (3060 B): the settle code — `trimming
    ///   Characters`, `FileContent.said`, the `dayFormat` one-time (0x100773aa0, an
    ///   `ISO8601FormatStyle` `Date(_:strategy:)` 0x1004d5044), `TextClues.appears`, the
    ///   two picture/video prefix regexes (0x1006d5280, 0x1006d52e0, options 0x401),
    ///   `.whitespacesAndNewlines`/`". "` trims, the first letter uppercased, the
    ///   `echoes` set (0x100775fd8) / `PictureWords.isList` checks, `madeUpDigits(in:
    ///   source:)` 0x1004edc50, a date sanity window (`Date(timeIntervalSince1970:
    ///   -3221225472)` … `addingTimeInterval`, `<=`/`>=`), then (6) `Lane.leave`;
    /// - (7) 0x1004d57f0: the `$defer` of `Stopwatch.time("model: document")` (15
    ///   chars, 0x1004d5830) — a first answer that failed a check leads to (8) a second
    ///   `ask<AIDocument>` (same images, tokens 180, prompt forwarder 0x1004f33d8 —
    ///   closure 0x1004d7270 adds "The picture is the first page of the file.") → (9)
    ///   → (10) `Lane.leave` → (11) 0x1004d59b4 (2988 B): the same settle code → (13)
    ///   returns the Judgement.
    static func aboutDocument(_ facts: FileFacts, _ content: FileContent, style: [String]) async throws -> Judgement? {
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
        let line = hint.map { "\nAnother reader thought this is \(AIKind($0)). Look again, carefully, at what it is for." } ?? ""
        let answer = try await AppleIntelligence.lane.run {
            try await ask(AIVerdict.self, instructions: documents, prompt: { room in
                lines(about: facts, content, style: [], room: room, words: "Text in the file") + line
            }, images: [], tokens: 90)
        }
        return Judgement(category: FileCategory(answer.kind), title: nil, date: nil, amount: nil,
                         summary: answer.purpose.trimmingCharacters(in: .whitespacesAndNewlines),
                         theme: nil, videoKind: nil, saw: false, heard: nil, whatItIs: nil, whichOne: nil)
    }

    /// How long a file's room is when its picture is described, from the
    /// `FLORIST_PICTURE_ROOM` environment variable; nil when unset.
    /// Evidence: one-time initialiser 0x1004d73bc (storage 0x100776020): `ProcessInfo.processInfo.environment`
    /// (`_objc_msgSend$processInfo`, `$environment`, bridged to [String: String]),
    /// `__RawDictionaryStorage.find` of "FLORIST_PICTURE_ROOM" (0x1006d5ba0, 20) 0x1004d744c,
    /// the key missing → nil (0x1004d7504, tag 1); otherwise the value parsed as a
    /// decimal `Int` (`_parseInteger`, radix 0xa, 0x1004d772c) and stored with its tag.
    static let pictureRoom = Int(ProcessInfo.processInfo.environment["FLORIST_PICTURE_ROOM"] ?? "")

    /// The longest side of a picture handed to the model, from the
    /// `FLORIST_PICTURE_SIDE` environment variable; 1024 when unset.
    /// Evidence: one-time initialiser 0x1004d7774 (storage 0x100776010): the same
    /// lookup of "FLORIST_PICTURE_SIDE" (0x1006d57f0, 20); a missing key, an
    /// empty or unparseable value → `mov w20, #0x400` (1024) 0x1004d7aac, else the
    /// parsed decimal, stored 0x1004d7ab4.
    static let pictureSide = Int(ProcessInfo.processInfo.environment["FLORIST_PICTURE_SIDE"] ?? "") ?? 1024

    /// One ask of the model: a session on the general on-device model with
    /// permissive guardrails and no tools, told `instructions`; a prompt built
    /// from `prompt` and, where the system allows, `images`; answered greedily
    /// or, with a `seed`, by sampling among the top 30 tokens.
    /// Evidence: `ModelJudge.once<A>(_:instructions:prompt:images:tokens:seed:)`, the
    /// `<AIVerdict>` specialisation 0x1004e25f0 + resume 0x1004e2618 (1520 B) +
    /// await resumes 0x1004e2c08 / 0x1004e2d20:
    /// - 0x1004e2680-0x1004e26b4: `SystemLanguageModel.useCase: .general`,
    ///   `guardrails: .permissiveContentTransformations`; 0x1004e26f0
    ///   `LanguageModelSession(model:tools: [])`, `instructions:` the argument;
    /// - 0x1004e2760-0x1004e2844: the seed's tag byte (`ldrb w26, [x22, #0x49]`,
    ///   1 = nil): nil → `.greedy` (0x1004e2794); some → `.random(top: 30 (w0 #0x1e),
    ///   seed:)` 0x1004e27f4; then `GenerationOptions(sampling:temperature: nil,
    ///   maximumResponseTokens: tokens)` 0x1004e286c (temperature (x1, w2) = (0, 1));
    /// - 0x1004e2878: `_stdlib_isOSVersionAtLeast(27, 0, 0)` and the images
    ///   non-empty (`_CocoaArrayWrapper.endIndex` 0x1004e2a74-0x1004e2a88) →
    ///   `images.map { Attachment(image: $0, orientation: nil) }` (0x1004e291c,
    ///   the orientation word 0x100000000 = value 0, tag 1) and
    ///   `session.respond(generating: A.self, includeSchemaInPrompt: true, options:)`
    ///   with a `@PromptBuilder` closure (0x1004e4600: `PromptBuilder.buildBlock(String,
    ///   [Attachment<ImageAttachmentContent>])` — the prompt, then the attachments);
    ///   otherwise `session.respond(to: prompt, generating: A.self, includeSchemaInPrompt:
    ///   true, options:)` 0x1004e2c00;
    /// - the await resumes call `Response.content` (0x1005f6e48) into the result
    ///   slot (x8 = context + 0x38) and return to the caller.
    /// `Attachment`/`Prompt` need the macOS 26.4 SDK, which the CI's Xcode 26.0
    /// lacks, so the image branch is compiled only by the newer toolchains
    /// (`#if compiler(>=6.4)`, see Tidier.visionCapable()).
    static func once<A: Generable & Sendable>(_ type: A.Type, instructions: String, prompt: String, images: [CGImage], tokens: Int, seed: UInt64?) async throws -> A {
        let model = SystemLanguageModel(useCase: .general, guardrails: .permissiveContentTransformations)
        let session = LanguageModelSession(model: model, tools: [], instructions: instructions)
        let options = GenerationOptions(sampling: seed.map { .random(top: 30, seed: $0) } ?? .greedy,
                                        temperature: nil, maximumResponseTokens: tokens)
        #if compiler(>=6.4)
        if #available(macOS 27, *), !images.isEmpty {
            let attachments: [Attachment<ImageAttachmentContent>] = images.map { Attachment(image: $0, orientation: nil) }
            return try await session.respond(generating: A.self, includeSchemaInPrompt: true, options: options,
                                             prompt: { PromptBuilder.buildBlock(prompt, attachments) }).content
        }
        #endif
        return try await session.respond(to: prompt, generating: A.self, includeSchemaInPrompt: true, options: options).content
    }

    /// Whether an error from the model is the service's fault (it is unavailable
    /// or failing) rather than the prompt's: everything but a few known
    /// GenerationErrors, which only say the ask itself was wrong.
    /// Evidence: `function signature specialization <Arg[1] = Dead> of static
    /// TidyCore.ModelJudge.serviceFault(Swift.Error) -> Swift.Bool` 0x1004eda38
    /// (536 B): `swift_dynamicCast` to `LanguageModelSession.GenerationError` (0x1004edaf8, flags 6) fails →
    /// `true` (0x1004edc34); the case tag (VWT slot 0x58, 0x1004edb30) equals one of
    /// `.unsupportedLanguageOrLocale` (0x100753410), `.decodingFailure` (0x100753418),
    /// `.unsupportedGuide` (0x100753420), `.guardrailViolation` (0x100753428),
    /// `.exceededContextWindowSize` (0x100753430) → `false` (0x1004edba8); `.refusal`
    /// (0x100753460) → its context copied out (offset 0x30 of the `(Refusal, Context)`
    /// payload, 0x1004edbe8-0x1004edc04) and released → `false`; any other case →
    /// `true`. The three newer cases are absent from the CI SDK's FoundationModels.
    static func serviceFault(_ error: Error) -> Bool {
        guard let error = error as? LanguageModelSession.GenerationError else { return true }
        switch error {
        case .exceededContextWindowSize, .refusal, .decodingFailure:
            return false
        #if compiler(>=6.4)
        case .unsupportedLanguageOrLocale, .unsupportedGuide, .guardrailViolation:
            return false
        #endif
        default:
            return true
        }
    }

    /// An ask with its own time limit and one way out of trouble: the first try
    /// gives the prompt a room of 5200 characters; a prompt too long for the
    /// model is asked again with 1800; any other failure but a timeout is tried
    /// once more with 3000 and a fixed seed. A timeout counts against the model
    /// and is reported; a failing service is counted and rethrown. However the
    /// ask ends, the model's rest is lifted and its failures forgotten.
    /// Evidence: `ModelJudge.ask<A>(_:instructions:prompt:images:tokens:)`, the
    /// `<AIVerdict>` closure #1 (directly in `ask`) 0x1004dea64 + resumes (1)-(16):
    /// - (1) 0x1004deb60: `images.count` (native or `_CocoaArrayWrapper.endIndex`)
    ///   × 6.0 + 20.0 (`fmul`/`fadd` 0x1004deba4-0x1004debb0); `ContinuousClock.now`
    ///   (0x1004debc4); a context (type 0x10073b880) holding instructions, the prompt
    ///   closure, images and their count; hop to `withTimeout<AIVerdict>` (async
    ///   function pointer 0x10061ae58 → 0x1003eb250) with the closure at
    ///   0x10061e918 → 0x1004eacac (`prompt(0x1450 = 5200)` 0x1004ead84, `seed: nil`
    ///   (x6 = 0, w7 = 1) 0x1004eadcc);
    /// - success: (3) 0x1004ded00 keeps the result, `ContinuousClock.now`
    ///   0x1004ded58 and `duration(to:)` 0x1004ded60, hop to the health actor →
    ///   (5) 0x1004df2ac: `str xzr, [health, #0x70]` (trouble = 0), `str xzr,
    ///   [health, x9]` with x9 the `failures` offset (0x10076f368), `storeEnumTag 1`
    ///   into an `Instant?` and `restingUntil` assigned from it (`beginAccess`
    ///   0x1004df30c, the assign-take 0x1004df328) → `ModelHealth.recovered()`; back
    ///   through (6) 0x1004df358 with the result;
    /// - failure: (2) 0x1004dedbc: `swift_dynamicCast` to TidyError (0x1004dee2c);
    ///   `.timedOut` (tag 1, 0x1004dee5c) → (4) 0x1004df1d0 → (7) 0x1004df3e8
    ///   `ModelHealth.timedOut()` → (8) 0x1004df424 `TidyError.timedOut` allocated
    ///   and thrown anew; another TidyError → `serviceFault` 0x1004df1a4: true →
    ///   (9) 0x1004df518 `ModelHealth.failed()` → (10) 0x1004df554 rethrow, false →
    ///   rethrow (10); not a TidyError → cast to GenerationError (0x1004def94):
    ///   tag `exceededContextWindowSize` (0x100753430) → 0x1004defc0: seconds again
    ///   (0x1004df064-0x1004df074), closure 0x10061e940 → 0x1004ead48
    ///   (`prompt(0x708 = 1800)`, seed nil); any other GenerationError or error →
    ///   0x1004df094: closure 0x10061e930 → 0x1004eae54 (`prompt(0xbb8 = 3000)`,
    ///   `seed: 7` (x6 = 7, w7 = 0) 0x1004eaed8);
    /// - the second try ends like the first: success → (11) 0x1004df5f0 / (14)
    ///   0x1004df924 → (12) 0x1004df664 / (15) 0x1004df998 (the first error released,
    ///   `now`, `duration(to:)`, hop → (5) `recovered()`); failure → (13)
    ///   0x1004df738 / (16) 0x1004dfa5c: `.timedOut` → `timedOut()` and
    ///   `TidyError.timedOut` thrown; else `serviceFault` (0x1004df82c / 0x1004dfb40):
    ///   true → `failed()`, rethrow. OPEN: what the `now`/`duration(to:)` pair feeds
    ///   (no use of the duration survives in the actor hop).
    static func ask<A: Generable & Sendable>(_ type: A.Type, instructions: String, prompt: @escaping @Sendable (Int) -> String, images: [CGImage], tokens: Int) async throws -> A {
        let seconds = Double(images.count) * 6.0 + 20.0
        let answer: A
        do {
            answer = try await withTimeout(seconds: seconds) {
                try await once(type, instructions: instructions, prompt: prompt(5200), images: images, tokens: tokens, seed: nil)
            }
        } catch TidyError.timedOut {
            await AppleIntelligence.health.timedOut()
            throw TidyError.timedOut
        } catch let error as TidyError {
            if serviceFault(error) { await AppleIntelligence.health.failed() }
            throw error
        } catch LanguageModelSession.GenerationError.exceededContextWindowSize {
            do {
                answer = try await withTimeout(seconds: seconds) {
                    try await once(type, instructions: instructions, prompt: prompt(1800), images: images, tokens: tokens, seed: nil)
                }
                await AppleIntelligence.health.recovered()
                return answer
            } catch TidyError.timedOut {
                await AppleIntelligence.health.timedOut()
                throw TidyError.timedOut
            } catch let error {
                if serviceFault(error) { await AppleIntelligence.health.failed() }
                throw error
            }
        } catch {
            do {
                answer = try await withTimeout(seconds: seconds) {
                    try await once(type, instructions: instructions, prompt: prompt(3000), images: images, tokens: tokens, seed: 7)
                }
                await AppleIntelligence.health.recovered()
                return answer
            } catch TidyError.timedOut {
                await AppleIntelligence.health.timedOut()
                throw TidyError.timedOut
            } catch let error {
                if serviceFault(error) { await AppleIntelligence.health.failed() }
                throw error
            }
        }
        await AppleIntelligence.health.recovered()
        return answer
    }

    private static func categoryFrom(_ answer: String) -> FileCategory? {
        FileCategory.allCases.first { answer.localizedCaseInsensitiveContains($0.rawValue) }
    }
}
