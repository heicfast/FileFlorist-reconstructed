import Foundation
import FoundationModels

// TidyCore/AppleIntelligence.swift — the on-device model: is it there, and what it's asked
// TidyCore/Lane.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (concurrency lane accounting)
// TidyCore/ModelHealth.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + demangled symbols (Apple Intelligence readiness)

/// One ask at a time, so the Mac stays responsive: a counting lane of width one.
public actor Lane {
    var free: Int
    var waiting: [CheckedContinuation<(), Never>] = []

    public init(width: Int) {
        self.free = width
    }

    func enter() async {
        if free > 0 {
            free -= 1
        } else {
            await withCheckedContinuation { (continuation: CheckedContinuation<(), Never>) in
                waiting.append(continuation)
            }
        }
    }

    func leave() {
        if let next = waiting.first {
            waiting.removeFirst()
            next.resume()
        } else {
            free += 1
        }
    }

    /// Run one piece of work alone in the lane.
    public func run<A: Sendable>(_ work: @Sendable () async throws -> A) async throws -> A {
        await enter()
        defer { leave() }
        return try await work()
    }
}

/// How the model has been doing: timeouts, failures, and rests between asks.
public actor ModelHealth {
    public var missed: Int = 0
    public var timeouts: Int = 0
    var restingUntil: ContinuousClock.Instant?
    public var trouble: Int = 0
    var failures: Int = 0

    public init() {}

    public func timedOut() {
        timeouts += 1
        missed += 1
    }

    public func failed() {
        failures += 1
        missed += 1
    }
}

@Generable
enum AIRuleAction {
    case move
    case leaveAlone
    case keepName
}

@Generable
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

@Generable
struct AIOccasionName {
    @Guide(description: "A short name for the occasion, like Maria's birthday")
    let name: String
}

public enum AppleIntelligence {

    /// What shape Apple Intelligence is in on this Mac, for the Settings pane.
    public enum Status: Hashable {
        case ready
        case notEnabled
        case notSupported
        case preparing
        case unavailable

        /// Only "notEnabled" is something the user can change; the rest is up to the Mac.
        public var canBeFixedInSettings: Bool { self == .notEnabled }

        public var explanation: String {
            switch self {
            case .ready: "Turned on"
            case .notEnabled: "Apple Intelligence is off. Turn it on in System Settings › Apple Intelligence & Siri."
            case .preparing: "Its model is downloading: that takes a while, and needs several gigabytes free."
            case .unavailable: "Apple Intelligence isn't available right now. File Florist uses its own rules until it is."
            case .notSupported: "This Mac can't run Apple Intelligence. File Florist names your files with its own rules instead."
            }
        }
    }

    /// The Settings pane where Apple Intelligence is switched on.
    public static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Siri-Settings")!

    public static var status: Status {
        switch SystemLanguageModel.default.availability {
        case .available: .ready
        case .unavailable(.appleIntelligenceNotEnabled): .notEnabled
        case .unavailable(.modelNotReady): .preparing
        case .unavailable(.deviceNotEligible): .notSupported
        default: .unavailable
        }
    }

    /// Whether files can be shown to the model right now.
    public static var canSee: Bool { status == .ready }

    /// How the model has been doing — timeouts, rests between asks.
    static let health = ModelHealth()

    /// One ask at a time, so the Mac stays responsive.
    static let lane = Lane(width: 1)

    public static func prewarm() {
        Task.detached(priority: .utility) { _ = LanguageModelSession(model: SystemLanguageModel.default) }
    }

    static func timeouts() async -> Int {
        await health.timeouts
    }

    /// One sentence in your own words, turned into a rule — or nil if it can't be.
    public static func rule(from text: String) async throws -> Rule? {
        guard canSee else { return nil }
        let ai = try await lane.run {
            let instructions = """
                You write filing rules for a Mac app, File Florist. Turn the one request into one rule.
                Kinds are the words: invoice, receipt, bank statement, tax, contract, id, ticket, resume, study, \
                spreadsheet, presentation, book, archive, audio, video, code, screenshot, photo, graphic, document, other.
                Words are single lowercase words to look for in file names. Extensions don't carry the dot.
                Places are the folders the rule applies in, like Desktop or Downloads; empty means everywhere.
                The folder is where matching files go, like Work/Bills; leave it empty unless the action moves them.
                """
            let session = LanguageModelSession(model: SystemLanguageModel.default, tools: [], instructions: instructions)
            let answer = try await session.respond(to: text, generating: AIRule.self)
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
