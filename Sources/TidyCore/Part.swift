import Foundation
import PDFKit

// TidyCore/Part.swift — reading part of a file: first pages, last pages, first bytes

/// Helpers for reading only part of a file: a cheap look at a PDF's first or last
/// pages, or the first bytes of anything, before committing to reading it all.
public enum Part {

    /// The words on the first few pages of a PDF — enough to tell what it is,
    /// without paying for the whole document.
    public static func text(of url: URL, first pages: Int) -> String {
        guard let document = PDFDocument(url: url), document.pageCount > 0 else { return "" }
        let end = min(pages, document.pageCount)
        let words = (0..<end).compactMap { document.page(at: $0)?.string }
        return words.joined(separator: "\n")
    }

    /// The words on the last few pages of a PDF — where the totals and the small
    /// print live on statements and bills.
    public static func text(of url: URL, last pages: Int) -> String {
        guard let document = PDFDocument(url: url), document.pageCount > 0 else { return "" }
        let start = max(0, document.pageCount - pages)
        let words = (start..<document.pageCount).compactMap { document.page(at: $0)?.string }
        return words.joined(separator: "\n")
    }

    /// The first `count` bytes of any file, for a quick sniff at what it is.
    public static func head(of url: URL, bytes count: Int) -> Data {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return Data() }
        defer { try? handle.close() }
        return (try? handle.read(upToCount: max(0, count))) ?? Data()
    }

    /// Whether a file's first bytes begin with the given signature, like "%PDF" or "PK".
    public static func begins(with signature: String, url: URL) -> Bool {
        let head = String(decoding: self.head(of: url, bytes: signature.utf8.count), as: UTF8.self)
        return head == signature
    }
}
