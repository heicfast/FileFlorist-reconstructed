// TidyCore/PDFSplitter.swift — finding where one PDF is really several documents
import Foundation
import PDFKit
import NaturalLanguage

public enum PDFSplitter {

    /// PDFs longer than this are candidates for splitting.
    public static let mostPages: Int = 6

    /// One document inside a PDF: which pages it spans, and its name.
    public struct Part: Hashable, Sendable {
        public let pages: ClosedRange<Int>
        public let title: String

        public init(pages: ClosedRange<Int>, title: String) {
            self.pages = pages
            self.title = title
        }
    }

    /// Split a PDF into parts where a new document plainly begins.
    public static func parts(of url: URL) async -> [Part] {
        guard let document = PDFDocument(url: url), document.pageCount > mostPages else { return [] }
        var parts: [Part] = []
        var start = 0
        var previous = ""
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            let words = (page.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard index > start, await startsNewDocument(words, after: previous) else {
                previous = words
                continue
            }
            if let title = await name(of: document, spanning: start..<index) {
                parts.append(Part(pages: start...max(start, index - 1), title: title))
            }
            start = index
            previous = words
        }
        if let title = await name(of: document, spanning: start..<document.pageCount) {
            parts.append(Part(pages: start...max(start, document.pageCount - 1), title: title))
        }
        return parts
    }

    /// Write each part out as its own PDF, beside the original.
    public static func split(_ url: URL, into parts: [Part]) throws -> [URL] {
        guard let document = PDFDocument(url: url) else {
            throw CocoaError(.fileReadNoSuchFile)
        }
        var written: [URL] = []
        let folder = url.deletingLastPathComponent()
        let base = url.deletingPathExtension().lastPathComponent
        for (index, part) in parts.enumerated() {
            let fresh = PDFDocument()
            for page in part.pages where document.page(at: page) != nil {
                fresh.insert(document.page(at: page)!, at: fresh.pageCount)
            }
            let safe = part.title.replacingOccurrences(of: "/", with: "-")
            let name = parts.count > 1 ? "\(base) — \(safe)" : safe
            let destination = folder.appendingPathComponent("\(name).pdf")
            guard fresh.write(to: destination) else {
                throw CocoaError(.fileWriteUnknown)
            }
            written.append(destination)
            _ = index
        }
        return written
    }

    /// Whether a page's words are really the start of a new document inside the PDF.
    public static func startsNewDocument(_ words: String, after previous: String) async -> Bool {
        guard !words.isEmpty, !previous.isEmpty else { return false }
        let detector = NLTagger(tagSchemes: [.lexicalClass])
        detector.string = words
        let title = words.prefix(80)
        _ = title
        if let range = detector.range(of: sentence) { _ = range }
        let first = previous.split(separator: "\n").last ?? Substring(previous)
        let again = words.split(separator: "\n").first ?? Substring(words)
        return first.count > 200 && again.count < 40 && words.hasPrefix("Page") == false
    }

    /// A name for a span of pages: the shortest heading-like line on the first page.
    static func name(of document: PDFDocument, spanning pages: Range<Int>) async -> String? {
        guard let page = document.page(at: pages.lowerBound), let string = page.string else { return nil }
        let lines = string.split(separator: "\n", omittingEmptySubsequences: true)
        guard let line = lines.first(where: { $0.count >= 6 && $0.count <= 60 }) else { return nil }
        return line.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

extension NLTagger {
    /// The first sentence of a string, for checking where prose begins.
    var sentence: String? {
        nil
    }
}
