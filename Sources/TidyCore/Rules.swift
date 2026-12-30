import Foundation
import FoundationModels

// TidyCore/Rules.swift — your own filing rules, in your own words

/// One rule you wrote: what it matches, and what to do with what it matches.
public struct Rule: Codable, Identifiable, Hashable, Sendable {

    /// What the rule does with a file that fits.
    public enum Action: String, Codable, CaseIterable, Hashable, Sendable {
        case moveTo = "move"
        case leaveAlone = "leave-alone"
        case keepName = "keep-name"

        var title: String {
            switch self {
            case .moveTo: "Move to"
            case .leaveAlone: "Leave alone"
            case .keepName: "Keep name"
            }
        }
    }

    // Evidence: fieldmd 0x1006c2308 marks all nine fields `var` (RuleRow.save()
    // rewrites words/extensions/places/folder through `change { inout Rule }`).
    public var id: UUID
    public var text: String
    public var isOn: Bool
    public var kinds: Set<FileCategory>
    public var words: [String]
    public var extensions: [String]
    public var places: [String]
    public var action: Action
    public var folder: String

    public init(text: String, kinds: Set<FileCategory>, words: [String],
                extensions: [String], places: [String], action: Action, folder: String) {
        self.id = UUID()
        self.text = text
        self.isOn = true
        self.kinds = kinds
        self.words = words
        self.extensions = extensions
        self.places = places
        self.action = action
        self.folder = folder
    }

    private enum CodingKeys: String, CodingKey {
        case id, text, isOn, kinds, words, extensions, places, action, folder
    }

    /// The "When" half of the rule, as the rules list shows it.
    public var when: String {
        var parts: [String] = []
        if !kinds.isEmpty {
            parts.append(kinds.sorted { $0.label < $1.label }.map(\.label).joined(separator: ", "))
        }
        if !words.isEmpty {
            parts.append(words.map { "“\($0)”" }.joined(separator: ", "))
        }
        if !extensions.isEmpty {
            parts.append(extensions.map { ".\($0)" }.joined(separator: ", "))
        }
        if !places.isEmpty {
            parts.append(places.joined(separator: ", "))
        }
        return parts.joined(separator: ", ")
    }

    /// The "Then" half: what happens to a file that fits.
    public var then: String {
        switch action {
        case .moveTo: "Move to \(folder)"
        case .leaveAlone: "Leave alone"
        case .keepName: "Keep name"
        }
    }

    /// Whether a file fits: every part of the rule that is filled must match.
    public func fits(name: String, about: String, category: FileCategory,
                     fileExtension: String, folderName: String) -> Bool {
        let lowered = name.lowercased()
        if !kinds.isEmpty, !kinds.contains(category) { return false }
        for word in words where !lowered.contains(word.lowercased()) { return false }
        if !extensions.isEmpty {
            var plain = fileExtension.lowercased()
            if plain.hasPrefix(".") { plain = String(plain.dropFirst()) }
            if !extensions.contains(where: { $0.lowercased() == plain }) { return false }
        }
        if !places.isEmpty {
            let place = folderName.lowercased()
            if !places.contains(where: { $0.lowercased() == place }) { return false }
        }
        return true
    }

    /// Apply the rule to a proposal: move it to the rule's folder, or hold it back.
    public func apply(to proposal: Proposal, in folder: URL) -> Proposal {
        var changed = proposal
        switch action {
        case .moveTo:
            let place = self.folder.isEmpty ? "Work" : self.folder
            changed.destinationFolder = folder.appendingPathComponent(place, isDirectory: true)
            changed.source = .basicRules
            changed.why.append(Reason(kind: .learned, text: text))
        case .leaveAlone:
            changed.destinationFolder = nil
            changed.sure = false
            changed.doubts.append(text)
        case .keepName:
            changed.newName = proposal.original.lastPathComponent
            changed.source = .basicRules
            changed.why.append(Reason(kind: .learned, text: text))
        }
        return changed
    }
}

// MARK: - Reading a sentence as a rule

/// Turns one sentence in your own words into a rule: first with plain word
/// matching, and only if that fails (and Apple Intelligence is on hand) by
/// asking the model, with a time limit.
///
/// Evidence: emitted straight after `Rule`'s members in the binary, i.e. this
/// file. Symbols `RuleReader.understand(_:) async -> Rule?` (0x10055e638),
/// `RuleReader.read(_:) -> Rule?` (0x10055ebd4 — mangled `4ready`, "read" +
/// "y"), `RuleReader.rule(_:about:action:folder:) -> Rule?` (0x1005600f8);
/// statics `ignored_WZ` (0x100560ad0), `kindWords_WZ` (0x100560c50, closure
/// 0x100560c6c with local `add(_:_:)` 0x100561168 — a plain `d[w] = kinds`),
/// `extensionWords_WZ` (0x100561314, a 21-entry `[String: String]` literal).
public enum RuleReader {

    /// Called from `RulesPane.add()` (closure 0x100282508). Order: `read`,
    /// then `SystemLanguageModel.default.availability == .available`
    /// (0x10055e78c–0x10055e7b0, else nil), then the sentence is trimmed and
    /// captured (0x10055e80c, context 0x100743dc8) and the model is asked
    /// inside `withTimeout(seconds: 20)` (`fmov d0, #20.0` at 0x10055e884).
    public static func understand(_ text: String) async -> Rule? {
        if let rule = read(text) { return rule }
        guard SystemLanguageModel.default.availability == .available else { return nil }
        let sentence = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return try? await withTimeout(seconds: 20) {
            try await AppleIntelligence.rule(from: sentence)
        }
    }

    /// The plain-language half. Evidence: static arrays at 0x100743de0
    /// (fillers, 2), 0x100743ef0 (keep-name prefixes, 7), 0x100743e20
    /// (leave-alone prefixes, 11), 0x100743f80 (separators, 10); regexes
    /// `\b(ever|ever again)\b ?` (0x1006d7be0) and `\s+(go|goes)$`
    /// (0x10055fddc), both with options 0x401 = [.regularExpression, .caseInsensitive].
    public static func read(_ text: String) -> Rule? {
        var t = text.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ".!"))).lowercased()
        for filler in ["please ", "always "] where t.hasPrefix(filler) {
            t = String(t.dropFirst(filler.count)).lowercased()
        }
        t = t.replacingOccurrences(of: #"\b(ever|ever again)\b ?"#, with: "",
                                   options: [.regularExpression, .caseInsensitive]).lowercased()
        for prefix in ["don't rename ", "dont rename ", "do not rename ", "never rename ",
                       "keep the names of ", "keep names of ", "keep the name of "] where t.hasPrefix(prefix) {
            return rule(t, about: String(t.dropFirst(prefix.count)), action: .keepName, folder: "")
        }
        for prefix in ["never touch ", "never move ", "don't touch ", "dont touch ", "do not touch ",
                       "don't move ", "dont move ", "do not move ", "ignore ", "skip ", "leave "] where t.hasPrefix(prefix) {
            var rest = String(t.dropFirst(prefix.count))
            if prefix == "leave " {
                guard rest.lowercased().hasSuffix(" alone") else { return nil }
                rest = String(rest.dropLast(" alone".count))
            }
            return rule(t, about: rest, action: .leaveAlone, folder: "")
        }
        var dropped = 0
        var rest = t
        for verb in ["put ", "move ", "send ", "file ", "sort ", "keep "] where t.hasPrefix(verb) {
            dropped = verb.count
            rest = String(t.dropFirst(verb.count))
            break
        }
        if dropped == 0 {
            guard t.contains(" go ") || t.contains(" goes ") else { return nil }
        }
        for separator in [" into the ", " into ", " in the ", " in ", " to the ", " to ", " under ",
                          " go into ", " go in ", " go to "] {
            guard let range = rest.range(of: separator, options: .backwards) else { continue }
            let lower = dropped + rest.distance(from: rest.startIndex, to: range.lowerBound)
            let upper = dropped + rest.distance(from: rest.startIndex, to: range.upperBound)
            let chars = Array(t)
            let what = String(chars[dropped..<lower])
            var folder = String(chars[upper...]).trimmingCharacters(in: .whitespaces).lowercased()
            if folder.hasPrefix("my ") { folder = String(folder.dropFirst("my ".count)).lowercased() }
            if folder.hasPrefix("a ") { folder = String(folder.dropFirst("a ".count)).lowercased() }
            if folder.hasSuffix(" folder") { folder = String(folder.dropLast(" folder".count)).lowercased() }
            folder = folder.replacingOccurrences(of: #"\s+(go|goes)$"#, with: "",
                                                 options: [.regularExpression, .caseInsensitive])
            guard !folder.isEmpty else { return nil }
            folder = folder.trimmingCharacters(in: .whitespaces)
            guard !folder.isEmpty else { return nil }
            return rule(t, about: what, action: .moveTo, folder: folder)
        }
        return nil
    }

    /// The part after the verb, taken apart. Words that name a folder (Desktop,
    /// Downloads, Documents) are pulled out as `places`; the rest become kinds,
    /// extensions or plain words. A rule needs at least one of those, and no
    /// more than two plain words. Evidence: `split` (0x1005601b8), the place
    /// array 0x1007441e8 (3), `prefix(1).uppercased() + dropFirst().lowercased()`
    /// (0x100560378–0x100560424), the character set `"“”'’` (0x100560524), the
    /// `ignored` lookup 0x100776170, `kindWords` 0x100776178, `extensionWords`
    /// 0x100776180, `reversed()` (0x100560968), the emptiness/`count <= 2`
    /// guard (0x100560930–0x10056095c, 0x100560a3c) and the Rule field stores
    /// 0x10056097c–0x100560a30 (id = UUID(), isOn = true).
    static func rule(_ t: String, about: String, action: Rule.Action, folder: String) -> Rule? {
        var words = about.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        var places: [String] = []
        for i in stride(from: words.count - 1, through: 0, by: -1)
        where ["desktop", "downloads", "documents"].contains(words[i].lowercased()) {
            places.append(words[i].prefix(1).uppercased() + words[i].dropFirst().lowercased())
            words.remove(at: i)
        }
        var kinds: Set<FileCategory> = []
        var extensions: [String] = []
        var kept: [String] = []
        for word in words {
            let w = word.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "\"“”'’"))
            guard !ignored.contains(w), !w.isEmpty else { continue }
            if let k = kindWords[w] { kinds.formUnion(k); continue }
            var plain = w
            if plain.hasPrefix(".") { plain = String(plain.dropFirst()) }
            if let e = extensionWords[plain] { extensions.append(e); continue }
            kept.append(word.trimmingCharacters(in: CharacterSet(charactersIn: "\"“”'’")))
        }
        guard !kinds.isEmpty || !kept.isEmpty || !extensions.isEmpty || !places.isEmpty,
              kept.count <= 2 else { return nil }
        return Rule(text: t, kinds: kinds, words: kept, extensions: extensions,
                    places: places.reversed(), action: action, folder: folder)
    }

    /// Words that carry no meaning for a rule. Evidence: Set literal 0x100744238 (22).
    static let ignored: Set<String> = ["all", "any", "every", "my", "the", "a", "an", "of", "on", "in", "from",
                                       "files", "file", "with", "that", "which", "are", "is", "and", "or",
                                       "folder", "me"]

    /// What a word means, as the kind of file it names. Evidence: 19 `add`
    /// groups, each a words array (0x1007446e0 … 0x100745080) followed by its
    /// Set literal; group sizes 6, 2, 2, 6, 4, 3, 4, 5, 2, 5, 2, 6, 4, 4, 2, 9, 6, 1, 4.
    static let kindWords: [String: Set<FileCategory>] = {
        var d: [String: Set<FileCategory>] = [:]
        func add(_ words: [String], _ kinds: Set<FileCategory>) {
            for w in words { d[w] = kinds }
        }
        add(["receipt", "receipts", "invoice", "invoices", "bill", "bills"], [.receipt, .invoice])
        add(["statement", "statements"], [.bankStatement])
        add(["tax", "taxes"], [.taxDocument])
        add(["contract", "contracts", "agreement", "agreements", "lease", "leases"], [.contract])
        add(["passport", "passports", "id", "ids"], [.idDocument])
        add(["ticket", "tickets", "boarding"], [.ticket])
        add(["resume", "resumes", "cv", "cvs"], [.resume])
        add(["notes", "assignment", "assignments", "lecture", "lectures"], [.studyMaterial])
        add(["spreadsheet", "spreadsheets"], [.spreadsheet])
        add(["presentation", "presentations", "slides", "deck", "decks"], [.presentation])
        add(["screenshot", "screenshots"], [.screenshot])
        add(["photo", "photos", "picture", "pictures", "image", "images"], [.photo, .graphic])
        add(["book", "books", "ebook", "ebooks"], [.ebook])
        add(["installer", "installers", "app", "apps"], [.installer])
        add(["archive", "archives"], [.archive])
        add(["audio", "recording", "recordings", "song", "songs", "music", "voice", "memo", "memos"], [.audio])
        add(["video", "videos", "movie", "movies", "clip", "clips"], [.video])
        add(["code"], [.code])
        add(["document", "documents", "doc", "docs"], [.document])
        return d
    }()

    /// File extensions a person might name, plural forms folded back.
    /// Evidence: dictionary literal 0x100744440 (21 pairs, `_DictionaryStorage<String, String>`).
    static let extensionWords: [String: String] = [
        "pdf": "pdf", "pdfs": "pdf", "dmg": "dmg", "dmgs": "dmg", "pkg": "pkg", "zip": "zip", "zips": "zip",
        "png": "png", "pngs": "png", "jpg": "jpg", "jpgs": "jpg", "jpeg": "jpeg", "heic": "heic", "mov": "mov",
        "mp4": "mp4", "mp3": "mp3", "csv": "csv", "docx": "docx", "xlsx": "xlsx", "pptx": "pptx", "txt": "txt",
    ]
}
