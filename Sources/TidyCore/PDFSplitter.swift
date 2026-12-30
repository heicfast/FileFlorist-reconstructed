import Foundation
import NaturalLanguage
import PDFKit

// TidyCore/PDFSplitter.swift — finding where one PDF is really several documents

public enum PDFSplitter {

    /// PDFs longer than this are candidates for splitting.
    public static let mostPages: Int = 6

    /// One document inside a PDF: which pages it spans, and its name.
    public struct Part: Hashable, Sendable {
        public var pages: ClosedRange<Int>
        public var title: String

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
            let text = document.page(at: start)?.string ?? ""
            parts.append(Part(pages: start...max(start, index - 1),
                              title: title(from: text, fallback: "Document \(parts.count + 1)")))
            start = index
            previous = words
        }
        let text = document.page(at: start)?.string ?? ""
        parts.append(Part(pages: start...max(start, document.pageCount - 1),
                          title: title(from: text, fallback: "Document \(parts.count + 1)")))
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
        if let s = detector.string {
            _ = detector.tag(at: s.startIndex, unit: .paragraph, scheme: .lexicalClass)
        }
        let first = previous.split(separator: "\n").last ?? Substring(previous)
        let again = words.split(separator: "\n").first ?? Substring(words)
        return first.count > 200 && again.count < 40 && words.hasPrefix("Page") == false
    }

    /// A "page 3 of 12" (or "3 / 12") reading in a line, with `page` spelled
    /// out. Evidence: function signature specialization <Arg[1] = Dead> of
    /// pageNumber(in:) 0x100533bcc (1504 bytes): `try? NSRegularExpression(pattern:
    /// "(?i)\b(?:page\s*)?(\d{1,3})\s*(?:of|/)\s*(\d{1,3})\b", options: [])`
    /// (0x1006d6be0, allocWithZone 0x100533c08, init 0x100533c24, the throw path →
    /// nil 0x100533c34); `text.split(separator: "\n").map { String($0) }` (0x100533c90,
    /// `_fromSubstring` loop 0x100533cd0-0x100533d04); `candidates = []; candidates
    /// += lines.prefix(5)` (`cmp x20, #5` 0x100533d70, `Slice.wit`,
    /// `_copyCollectionToContiguousArray<ArraySlice<String>>` 0x100533d88,
    /// `append(contentsOf:)` 0x100533dd8); per candidate `lowercased()` (0x100533e24)
    /// `.contains("page")` (0x100533e64), `count > 13` (0x100533e84 — the branch at
    /// 0x100533e0c is OPEN), then `firstMatch(in:options:range:)` with
    /// `NSRange(text.startIndex..., in:)`, `rangeAtIndex:`, `Range(_:in:)`, the
    /// String subscript and `Int(_:radix:)` on both captures.
    static func pageNumber(in text: String) -> (page: Int, of: Int)? {
        guard let regex = try? NSRegularExpression(pattern: #"(?i)\b(?:page\s*)?(\d{1,3})\s*(?:of|/)\s*(\d{1,3})\b"#, options: []) else { return nil }
        let lines = text.split(separator: "\n").map { String($0) }
        var candidates: [String] = []
        candidates += lines.prefix(5)
        for candidate in candidates {
            guard candidate.lowercased().contains("page") else { continue }
            guard let match = regex.firstMatch(in: candidate, range: NSRange(candidate.startIndex..., in: candidate)),
                  let pageRange = Range(match.range(at: 1), in: candidate),
                  let ofRange = Range(match.range(at: 2), in: candidate),
                  let page = Int(candidate[pageRange]), let of = Int(candidate[ofRange]) else { continue }
            return (page, of)
        }
        return nil
    }

    /// The title for a span of pages, read from the first page's text.
    /// Evidence: function signature specialization <Arg[2] = Dead> of
    /// title(from:fallback:) 0x1005341ac (956 bytes): `from.split(separator: "\n")`
    /// (separator 0x0a, 0x100534234) `.map { $0.trimmingCharacters(in: .whitespaces) }`
    /// (Substring trimming 0x1005342b0); a first pass (index x21, 0x10053435c-
    /// 0x100534438) over the lines takes the first with `(2..<9).contains(split(separator:
    /// " ").count)` (`sub x8, x20, #2; cmp x8, #7; b.hs`, 0x1005343c0), a letter
    /// (`rangeOfCharacter(from: .letters)` 0x1005343fc, nil → next) and no page
    /// number (`pageNumber(in:)` 0x100534424, `.some` → next) → `BasicNamer.shorten`
    /// (0x10053450c); the index is reset (0x100534440) and a second pass takes the
    /// first line with `count >= 4` (0x10053449c) and a letter (0x1005344d4); else
    /// `fallback` (0x100534528). Called four times from `parts(of:)` (resumes 1, 3,
    /// 6, 8) with the fallback "Document " + an Int (0x10053107c-0x1005310c8).
    static func title(from text: String, fallback: String) -> String {
        let lines = text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        if let line = lines.first(where: { (2..<9).contains($0.split(separator: " ").count)
            && $0.rangeOfCharacter(from: .letters) != nil && pageNumber(in: $0) == nil }) {
            return BasicNamer.shorten(line)
        }
        if let line = lines.first(where: { $0.count >= 4 && $0.rangeOfCharacter(from: .letters) != nil }) {
            return BasicNamer.shorten(line)
        }
        return fallback
    }
}
