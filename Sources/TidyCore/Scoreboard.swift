import Foundation
import UniformTypeIdentifiers

// TidyCore/Scoreboard.swift — keeping score: golden answers, ground truth, past runs.
// Evidence: the file's functions (stab table Rules.o, 0x100563e6c-0x1005853b8): the exported
// run(on:settings:label:only:lessons:record:) 0x100571308, golden(_:settings:replay:)
// 0x10056b2f4, explain(_:settings:) 0x100565518, calibration(_:settings:) 0x100568c9c,
// time(_:settings:) 0x10056d66c, differences 0x10056cc50, regressions(in:) 0x100568150,
// namedByHeading 0x10057efd8; the helpers allFiles(in:) 0x10058166c, isPicture 0x10057ee98,
// sumInName 0x10057f5f4, mistakes(in:against:) 0x10057fe18. None has a caller inside the
// app binary — this is the developer's benchmark harness shipped with the module.

/// The florist's scorekeeping: what a golden run answered, what the truth says,
/// and snapshots of past runs kept to see whether things got better or worse.
public enum Scoreboard {

    /// Whether a screenshot was named after the heading read on it — an image whose
    /// new name, stripped of its extension and any trailing date, flattened, equals the
    /// first `.read` reason's flattened text (trimmed; empty → false), with " screenshot"
    /// allowed after it or "screenshot " after the heading.
    /// Evidence: the 4-byte entry 0x100565514 tail-calls the specialization 0x10057efd8
    /// (1180 B): the image check (`isPicture`, 0x10057ee98, inlined here at
    /// 0x10057f0ac-0x10057f140, a nil type or a non-image → false); `why` (field offset
    /// slot 0x2c) is walked at 0x10057f164-0x10057f18c for the FIRST reason whose kind byte
    /// is 2 = `.read` (the loop only advances, 0x10057f17c; exhausted → false, 0x10057f378)
    /// — the remaining reasons are never looked at; `newName` (slot 0x14) through
    /// `stringByDeletingPathExtension` (0x10057f1a8), `replacingOccurrences(of:
    /// "\s*\d{4}-\d{2}-\d{2}(\s+\d+)?$", with: "", options: 0x400 = .regularExpression)`
    /// (0x10057f1dc-0x10057f240) and `Classifier.plain` (0x10057f260); the reason's text
    /// through `Classifier.plain` (0x10057f274) and `trimmingCharacters(in: .whitespaces)`
    /// (0x10057f294-0x10057f2a8; empty → false, 0x10057f2dc); the bits-equal fast path
    /// (0x10057f2e0-0x10057f2f0), then `_stringCompareWithSmolCheck` expecting equal
    /// (0x10057f30c); the heading with the small string "screenshot " appended (raw0
    /// 0x68736e65726373, raw1 0xeb000020_746f — "screensh" + "ot ", count 0xb, 0x10057f31c-
    /// 0x10057f33c; String.append 0x1005f9638) compared 0x10057f3b0; the name with
    /// " screenshot" (0x736e6565_72637320 / 0xeb000074_6f68, 0x10057f3e4-0x10057f3fc)
    /// appended to the heading compared 0x10057f450; otherwise false (0x10057f440 → return).
    public static func namedByHeading(_ proposal: Proposal) -> Bool {
        guard isPicture(proposal), let read = proposal.why.first(where: { $0.kind == .read }) else {
            return false
        }
        let heading = Classifier.plain(read.text).trimmingCharacters(in: .whitespaces)
        guard !heading.isEmpty else { return false }
        let name = Classifier.plain((proposal.newName as NSString).deletingPathExtension
            .replacingOccurrences(of: #"\s*\d{4}-\d{2}-\d{2}(\s+\d+)?$"#, with: "", options: .regularExpression))
        return name == heading || name == heading + "screenshot " || name == heading + " screenshot"
    }

    /// One file's answer in a golden run: what it was called, where it went, how sure.
    public struct Golden: Codable {
        public var file: String
        public var name: String
        public var folder: String
        public var category: String
        public var kind: String?
        public var sure: Bool
        public var summary: String
        public var why: [String]?
        public var model: Tidier.ModelAnswer?
        public var seconds: Double?
        public var signals: [String: Double]?

        public init(file: String, name: String, folder: String, category: String, kind: String?,
                    sure: Bool, summary: String, why: [String]?, model: Tidier.ModelAnswer?,
                    seconds: Double?, signals: [String: Double]?) {
            self.file = file
            self.name = name
            self.folder = folder
            self.category = category
            self.kind = kind
            self.sure = sure
            self.summary = summary
            self.why = why
            self.model = model
            self.seconds = seconds
            self.signals = signals
        }
    }

    /// The ground truth for one file: what is definitely true about it, so answers
    /// can be graded — the category it is, the words its name must and must not carry,
    /// the amount on it, and the dates and sums printed in the paper.
    public struct Truth: Codable {
        public var file: String
        public var group: String
        public var category: String?
        public var videoKind: String?
        public var theme: String?
        public var nameHas: [String]?
        public var nameAlsoHas: [String]?
        public var nameAvoids: [String]?
        public var amount: String?
        public var copyOf: String?
        public var datesInPaper: [String]?
        public var sumsInPaper: [String]?

        public init(file: String, group: String, category: String?, videoKind: String?,
                    theme: String?, nameHas: [String]?, nameAlsoHas: [String]?,
                    nameAvoids: [String]?, amount: String?, copyOf: String?,
                    datesInPaper: [String]?, sumsInPaper: [String]?) {
            self.file = file
            self.group = group
            self.category = category
            self.videoKind = videoKind
            self.theme = theme
            self.nameHas = nameHas
            self.nameAlsoHas = nameAlsoHas
            self.nameAvoids = nameAvoids
            self.amount = amount
            self.copyOf = copyOf
            self.datesInPaper = datesInPaper
            self.sumsInPaper = sumsInPaper
        }
    }

    /// A snapshot of one run: when it was, how files were grouped, and whether
    /// the model took part — kept so later runs can be compared against it.
    struct Past: Codable {
        var label: String
        var date: Date
        var groups: [String: [Int]]
        var withModel: Bool?

        init(label: String, date: Date, groups: [String: [Int]], withModel: Bool?) {
            self.label = label
            self.date = date
            self.groups = groups
            self.withModel = withModel
        }
    }

    // MARK: - Reading a proposal

    /// Whether the proposal moves a picture (0x10057ee98, called from two resume
    /// fragments of `run`, 0x100576574 / 0x100578d94): the original file's extension read
    /// as a UTType conforming to .data, asked whether it conforms to .image.
    static func isPicture(_ proposal: Proposal) -> Bool {
        UTType(filenameExtension: proposal.original.pathExtension, conformingTo: .data)?.conforms(to: .image) ?? false
    }

    /// The money a file name carries (0x10057f5f4): the first amount the name shows
    /// (its text, and the figure once the separators are read), or nil for none.
    static func sumInName(_ name: String) -> (String, Double?)? {
        guard let regex = try? NSRegularExpression(
            pattern: "(?:(?:R\\$|[$€£₹¥₩]|\\brs\\.?)\\s?(\\d[\\d.,]*\\d|\\d)(?![\\d-]))|(?:(?<![\\d-])(\\d[\\d.,]*\\d|\\d)\\s?(?:€|£|₹|¥|₩|\\bEUR\\b|\\bINR\\b))",
            options: .caseInsensitive),
            let match = regex.firstMatch(in: name, options: [], range: NSRange(name.startIndex..., in: name)),
            let whole = Range(match.range, in: name) else { return nil }
        let group = Range(match.range(at: 1), in: name) != nil ? 1 : (Range(match.range(at: 2), in: name) != nil ? 2 : 0)
        let text = group == 0 ? "" : String(name[Range(match.range(at: group), in: name)!])
        let cleaned = text.replacingOccurrences(of: " ", with: "")
        let comma = cleaned.lastIndex(of: ",")
        let dot = cleaned.lastIndex(of: ".")
        let decimal: Character?
        switch (comma, dot) {
        case (nil, nil): decimal = nil
        case (nil, .some): decimal = cleaned.range(of: #"\.\d{1,2}$"#, options: .regularExpression) != nil ? "." : nil
        case (.some, nil): decimal = cleaned.range(of: #",\d{2}$"#, options: .regularExpression) != nil ? "," : nil
        case let (.some(c), .some(d)): decimal = d < c ? "," : "."
        }
        let value: Double?
        if let decimal, let index = cleaned.lastIndex(of: decimal) {
            let head = String(cleaned[cleaned.startIndex..<index].filter(\.isNumber))
            value = Double(head + "." + cleaned[cleaned.index(after: index)...])
        } else {
            value = Double(String(cleaned.filter(\.isNumber)))
        }
        return (String(name[whole]), value)
    }

    /// Everything a proposal got wrong against its truth (0x10057fe18), one line each:
    /// the category (a mismatch between two picture kinds is forgiven), the folder a
    /// video or a themed file went to, the words the name must and must not say, the
    /// total it must carry, and the date and sum it must not invent.
    static func mistakes(in proposal: Proposal, against truth: Truth) -> [String] {
        var mistakes: [String] = []
        let name = proposal.newName.lowercased()
        let folder = proposal.destinationFolder?.lastPathComponent ?? ""
        let pictures: Set<String> = ["photo", "graphic"]
        if let category = truth.category, proposal.category.rawValue != category,
           !pictures.contains(category) || !pictures.contains(proposal.category.rawValue) {
            mistakes.append("is \(proposal.category.rawValue), should be \(category)")
        }
        if let video = truth.videoKind, let kind = VideoKind(rawValue: video),
           !Theme.allCases.contains(where: { $0.folderName == folder }), folder != (kind.folderName ?? "Video") {
            mistakes.append("in \(folder.isEmpty ? "no folder" : folder), should be \(kind.folderName ?? "Video")")
        }
        if let themeName = truth.theme, let theme = Theme(rawValue: themeName), folder != theme.folderName {
            mistakes.append("in \(folder.isEmpty ? "no folder" : folder), should be \(theme.folderName)")
        }
        if let words = truth.nameHas, !words.contains(where: { name.contains($0.lowercased()) }) {
            mistakes.append("name doesn't say " + words.joined(separator: " or "))
        }
        if let words = truth.nameAlsoHas, !words.contains(where: { name.contains($0.lowercased()) }) {
            mistakes.append("name doesn't say which: " + words.joined(separator: " or "))
        }
        if let word = truth.nameAvoids?.first(where: { name.contains($0.lowercased()) }) {
            mistakes.append("name says “\(word)”, which isn't in the file")
        }
        if let amount = truth.amount, !name.contains(amount) {
            mistakes.append("name doesn't have the total \(amount)")
        }
        if let printed = truth.datesInPaper,
           let range = name.range(of: #"(19|20)\d{2}-\d{2}-\d{2}"#, options: .regularExpression) {
            let date = String(name[range])
            if !printed.contains(date) { mistakes.append("date \(date) isn't printed on it") }
        }
        if let printed = truth.sumsInPaper, let (text, total) = sumInName(name), let total,
           !printed.contains(String(format: "%.2f", total)) {
            mistakes.append("sum \(text) isn't printed on it")
        }
        return mistakes
    }

    // MARK: - Reading a folder

    /// The regular files directly inside a folder (0x10058166c): an enumerator over
    /// `in` that neither descends nor enters packages, asked for .isRegularFileKey.
    static func allFiles(in folder: URL) -> [URL] {
        var files: [URL] = []
        if let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey],
                                                           options: [.skipsPackageDescendants, .skipsSubdirectoryDescendants]) {
            for case let url as URL in enumerator {
                if (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true { files.append(url) }
            }
        }
        return files
    }

    // MARK: - Comparing runs

    /// What changed between two golden runs, one line per file (0x10056cc50):
    /// new files, and for files in both the name, folder, kind, video kind and
    /// sureness that moved, joined with "; " after "<file>: ". A file listed
    /// twice in `before` counts as its first entry (uniquingKeysWith keeps it).
    public static func differences(_ before: [Golden], _ after: [Golden]) -> [String] {
        var lines: [String] = []
        let old = Dictionary(before.map { ($0.file, $0) }, uniquingKeysWith: { first, _ in first })
        for golden in after {
            guard let was = old[golden.file] else {
                lines.append("\(golden.file): new file")
                continue
            }
            var notes: [String] = []
            if was.name != golden.name { notes.append("name “\(was.name)” → “\(golden.name)”") }
            if was.folder != golden.folder { notes.append("folder \(was.folder) → \(golden.folder)") }
            if was.category != golden.category { notes.append("kind \(was.category) → \(golden.category)") }
            if was.kind != golden.kind { notes.append("video kind \(was.kind ?? "-") → \(golden.kind ?? "-")") }
            if was.sure != golden.sure { notes.append(golden.sure ? "now sure" : "now NOT sure") }
            if !notes.isEmpty { lines.append("\(golden.file): " + notes.joined(separator: "; ")) }
        }
        return lines
    }

    /// The groups whose latest run fell below their best earlier run of the same
    /// kind (0x100568150 + closure #2 0x100568778). The runs are the "scores.json"
    /// in the folder (a [Past]); a Past's groups map a group name to [right, total].
    /// Earlier runs count only when they ran the way the latest did — both without
    /// the model, or both with it and the same "rules" in their label — and a group
    /// is a regression when its latest right count is under the best right count an
    /// earlier run reached on the same total.
    public static func regressions(in folder: URL) -> [String] {
        guard let data = try? Data(contentsOf: folder.appendingPathComponent("scores.json")),
              let runs = try? JSONDecoder().decode([Past].self, from: data), runs.count >= 2 else { return [] }
        let latest = runs[runs.count - 1]
        let earlier = runs.dropLast().filter { run in
            run.withModel.map { _ in run.label.contains("rules") }
                == latest.withModel.map { _ in latest.label.contains("rules") }
        }
        return latest.groups.keys.sorted().compactMap { group in
            guard let latestCounts = latest.groups[group], latestCounts.count == 2 else { return nil }
            let best = earlier.compactMap { $0.groups[group] }
                .filter { $0.count == 2 && $0[1] == latestCounts[1] }
                .map { $0[0] }
                .max()
            guard let best, latestCounts[0] < best else { return nil }
            return "\(group): \(latestCounts[0]) of \(latestCounts[1]), best was \(best)"
        }
    }

    // MARK: - Golden runs

    /// Runs the florist over a folder the way `run` does, but keeps one `Golden` per
    /// file: what it was called, where it went, how sure, the trace's lines, the model's
    /// answer, the seconds and the signals.
    /// Evidence: golden 0x10056b2f4 (entry: the folder 0x350, the settings 0x358, the
    /// replay 0x360, a Golden temp 0x378, a Proposal temp 0x388, two Instant temps
    /// 0x3a0/0x3a8, four URL temps 0x3c0-0x3d8, then the task switch 0x10056b3f8
    /// into resume (1)). Resume (1) 0x10056b400: `folder.appendingPathComponent("truth.json")` (small
    /// string 0x10056b42c), `Data(contentsOf:)` (0x10056b458, options 0), the error
    /// released 0x10056b480; `JSONDecoder()` (0x10056b490-0x10056b4a4) `.decode([Truth].self,
    /// from:)` (0x10056b4e0, witness 0x100580f80), on failure the data, the error and the
    /// decoder released 0x10056b4f0-0x10056b500; both failures continue at 0x10056b504
    /// `allFiles(in: folder)` (0x10058166c) `.sorted(by:)` (0x100563fdc, closure #3
    /// propagated; the comparison 0x10057c0a8-0x10057c0f0 is `path` on both and
    /// `_stringCompareWithSmolCheck` expecting 1 = less on elements[i + 1], elements[i]
    /// — the binary insertion sort's `(x, elements[j - 1])` — so `$0.path < $1.path`).
    /// The decoded array (0x98-byte Truths) is walked 0x10056b59c-0x10056b6fc for the
    /// entries whose byte pair at +0x80 — `copyOf`'s optional tag — is nil (0x10056b5ec,
    /// `cbz` keeps it; the others skip 0x10056b5f4) and appended (closure #1, inlined:
    /// `_createNewBuffer` 0x10056b644 / 0x10056b6d8); the kept ones are mapped 0x10056b734-
    /// 0x10056b78c through `folder.appendingPathComponent($0.file)` (closure #2, the
    /// String at element +0, 0x10056b73c) into a fresh URL buffer (`_createNewBuffer`
    /// 0x10056b724 with the count). The list is stored (count 0x3e0, buffer 0x3e8,
    /// 0x10056b7e8-0x10056b7ec) and only then `await ContentReader.warmUp()` (the
    /// relative async function pointer 0x10061a918 → warmUp's Tf4d_n, `br` at
    /// 0x10056b84c; resume (2) 0x10056b854 switches on to (3) 0x10056b89c).
    /// Resume (3): the settings copied four times
    /// 0x10056b8d8-0x10056b910 with the byte at +0x20 — `gathersEvents` — cleared
    /// (0x10056b8e8), `Lessons()` as three empty arrays (0x10056b918-0x10056b91c), the
    /// `Tidier(settings:lessons:)` built at 0x1c0 and copied to 0x178 (0x10056c940, the
    /// 0x1c0 copy destroyed 0x10056b94c); the loop 0x10056b974- over `files` (count
    /// 0x10056b950, none → 0x10056bb60 returns the empty array 0x10056bbe8): a new
    /// `Tidier.Trace` (0x10056b9a0-0x10056ba0c), `ContinuousClock.now` (0x10056ba14),
    /// `String(url.path.dropFirst(folder.path.count + 1))` (0x10056ba18-0x10056ba7c:
    /// `path` ×2, `String.count` + 1, `dropFirst` 0x100379004, `_fromSubstring`),
    /// `Tidier.$trace` (the TaskLocal at 0x1007750e0, key 0x1007761e8's sibling
    /// 0x1007761e0 = `$trace.unsafeMutableAddressor`, `swift_once` 0x1005b9218) pushed
    /// with the trace (0x10056baf4, `retain_n` 2 at 0x10056bad0) and closure #4 awaited
    /// (partial apply forwarder 0x100581c30, 0x10056bb5c). Closure #4 0x10056c478
    /// captures the replay, the tidier, the url and the relative path: the replay nil
    /// (0x10056c538) → `proposal(for:in:)` 0x1005b8b98 inlined — `url.deletingLastPathComponent()`
    /// (0x10056c700) → `firstAnswer(for: url, in: that)` (0x10056c758, x1 = url,
    /// x2 = the folder), resume (2) 0x10056c7bc reading Proposal field 9 `sharpens`
    /// (metadata + 0x34) → `sharpened(_:in:)` (0x10056c824, resume (3) 0x10056c888);
    /// the replay present → `replay[relpath]` (`__RawDictionaryStorage.find` 0x10056c568,
    /// `.some` tag 0x10056c5c0 / `.none` 0x10056c5e8), `Tidier.Replay(answer, modelOn:
    /// !replay.isEmpty)` (0x10056c5f4-0x10056c650) pushed on `Tidier.$replay` (0x10056c688,
    /// key 0x1007761e8) around closure #1 0x10056c9c8 — the same inlined `proposal(for:in:)`
    /// (0x10056ca44, 0x10056ca90, 0x10056cadc, 0x10056cb44) — popped 0x10056c970, the
    /// replay released 0x10056c988; the result moved into the caller's Proposal temp
    /// (0x10056c84c / 0x10056cb6c). Resume (4) 0x10056bc34 pops `$trace` (0x10056bc70),
    /// builds the Golden 0x10056bcc4-0x10056c068: `file` as the relative path again
    /// (0x10056bccc-0x10056bd74), `name` = `newName` (field 1), `folder` = the
    /// destination's path under the folder (`getEnumTagSinglePayload` 0x10056bda0, `.some`
    /// → `path.dropFirst(folder.path.count)` 0x10056bdd0-0x10056be24, `.none` → "",
    /// 0x10056bdc4), `category.rawValue` (0x10056be4c), `kind` = `videoKind?.rawValue`
    /// (field 10, the tables 0x100621f80 / 0x100621fd0), `sure` (field 6), `summary`
    /// (field 4), `why` = `trace.lines` twice (lock 0x10056beac, empty → nil 0x10056bf10),
    /// `model` = `trace.model` (0x10056bf40-0x10056bf84), `seconds` = `start.duration(to:
    /// ContinuousClock.now)` (0x10056bf8c-0x10056bfac) as `Double(components.seconds) +
    /// Double(components.attoseconds) / 1e18` (0x10056bfb8-0x10056bfe8, the 1e18
    /// 0x43abc16d674ec800), `signals` = `trace.signals` (0x10056bfec-0x10056c00c);
    /// appended 0x10056c06c; the loop's back edge 0x10056c1ec (index + 1 at 0x10056c1f0,
    /// the next iteration 0x10056c20c-0x10056c414), the end 0x10056c134 releasing the
    /// files, the tidier and the settings and returning the array.
    public static func golden(_ folder: URL, settings: TidySettings, replay: [String: Tidier.ModelAnswer]?) async -> [Golden] {
        let files: [URL]
        if let data = try? Data(contentsOf: folder.appendingPathComponent("truth.json")),
           let truths = try? JSONDecoder().decode([Truth].self, from: data) {
            files = truths.filter { $0.copyOf == nil }.map { folder.appendingPathComponent($0.file) }
        } else {
            files = allFiles(in: folder).sorted { $0.path < $1.path }
        }
        // The reader is warmed only once the list is known (the await at the end of
        // the first resume, 0x10056b7f0-0x10056b84c, after the array is stored).
        await ContentReader.warmUp()
        var settings = settings
        settings.gathersEvents = false
        let tidier = Tidier(settings: settings, lessons: Lessons())
        var goldens: [Golden] = []
        for url in files {
            let trace = Tidier.Trace()
            let start = ContinuousClock.now
            let relpath = String(url.path.dropFirst(folder.path.count + 1))
            let proposal = await Tidier.$trace.withValue(trace) {
                if let replay = replay {
                    await Tidier.$replay.withValue(Tidier.Replay(replay[relpath], modelOn: !replay.isEmpty)) {
                        await tidier.proposal(for: url, in: url.deletingLastPathComponent())
                    }
                } else {
                    await tidier.proposal(for: url, in: url.deletingLastPathComponent())
                }
            }
            let taken = start.duration(to: ContinuousClock.now)
            goldens.append(Golden(
                file: String(url.path.dropFirst(folder.path.count + 1)),
                name: proposal.newName,
                folder: proposal.destinationFolder.map { String($0.path.dropFirst(folder.path.count)) } ?? "",
                category: proposal.category.rawValue,
                kind: proposal.videoKind?.rawValue,
                sure: proposal.sure,
                summary: proposal.summary,
                why: trace.lines.isEmpty ? nil : trace.lines,
                model: trace.model,
                seconds: Double(taken.components.seconds) + Double(taken.components.attoseconds) / 1e18,
                signals: trace.signals))
        }
        return goldens
    }

    /// Explains one file the way the florist sees it: what reading it took and showed,
    /// what the paper model says on its own, what was answered and why — one line each.
    /// Evidence: explain 0x100565518 (entry: the url 0x2b0, the settings 0x2b8, a URL
    /// temp 0x2d0, a Proposal temp 0x2e0, a PaperFields temp 0x2e8, two FileContent
    /// temps 0x2f8/0x300, four Instant temps 0x318-0x330, a FileFacts temp 0x340) →
    /// resume (1) 0x100565660: `FileInspector.facts(for: url)` (0x100565680),
    /// `Tidier(settings:lessons: Lessons())` (0x1005656c4-0x1005656e0, three empty
    /// arrays), `await ContentReader.warmUp()` (0x1005656e4, the relative pointer
    /// 0x10061a918); resume (3) 0x100565770: `ContinuousClock.now` (0x10056578c, the
    /// instant 0x330), a `Tidier.Trace` (0x100565790-0x10056580c), `Tidier.$trace`
    /// pushed (0x100565868) around closure #1 0x100567a74 = `ContentReader.read(facts)`
    /// (0x100567acc); resume (4) 0x1005658e8: the first line `facts.name + "  read in "
    /// + start.duration(to: ContinuousClock.now).description` (0x1005659a0-0x100565a1c)
    /// as a one-element array (the buffer 0x10056598c), `lines.append(contentsOf:
    /// trace.lines.map { "  look: " + $0 })` (0x100565a2c-0x100565b48, closure #2), the
    /// second instant (0x100565b50) and `ContentReader.deepen(facts, content)`
    /// (0x100565b9c). Resume (6) 0x100565be8: `content.heard` (field 24, 0x100565c44)
    /// → "heard in \(…): \(content.spoken.count) pieces" (the interpolation's literal
    /// capacity 0x16 = 22 = 18 + 2 × 2, 0x100565c78); "words: \(Classifier.judge(facts,
    /// content))" (0x100565d8c-0x100565df4, `_print_unlocked`); "labels: \(…)
    /// hints: \(…) theme: \(Theme.of(labels: content.imageLabels, text: content.text,
    /// faces: content.faceCount, largestFace: content.largestFace)?.rawValue ?? "none")"
    /// (capacity 0x20 = 32, 0x100565e4c; the nil tag 0xb at 0x100565f2c); then, only
    /// with a `duration` (the tag at 0x48, 0x100565f90, nil skips to 0x100566744): the
    /// video line `String(format: "video: %.0f s, %.0f×%.0f, still %.2f, frames %@",
    /// arguments: [duration, width, height, content.stillness, frames])` (the CVarArg
    /// buffer 0x100535fcc-0x10053609c: an Int 0 for a missing size 0x100566000, a
    /// CGFloat 0x100566054; frames = `goodFrames.map { String(format: "%.1f", $0)
    /// }.joined(separator: " ")` 0x1005660f8-0x1005661fc, closure #3), "sounds: " +
    /// (`content.sounds.map { "speech \(…), music \(…), quiet \(…), \(…)" } ?? "none"`)
    /// (capacity 0x21 = 33 = 25 + 2 × 4, closure #4), the record line (capacity
    /// 0x54 = 84 = 72 + 2 × 6, 0x1005663f4), "sort by itself: \(VideoReader.kind(name:
    /// facts.baseName, origins: facts.origins, content: content, screenCapture:
    /// facts.isScreenshot))" (0x1005666ac-0x100566708); the text line when the text is
    /// not empty (0x100566754, `prefix(200)` 0x100566780, newlines as " / "
    /// 0x1005667e4); "fields: " + `PaperFields.of(content).summary` (0x100566880);
    /// "codes: " + the codes mapped through closure #5 0x100567b10 (the kind names
    /// as its own switch — "sepaTranl" is the binary's spelling — then the payee or
    /// the flight, the written amount and the date, each after a space); "said: " +
    /// `String(content.said.prefix(200))` when spoken is not empty (0x100566a44); the
    /// third instant (0x100566afc), a new Trace pushed around closure #6 0x100567d64 =
    /// `tidier.proposal(for: url, in: url.deletingLastPathComponent())`. Resume (7)
    /// 0x100566da0: `lines.append(contentsOf: answer.lines)`, `PaperKinds.hypotheses(
    /// content.text)` reduced through closure #7 0x100567f80 (the label mapped as
    /// `PaperKinds.kind` maps it) and, when not empty, "paper model alone: " + the
    /// first three by value (closure #8, the `>` at 0x10057ca58's `fcmp`/`b.pl`) as
    /// `key + " " + String(format: "%.3f", value)` joined with ", " (0x100566f14-
    /// 0x10056714c); "answered in " + the third duration + ": " + `proposal.category.
    /// rawValue` + ", " + `source.rawValue` (appleIntelligence / basicRules /
    /// unchanged, 0x100567258-0x1005672ac) + ", " + (`sure` ? "sure" : "NOT SURE");
    /// "name: " + newName; "folder: " + (the destination's path without the source
    /// folder's path, or "stays") (0x1005673cc-0x1005674c8); "summary: " + summary;
    /// "why: " + the reasons as "kind: text" (the kinds' raw values 0x1005675c0-
    /// 0x10056763c); "doubts: " + the doubts when not empty (0x10056772c); the lines
    /// joined with "\n" (0x100567840).
    public static func explain(_ url: URL, settings: TidySettings) async -> String {
        let facts = FileInspector.facts(for: url)
        let tidier = Tidier(settings: settings, lessons: Lessons())
        await ContentReader.warmUp()
        let start = ContinuousClock.now
        let trace = Tidier.Trace()
        var content = await Tidier.$trace.withValue(trace) { await ContentReader.read(facts) }
        var lines = [facts.name + "  read in " + start.duration(to: ContinuousClock.now).description]
        lines.append(contentsOf: trace.lines.map { "  look: " + $0 })
        let deepenStart = ContinuousClock.now
        content = await ContentReader.deepen(facts, content)
        if content.heard {
            lines.append("heard in \(deepenStart.duration(to: ContinuousClock.now)): \(content.spoken.count) pieces")
        }
        lines.append("words: \(Classifier.judge(facts, content))")
        lines.append("labels: \(content.imageLabels)  hints: \(content.imageHints)  theme: \(Theme.of(labels: content.imageLabels, text: content.text, faces: content.faceCount, largestFace: content.largestFace)?.rawValue ?? "none")")
        if let duration = content.duration {
            var width: CVarArg = 0
            var height: CVarArg = 0
            if let size = content.pictureSize {
                width = size.width
                height = size.height
            }
            let frames = content.goodFrames.map { String(format: "%.1f", $0) }.joined(separator: " ")
            lines.append(String(format: "video: %.0f s, %.0f×%.0f, still %.2f, frames %@", arguments: [duration, width, height, content.stillness, frames]))
            lines.append("sounds: " + (content.sounds.map { "speech \($0.speech), music \($0.music), quiet \($0.quiet), \($0.others)" } ?? "none"))
            lines.append("record: camera \(content.camera ?? "-"), software \(content.software ?? "-"), artist \(content.artist ?? "-"), title \(content.documentTitle ?? "-"), chapters \(content.chapters.count), subtitles \(content.subtitles.count) chars")
            lines.append("sort by itself: \(VideoReader.kind(name: facts.baseName, origins: facts.origins, content: content, screenCapture: facts.isScreenshot))")
        }
        if !content.text.isEmpty {
            lines.append("text: " + content.text.prefix(200).replacingOccurrences(of: "\n", with: " / "))
        }
        lines.append("fields: " + PaperFields.of(content).summary)
        if let codes = content.codes {
            lines.append("codes: " + codes.map { code in
                let kind: String
                switch code.kind {
                case .boardingPass: kind = "boardingPass"
                case .sepaTransfer: kind = "sepaTranl"
                case .swissBill: kind = "swissBill"
                case .upi: kind = "upi"
                case .pix: kind = "pix"
                case .gstInvoice: kind = "gstInvoice"
                case .eInvoice: kind = "eInvoice"
                }
                return "\(kind) \(code.payee ?? code.flight ?? "") \(code.writtenAmount ?? "") \(code.date ?? "")"
            }.description)
        }
        if !content.spoken.isEmpty {
            lines.append("said: " + String(content.said.prefix(200)))
        }
        let answerStart = ContinuousClock.now
        let answer = Tidier.Trace()
        let proposal = await Tidier.$trace.withValue(answer) { await tidier.proposal(for: url, in: url.deletingLastPathComponent()) }
        lines.append(contentsOf: answer.lines)
        let scores = PaperKinds.hypotheses(content.text).reduce(into: [String: Double]()) { scores, guess in
            scores[(PaperKinds.fineKinds[guess.label] ?? FileCategory(rawValue: guess.label))?.rawValue ?? guess.label, default: 0] += guess.probability
        }
        if !scores.isEmpty {
            lines.append("paper model alone: " + scores.sorted { $0.value > $1.value }.prefix(3).map { $0.key + " " + String(format: "%.3f", $0.value) }.joined(separator: ", "))
        }
        lines.append("answered in " + answerStart.duration(to: ContinuousClock.now).description + ": " + proposal.category.rawValue + ", " + proposal.source.rawValue + ", " + (proposal.sure ? "sure" : "NOT SURE"))
        lines.append("name: " + proposal.newName)
        lines.append("folder: " + (proposal.destinationFolder.map { $0.path.replacingOccurrences(of: url.deletingLastPathComponent().path, with: "") } ?? "stays"))
        lines.append("summary: " + proposal.summary)
        lines.append("why: " + proposal.why.map { "\($0.kind.rawValue): \($0.text)" }.description)
        if !proposal.doubts.isEmpty {
            lines.append("doubts: " + proposal.doubts.description)
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Calibration

    /// One row per open truth: how the tidier did on each file, as text flags for a
    /// spreadsheet — whether it was right, sure, which source answered, what the rules
    /// and the paper model alone would have said and whether they agree, whether the
    /// document is known, and what the page looked like.
    /// Evidence: calibration 0x100568c9c (entry: the folder 0x3c0, the settings 0x3c8,
    /// the task switch 0x100568e50 into resume (1) 0x100568e54). Resume (1):
    /// `JSONDecoder()` (0x100568e84-0x100568e98), `folder.appendingPathComponent("truth.json")`
    /// (0x100568ec0), `try Data(contentsOf:)` (0x100568ed0; an error is released with
    /// everything else at 0x100568f7c and rethrown — the function `throws`), `try
    /// decode([Truth].self, from:)` (0x100568f60); the truths walked 0x100569088-0x1005691b0
    /// and the ones whose `copyOf` tag (0x128 = +0x80) is nil (0x1005690e4) and whose
    /// `group` (0x0b8 = +0x10) has no prefix "sealed" (0x100569100-0x100569114) are
    /// appended (`_createNewBuffer` 0x100569148 / 0x1005691c8); the list stored
    /// (0x490) and `await ContentReader.warmUp()` (the relative pointer 0x10061a918,
    /// `br` 0x100569238; resume (2) 0x100569240 switches on to (3) 0x100569288).
    /// Resume (3): the settings copied with the byte at +0x20 cleared (0x1005692d4),
    /// `Lessons()` as three empty arrays (0x1005692fc-0x100569318), the Tidier built
    /// twice (0x100569320-0x100569340), an empty count → `[]` returned (0x1005694dc-
    /// 0x100569504); per truth: `folder.appendingPathComponent(truth.file)` (0x1005693a8),
    /// `deletingLastPathComponent()` (0x1005693b4) and `Tidier.firstAnswer(for:in:)`
    /// (0x10056940c; the back edge 0x10056a1e4-0x10056a248 repeats it for the next
    /// truth, index 0x4a8 against count 0x4a0, `done` 0x10056a070); resume (5)
    /// 0x100569550: `sharpens` (field +0x34, 0x10056956c) → `Tidier.sharpened(_:in:)`
    /// (0x1005695c0, resume (6)/(7)), i.e. `proposal(for:in:)`; then
    /// `FileInspector.facts(for: url)` (0x1005695f4) and `await ContentReader.read(facts)`
    /// (0x100569634, resume (8)/(9) 0x100569758). Resume (9): `Classifier.judge(facts,
    /// content)` (0x10056979c), `PaperKinds.kind(of: content.text)` (0x1005697a8),
    /// `mistakes(in: proposal, against: truth)` (0x1005697bc, truth at 0x10), then a
    /// sixteen-pair array (0x220 bytes, 0x1005697d4-0x1005697e0) handed to
    /// `Dictionary(dictionaryLiteral:)` (0x100569f98, the specialized `Tf4g_n`):
    /// "file" (0x100569800) = `truth.file` (0x4b8/0x4c0); "group" (0x100569810) =
    /// `truth.group` (0x100569828); "right" (0x100569834) = `mistakes.isEmpty` (count
    /// 0x100569844, `cinc` 0x100569850) ? "1" : "0"; "kindRight" (0x10056985c) = no
    /// mistake with prefix "is " (the loop 0x10056988c-0x1005698e8, `hasPrefix` 0x1005698c4,
    /// "0" on a hit 0x1005698f4); "sure" (0x100569918) = `proposal.sure` (field +0x28,
    /// 0x100569924-0x100569934); "source" (0x10056993c) = `proposal.source.rawValue`
    /// (field +0x24; the three names built 0x100569958-0x1005699ac); "category"
    /// (0x1005699f8) = `proposal.category.rawValue` (field +0x1c, 0x100569a10); "rules"
    /// (0x100569a24) = a string starting empty (0x100569a38-0x100569a40) with
    /// `judged.category.rawValue` appended (0x100569a48-0x100569a54), ":" (0x100569a6c)
    /// and `judged.certainty` printed into it (0x100569a74-0x100569a98,
    /// `_print_unlocked` with the TextOutputStream witnesses) — `+= ":\(certainty)"`;
    /// "rulesAgree" (0x100569aa8) = `proposal.category == judged.category` (0x100569acc-
    /// 0x100569ad4); "known" (0x100569adc) = `Tidier.known(facts, content)` (0x100569afc)
    /// against a `.none` stored 0x100569b1c, unequal → "1" (0x100569be4 / 0x100569c54 /
    /// 0x100569cfc; `!= nil`); "classifier" (0x100569d0c) = `kind` nil → "" (tag 0x16 =
    /// 22 = the category's spare value, 0x100569d34-0x100569de0) else `kind.category.rawValue`
    /// (0x100569d44), ":" (0x100569d5c) and `String(format: "%.2f", kind.probability)`
    /// (0x100569db8) appended; "classifierAgree" (0x100569e08) = `proposal.category ==
    /// kind.category` (0x100569de8-0x100569e20); "paper" (0x100569e28) = `facts.type`
    /// (field +0x20) some (0x100569e40-0x100569e58) and `conforms(to: .image)`
    /// (0x100569e6c-0x100569e78) → `content.paper` (field +0x50) bit → "1" else "0",
    /// otherwise "1" (0x100569eb4); "scanned" (0x100569ec8) = `content.scanned` (field
    /// +0x40) or `content.paper` true (0x100569ee0-0x100569f04); "sender" (0x100569f0c)
    /// = `Letterhead.sender(content)` non-nil (0x100569f20-0x100569f34); "kindHeading"
    /// (0x100569f48) = `Letterhead.kindHeading(content)` non-nil (0x100569f6c-0x100569f80).
    /// The row is appended to the rows (0x100569fdc-0x10056a02c, `_consumeAndCreateNew`
    /// 0x10056a260), the loop's temporaries destroyed 0x10056a03c-0x10056a068.
    public static func calibration(_ folder: URL, settings: TidySettings) async throws -> [[String: String]] {
        let data = try Data(contentsOf: folder.appendingPathComponent("truth.json"))
        let truths = try JSONDecoder().decode([Truth].self, from: data)
        let open = truths.filter { $0.copyOf == nil && !$0.group.hasPrefix("sealed") }
        await ContentReader.warmUp()
        var settings = settings
        settings.gathersEvents = false
        let tidier = Tidier(settings: settings, lessons: Lessons())
        var rows: [[String: String]] = []
        for truth in open {
            let url = folder.appendingPathComponent(truth.file)
            let proposal = await tidier.proposal(for: url, in: url.deletingLastPathComponent())
            let facts = FileInspector.facts(for: url)
            let content = await ContentReader.read(facts)
            let judged = Classifier.judge(facts, content)
            let kind = PaperKinds.kind(of: content.text)
            let wrongs = mistakes(in: proposal, against: truth)
            var rules = ""
            rules += judged.category.rawValue
            rules += ":\(judged.certainty)"
            var classifier = ""
            if let kind {
                classifier = kind.category.rawValue
                classifier += ":"
                classifier += String(format: "%.2f", kind.probability)
            }
            let paper = facts.type?.conforms(to: .image) == true
            let row: [String: String] = [
                "file": truth.file,
                "group": truth.group,
                "right": wrongs.isEmpty ? "1" : "0",
                "kindRight": wrongs.contains { $0.hasPrefix("is ") } ? "0" : "1",
                "sure": proposal.sure ? "1" : "0",
                "source": proposal.source.rawValue,
                "category": proposal.category.rawValue,
                "rules": rules,
                "rulesAgree": judged.category == proposal.category ? "1" : "0",
                "known": Tidier.known(facts, content) != nil ? "1" : "0",
                "classifier": classifier,
                "classifierAgree": kind?.category == proposal.category ? "1" : "0",
                "paper": paper && content.paper != true ? "0" : "1",
                "scanned": content.scanned || content.paper == true ? "1" : "0",
                "sender": Letterhead.sender(content) != nil ? "1" : "0",
                "kindHeading": Letterhead.kindHeading(content) != nil ? "1" : "0",
            ]
            rows.append(row)
        }
        return rows
    }

    // MARK: - Timing

    /// How long a run over a folder takes: the files timed one by one (the
    /// reader warmed and the model prewarmed first), the slowest twelve, the
    /// time per kind of file, and the stopwatch's stages.
    /// Evidence: time 0x10056d66c (entry: folder 0x330, settings 0x338, two
    /// Proposal temps 0x348/0x350, three `UTType?` temps 0x358-0x368, a UTType temp
    /// 0x380, a FileFacts temp 0x390, four Instant temps 0x3a8-0x3c0). Resume (1)
    /// 0x10056d7f4: truth.json read with `try?` as in golden (0x10056d83c-0x10056d8f0),
    /// the truths without a `copyOf` mapped through `appendingPathComponent`
    /// (0x10056d9c4-0x10056db14), otherwise `allFiles(in:)` unsorted (0x10056d8fc);
    /// `Stopwatch.on = true` (the static `_on` 0x1007761c8 written 0x10056d934 through
    /// `swift_beginAccess`), `ContinuousClock.now` (0x10056d944, 0x3c0) and `await
    /// ContentReader.warmUp()` (the pointer 0x10061a918, `br` 0x10056d998). Resume (3)
    /// 0x10056dc58: `settings.useAppleIntelligence` (byte +0x29, 0x10056dc84) →
    /// `AppleIntelligence.prewarm()` (0x10056dc8c); the ready duration
    /// `readyStart.duration(to: .now)` (0x10056dcac-0x10056dcd0, kept at 0x410);
    /// `Stopwatch.shared.reset()` inlined (the once token 0x100774f30, the lock
    /// 0x10056dd08, `totals = [:]` through `dictionaryLiteral` 0x10056dd18 and
    /// `order = []` 0x10056dd58, unlock 0x10056dd64); the Tidier built twice
    /// (0x10056dda0-0x10056ddb8) and the run's start (0x10056ddc0, 0x3b0). An empty
    /// list jumps to the report (0x10056ddcc → 0x10056defc). Per file:
    /// `FileInspector.facts(for:)` (0x10056de2c) and the kind from `facts.type`
    /// (field +0x20): `conforms(to: .movie)` (0x10056de60-0x10056de6c) → "videos",
    /// `.image` (0x10056e0fc) → "pictures", `.pdf` (0x10056e1b4) → "PDFs", `.audio`
    /// (0x10056e4a8) → "recordings", otherwise "other files" (0x10056e4f8);
    /// `ContinuousClock.now` (0x10056e524, 0x3a8), `deletingLastPathComponent()`
    /// (0x10056e530) and `Tidier.firstAnswer` (0x10056e58c; resume (5) 0x10056ee64:
    /// `sharpens` → `sharpened` 0x10056eef8, resume (6)/(7)), the time taken
    /// `fileStart.duration(to: .now)` (0x10056ef78-0x10056ef80), `lastPathComponent`
    /// (0x10056ef9c) and the tuple `(name, kind, seconds)` with the seconds from
    /// `components` (0x10056efb0-0x10056f054, the attoseconds over 1e18) appended
    /// to the times (0x440-0x450); `index + 1 == count` → the report (0x10056f06c-
    /// 0x10056f074), else the next file (0x10056f258). The report: `start.duration(to:
    /// .now)` (0x10056df2c-0x10056df38), `String(format: "%d files in %.1f s (getting
    /// ready first took %.1f s)", count, total, ready)` (0x10056e088) starting the
    /// three-line array `[…, "", "Slowest files:"]` (count 3, capacity 6, 0x100603870;
    /// the empty string 0x10056e090, "Slowest files:" 0x10056e098), the times sorted
    /// by closure #3 = `$0.seconds > $1.seconds` (0x10056405c, the `fcmp` 0x100564118)
    /// and `prefix(12)` (`cmp x8, #0xc`, 0x10056e278) each `String(format: "  %6.2f
    /// s  %@", seconds, name)` (0x10056e298-0x10056e34c), `+= ["", "By kind:"]` (the
    /// stack array 0x10056e3cc-0x10056e3fc), then for each `Set(times.map(\.kind)).sorted()`
    /// (0x10056e400-0x10056e654) the `seconds` of that kind (the `kind` compare
    /// 0x10056e73c, the Doubles 0x10056e8dc), their sum over their count (0x10056e948-
    /// 0x10056e9e4) and `max()` (0x10056eadc, `?? 0` 0x10056eb04) in `String(format:
    /// "  %-12@ %3d files, %6.2f s each, %6.2f s at most", …)` (0x10056eb1c), then
    /// `+= ["", "Stages (a stage can sit inside another):"]` (0x10056ebe4-0x10056ec04),
    /// `Stopwatch.shared.report()` inlined (lock 0x10056ec04, its closure #1
    /// 0x10056ec14, unlock 0x10056ec40) appended (0x10056ecc0) and `joined(separator:
    /// "\n")` (0x10056ed1c).
    public static func time(_ folder: URL, settings: TidySettings) async -> String {
        let files: [URL]
        if let data = try? Data(contentsOf: folder.appendingPathComponent("truth.json")),
           let truths = try? JSONDecoder().decode([Truth].self, from: data) {
            files = truths.filter { $0.copyOf == nil }.map { folder.appendingPathComponent($0.file) }
        } else {
            files = allFiles(in: folder)
        }
        Stopwatch.on = true
        let readyStart = ContinuousClock.now
        await ContentReader.warmUp()
        if settings.useAppleIntelligence {
            AppleIntelligence.prewarm()
        }
        let ready = readyStart.duration(to: ContinuousClock.now)
        Stopwatch.shared.reset()
        let tidier = Tidier(settings: settings, lessons: Lessons())
        let start = ContinuousClock.now
        var times: [(name: String, kind: String, seconds: Double)] = []
        for url in files {
            let facts = FileInspector.facts(for: url)
            let kind: String
            if facts.type?.conforms(to: .movie) == true {
                kind = "videos"
            } else if facts.type?.conforms(to: .image) == true {
                kind = "pictures"
            } else if facts.type?.conforms(to: .pdf) == true {
                kind = "PDFs"
            } else if facts.type?.conforms(to: .audio) == true {
                kind = "recordings"
            } else {
                kind = "other files"
            }
            let fileStart = ContinuousClock.now
            _ = await tidier.proposal(for: url, in: url.deletingLastPathComponent())
            let taken = fileStart.duration(to: ContinuousClock.now)
            times.append((url.lastPathComponent, kind, Double(taken.components.seconds) + Double(taken.components.attoseconds) / 1e18))
        }
        let total = start.duration(to: ContinuousClock.now)
        var lines = [String(format: "%d files in %.1f s (getting ready first took %.1f s)",
                            files.count,
                            Double(total.components.seconds) + Double(total.components.attoseconds) / 1e18,
                            Double(ready.components.seconds) + Double(ready.components.attoseconds) / 1e18), "", "Slowest files:"]
        for taken in times.sorted(by: { $0.seconds > $1.seconds }).prefix(12) {
            lines.append(String(format: "  %6.2f s  %@", taken.seconds, taken.name))
        }
        lines += ["", "By kind:"]
        for kind in Set(times.map(\.kind)).sorted() {
            let seconds = times.filter { $0.kind == kind }.map(\.seconds)
            let each = seconds.reduce(0, +) / Double(seconds.count)
            let most = seconds.max() ?? 0
            lines.append(String(format: "  %-12@ %3d files, %6.2f s each, %6.2f s at most", kind, seconds.count, each, most))
        }
        lines += ["", "Stages (a stage can sit inside another):"]
        lines.append(Stopwatch.shared.report())
        return lines.joined(separator: "\n")
    }

    // MARK: - A run

    /// One scored run over a folder of truths: every file that is not a copy is
    /// proposed for and checked against its truth, copies are checked against the
    /// duplicates finder, and the result is a report — a line per group with the
    /// previous run's numbers when scores.json holds a run of the same label, the
    /// totals, the unsure and sure-but-wrong counts, the pictures named by their
    /// heading alone, and the wrong, unsure and heading files listed. Sealed groups
    /// (names starting "sealed") are counted but never shown. With `record`, the
    /// run's numbers are appended to scores.json.
    /// Evidence: run 0x100571308 (entry: folder 0x6e8, settings 0x6f0, label
    /// 0x6f8/0x700, only 0x708/0x710, lessons 0x718-0x728, record on the stack →
    /// 0x53e; a Past temp 0x740-0x770, two Proposal temps 0x7a8/0x7b0, five URL
    /// temps 0x7c0-0x7e0). Resume (1) 0x100571514: `try Data(contentsOf:
    /// appendingPathComponent("truth.json"))` (0x100571574-0x100571584, the error
    /// rethrown 0x100571638-0x10057174c), `try JSONDecoder().decode([Truth].self,
    /// from:)` (0x100571614), the truths kept whose group equals `only` when there
    /// is one (0x1005717d8-0x100571808, closure #1 inlined), the list stored (0x820)
    /// and `await ContentReader.warmUp()` (0x1005718ec-0x100571948). Resume (3)
    /// 0x1005719c8: the settings copied with the byte at +0x20 cleared (0x100571a40),
    /// the lessons copied, the Tidier built twice; `[String: Int]` twice and
    /// `[String: Double]` (0x100571ae0-0x100571af8) and `[URL: URL]` (0x100571b04)
    /// empty; the truths with a `copyOf` (0x100571b8c-0x100571c70, closure #2
    /// inlined) mapped through `deletingLastPathComponent` (0x100571c98-0x100571cf8,
    /// `stringByDeletingLastPathComponent` 0x100571ca4, closure #3 inlined) into a
    /// `Set` (0x100571d48); per folder: `on.appendingPathComponent` (0x100571ddc),
    /// `FileManager.default.contentsOfDirectory(at:includingPropertiesForKeys:
    /// options: 4)` (0x100571e28, errors converted and thrown 0x100572b50-0x100572b7c),
    /// `await Duplicates.findAll(in:)` (the pointer 0x100622768, `br` 0x100572c00;
    /// resume (4)/(5) 0x1005740fc) and `merge(_:uniquingKeysWith:)` with closure #4
    /// (0x100574178, the specialization 0x10057b52c). The loop over the kept truths
    /// (0x100572030-0x100571ffc, index 0x920 against the count 0x860): the groups in
    /// order of first appearance (`Sequence.contains` 0x1005720e8, appended
    /// 0x100572100-0x10057213c, kept at 0x970), `on.appendingPathComponent(truth.file)`
    /// (0x100572158), the start (0x100572160). A truth with a `copyOf` (0x10057217c):
    /// `copyOf.lastPathComponent` (0x100572378), `copies.first` whose key shares its
    /// `standardizedFileURL` with the file's (0x10057229c-0x1005722d8, the match
    /// 0x100572a18-0x100572a78 taking the value's `lastPathComponent`), then
    /// "taken for a copy of " (0x1005723ec-0x100572410) when the truth names no
    /// original, "not found as a copy of " (0x100572464-0x100572488) when the finder
    /// took it for another or did not find it, nothing when it agrees; the time
    /// (0x10057250c-0x10057254c) into the seconds and the group's count
    /// (0x100572578-0x10057273c); an empty note counts the file as shown
    /// (0x1005727e0-0x100572874); otherwise a "sealed" group (0x10057276c) adds to
    /// the sealed wrong (0x10057277c-0x1005727c0, the stack slot 0x8f8) and any other
    /// gets the line "  — " + file + ": " + notes joined with "; " (0x100572878-
    /// 0x100572948) into the wrong lines (0x948) without being shown. A truth without one: `Tidier.firstAnswer` (0x100572d00, resume
    /// (6)/(7) 0x100576448) and `sharpens` → `sharpened` (0x10057650c, resume
    /// (8)/(9) 0x100578cf4). Resume (7)/(9): `mistakes(in:against:)` (0x100576550),
    /// `isPicture` (0x100576574) → the pictures count (0x918) and `namedByHeading`
    /// (0x100576590) → the named count (0x910), a "sealed" group adding to the named
    /// sealed (0x958, 0x1005765b8-0x1005765d8) or else the line "  " + file + "  [" +
    /// `newName` + "]" (0x100576630-0x100576698); `sure` (field +0x28): sure and
    /// wrong → the sure-wrong count (0x900, 0x100576718), not sure and right → 0x8f0
    /// (0x100576798), not sure and wrong → 0x908 (0x100576750), both unless sealed
    /// (0x1005767cc) taking the line "  " + "✓"/"✗" (chosen at 0x100576834) + " " + file
    /// (0x100576808-0x100576874) into the unsure lines (0x950);
    /// the time and the group's counts (0x1005769d4-0x100576bec); no mistake → shown
    /// (0x100576c94-0x100576e90); a mistake in a "sealed" group → the sealed wrong
    /// (0x100576c20-0x100576c74); otherwise the wrong line "  — " + file + ": " + the
    /// mistakes joined with "; " and "  [" + the proposal's newName + "]" when it is
    /// not empty (0x100576d2c-0x100576f30, newName loaded at 0x100576564). The report (0x100572d04-): `["Scoreboard: " + label]`
    /// (0x100572da0-0x100572dd0), `scores.json` read with `try?` as `[Past]`
    /// (0x100572e00-0x100572ec0), the last past of this label (0x100572eec-0x100572fbc);
    /// per group `String(format: "%-26@ %3d of %3d  %3.0f%%  %5.1f s a file", group,
    /// shown, total, Double(shown) / Double(max(total, 1)) * 100, seconds /
    /// Double(max(total, 1)))` (0x100573280) and, when the past has the group
    /// (0x1005732a8-0x1005732fc, was[0] and was[1] trapped on at 0x100573324 /
    /// 0x10057337c), `+= "   (was \(was[0]) of \(was[1]) in “\(before?.label ?? "”)"`
    /// (0x100573308-0x100573454);
    /// `"%-26@ %3d of %3d  %3.0f%%"` over "Everything" and the running totals
    /// (0x1005735ec); `"“Not sure” on \(notSure + notSureWrong) files, \(notSureWrong)
    /// of them wrong; sure but wrong on \(sureWrong)."` (grow 0x43, 0x100573638);
    /// `"Named by their heading alone: \(named) of \(pictures) pictures renamed or
    /// kept"` (grow 0x42) with `+= " (\(namedSealed) of them sealed)"` when any
    /// (0x100577fd0-0x100578060 region in (7)) and `+= "."`; `+= ["", "Wrong:"]` and
    /// the wrong lines when there are any (0x10057ab00-0x10057ab44), `"Sealed groups:
    /// \(sealedWrong) wrong (not shown, never tuned on)."` when there are any
    /// (0x10057ab48-0x10057ac18), `+= ["", "“Not sure” (✓ right, ✗ wrong):"]` and the
    /// unsure lines (0x10057ac1c-0x10057ac84), `+= ["", "Named by their heading
    /// alone:"]` and the heading lines (0x10057ac88-0x10057acf0); `Past(label:
    /// date: .now, groups: Dictionary(uniqueKeysWithValues:), withModel:
    /// settings.useAppleIntelligence)` (0x10057ad04-0x10057aec4, the byte +0x29 at
    /// 0x10057ae94), and with `record` (0x53e, 0x10057af30) the pasts with it
    /// appended written through `try? JSONEncoder().encode` (0x10057afa4-0x10057afb4)
    /// and `try? … write(to: scores, options: [])` (0x10057afe4-0x10057affc) to the
    /// same `scores.json` URL (0x7c0); `joined(separator: "\n")` (0x10057b138).
    public static func run(on folder: URL, settings: TidySettings, label: String, only: String?,
                           lessons: Lessons, record: Bool) async throws -> String {
        let data = try Data(contentsOf: folder.appendingPathComponent("truth.json"))
        let truths = try JSONDecoder().decode([Truth].self, from: data)
        let kept = truths.filter { only == nil || $0.group == only }
        await ContentReader.warmUp()
        var settings = settings
        settings.gathersEvents = false
        let tidier = Tidier(settings: settings, lessons: lessons)
        var shown: [String: Int] = [:]
        var total: [String: Int] = [:]
        var seconds: [String: Double] = [:]
        var copies: [URL: URL] = [:]
        let folders = Set(kept.filter { $0.copyOf != nil }.map { $0.copyOf ?? "" }.map { ($0 as NSString).deletingLastPathComponent })
        for name in folders {
            let listed = try FileManager.default.contentsOfDirectory(at: folder.appendingPathComponent(name),
                                                                      includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
            copies.merge(await Duplicates.findAll(in: listed), uniquingKeysWith: { first, _ in first })
        }
        var groups: [String] = []
        var wrongLines: [String] = []
        var unsureLines: [String] = []
        var headingLines: [String] = []
        var notSure = 0, notSureWrong = 0, sureWrong = 0, sealedWrong = 0
        var pictures = 0, named = 0, namedSealed = 0
        for truth in kept {
            if !groups.contains(truth.group) {
                groups.append(truth.group)
            }
            let url = folder.appendingPathComponent(truth.file)
            let start = ContinuousClock.now
            let sealed = truth.group.hasPrefix("sealed")
            if let copyOf = truth.copyOf {
                var notes: [String] = []
                let wanted = (copyOf as NSString).lastPathComponent
                if let taken = copies.first(where: { $0.key.standardizedFileURL == url.standardizedFileURL })?.value.lastPathComponent {
                    if wanted.isEmpty {
                        notes = ["taken for a copy of " + taken]
                    } else if taken != wanted {
                        notes = ["not found as a copy of " + wanted]
                    }
                } else if !wanted.isEmpty {
                    notes = ["not found as a copy of " + wanted]
                }
                let taken = start.duration(to: ContinuousClock.now)
                seconds[truth.group, default: 0] += Double(taken.components.seconds) + Double(taken.components.attoseconds) / 1e18
                total[truth.group, default: 0] += 1
                if notes.isEmpty {
                    shown[truth.group, default: 0] += 1
                } else if sealed {
                    sealedWrong += 1
                } else {
                    wrongLines.append("  — " + truth.file + ": " + notes.joined(separator: "; "))
                }
                continue
            }
            let proposal = await tidier.proposal(for: url, in: url.deletingLastPathComponent())
            let wrongs = mistakes(in: proposal, against: truth)
            if isPicture(proposal) {
                pictures += 1
                if namedByHeading(proposal) {
                    named += 1
                    if sealed {
                        namedSealed += 1
                    } else {
                        headingLines.append("  " + truth.file + "  [" + proposal.newName + "]")
                    }
                }
            }
            if proposal.sure {
                if !wrongs.isEmpty {
                    sureWrong += 1
                }
            } else if wrongs.isEmpty {
                notSure += 1
                if !sealed {
                    unsureLines.append("  ✓ " + truth.file)
                }
            } else {
                notSureWrong += 1
                if !sealed {
                    unsureLines.append("  ✗ " + truth.file)
                }
            }
            let taken = start.duration(to: ContinuousClock.now)
            seconds[truth.group, default: 0] += Double(taken.components.seconds) + Double(taken.components.attoseconds) / 1e18
            total[truth.group, default: 0] += 1
            if wrongs.isEmpty {
                shown[truth.group, default: 0] += 1
            } else if sealed {
                sealedWrong += 1
            } else {
                var line = "  — " + truth.file + ": " + wrongs.joined(separator: "; ")
                if !proposal.newName.isEmpty {
                    line += "  [\(proposal.newName)]"
                }
                wrongLines.append(line)
            }
        }
        var lines = ["Scoreboard: " + label]
        let scores = folder.appendingPathComponent("scores.json")
        let pasts = try? JSONDecoder().decode([Past].self, from: Data(contentsOf: scores))
        let before = pasts?.last { $0.label == label }
        var shownSoFar = 0, totalSoFar = 0
        for group in groups {
            let right = shown[group, default: 0]
            let count = total[group, default: 0]
            shownSoFar += right
            totalSoFar += count
            var line = String(format: "%-26@ %3d of %3d  %3.0f%%  %5.1f s a file", group, right, count,
                              Double(right) / Double(max(count, 1)) * 100, (seconds[group] ?? 0) / Double(max(count, 1)))
            if let was = before?.groups[group] {
                line += "   (was \(was[0]) of \(was[1]) in “\(before?.label ?? "")”)"
            }
            lines.append(line)
        }
        lines.append(String(format: "%-26@ %3d of %3d  %3.0f%%", "Everything", shownSoFar, totalSoFar,
                            Double(shownSoFar) / Double(max(totalSoFar, 1)) * 100))
        lines.append("“Not sure” on \(notSure + notSureWrong) files, \(notSureWrong) of them wrong; sure but wrong on \(sureWrong).")
        var sealedNote = ""
        if namedSealed > 0 {
            sealedNote += " (\(namedSealed) of them sealed)"
        }
        lines.append("Named by their heading alone: \(named) of \(pictures) pictures renamed or kept\(sealedNote).")
        if !wrongLines.isEmpty {
            lines += ["", "Wrong:"]
            lines += wrongLines
        }
        if sealedWrong > 0 {
            lines.append("Sealed groups: \(sealedWrong) wrong (not shown, never tuned on).")
        }
        if !unsureLines.isEmpty {
            lines += ["", "“Not sure” (✓ right, ✗ wrong):"]
            lines += unsureLines
        }
        if !headingLines.isEmpty {
            lines += ["", "Named by their heading alone:"]
            lines += headingLines
        }
        let past = Past(label: label, date: .now,
                        groups: Dictionary(uniqueKeysWithValues: groups.map { ($0, [shown[$0] ?? 0, total[$0] ?? 0]) }),
                        withModel: settings.useAppleIntelligence)
        if record {
            var all = pasts ?? []
            all.append(past)
            _ = try? JSONEncoder().encode(all).write(to: scores, options: [])
        }
        return lines.joined(separator: "\n")
    }

}
