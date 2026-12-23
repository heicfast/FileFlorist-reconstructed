// TidyCore/Insights.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct Context: Codable, Equatable, Sendable {
    public let files: String
    public let now: String
    public let calendar: String
    public init(files: String, now: String, calendar: String) {
        self.files = files
        self.now = now
        self.calendar = calendar
    }
}

public struct Insight: Codable, Equatable, Sendable {
    public struct Month: Equatable, Sendable { public var id: String = "" }
    public struct Mini: Equatable, Sendable { public var id: String = "" }
    public struct Section: Equatable, Sendable { public var id: String = "" }
    public let kind: InsightKind
    public let relevance: Double
    public let figure: String
    public let figureLabel: String
    public let line: String
    public let months: [TidyCore.Insight.Month]
    public let monthUnit: MonthUnit
    public let sections: [TidyCore.Insight.Section]
    public let files: [Foundation.URL]
    public let minis: [TidyCore.Insight.Mini]
    public init(kind: InsightKind, relevance: Double, figure: String, figureLabel: String, line: String, months: [TidyCore.Insight.Month], monthUnit: MonthUnit, sections: [TidyCore.Insight.Section], files: [Foundation.URL], minis: [TidyCore.Insight.Mini]) {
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

public enum Insights { /* members from spec */ }


enum Habits {
    static func learn(from entries: [HistoryEntry]) -> [String: Date] { [:] }
}

