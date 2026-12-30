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

    private func enter() async {
        if free > 0 {
            free -= 1
        } else {
            await withCheckedContinuation { (continuation: CheckedContinuation<(), Never>) in
                waiting.append(continuation)
            }
        }
    }

    private func leave() {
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
    var missed: Int = 0
    public var timeouts: Int = 0
    var restingUntil: ContinuousClock.Instant?
    public var trouble: Int = 0
    var failures: Int = 0

    init() {}

    func timedOut() {
        timeouts += 1
        missed += 1
    }

    func failed() {
        failures += 1
        missed += 1
    }

    /// An ask ended well (or the trouble was not the model's): the rest is
    /// lifted, the trouble and the failures forgotten.
    /// Evidence: ModelJudge.ask closure #1, resume (5) 0x1004df2ac on the
    /// actor: `str xzr, [x19, #0x70]` (trouble = 0), `str xzr, [x19, x9]` with
    /// x9 the `failures` offset (0x10076f368), a `.none` `Instant?` stored
    /// (`storeEnumTagSinglePayload`, whichCase 1, 0x1004df2f0) and taken into
    /// `restingUntil` (0x1004df328) — inlined at the hop site, so its own name
    /// is gone (OPEN, `recovered` is our word).
    func recovered() {
        trouble = 0
        failures = 0
        restingUntil = nil
    }

    /// A file went by while the model was resting: one more trouble to count
    /// against the answer that is being waited for (`Tidier.sharpened`'s resting
    /// branch, resume (8) 0x1005bbcc0 does `trouble += 1` on the actor in one
    /// hop — a mutation an `await health.trouble += 1` cannot spell (an inout
    /// access to an isolated property), so the original called a method; its
    /// name was inlined away — OPEN, `troubled` is our word for it).
    func troubled() {
        trouble += 1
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
    @Guide(description: "Kinds of file the rule is about, using only these words: receipt, invoice, statement, tax, contract, passport, ticket, resume, notes, spreadsheet, presentation, screenshot, photo, book, installer, archive, audio, video, code, document. Empty for any kind.")
    var kinds: [String]
    @Guide(description: "Names, companies or words that must appear in the file, like 'Uber'. Empty if none.")
    var words: [String]
    @Guide(description: "File extensions without the dot, like 'pdf'. Empty if none.")
    var extensions: [String]
    @Guide(description: "Desktop, Downloads or Documents, only when the sentence names that folder. Usually empty.")
    var places: [String]
    @Guide(description: "What to do with those files: move them somewhere, leave them alone entirely (not renamed, not moved), or keep their names (don't rename).")
    var action: AIRuleAction
    @Guide(description: "For move: the folder to put them in, like 'Finance/Rides'. Empty otherwise.")
    var folder: String
}

@Generable
struct AIOccasionName {
    @Guide(description: "The name, 2 to 5 words.")
    var name: String
}

public enum AppleIntelligence {

    /// What shape Apple Intelligence is in on this Mac, for the Settings pane.
    public enum Status: Hashable {
        case ready
        case notEnabled
        case notSupported
        case preparing
        case unavailable

        /// True for notEnabled (tag 1) AND preparing (tag 3): the getter is
        /// `mov w8, #0xfd; and w8, w0, w8; cmp w8, #1; cset w0, eq` at
        /// 0x100359fc8 — (tag & ~2) == 1 — the compiler's fold of
        /// `self == .notEnabled || self == .preparing`. (No references in the
        /// binary: public API, never called.)
        public var canBeFixedInSettings: Bool { self == .notEnabled || self == .preparing }

        /// The getter 0x100359f2c returns the literals directly (no
        /// `.localized`), selected by tag: 0 → 0x1006c7390 (count 0x34, ASCII),
        /// 1 → 0x1006c7320 (0x6a), 2 → 0x1006c72c0 (0x56), 3 → 0x1006c7230
        /// (0x81), 4 → 0x1006c71b0 (0x51); the count words carry 0xd000 for the
        /// ASCII one and 0x1000 for the four with a curly apostrophe. The
        /// same switch is inlined at five sites (FolderView.notices 0x100115be8,
        /// the sidebar tooltip 0x1001de2b0, nudges 0x1001f40c0, the Settings
        /// toggle 0x10027694c, a CapsLabel row 0x100327acc).
        public var explanation: String {
            switch self {
            case .ready: "Apple Intelligence is naming your files on this Mac."
            case .notEnabled: "Turn on Apple Intelligence in System Settings for smarter names. Until then, File Florist uses basic rules."
            case .notSupported: "This Mac can’t run Apple Intelligence, so File Florist names files with basic rules."
            case .preparing: "Apple Intelligence hasn’t finished downloading its model on this Mac. Until it does, File Florist names files with basic rules."
            case .unavailable: "Apple Intelligence isn’t available right now, so File Florist uses basic rules."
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

public     static func timeouts() async -> Int {
        await health.timeouts
    }

    /// One sentence in your own words, turned into a rule — or nil if it can't be.
    static func rule(from text: String) async throws -> Rule? {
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
