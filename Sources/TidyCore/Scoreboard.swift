import Foundation

// TidyCore/Scoreboard.swift — keeping score: golden answers, ground truth, past runs

/// The florist's scorekeeping: what a golden run answered, what the truth says,
/// and snapshots of past runs kept to see whether things got better or worse.
public enum Scoreboard {

    /// One file's answer in a golden run: what it was called, where it went, how sure.
    public struct Golden: Codable {
        public let file: String
        public let name: String
        public let folder: String
        public let category: String
        public let kind: String?
        public let sure: Bool
        public let summary: String
        public let why: [String]?
        public let model: Tidier.ModelAnswer?
        public let seconds: Double?
        public let signals: [String: Double]?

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
        public let file: String
        public let group: String
        public let category: String?
        public let videoKind: String?
        public let theme: String?
        public let nameHas: [String]?
        public let nameAlsoHas: [String]?
        public let nameAvoids: [String]?
        public let amount: String?
        public let copyOf: String?
        public let datesInPaper: [String]?
        public let sumsInPaper: [String]?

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
    public struct Past: Codable {
        public let label: String
        public let date: Date
        public let groups: [String: [Int]]
        public let withModel: Bool?

        public init(label: String, date: Date, groups: [String: [Int]], withModel: Bool?) {
            self.label = label
            self.date = date
            self.groups = groups
            self.withModel = withModel
        }
    }
}
