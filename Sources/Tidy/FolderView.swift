import SwiftUI

// Tidy/Dashboard.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/FolderView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/InsightsView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct CheckSheet: View {
    let folder: URL
    init(folder: URL) {
        folder = folder
    }
    var body: some View {
        VStack { }
    }
}

struct FolderView: View {
    let folder: URL
    init(folder: URL) {
        folder = folder
    }
    var body: some View {
        VStack { }
    }
}

struct CardModel: View {
    let id: String
    let planned: String
    let sorted: String
    init(id: String, planned: String, sorted: String) {
        id = id
        planned = planned
        sorted = sorted
    }
    var body: some View {
        VStack { }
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

struct WhyLines: Equatable {
    let reasons: String
    let limit: Int
    init(reasons: String, limit: Int) {
        reasons = reasons
        limit = limit
    }
}

struct ReviewSheet: View {
    let proposals: String
    let apply: String
    init(proposals: String, apply: String) {
        proposals = proposals
        apply = apply
    }
    var body: some View {
        VStack { }
    }
}

struct FileCommand: Equatable {
    let files: String
    let folder: String
    init(files: String, folder: String) {
        files = files
        folder = folder
    }
}

struct InsightFile: Equatable {
    let url: URL
    let category: String
    let date: Date
    let size: X9b
    let folder: String
    let details: tableAAWl
    let suggestedName: String?
    init(url: URL, category: String, date: Date, size: X9b, folder: String, details: tableAAWl, suggestedName: String?) {
        url = url
        category = category
        date = date
        size = size
        folder = folder
        details = details
        suggestedName = suggestedName
    }
    // MARK: - Actions (from demangled symbol table)
    func flyHome() { }
    init() { }
    func launch(_ url: URL, to: String) { }
    func reset(files: String, sortedSoFar: String) { }
    func tally(for: String) -> CardTally { }

}

enum FileCategory: String, CaseIterable {
    case invoice
    case receipt
    case bankStatement
    case taxDocument
    case contract
    case idDocument
    case ticket
    case resume
    case studyMaterial
    case document
    case screenshot
    case photo
    case graphic
    case spreadsheet
    case presentation
    case ebook
    case installer
    case archive
    case audio
    case video
    case code
    case other
}

struct FileFacts: Equatable {
    let url: URL
    let name: String
    let baseName: String
    let fileExtension: String
    let type: UniformTypeIdentifiers.UTType?
    let size: X9b
    let created: Date
    let modified: Date
    let origins: String
    let isScreenshot: Bool
    init(url: URL, name: String, baseName: String, fileExtension: String, type: UniformTypeIdentifiers.UTType?, size: X9b, created: Date, modified: Date, origins: String, isScreenshot: Bool) {
        url = url
        name = name
        baseName = baseName
        fileExtension = fileExtension
        type = type
        size = size
        created = created
        modified = modified
        origins = origins
        isScreenshot = isScreenshot
    }
}

struct FileContent: Equatable {
    let text: String
    let documentTitle: String?
    let imageLabels: String
    let imageHints: String
    let pageCount: Int?
    let duration: Double?
    let pictureSize: lyGeneratedVwcp
    let faceCount: Int
    let largestFace: Double
    let taken: Foundation.Date?
    let latitude: Double?
    let longitude: Double?
    let scanned: Bool
    let headings: String
    let sender: String?
    let locked: Bool?
    let paper: Bool?
    let pageKind: String?
    let pageKindProbability: Double?
    let codes: String
    let wordsMissed: Bool
    let speechUnclear: Bool?
    let unopenable: Bool?
    let spoken: String
    let heard: Bool
    let heardAll: Bool
    let sounds: Soundscape
    let goodFrames: String
    let stillness: Double
    let chapters: String
    let subtitles: String
    let note: String?
    let artist: String?
    let camera: String?
    let software: String?
}

struct FileDescription: Equatable {
    let title: String
    let date: Foundation.Date?
    let amount: String?
    let category: String
    let summary: String
    let undated: Bool
    let settled: Bool
    let theme: Tt0G5
    init(title: String, date: Foundation.Date?, amount: String?, category: String, summary: String, undated: Bool, settled: Bool, theme: Tt0G5) {
        title = title
        date = date
        amount = amount
        category = category
        summary = summary
        undated = undated
        settled = settled
        theme = theme
    }
}

