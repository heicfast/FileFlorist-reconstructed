import Foundation
import FoundationModels

// TidyCore/AppleIntelligence.swift — the on-device model: is it there, and what it's asked
// TidyCore/Lane.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (concurrency lane accounting)
// TidyCore/ModelHealth.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (Apple Intelligence readiness)

public final class Lane: @unchecked Sendable {
    public var free: Int
    public var waiting: [String]

    public init(free: Int = 0, waiting: [String] = []) {
        self.free = free
        self.waiting = waiting
    }
}

public final class ModelHealth: @unchecked Sendable {
    public var ready: Bool
    public var status: String
    public var lastChecked: Date?

    public init(ready: Bool = false, status: String = "unknown", lastChecked: Date? = nil) {
        self.ready = ready
        self.status = status
        self.lastChecked = lastChecked
    }
}

enum AIRuleAction {
    case move
    case leaveAlone
    case keepName
}

struct AIRule {
    @Guide(description: "The kinds of files the rule covers, from the list given")
    let kinds: [String]
    @Guide(description: "Single lowercase words to look for in file names")
    let words: [String]
    @Guide(description: "File extensions to match, without the dot")
    let extensions: [String]
    @Guide(description: "The folders the rule applies in, like Desktop or Downloads; empty means everywhere")
    let places: [String]
    @Guide(description: "What File Florist does with a file that fits")
    let action: AIRuleAction
    @Guide(description: "The folder files go into, like Work/Bills; empty unless the action moves them")
    let folder: String
}

struct AIOccasionName {
    @Guide(description: "A short name for the occasion, like Maria's birthday")
    let name: String
}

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
