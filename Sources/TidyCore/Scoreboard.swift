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
        let name = Classifier.plain(proposal.newName.deletingPathExtension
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
    /// 0x3a0/0x3a8, four URL temps 0x3c0-0x3d8) → `await ContentReader.warmUp()`
    /// (the relative async function pointer 0x10061a918 → warmUp's Tf4d_n 0x1003def38,
    /// `br` at 0x10056b84c; resume (2) 0x10056b854 switches on to (3) 0x10056b89c).
    /// Resume (1) 0x10056b400: `folder.appendingPathComponent("truth.json")` (small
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
    /// 0x10056b724 with the count). Resume (3): the settings copied four times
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
        await ContentReader.warmUp()
        let files: [URL]
        if let data = try? Data(contentsOf: folder.appendingPathComponent("truth.json")),
           let truths = try? JSONDecoder().decode([Truth].self, from: data) {
            files = truths.filter { $0.copyOf == nil }.map { folder.appendingPathComponent($0.file) }
        } else {
            files = allFiles(in: folder).sorted { $0.path < $1.path }
        }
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
}
