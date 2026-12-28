import Foundation

// TidyCore/Truth.swift — ground-truth naming rules: what is definitely true about a file

/// Working with ground truth: reading the truth file that sits beside a folder,
/// and grading golden answers against it, miss by miss.
public enum Truth {

    /// The name of the truth file the scorekeeping reads, if you place one in a folder.
    public static let fileName = "truth.json"

    /// The ground truth for a folder, read from its truth file — empty when there is none.
    public static func read(from folder: URL) -> [Scoreboard.Truth] {
        let url = folder.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Scoreboard.Truth].self, from: data)) ?? []
    }

    /// Write a truth file, so a later run can be graded against this one.
    public static func write(_ truths: [Scoreboard.Truth], to folder: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(truths)
        try data.write(to: folder.appendingPathComponent(fileName), options: .atomic)
    }

    /// Pair each truth with the golden answer for the same file, by file name.
    public static func pairs(_ goldens: [Scoreboard.Golden], with truths: [Scoreboard.Truth]) -> [(golden: Scoreboard.Golden, truth: Scoreboard.Truth)] {
        let byFile = Dictionary(uniqueKeysWithValues: truths.map { ($0.file, $0) })
        return goldens.compactMap { golden in
            guard let truth = byFile[golden.file] else { return nil }
            return (golden: golden, truth: truth)
        }
    }

    /// Every way one golden answer misses the truth: wrong kind, missing words,
    /// words it should not have, an amount left out, a copy left unmarked.
    public static func misses(of golden: Scoreboard.Golden, against truth: Scoreboard.Truth) -> [String] {
        var misses: [String] = []
        let name = golden.name.lowercased()
        let said = (golden.summary + " " + (golden.why ?? []).joined(separator: " ")).lowercased()

        if let category = truth.category, category.lowercased() != golden.category.lowercased() {
            misses.append("\(truth.file): should be \(category), was \(golden.category)")
        }
        if let videoKind = truth.videoKind, let kind = golden.kind, videoKind.lowercased() != kind.lowercased() {
            misses.append("\(truth.file): should be \(videoKind) video, was \(kind)")
        }
        for word in truth.nameHas ?? [] where !name.contains(word.lowercased()) {
            misses.append("\(truth.file): name should mention “\(word)”")
        }
        if let also = truth.nameAlsoHas, !also.isEmpty, !also.contains(where: { name.contains($0.lowercased()) }) {
            misses.append("\(truth.file): name should mention one of \(also.joined(separator: ", "))")
        }
        for word in truth.nameAvoids ?? [] where name.contains(word.lowercased()) {
            misses.append("\(truth.file): name should not mention “\(word)”")
        }
        if let amount = truth.amount,
           !name.contains(amount.lowercased()), !said.contains(amount.lowercased()) {
            misses.append("\(truth.file): amount \(amount) is nowhere in the answer")
        }
        if let original = truth.copyOf, !name.contains("copy"), !said.contains(original.lowercased()) {
            misses.append("\(truth.file): a copy of \(original), left unmarked")
        }
        for date in truth.datesInPaper ?? [] where !said.contains(date.lowercased()) {
            misses.append("\(truth.file): date \(date) printed in the paper went unread")
        }
        for sum in truth.sumsInPaper ?? [] where !said.contains(sum.lowercased()) {
            misses.append("\(truth.file): sum \(sum) printed in the paper went unread")
        }
        return misses
    }

    /// Grade a whole golden run: the share of files whose answers missed nothing.
    public static func score(_ goldens: [Scoreboard.Golden], against truths: [Scoreboard.Truth]) -> Double {
        let graded = pairs(goldens, with: truths)
        guard !graded.isEmpty else { return 0 }
        let clean = graded.filter { misses(of: $0.golden, against: $0.truth).isEmpty }.count
        return Double(clean) / Double(graded.count)
    }
}
