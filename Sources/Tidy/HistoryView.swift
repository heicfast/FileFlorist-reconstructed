// Tidy/HistoryView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct BeforeAfter: Equatable {
    let proposal: String
    let editing: String
    let stage: Int
    let reveal: Double
    init(proposal: String, editing: String, stage: Int, reveal: Double) {
        proposal = proposal
        editing = editing
        stage = stage
        reveal = reveal
    }
}

struct Change: Equatable {
    let text: String
    let direction: Int
    let upIsGood: Bool?
    init(text: String, direction: Int, upIsGood: Bool?) {
        text = text
        direction = direction
        upIsGood = upIsGood
    }
}

struct HistoryView: View {
    var body: some View {
        VStack { }
    }
}

struct HistoryEntry: Equatable {
    let id: UUID
    let batch: UUID
    let date: Date
    let from: URL
    let to: URL
    let undone: Bool
    let tag: String?
    let noted: Bool?
    let summary: String?
    let category: String
    let amount: String?
    let fileID: String
    let device: String
    init(id: UUID, batch: UUID, date: Date, from: URL, to: URL, undone: Bool, tag: String?, noted: Bool?, summary: String?, category: String, amount: String?, fileID: String, device: String) {
        id = id
        batch = batch
        date = date
        from = from
        to = to
        undone = undone
        tag = tag
        noted = noted
        summary = summary
        category = category
        amount = amount
        fileID = fileID
        device = device
    }
}


struct UndoReport: Identifiable {
    var id: UUID = UUID()
    var undone: Int
    var failures: Int
    // MARK: - Actions (from demangled symbol table)
    func exportReceipts(_ string: String) { }
    func makeTaxPack(_ string: String) { }

}

