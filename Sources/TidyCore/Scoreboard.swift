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

    /// Whether a proposal's new name is the heading read off the page: an image whose
    /// new name, stripped of its extension and any trailing date, repeats the words of
    /// the "read" reason (plain on both sides).
    /// Evidence (session 40, continued 19): the 4-byte entry 0x100565514 tail-calls the
    /// specialization 0x10057efd8 (1180 B): `UTType(filenameExtension: original.pathExtension,
    /// conformingTo: .data)` (0x10057f0ac-0x10057f0d0), a nil type ends with false
    /// (0x10057f0ec-0x10057f108), `conforms(to: .image)` (0x10057f10c-0x10057f140, false →
    /// false); `why` (field offset slot 0x2c) is walked for the first reason whose kind byte
    /// is 2 = `.read` (0x10057f164-0x10057f18c, none → false); `newName` (slot 0x14) through
    /// `stringByDeletingPathExtension` (0x10057f1a8), `replacingOccurrences(of:
    /// "\s*\d{4}-\d{2}-\d{2}(\s+\d+)?$", with: "", options: 0x400 = .regularExpression)`
    /// (0x10057f1dc-0x10057f240) and `Classifier.plain` (0x10057f260) is compared with the
    /// reason's text through `Classifier.plain(...).trimmingCharacters(in: .whitespaces)`
    /// (0x10057f26c-0x10057f2a8; empty → false, 0x10057f2dc) — equal, or equal to it with
    /// "screen shot " (11 chars, 0x10057f31c-0x10057f33c) or " screenshot" (0x10057f3e4-0x10057f410)
    /// appended (String.append 0x1005f9638; `_stringCompareWithSmolCheck` expecting equal,
    /// 0x1005f30c / 0x10057f3b0 / 0x10057f450).
    public static func namedByHeading(_ proposal: Proposal) -> Bool {
        guard let type = UTType(filenameExtension: proposal.original.pathExtension, conformingTo: .data),
              type.conforms(to: .image),
              let read = proposal.why.first(where: { $0.kind == .read }) else { return false }
        let heading = Classifier.plain(read.text).trimmingCharacters(in: .whitespaces)
        guard !heading.isEmpty else { return false }
        let named = Classifier.plain(proposal.newName.deletingPathExtension
            .replacingOccurrences(of: #"\s*\d{4}-\d{2}-\d{2}(\s+\d+)?$"#, with: "", options: .regularExpression))
        return named == heading || named == heading + "screen shot " || named == heading + " screenshot"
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

    /// Whether the proposal moves a picture (0x10057ee98): the new file's extension
    /// read as a UTType conforming to .data, asked whether it conforms to .image.
    static func isPicture(_ proposal: Proposal) -> Bool {
        UTType(filenameExtension: proposal.original.pathExtension, conformingTo: .data)?.conforms(to: .image) ?? false
    }

    /// Whether a screenshot was named after the heading read on it (0x10057efd8) — the
    /// new name with its extension and trailing date removed, flattened, equals a
    /// `.read` reason's flattened text, with " screenshot" allowed after it.
    public static func namedByHeading(_ proposal: Proposal) -> Bool {
        guard isPicture(proposal) else { return false }
        let name = Classifier.plain((proposal.newName as NSString).deletingPathExtension
            .replacingOccurrences(of: #"\s*\d{4}-\d{2}-\d{2}(\s+\d+)?$"#, with: "", options: .regularExpression))
        for reason in proposal.why where reason.kind == .read {
            let heading = Classifier.plain(reason.text)
            guard !heading.trimmingCharacters(in: .whitespaces).isEmpty else { continue }
            if name == heading || name == heading + "screenshot " || name == heading + " screenshot" { return true }
        }
        return false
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
}
