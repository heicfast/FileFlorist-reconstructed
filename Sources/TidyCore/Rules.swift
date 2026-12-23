// TidyCore/Rules.swift — your own filing rules, in your own words
import Foundation

/// One rule you wrote: what it matches, and what to do with what it matches.
public struct Rule: Codable, Identifiable, Hashable {

    /// What the rule does with a file that fits.
    public enum Action: String, Codable, CaseIterable, Hashable {
        case moveTo = "move"
        case leaveAlone = "leave-alone"
        case keepName = "keep-name"

        public var title: String {
            switch self {
            case .moveTo: "Move to"
            case .leaveAlone: "Leave alone"
            case .keepName: "Keep name"
            }
        }
    }

    public let id: UUID
    public let text: String
    public var isOn: Bool
    public let kinds: Set<FileCategory>
    public let words: [String]
    public let extensions: [String]
    public let places: [String]
    public let action: Action
    public let folder: String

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

    enum CodingKeys: String, CodingKey {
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
            let plain = fileExtension.lowercased()
            let plain = plain.hasPrefix(".") ? String(plain.dropFirst()) : plain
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
            let destination = folder.appendingPathComponent(folder.isEmpty ? "Work" : folder, isDirectory: true)
            changed.destinationFolder = destination
            changed.source = .rules
            changed.why.append(WhyLines(heading: "Your rule", lines: [text]))
        case .leaveAlone:
            changed.destinationFolder = nil
            changed.sure = false
            changed.doubts.append(text)
        case .keepName:
            changed.newName = proposal.original.lastPathComponent
            changed.source = .rules
            changed.why.append(WhyLines(heading: "Your rule", lines: [text]))
        }
        return changed
    }
}

/// A rule File Florist offers you, with why it thought of it.
public struct RuleSuggestion: Identifiable, Equatable {
    public let rule: Rule
    public let because: String

    public var id: String { rule.id.uuidString }

    public init(rule: Rule, because: String) {
        self.rule = rule
        self.because = because
    }
}
