// TidyCore/Insights.swift — reconstructed from binary reflection metadata + symbols
// Evidence: __swift5_fieldmd (Insight 10 fields + nested Month/Mini/Row/Section/MonthUnit,
// InsightFile, InsightKind 10 cases, Insights.Context)
import Foundation

/// The kinds of insight File Florist can surface.
public enum InsightKind: String, Codable, CaseIterable, Sendable {
    case bills, expiring, spending, trips, tax, studies, memories, screenshots, videos, storage
}

/// One file distilled for insight-making.
public struct InsightFile: Sendable {
    public let url: URL
    public let category: FileCategory?
    public let date: Date
    public let size: Int64
    public let folder: String
    public let details: KeyDetails?
    public let suggestedName: String?

    public init(url: URL, category: FileCategory?, date: Date, size: Int64,
                folder: String, details: KeyDetails?, suggestedName: String?) {
        self.url = url
        self.category = category
        self.date = date
        self.size = size
        self.folder = folder
        self.details = details
        self.suggestedName = suggestedName
    }
}

/// One insight: a figure, a line, and what backs it.
public struct Insight: Identifiable, Equatable, Sendable {
    public let kind: InsightKind
    public let relevance: Double
    public let figure: String
    public let figureLabel: String
    public let line: String
    public let months: [Insight.Month]
    public let monthUnit: Insight.MonthUnit
    public let sections: [Insight.Section]
    public let files: [URL]
    public let minis: [Insight.Mini]

    public var id: String { kind.rawValue }

    /// One month of a charted series.
    public struct Month: Equatable, Sendable {
        public let start: Date
        public let value: Double
        public init(start: Date, value: Double) {
            self.start = start
            self.value = value
        }
    }

    /// What a month's numbers count.
    public enum MonthUnit: Equatable, Sendable {
        case money, count, bytes
    }

    /// A small figure shown beside the headline.
    public struct Mini: Equatable, Sendable {
        public let value: String
        public let label: String
        public init(value: String, label: String) {
            self.value = value
            self.label = label
        }
    }

    /// One line inside a section.
    public struct Row: Equatable, Sendable {
        public let title: String
        public let detail: String
        public let value: String
        public let fraction: Double?
        public let date: Date?
        public let urgent: Bool
        public let files: [URL]
        public init(title: String, detail: String, value: String, fraction: Double?,
                    date: Date?, urgent: Bool, files: [URL]) {
            self.title = title
            self.detail = detail
            self.value = value
            self.fraction = fraction
            self.date = date
            self.urgent = urgent
            self.files = files
        }
    }

    /// A titled group of rows.
    public struct Section: Equatable, Sendable {
        public let title: String
        public let note: String?
        public let rows: [Insight.Row]
        public init(title: String, note: String?, rows: [Insight.Row]) {
            self.title = title
            self.note = note
            self.rows = rows
        }
    }

    public init(kind: InsightKind, relevance: Double, figure: String, figureLabel: String,
                line: String, months: [Insight.Month], monthUnit: Insight.MonthUnit,
                sections: [Insight.Section], files: [URL], minis: [Insight.Mini]) {
        self.kind = kind
        self.relevance = relevance
        self.figure = figure
        self.figureLabel = figureLabel
        self.line = line
        self.months = months
        self.monthUnit = monthUnit
        self.sections = sections
        self.files = files
        self.minis = minis
    }
}

/// The making of insights from files.
public enum Insights {
    /// What the insights are made from.
    public struct Context {
        public let files: [InsightFile]
        public let now: Date
        public let calendar: Calendar

        public init(files: [InsightFile], now: Date, calendar: Calendar) {
            self.files = files
            self.now = now
            self.calendar = calendar
        }
    }

    /// Turn files into insights, best first.
    public static func make(_ context: Context) -> [Insight] {
        []
    }
}

/// Places on the disk everyone shares, with the names users know them by.
/// Evidence: statics in TidyCore/Insights — displayName(_:) at 0x1000b41b0
/// (specialized with Arg[1] dead), freeSpace(at:), statics home/desktop/
/// pictures/documents/downloads, cached `names: [URL: String]` and
/// `free: [URL: (bytes: Int64?, at: Date)]` maps
/// (module-cache discriminators _7A7FCEE484EA5A8C6DAF27FC2EBE4E70).
public enum DiskFacts {
    /// The names users know the standard places by, cached after first ask.
    private static var names: [URL: String] = [:]
    /// Free-space samples, so the number settles instead of flickering.
    private static var free: [URL: (bytes: Int64?, at: Date)] = [:]

    /// The home folder of whoever is running the app.
    public static var home: URL { FileManager.default.homeDirectoryForCurrentUser }

    /// The Desktop.
    public static var desktop: URL { home.appendingPathComponent("Desktop") }

    /// The Documents folder.
    public static var documents: URL { home.appendingPathComponent("Documents") }

    /// The Pictures folder.
    public static var pictures: URL { home.appendingPathComponent("Pictures") }

    /// The Downloads folder.
    public static var downloads: URL { home.appendingPathComponent("Downloads") }

    /// The name a folder shows in the Finder, localized when the Mac is.
    public static func displayName(_ url: URL) -> String {
        if let cached = names[url] { return cached }
        let name = FileManager.default.displayName(atPath: url.path)
        names[url] = name
        return name
    }

    /// Bytes free on the volume that holds the URL, or nil when unknown.
    /// Cached for a minute at a time so the figure settles.
    public static func freeSpace(at url: URL) -> Int64? {
        let now = Date()
        if let sample = free[url], now.timeIntervalSince(sample.at) < 60 {
            return sample.bytes
        }
        let values = (try? url.resourceValues(forKeys: [.volumeAvailableCapacityKey]))?.volumeAvailableCapacity
        let bytes = values.map(Int64.init)
        free[url] = (bytes, now)
        return bytes
    }
}
