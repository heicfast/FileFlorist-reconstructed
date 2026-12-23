// TidyCore/Codes.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd descriptors + demangled symbols
import Foundation

/// The kinds of files File Florist sorts. Case names and order match the binary's
/// field metadata; raw values reverse-engineered from classifier strings.
public enum FileCategory: String, Codable, CaseIterable, Hashable, Sendable {
    case invoice
    case receipt
    case bankStatement = "bank-statement"
    case taxDocument = "tax"
    case contract
    case idDocument = "id"
    case ticket
    case resume
    case studyMaterial = "study"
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

    public var label: String { rawValue }
    public var plural: String {
        switch self {
        case .invoice: "Invoices"
        case .receipt: "Receipts"
        case .bankStatement: "Bank statements"
        case .taxDocument: "Tax documents"
        case .contract: "Contracts"
        case .idDocument: "ID documents"
        case .ticket: "Tickets and bookings"
        case .resume: "Résumés"
        case .studyMaterial: "Study material"
        case .document: "Documents"
        case .screenshot: "Screenshots"
        case .photo: "Photos"
        case .graphic: "Graphics"
        case .spreadsheet: "Spreadsheets"
        case .presentation: "Presentations"
        case .ebook: "Books"
        case .installer: "Installers"
        case .archive: "Archives"
        case .audio: "Audio"
        case .video: "Videos"
        case .code: "Code"
        case .other: "Other"
        }
    }

    /// Categories that carry an amount (invoices, receipts, statements, taxes).
    public var carriesAmount: Bool {
        switch self {
        case .invoice, .receipt, .bankStatement, .taxDocument: true
        default: false
        }
    }

    /// Photos and videos are dated by creation, not by printed dates.
    public var datedByCreation: Bool {
        switch self {
        case .photo, .video, .screenshot: true
        default: false
        }
    }

    /// The folder this category sorts into (nil keeps the loose top level).
    public var folderName: String? {
        switch self {
        case .invoice, .receipt, .bankStatement, .taxDocument: "Finance"
        case .contract, .document, .ebook, .studyMaterial: "Documents"
        case .screenshot: "Screenshots"
        case .photo, .graphic: "Images"
        case .video: "Video"
        case .installer: "Installers"
        case .archive: "Archives"
        case .audio: "Audio"
        case .code: "Code"
        default: nil
        }
    }
}

/// Codes found in text (barcodes, product codes) — reconstructed.
public enum Codes {
    public static func find(in text: String) -> [PrintedCode]? { nil }
}
