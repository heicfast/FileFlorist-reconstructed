import Foundation
import UniformTypeIdentifiers

// TidyCore/Scoreboard.swift — keeping score: golden answers, ground truth, past runs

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
}
