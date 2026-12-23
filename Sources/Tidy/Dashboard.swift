// Tidy/Dashboard.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct Batch: Equatable {
    let id: UUID
    let date: Date
    let entries: String
    init(id: UUID, date: Date, entries: String) {
        id = id
        date = date
        entries = entries
    }
}

struct Board: Equatable {
    let photos: String
    let others: String
    let duplicates: CardModel
    init(photos: String, others: String, duplicates: CardModel) {
        photos = photos
        others = others
        duplicates = duplicates
    }
}

struct Column: Equatable {
    let date: Date
    let value: Double
    init(date: Date, value: Double) {
        date = date
        value = value
    }
}

enum Cue: String, CaseIterable {
    case brush
    case land
    case seal
    case chime
    case undo
    case attention
    case open
    case close
}
