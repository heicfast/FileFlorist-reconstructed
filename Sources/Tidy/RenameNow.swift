import Foundation
import TidyCore

// Tidy/RenameNow.swift — the one-click "rename now" path: asks the tidier for
// every file, applies the sure answers, and tells the island what happened.
// Evidence: RenameNow.o — run 0x10024f55c (+ task resume parts
// 0x10024fdfc…0x1002510e0), tell 0x100252358, fieldmd {running:
// Task<(), Never>?}; strings and call order as decoded below.
// NOTE: the async loop's exact pipelining (a Task.value await at the loop
// top, 0x10024fdfc) is reconstructed as the straightforward per-file
// flow; see SESSIONS.md for the open question.

final class RenameNow {
    var running: Task<(), Never>?

    func run(_ urls: [URL]) {
        let files = urls.filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true }
        guard !files.isEmpty else { return }
        guard AppModel.shared.access == .licensed else {
            SmartRename.shared.open(files)
            return
        }
        let model = AppModel.shared
        let settings = model.settings
        let tidier = Tidier(settings: settings, lessons: Lessons())
        running = Task {
            if model.showsIsland { Island.shared.working(on: files.count) }
            var proposals: [Proposal] = []
            var unsure = 0
            for file in files {
                if Task.isCancelled { break }
                let folder = file.deletingLastPathComponent()
                var answer = await tidier.firstAnswer(for: file, in: folder)
                if answer.sharpens { answer = await tidier.sharpened(answer, in: folder) }
                guard !answer.newName.isEmpty, answer.newName != file.lastPathComponent else { continue }
                if answer.sure { proposals.append(answer) } else { unsure += 1 }
            }
            let batch = UUID()
            var told: [(entry: HistoryEntry, category: FileCategory)] = []
            var failures: [String] = []
            for proposal in proposals {
                do {
                    let entry = try Organizer.apply(proposal, batch: batch, settings: settings)
                    Thumbnails.shared.moved(from: proposal.original, to: entry.to)
                    told.append((entry, proposal.category))
                } catch {
                    failures.append(error.localizedDescription)
                }
            }
            model.record(told.map { $0.entry })
            if !failures.isEmpty { model.message = failures.joined(separator: "\n") }
            RenameNow.tell(told, unsure: unsure, model: model)
        }
    }

    /// Tell the island what became of the files (tell 0x100252358): the
    /// renamed pairs go on the pond, the notifications follow later, and
    /// one of four notes explains the unsure ones.
    private static func tell(_ told: [(entry: HistoryEntry, category: FileCategory)], unsure: Int, model: AppModel) {
        Island.shared.working(on: 0)
        if !told.isEmpty {
            Island.shared.show(told)
            Task { await Notifier.tidied(told.map { $0.entry }) }
        }
        let title: String
        let body: String
        if unsure == 1 {
            title = String(localized: "Not sure about one file")
            body = String(localized: "Left as it was. Review Names First shows it.")
        } else if unsure > 1 {
            title = String(format: String(localized: "Not sure about %@ files"), String(unsure))
            body = String(localized: "Left as they were. Review Names First shows them.")
        } else if told.isEmpty {
            title = String(localized: "Already well named")
            body = String(localized: "Nothing needed a new name.")
        } else {
            return
        }
        Island.shared.showNote(title, body)
    }
}
