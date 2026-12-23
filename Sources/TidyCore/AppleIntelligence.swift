// TidyCore/AppleIntelligence.swift — the on-device model: is it there, and what it's asked
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif
#if canImport(FoundationModels)

public enum AppleIntelligence {

    /// What shape Apple Intelligence is in on this Mac, for the Settings pane.
    public enum Status: Hashable {
        case on
        case off
        case downloading
        case unavailable
        case unsupported

        /// Only "off" is something the user can change; the rest is up to the Mac.
        public var canBeFixedInSettings: Bool { self == .off }

        public var explanation: String {
            switch self {
            case .on: "Turned on"
            case .off: "Apple Intelligence is off. Turn it on in System Settings › Apple Intelligence & Siri."
            case .downloading: "Its model is downloading: that takes a while, and needs several gigabytes free."
            case .unavailable: "Apple Intelligence isn't available right now. File Florist uses its own rules until it is."
            case .unsupported: "This Mac can't run Apple Intelligence. File Florist names your files with its own rules instead."
            }
        }
    }

    /// The Settings pane where Apple Intelligence is switched on.
    public static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Siri-Settings")!

    public static var status: Status {
        guard let model = try? SystemLanguageModel() else { return .unsupported }
        switch model.availability {
        case .available: .on
        case .unavailable(.appleIntelligenceNotEnabled): .off
        case .unavailable(.modelNotReady): .downloading
        case .unavailable(.deviceNotEligible): .unsupported
        default: .unavailable
        }
    }

    /// Whether files can be shown to the model right now.
    public static var canSee: Bool { status == .on }

    /// How the model has been doing — timeouts, rests between asks.
    static let health = ModelHealth()

    /// One ask at a time, so the Mac stays responsive.
    static let lane = Lane(width: 1)

    public static func prewarm() {
        Task.detached(priority: .utility) { _ = try? SystemLanguageModel() }
    }

    static func timeouts() async -> Int {
        await health.timeouts
    }

    /// One sentence in your own words, turned into a rule — or nil if it can't be.
    public static func rule(from text: String) async throws -> Rule? {
        guard canSee else { return nil }
        let ai = try await lane.run {
            let session = try ModelSession()
            let instructions = Instructions("""
                You write filing rules for a Mac app, File Florist. Turn the one request into one rule.
                Kinds are the words: invoice, receipt, bank statement, tax, contract, id, ticket, resume, study, \
                spreadsheet, presentation, book, archive, audio, video, code, screenshot, photo, graphic, document, other.
                Words are single lowercase words to look for in file names. Extensions don't carry the dot.
                Places are the folders the rule applies in, like Desktop or Downloads; empty means everywhere.
                The folder is where matching files go, like Work/Bills; leave it empty unless the action moves them.
                """)
            let answer = try await session.respond(to: Prompt(text, instructions: instructions), generating: AIRule.self)
            return answer.content
        }
        let kinds = Set(ai.kinds.compactMap { FileCategory(rawValue: $0) })
        guard !kinds.isEmpty || !ai.words.isEmpty || !ai.extensions.isEmpty || !ai.places.isEmpty else { return nil }
        let action: Rule.Action = switch ai.action {
        case .move: .moveTo
        case .keepName: .keepName
        case .leaveAlone: .leaveAlone
        }
        return Rule(text: text, kinds: kinds, words: ai.words, extensions: ai.extensions,
                    places: ai.places, action: action, folder: ai.folder)
    }
}

// The shapes answers come in, each filled field by field with guided generation.

@Generable
struct AIAnswer {
    @Guide("The answer, in plain words, a sentence or two")
    let answer: String
    @Guide("The numbers of the files, in the order they were listed, that the answer comes from")
    let files: [Int]
}

@Generable
struct AIDocument {
    @Guide("What the document is for, one short phrase")
    let purpose: String
    @Guide("The kind of document it is")
    let kind: AIKind
    @Guide("A clear name for it, title case, no date or extension")
    let title: String
    @Guide("The date written in it, like 12 March 2026; empty if there is none")
    let date: String
    @Guide("The amount it is for, like €12.40; empty if there is none")
    let amount: String
}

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
struct AIOccasionName {
    @Guide("A short name for the occasion, like Maria's birthday")
    let name: String
}

@Generable
struct AIOutline {
    @Guide("A title for the whole set of points")
    let title: String
    @Guide("The points, each one line, in order")
    let parts: [String]
}

@Generable
struct AIPicture {
    @Guide("What the picture shows, a sentence")
    let summary: String
    @Guide("A clear name for the picture, title case, no extension")
    let title: String
    @Guide("The kind of picture it is")
    let kind: AIPictureKind
    @Guide("What the picture is of")
    let theme: AITheme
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
struct AIPictureDetail {
    @Guide("The one thing the picture is of, a short phrase")
    let subject: String
}

@Generable
struct AIRecording {
    @Guide("What the recording says, a sentence or two")
    let summary: String
    @Guide("A clear name for the recording, title case, no extension")
    let title: String
}

@Generable
struct AIRule {
    @Guide("The kinds of files the rule covers, from the list given")
    let kinds: [String]
    @Guide("Single lowercase words to look for in file names")
    let words: [String]
    @Guide("File extensions to match, without the dot")
    let extensions: [String]
    @Guide("The folders the rule applies in, like Desktop or Downloads; empty means everywhere")
    let places: [String]
    @Guide("What File Florist does with a file that fits")
    let action: AIRuleAction
    @Guide("The folder files go into, like Work/Bills; empty unless the action moves them")
    let folder: String
}

@Generable
enum AIRuleAction {
    case move
    case leaveAlone
    case keepName
}

@Generable
struct AISummary {
    @Guide("The points worth saying, each one line")
    let points: [String]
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
struct AIVerdict {
    @Guide("What the document is for, one short phrase")
    let purpose: String
    @Guide("The kind of document it is")
    let kind: AIKind
}

@Generable
struct AIVideo {
    @Guide("What the video shows, a sentence")
    let summary: String
    @Guide("A clear name for the video, title case, no extension")
    let title: String
    @Guide("The kind of video it is")
    let kind: AIVideoKind
    @Guide("What the video is of")
    let theme: AITheme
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

@Generable
struct AIWrittenPicture {
    @Guide("What the picture shows, a sentence")
    let summary: String
    @Guide("The kind of thing in it, a short phrase")
    let whatItIs: String
    @Guide("Which one of those things it is, a short phrase")
    let whichOne: String
    @Guide("A clear name for the picture, title case, no extension")
    let title: String
    @Guide("The kind of picture it is")
    let kind: AIPictureKind
    @Guide("What the picture is of")
    let theme: AITheme
}


public enum Status: String, Codable, CaseIterable {
    case ready, notEnabled, notSupported, preparing, unavailable
}

#else
/// Fallback when the SDK lacks FoundationModels (older toolchains).
public enum AppleIntelligence {
    public enum Status: Hashable {
        case on, off, downloading, unavailable, unsupported
        public var canBeFixedInSettings: Bool { self == .off }
    }
    public static func status() -> Status { .unsupported }
}
#endif
