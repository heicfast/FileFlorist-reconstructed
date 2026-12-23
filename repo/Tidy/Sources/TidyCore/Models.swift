// TidyCore/Models.swift — data structures reconstructed from field metadata
import Foundation

/// Everything a file's own facts say: name, extension, size, dates, origins.
public struct FileFacts: Sendable {
    public var url: URL
    public var name: String
    public var baseName: String
    public var fileExtension: String
    public var type: String
    public var size: Int
    public var created: Date
    public var modified: Date
    public var origins: [String]
    public var isScreenshot: Bool

    public init(url: URL, name: String, baseName: String, fileExtension: String,
                type: String, size: Int, created: Date, modified: Date,
                origins: [String], isScreenshot: Bool) {
        self.url = url
        self.name = name
        self.baseName = baseName
        self.fileExtension = fileExtension
        self.type = type
        self.size = size
        self.created = created
        self.modified = modified
        self.origins = origins
        self.isScreenshot = isScreenshot
    }
}

/// What File Florist could read from inside a file.
public struct FileContent: Sendable {
    public var text: String
    public var documentTitle: String?
    public var imageLabels: [String]
    public var imageHints: [String]
    public var pageCount: Int?
    public var duration: Double?
    public var pictureSize: Double?
    public var faceCount: Int
    public var largestFace: Double
    public var taken: Date?
    public var latitude: Double?
    public var longitude: Double?
    public var scanned: Bool
    public var headings: [String]
    public var sender: String?
    public var locked: Bool?
    public var paper: Bool?
    public var pageKind: String?
    public var pageKindProbability: Double?
    public var codes: [PrintedCode]
    public var wordsMissed: Int?
    public var speechUnclear: String?
    public var unopenable: Bool
    public var spoken: [SpokenPiece]
    public var heard: String?
    public var heardAll: Bool
    public var sounds: [String]?
    public var goodFrames: [Double]
    public var stillness: Double?
    public var chapters: [String]
    public var subtitles: [String]
    public var note: String?
    public var artist: String?
    public var camera: String?
    public var software: String?
    public init() { }
}

/// What the model judged a file to be, once.
public struct Judgement: Codable, Sendable, Hashable {
    public var category: FileCategory
    public var title: String?
    public var date: Date?
    public var amount: String?
    public var summary: String
    public var theme: Theme?
    public var videoKind: VideoKind?
    public var saw: Bool

    public init(category: FileCategory, title: String? = nil, date: Date? = nil,
                amount: String? = nil, summary: String = "", theme: Theme? = nil,
                videoKind: VideoKind? = nil, saw: Bool = false) {
        self.category = category
        self.title = title
        self.date = date
        self.amount = amount
        self.summary = summary
        self.theme = theme
        self.videoKind = videoKind
        self.saw = saw
    }
}

/// What File Florist offers to do with one file.
public struct Proposal: Sendable, Identifiable {
    public var id: String
    public var original: URL
    public var newName: String
    public var destinationFolder: URL?
    public var category: FileCategory
    public var summary: String
    public var source: Reason
    public var sure: Bool
    public var why: [WhyLines]
    public var doubts: [String]
    public var sharpens: Bool

    public init(id: String = UUID().uuidString, original: URL, newName: String,
                destinationFolder: URL?, category: FileCategory, summary: String,
                source: Reason, sure: Bool, why: [WhyLines], doubts: [String],
                sharpens: Bool = false) {
        self.id = id
        self.original = original
        self.newName = newName
        self.destinationFolder = destinationFolder
        self.category = category
        self.summary = summary
        self.source = source
        self.sure = sure
        self.why = why
        self.doubts = doubts
        self.sharpens = sharpens
    }
}

/// Where a name came from: what was read, and how it was chosen.
public enum Reason: Codable, Hashable, Sendable {
    case written     // words read from inside
    case seen        // what a picture shows
    case heard       // what a recording says
    case taught      // you taught this
    case rules       // one of your rules
    case calendar    // calendar occasion
    case contacts    // contacts birthday
    case plain       // the file's own name and details
    case similar     // looked like others
}

/// One line of "Why This Name?": a heading and its detail.
public struct WhyLines: Hashable, Sendable {
    public var heading: String
    public var lines: [String]
    public init(heading: String, lines: [String]) {
        self.heading = heading
        self.lines = lines
    }
}

/// How sure the classifier was.
public enum Certainty: Int, Comparable, CaseIterable, Sendable {
    case weak
    case likely
    case certain

    public static func < (l: Certainty, r: Certainty) -> Bool { l.rawValue < r.rawValue }
}

/// Themes the AI or rules named a photo set with.
public enum Theme: String, Codable, Hashable, Sendable, CaseIterable {
    case nature, food, family, animals, sport, sports, travel, music, work, party
}

/// Kinds of video, named from what they show.
public enum VideoKind: String, Codable, Hashable, Sendable, CaseIterable {
    case cameraClip = "camera-clip"
    case screenRecording = "screen-recording"
    case meeting = "meeting"
    case reel = "reel"
    case musicVideo = "music-video"
    case film = "film"
}

/// A history entry for one change, as written to the SQLite store.
public struct HistoryEntry: Codable, Identifiable, Sendable, Hashable {
    public var id: Int64
    public var date: Date
    public var original: URL
    public var renamed: URL?
    public var category: FileCategory?
    public var names: [String]
    public var summary: String

    public init(id: Int64 = 0, date: Date, original: URL, renamed: URL?,
                category: FileCategory?, names: [String], summary: String) {
        self.id = id
        self.date = date
        self.original = original
        self.renamed = renamed
        self.category = category
        self.names = names
        self.summary = summary
    }
}

/// One payment read from an invoice or receipt.
public struct Payment: Codable, Identifiable, Sendable, Hashable {
    public var id: Int64
    public var date: Date
    public var amount: Double
    public var currency: String
    public var payee: String
    public var category: FileCategory
    public var url: URL

    public init(id: Int64 = 0, date: Date, amount: Double, currency: String,
                payee: String, category: FileCategory, url: URL) {
        self.id = id
        self.date = date
        self.amount = amount
        self.currency = currency
        self.payee = payee
        self.category = category
        self.url = url
    }
}

// TidySettings: fields from field metadata
public struct TidySettings: Equatable, Sendable {
    public var folderName: String { "" }
    public var renameFiles: Bool
    public var tagsFiles: Bool
    public var notesForSpotlight: Bool
    public var folderNames: String
    public var unsortedFolders: Set<String>
    public var rules: String
    public var gathersEvents: Bool
    public var coversEvents: Bool
    public var namesFromCalendar: Bool
    public var dateStyle: DateStyle
    public var datePosition: DatePosition
    public var separator: Separator
    public var includeAmount: Bool
    public var sortIntoFolders: Bool
    public var onlyUnclearNames: Bool
    public var useAppleIntelligence: Bool
    public var automatic: Bool
    public var timing: Timing
    public var sortByTheme: Bool
    public var gatherDuplicates: Bool
}

// SearchItem: fields from field metadata
public struct SearchItem: Equatable, Sendable {
    public var id: URL
    public var summary: String
    public var category: String
    public var date: Date
    public var folder: String
    public var labels: String
    public var faces: Int
    public var largestFace: Double
    public var text: String
    public var tags: String
    public var modified: Date
    public var size: Int
    public var vector: [Float]?
    public var spoken: String
    public var upcoming: String
}

// SimilarPhotos: fields from field metadata
public struct SimilarPhotos: Codable, Equatable, Sendable {
    public var best: URL
    public var others: String
}

// SortedFile: fields from field metadata
public struct SortedFile: Codable, Equatable, Sendable {
    public var id: String
    public var original: String
    public var group: String
}

// CalendarEvent: fields from field metadata
public struct CalendarEvent: Codable, Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
    public var allDay: Bool
}

// HistoryStore: fields from field metadata
public struct HistoryStore: Codable, Equatable, Sendable {
    public var fileURL: URL
    public var database: String
}

// InsightKind: fields from field metadata
public struct InsightKind: Codable, Equatable, Sendable {
    public var bills: String
    public var expiring: String
    public var spending: String
    public var trips: String
    public var tax: String
    public var studies: String
    public var memories: String
    public var screenshots: String
    public var videos: String
    public var storage: String
}

// MonthUnit: fields from field metadata
public struct MonthUnit: Codable, Equatable, Sendable {
    public var money: String
    public var count: String
    public var bytes: String
}

// OccasionKind: fields from field metadata
public struct OccasionKind: Codable, Equatable, Sendable {
    public var wedding: String
    public var birthday: String
    public var graduation: String
    public var christmas: String
    public var diwali: String
    public var halloween: String
    public var newYear: String
    public var concert: String
    public var festival: String
    public var sports: String
    public var party: String
    public var trip: String
}

// FileCommand: fields from field metadata
public struct FileCommand: Codable, Equatable, Sendable {
    public var files: String
    public var folder: String
}

// Moment: fields from field metadata
public struct Moment: Codable, Equatable, Sendable {
    public var taken: Foundation.Date?
    public var latitude: Double?
    public var longitude: Double?
    public var labels: String
    public var faces: Int
    public var text: String
}

/// SpeechTranscriber: referenced by demangled symbols; field layout not recovered.
public struct SpeechTranscriber: Codable, Equatable, Sendable {
    public var installedLocales: String { "" }
    public var supportedLocale: String { "" } }


/// DatePosition: reconstructed from field metadata.
public struct DatePosition: Equatable, Sendable {
    public var start: String
    public var end: String
    public init() { }
}

/// DateStyle: reconstructed from field metadata.
public struct DateStyle: Equatable, Sendable {
    public var day: String
    public var month: String
    public var none: String
    public init() { }
}

/// PrintedCode: reconstructed from field metadata.
public struct PrintedCode: Equatable, Sendable {
    public var kind: Kind
    public var payee: String?
    public var amount: Double?
    public var currency: String?
    public var reference: String?
    public var from: String?
    public var to: String?
    public var flight: String?
    public var dayOfYear: Int?
    public var date: String?
    public init() { }
}

/// Separator: reconstructed from field metadata.
public struct Separator: Equatable, Sendable {
    public var space: String
    public var dash: String
    public var underscore: String
    public init() { }
}

/// Timing: reconstructed from field metadata.
public struct Timing: Equatable, Sendable {
    public var arrival: String
    public var hourly: String
    public var evening: String
    public init() { }
}

