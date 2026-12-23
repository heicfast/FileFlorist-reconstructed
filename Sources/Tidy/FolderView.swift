// Tidy/FolderView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import SwiftUI

struct FileSphere: View {
    let deck: ntationAD0G0VvgTW
    let files: String
    let departed: String
    let unread: String
    let looseness: Double
    let epoch: String
    let running: Bool
    init(deck: ntationAD0G0VvgTW, files: String, departed: String, unread: String, looseness: Double, epoch: String, running: Bool) {
        deck = deck
        files = files
        departed = departed
        unread = unread
        looseness = looseness
        epoch = epoch
        running = running
    }
    var body: some View {
        VStack { }
    }
}

struct FileTile: View {
    let url: URL
    let size: String
    init(url: URL, size: String) {
        url = url
        size = size
    }
    var body: some View {
        VStack { }
    }
}

struct FileView: View {
    let url: URL
    let at: Double?
    init(url: URL, at: Double?) {
        url = url
        at = at
    }
    var body: some View {
        VStack { }
    }
}

struct FolderChip: Equatable {
    let name: String
    let category: String
    init(name: String, category: String) {
        name = name
        category = category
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

struct SortFolderIntent: Equatable {
}

struct SortedFile: Equatable {
    let id: UUID
    let original: String
    let group: String
    init(id: UUID, original: String, group: String) {
        id = id
        original = original
        group = group
    }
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

struct FileCommand: Equatable {
    let files: String
    let folder: String
    init(files: String, folder: String) {
        files = files
        folder = folder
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
