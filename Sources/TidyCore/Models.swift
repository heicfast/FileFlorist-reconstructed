import Foundation
import AVFoundation
import CoreGraphics
import FoundationModels
import PDFKit
import UniformTypeIdentifiers
import Vision

// TidyCore/AppleIntelligence.swift — the on-device model: is it there, and what it's asked
// TidyCore/Codes.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd descriptors + demangled symbols
// TidyCore/ContentReader.swift — reading what a file says inside: words, pictures, pages
// TidyCore/Language.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Mini.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// TidyCore/Models.swift — data structures reconstructed from field metadata
// TidyCore/Profile.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

/// Why File Florist decided something: the kind of reason, and the line it adds.
public struct Reason: Codable, Hashable, Sendable {
    public let kind: Kind
    public let text: String

    public init(kind: Kind, text: String) {
        self.kind = kind
        self.text = text
    }

    /// The kinds of reasons: what was read, shown, heard, or taught.
    public enum Kind: String, Codable, Hashable, Sendable {
        case heard
        case seen
        case read
        case from
        case record
        case learned
    }
}

// MonthUnit: fields from field metadata
@Generable
enum AIKind {
    case invoice
    case receipt
    case bankStatement
    case taxDocument
    case contract
    case idDocument
    case ticket
    case resume
    case studyMaterial
    case otherDocument
}

@Generable
struct AIDocument {
    @Guide(description: "In one short sentence, what is this file for? What does it do for its owner?")
    var purpose: String
    @Guide(description: "The kind of file, by what it IS, not by words it merely mentions.")
    var kind: AIKind
    @Guide(description: "What the file is, in 2 to 7 words: the kind of paper it is, with the company, person, product or place it names. No dates, amounts or file extensions.")
    var title: String
    @Guide(description: "The main date printed in the content, like the invoice, statement or signing date, as yyyy-MM-dd. Empty when no date is printed.")
    var date: String
    @Guide(description: "For invoices and receipts only: the final total with its currency symbol, exactly as printed. Empty otherwise.")
    var amount: String
}

@Generable
struct AIVerdict {
    @Guide(description: "In one short sentence, what is this file for? What does it do for its owner?")
    var purpose: String
    @Guide(description: "The kind of file, by what it IS, not by words it merely mentions.")
    var kind: AIKind
}

extension AIKind {
    /// The kind a category asks the model for: the nine document kinds keep
    /// their names, every later category (document onward) is `otherDocument`.
    /// Evidence: TidyCore.AIKind.init(TidyCore.FileCategory) 0x1004ee150
    /// (`<Arg[1] = Dead>`): the category's tag passes when below 9 (`csel w0, w0, #9, lo`),
    /// else 9 — a switch the compiler folded to that select.
    init(_ category: FileCategory) {
        switch category {
        case .invoice: self = .invoice
        case .receipt: self = .receipt
        case .bankStatement: self = .bankStatement
        case .taxDocument: self = .taxDocument
        case .contract: self = .contract
        case .idDocument: self = .idDocument
        case .ticket: self = .ticket
        case .resume: self = .resume
        case .studyMaterial: self = .studyMaterial
        default: self = .otherDocument
        }
    }
}

extension FileCategory {
    /// The category a model kind names: the same nine names, `otherDocument`
    /// being `document`. Evidence: ModelJudge.verdict 0x1004d6b18 stores the
    /// answer's `kind` byte straight into the Judgement — the conversion is
    /// the identity on tags (0-8 same-named, 9 → 9).
    init(_ kind: AIKind) {
        switch kind {
        case .invoice: self = .invoice
        case .receipt: self = .receipt
        case .bankStatement: self = .bankStatement
        case .taxDocument: self = .taxDocument
        case .contract: self = .contract
        case .idDocument: self = .idDocument
        case .ticket: self = .ticket
        case .resume: self = .resume
        case .studyMaterial: self = .studyMaterial
        case .otherDocument: self = .document
        }
    }
}

@Generable
enum AIPictureKind {
    case photo
    case graphic
    case invoice
    case receipt
    case ticket
    case idDocument
    case otherDocument
}

@Generable
enum AITheme {
    case people
    case food
    case travel
    case nature
    case animals
    case style
    case spaces
    case sport
    case music
    case work
    case text
    case none
}

@Generable
struct AIPictureDetail {
    @Guide(description: "Exactly what it is, in 1 to 4 words: the sport for a ball, the kind of bird, flower or animal, the dish.")
    var subject: String
}

@Generable
enum AIVideoKind {
    case camera
    case screenRecording
    case meeting
    case social
    case music
    case film
    case tutorial
    case gameplay
    case other
}

/// The kinds of files File Florist sorts. Case names, order and raw values are the
/// binary's (rawValue getter 0x1004f7870: every raw value is the case name).
public enum FileCategory: String, Codable, CaseIterable, Hashable, Sendable {
    case invoice
    case receipt
    case bankStatement
    case taxDocument
    case contract
    case idDocument
    case ticket
    case resume
    case studyMaterial
    case document
    case screenshot
    case photo
    case graphic
    case spreadsheet
    case presentation
    case ebook
    case installer
    case archive
    case audio
    case video
    case code
    case other

    /// Screenshots, pictures and sound clips are dated by creation, not by printed dates.
    var datedByCreation: Bool {
        switch self {
        case .screenshot, .photo, .graphic, .audio, .video: true
        default: false
        }
    }

    /// Invoices and receipts carry an amount.
    var carriesAmount: Bool {
        switch self {
        case .invoice, .receipt: true
        default: false
        }
    }

    public var label: String {
        switch self {
        case .invoice: "Invoice"
        case .receipt: "Receipt"
        case .bankStatement: "Bank statement"
        case .taxDocument: "Tax document"
        case .contract: "Contract"
        case .idDocument: "ID document"
        case .ticket: "Ticket or booking"
        case .resume: "Résumé"
        case .studyMaterial: "Study material"
        case .document: "Document"
        case .screenshot: "Screenshot"
        case .photo: "Photo"
        case .graphic: "Graphic"
        case .spreadsheet: "Spreadsheet"
        case .presentation: "Presentation"
        case .ebook: "Book"
        case .installer: "Installer"
        case .archive: "Archive"
        case .audio: "Audio"
        case .video: "Video"
        case .code: "Code"
        case .other: "Other"
        }
    }

    public var plural: String {
        switch self {
        case .studyMaterial, .audio, .code, .other: label
        case .ticket: "Tickets and bookings"
        default: label + "s"
        }
    }

    /// The folder this category sorts into (nil keeps the loose top level).
    public var folderName: String? {
        switch self {
        case .invoice, .receipt, .bankStatement, .taxDocument: "Finance"
        case .idDocument: "Personal"
        case .ticket: "Travel"
        case .contract, .resume, .studyMaterial, .document, .spreadsheet, .presentation: "Documents"
        case .screenshot: "Screenshots"
        case .photo, .graphic: "Images"
        case .ebook: "Books"
        case .installer: "Installers"
        case .archive: "Archives"
        case .audio: "Audio"
        case .video: "Video"
        case .code: "Code"
        case .other: nil
        }
    }
}

/// Everything a file's own facts say: name, extension, size, dates, origins.
public struct FileFacts: Sendable {
    public var url: URL
    public var name: String
    public var baseName: String
    public var fileExtension: String
    public var type: UTType?
    public var size: Int64
    public var created: Date
    public var modified: Date
    public var origins: [String]
    public var isScreenshot: Bool

    init(url: URL, name: String, baseName: String, fileExtension: String,
                type: UTType?, size: Int64, created: Date, modified: Date,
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

extension FileContent {
    /// The words one Vision reading found, joined for the text field.
    public var said: String {
        spoken.map(\.text).joined(separator: " ")
    }
}

/// What a recording sounds like: speech, music, quiet, and other named sounds.
public struct Soundscape: Codable, Hashable, Sendable {
    public var speech: Double
    public var music: Double
    public var quiet: Double
    public var others: [String]

    public init(speech: Double = 0, music: Double = 0, quiet: Double = 0, others: [String] = []) {
        self.speech = speech
        self.music = music
        self.quiet = quiet
        self.others = others
    }
}

/// What File Florist could read from inside a file.
public struct FileContent: Codable, Sendable {
    public var text: String = ""
    public var documentTitle: String?
    public var imageLabels: [String] = []
    public var imageHints: [String] = []
    public var pageCount: Int?
    public var duration: Double?
    public var pictureSize: CGSize?
    public var faceCount: Int = 0
    public var largestFace: Double = 0
    public var taken: Date?
    public var latitude: Double?
    public var longitude: Double?
    public var scanned: Bool = false
    public var headings: [String] = []
    public var sender: String?
    public var locked: Bool?
    public var paper: Bool?
    public var pageKind: String?
    public var pageKindProbability: Double?
    public var codes: [PrintedCode]?
    public var wordsMissed: Bool = false
    public var speechUnclear: Bool?
    public var unopenable: Bool?
    public var spoken: [SpokenPiece] = []
    public var heard: Bool = false
    public var heardAll: Bool = false
    public var sounds: Soundscape?
    public var goodFrames: [Double] = []
    public var stillness: Double = 0
    public var chapters: [String] = []
    public var subtitles: String = ""
    public var note: String?
    public var artist: String?
    public var camera: String?
    public var software: String?

    /// The theme the vision labels point at.
    /// Evidence: TidyCore.FileContent.theme.getter 0x1004f9230 — imageLabels'
    /// buffer (x0 = +0x20), text (+0, +8), faceCount (+0x68), largestFace
    /// (+0x70) tail-called into Theme.of(labels:text:faces:largestFace:).
    public var theme: Theme? {
        Theme.of(labels: imageLabels, text: text, faces: faceCount, largestFace: largestFace)
    }

    /// Nothing was read or recognised.
    /// Evidence: TidyCore.FileContent.isEmpty.getter 0x1004f9244 — text.count,
    /// documentTitle's nil word (+0x18), imageLabels' count, then the fields
    /// at metadata offsets 0x6c/0x7c/0x88/0x84 = spoken, goodFrames, subtitles,
    /// chapters, each `count == 0`, any non-empty one returning false.
    public var isEmpty: Bool {
        text.isEmpty && documentTitle == nil && imageLabels.isEmpty && spoken.isEmpty
            && goodFrames.isEmpty && subtitles.isEmpty && chapters.isEmpty
    }

    public init() { }

}

public struct Proposal: Sendable, Identifiable, Equatable {  // derived == (TidyCore.Proposal.__derived_struct_equals)
    public let original: URL
    public var newName: String
    public var destinationFolder: URL?
    public var category: FileCategory
    public var summary: String
    public var source: Proposal.Source
    public var sure: Bool
    public var why: [Reason]
    public var doubts: [String]
    public var sharpens: Bool
    public var videoKind: VideoKind?
    public var amount: String?
    public var rule: String?
    public var moment: Moment?
    public var occasion: String?

    public var id: URL { original }

    /// Where events gather, by name.
    /// Evidence: TidyCore.Proposal.eventsFolder.unsafeMutableAddressor —
    /// the getter 0x1004fcc7c builds the small string "Events" (0x7374/0x6e65/
    /// 0x7645, count 6).
    public static let eventsFolder = "Events"

    /// Where duplicates wait, by name.
    /// Evidence: duplicatesFolder getter 0x1004fcc60 — "Duplicates" (count 10).
    public static let duplicatesFolder = "Duplicates"

    /// Whether the file would land in another folder.
    /// Evidence: TidyCore.Proposal.moves.getter 0x1004fd3d0 — the optional
    /// destinationFolder is unwrapped (nil → false, 0x1004fd480), both
    /// standardizedFileURL (0x1004fd494/0x1004fd4ac) and compared with ==
    /// through the Hashable witness (0x1004fd4f0); the result is inverted
    /// (eor w8, w20, #1 @0x1004fd510).
    public var moves: Bool {
        destinationFolder.map {
            $0.standardizedFileURL != original.deletingLastPathComponent().standardizedFileURL
        } ?? false
    }

    /// Whether the file would get another name.
    /// Evidence: TidyCore.Proposal.renames.getter 0x1004fcbe4 — newName (field
    /// offset vector +0x14) against original.lastPathComponent (0x1004fcc04)
    /// by _stringCompareWithSmolCheck expecting equal, inverted (eor #1).
    public var renames: Bool {
        newName != original.lastPathComponent
    }

    /// The tag the destination folder carries: a theme's or video kind's folder
    /// name, or the folder inside it when the file lands one level deeper.
    /// Evidence: TidyCore.Proposal.tagName.getter 0x1004fcc90 — nil when
    /// destinationFolder is nil (getEnumTagSinglePayload, 0x1004fcd28) or its
    /// lastPathComponent is duplicatesFolder ("Duplicates", 0x7544 6c70 6369
    /// 7461); eventsFolder ("Events") as the parent's name returns "Events"
    /// (0x1004fcd98-0x1004fcdfc); otherwise `Set(Theme.allCases.map(\.folderName)
    /// + VideoKind.allCases.compactMap(\.folderName))` (the 11 folder names at
    /// 0x1004fce28-0x1004fd0f4, then append(contentsOf:) of the 9 video names
    /// 0x1004fd160-0x1004fd334, Set.init 0x1004fd350) contains the last
    /// component → the parent's name (0x1004fd394), else the component itself
    /// (0x1004fd3c8).
    public var tagName: String? {
        guard let folder = destinationFolder else { return nil }
        if folder.lastPathComponent == Proposal.duplicatesFolder { return nil }
        if folder.deletingLastPathComponent().lastPathComponent == Proposal.eventsFolder {
            return Proposal.eventsFolder
        }
        let names = Set(Theme.allCases.map(\.folderName) + VideoKind.allCases.compactMap(\.folderName))
        return names.contains(folder.lastPathComponent)
            ? folder.deletingLastPathComponent().lastPathComponent
            : folder.lastPathComponent
    }

    /// Where the file would end up.
    /// Evidence: TidyCore.Proposal.target.getter 0x1004fd6f4 — a nil
    /// destinationFolder takes original.deletingLastPathComponent()
    /// (0x1004fd778), otherwise the folder itself; then appendingPathComponent(
    /// newName) (0x1004fd7a8, field offset vector +0x14).
    public var target: URL {
        (destinationFolder ?? original.deletingLastPathComponent()).appendingPathComponent(newName)
    }

    /// Whether anything about the file would change: its name or its folder.
    /// Evidence: TidyCore.Proposal.changesSomething.getter 0x1004fd534 —
    /// newName against original.lastPathComponent (0x1004fd5d8, with the
    /// slow string compare at 0x1004fd5fc), else the same standardized
    /// destination comparison as moves (0x1004fd650-0x1004fd6ac).
    public var changesSomething: Bool {
        newName != original.lastPathComponent || moves
    }

    public enum Source: String, Equatable, Sendable {
        case appleIntelligence
        case basicRules
        case unchanged
    }

    public init(original: URL, newName: String, destinationFolder: URL? = nil,
                category: FileCategory, summary: String = "", source: Proposal.Source = .basicRules,
                sure: Bool = false, why: [Reason] = [], doubts: [String] = [],
                sharpens: Bool = false, videoKind: VideoKind? = nil, amount: String? = nil,
                rule: String? = nil, moment: Moment? = nil, occasion: String? = nil) {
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
        self.videoKind = videoKind
        self.amount = amount
        self.rule = rule
        self.moment = moment
        self.occasion = occasion
    }
}

// TidySettings: fields from field metadata
public struct TidySettings: Codable, Equatable, Sendable {
    /// Every default folder, once each, in category order.
    /// Evidence: TidySettings.folders.unsafeMutableAddressor 0x1004fea38 →
    /// swift_once 0x1004fe718 — FileCategory.allCases.compactMap(\.folderName)
    /// (a 22-way jump table at 0x10061f152; the .other tag branches straight
    /// to the increment, 0x1004fe8a4), then a first-occurrence dedupe whose
    /// inner loop compares against every kept name (0x1004fe95c-0x1004fe988).
    public static let folders: [String] = FileCategory.allCases.compactMap(\.folderName).reduce(into: [String]()) {
        if !$0.contains($1) { $0.append($1) }
    }

    public var renameFiles: Bool
    public var tagsFiles: Bool
    public var notesForSpotlight: Bool
    public var folderNames: [String: String]
    public var unsortedFolders: Set<String>
    public var rules: [Rule]
    public var gathersEvents: Bool
    public var coversEvents: Bool
    public var namesFromCalendar: Bool
    public var dateStyle: DateStyle
    public var datePosition: DatePosition
    public var separator: Separator = .space
    public var includeAmount: Bool
    public var sortIntoFolders: Bool
    public var onlyUnclearNames: Bool
    public var useAppleIntelligence: Bool
    public var automatic: Bool
    public var timing: Timing
    public var sortByTheme: Bool
    public var gatherDuplicates: Bool

    /// The defaults are the binary's TidySettings.init() (0x1004ff1a4 → the
    /// specialization 0x1005083e0), read from its stores: renameFiles /
    /// tagsFiles 1, 1 (strh 0x101), notesForSpotlight 1 (+2), empty
    /// folderNames / unsortedFolders / rules (+8, +0x10, +0x18), gathersEvents
    /// 1 / coversEvents 1 / namesFromCalendar 0 / dateStyle 0 (.day) (str
    /// 0x101 at +0x20), datePosition 1 (.end) / separator 0 (.space) (strh 1
    /// at +0x24), includeAmount 1 / sortIntoFolders 1 / onlyUnclearNames 1 /
    /// useAppleIntelligence 1 (stur 0x01010101 at +0x26), automatic 0 /
    /// timing 0 (.arrival) / sortByTheme 1 / gatherDuplicates 1 (stur
    /// 0x01010000 at +0x2a). The rebuilt had .start, namesFromCalendar true
    /// and onlyUnclearNames false.
    public init(renameFiles: Bool = true, tagsFiles: Bool = true, notesForSpotlight: Bool = true,
                folderNames: [String: String] = [:], unsortedFolders: Set<String> = [],
                rules: [Rule] = [], gathersEvents: Bool = true, coversEvents: Bool = true,
                namesFromCalendar: Bool = false, dateStyle: DateStyle = .day,
                datePosition: DatePosition = .end, separator: Separator = .space,
                includeAmount: Bool = true, sortIntoFolders: Bool = true,
                onlyUnclearNames: Bool = true, useAppleIntelligence: Bool = true,
                automatic: Bool = false, timing: Timing = .arrival, sortByTheme: Bool = true,
                gatherDuplicates: Bool = true) {
        self.renameFiles = renameFiles
        self.tagsFiles = tagsFiles
        self.notesForSpotlight = notesForSpotlight
        self.folderNames = folderNames
        self.unsortedFolders = unsortedFolders
        self.rules = rules
        self.gathersEvents = gathersEvents
        self.coversEvents = coversEvents
        self.namesFromCalendar = namesFromCalendar
        self.dateStyle = dateStyle
        self.datePosition = datePosition
        self.separator = separator
        self.includeAmount = includeAmount
        self.sortIntoFolders = sortIntoFolders
        self.onlyUnclearNames = onlyUnclearNames
        self.useAppleIntelligence = useAppleIntelligence
        self.automatic = automatic
        self.timing = timing
        self.sortByTheme = sortByTheme
        self.gatherDuplicates = gatherDuplicates
    }

    /// The keys whose values differ between two settings structs, by their
    /// JSON. Evidence (0x1004ffec8): JSONEncoder().encode → JSONSerialization
    /// .jsonObject → `as? [String: Any]` (dynamicCast 6, else `[:]`), twice;
    /// Set(x.keys).union(y.keys).filter — closure #1 (0x100500278) copies
    /// x[key] / y[key] (missing → differing), bridges both with
    /// _bridgeAnythingToObjectiveC and compares with `isEqual:`.
    public static func differing(_ a: TidySettings, _ b: TidySettings) -> Set<String> {
        func object(_ settings: TidySettings) -> [String: Any] {
            guard let data = try? JSONEncoder().encode(settings) else { return [:] }
            return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        }
        let x = object(a), y = object(b)
        return Set(x.keys).union(y.keys).filter { key in
            switch (x[key] as AnyObject?, y[key] as AnyObject?) {
            case let (vx?, vy?):
                if let nx = vx as? NSObject { return !nx.isEqual(vy) }
                return vx !== vy
            default: return true
            }
        }
    }

    /// The settings with only what the user chose kept from `self`; every
    /// other key comes from the defaults (TidyCore.TidySettings.keeping at
    /// 0x100500488: self and TidySettings() are both run through
    /// JSONEncoder → JSONSerialization, the chosen keys are carried over and
    /// the result is decoded again; a failure leaves self as it was).
    public func keeping(_ chosen: Set<String>) -> TidySettings {
        func object(_ settings: TidySettings) -> [String: Any]? {
            guard let data = try? JSONEncoder().encode(settings) else { return nil }
            return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        }
        guard let own = object(self), var merged = object(TidySettings()) else { return self }
        for key in chosen { if let value = own[key] { merged[key] = value } }
        guard let data = try? JSONSerialization.data(withJSONObject: merged),
              let kept = try? JSONDecoder().decode(TidySettings.self, from: data) else { return self }
        return kept
    }

    public enum Timing: String, Codable, CaseIterable, Sendable {
        case arrival, hourly, evening
    }

    public enum DateStyle: String, Codable, CaseIterable, Sendable {
        case day, month, none
    }

    public enum DatePosition: String, Codable, CaseIterable, Sendable {
        case start, end
    }

    public enum Separator: String, Codable, CaseIterable, Sendable {
        case space, dash, underscore

        /// The character itself.
        /// Evidence: TidySettings.Separator.character.getter 0x1004fe220 —
        /// the tag picks one word from the table 0x100620640 = [0x20, 0x2d,
        /// 0x5f] and the second word is always 0xE100000000000000 (one ASCII
        /// character).
        public var character: String {
            switch self {
            case .space: return " "
            case .dash: return "-"
            case .underscore: return "_"
            }
        }
    }

    /// The folder this kind goes into — your name for it, else the kind's own.
    /// Evidence: TidySettings.folderName(for:) 0x1004feab8 (528 B): a 22-way
    /// jump table (0x10061f168) over the category picks the default with
    /// small strings — Finance (invoice/receipt/bankStatement/taxDocument),
    /// Documents (contract/resume/studyMaterial/document/spreadsheet/
    /// presentation), Personal (idDocument), Travel (ticket), Screenshots,
    /// Images (photo/graphic), Books, Installers, Archives, Audio, Video,
    /// Code — and .other returns nil straight away (its slot jumps past the
    /// body to 0x1004fecb4); `unsortedFolders.contains(base)` → nil (0x1004fec08,
    /// the +0x10 field); `folderNames[category.rawValue] ?? base` (the find
    /// at 0x1004fec38 on the +0x8 field); `NameBuilder.sanitize` (0x1004fec68);
    /// an empty result is nil (0x1004fec7c-0x1004feca0). Our earlier version
    /// returned only the override, so with default settings every destination
    /// was nil and the rebuilt renamed files without moving any (run
    /// 52829721990's practice tree).
    public func folderName(for category: FileCategory) -> String? {
        guard let base = category.folderName else { return nil }
        if unsortedFolders.contains(base) { return nil }
        let name = NameBuilder.sanitize(folderNames[category.rawValue] ?? base)
        return name.isEmpty ? nil : name
    }
}

/// What can go wrong while sorting.
public enum TidyError: Error, Equatable, LocalizedError, Sendable {
    case missing(URL)
    case timedOut

    /// Evidence (session 40, continued 19): errorDescription.getter 0x100500cc4 (212 B) — the
    /// payload-less case (storeEnumTagSinglePayload, whichCase 1, 0x100500ce8) returns the
    /// 31-byte literal "Reading the file took too long." (0x1006d5c40, 0x100500cfc); the
    /// `.missing` branch grows the string to 28 (0x100500d28), appends the 3-byte "“"
    /// (0xe29c80e2… i.e. U+201C, 0x100500d38), `url.lastPathComponent` (0x100500d4c) and the
    /// 23-byte "” is no longer there." (0x1006d5c60, 0x100500d64).
    public var errorDescription: String? {
        switch self {
        case .missing(let url): "“\(url.lastPathComponent)” is no longer there."
        case .timedOut: "Reading the file took too long."
        }
    }
}

/// What a batch's put-back had to say about the files that fought back.
/// Evidence: enum in TidyCore/Models.o — statics list([String]) -> String,
/// summary(missing: [URL], failed: [(file: URL, error: Error)]) -> String?,
/// notSorted([(file: URL, error: Error)]) -> String?. The message formats are
/// the localized "%lld files couldn't be put back: %@. The first said: %@"
/// and "%lld files couldn't be sorted: %@. The first said: %@".
public enum UndoReport {

    /// A joined list of names, for when only names were asked for.
    static func list(_ names: [String]) -> String {
        names.joined(separator: ", ")
    }

    /// What to say after a put-back: nil when everything went quietly.
    public static func summary(missing: [URL], failed: [(file: URL, error: Error)]) -> String? {
        let trouble = missing + failed.map(\.file)
        guard !trouble.isEmpty else { return nil }
        let first = failed.first.map { "\($0.file.lastPathComponent): \($0.error.localizedDescription)" }
            ?? missing.first?.lastPathComponent ?? ""
        return String(format: "%lld files couldn't be put back: %@. The first said: %@",
                      trouble.count, trouble.map(\.lastPathComponent).joined(separator: ", "), first)
    }

    /// What to say when a sort left files behind.
    public static func notSorted(_ failed: [(file: URL, error: Error)]) -> String? {
        guard !failed.isEmpty else { return nil }
        let first = "\(failed[0].file.lastPathComponent): \(failed[0].error.localizedDescription)"
        return String(format: "%lld files couldn't be sorted: %@. The first said: %@",
                      failed.count, failed.map { $0.file.lastPathComponent }.joined(separator: ", "), first)
    }
}

public struct FileDescription: Equatable, Sendable {
    public var title: String
    public var date: Date?
    public var amount: String?
    public var category: FileCategory
    public var summary: String
    public var undated: Bool
    public var settled: Bool
    public var theme: Theme?

    public init(title: String, date: Date? = nil, amount: String? = nil,
                category: FileCategory, summary: String = "", undated: Bool = false,
                settled: Bool = false, theme: Theme? = nil) {
        self.title = title
        self.date = date
        self.amount = amount
        self.category = category
        self.summary = summary
        self.undated = undated
        self.settled = settled
        self.theme = theme
    }
}
