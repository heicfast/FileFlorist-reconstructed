import Foundation
import AVFoundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers
import Vision

// TidyCore/ContentReader.swift — reading what a file says inside: words, pictures, pages


public enum ContentReader {

    /// Bullet characters that mean a line is a heading, not prose.
    public static let bulletMarks: Set<Unicode.Scalar> = ["•", "‣", "⁃", "·", "▪", "▫", "–", "—", "*", "-"]

    /// The kinds File Florist can pull words or pictures out of.
    public static func canRead(_ type: UTType?) -> Bool {
        guard let type else { return false }
        let readable: [UTType] = [.pdf, .plainText, .utf8PlainText, .rtf, .html, .xml, .json, .sourceCode,
                                   .jpeg, .png, .heic, .tiff, .rawImage, .webP, .gif, .bmp,
                                   .quickTimeMovie, .mpeg4Movie, .mpeg4Audio, .wav, .aiff, .mp3, .audiovisualContent,
                                   .zip, .archive]
        if readable.contains(where: { type.conforms(to: $0) }) { return true }
        let extensions: [String] = ["csv", "tsv", "md", "markdown", "log", "yaml", "yml", "toml", "txt", "js", "py", "sh"]
        if let suffix = type.preferredFilenameExtension, extensions.contains(suffix) { return true }
        return false
    }

    /// Warm the Vision and PDF machinery before a sorting run, so the first file isn't slow.
    public static func warmUp() async {
        // Touch Vision so the recognizer loads before the first real file.
        _ = VNRecognizeTextRequest()
    }

    /// Read a file, cached when the bytes haven't changed.
    public static func read(_ facts: FileFacts) async -> FileContent {
        if let held = await ContentCache.shared.content(for: facts.url) { return held }
        let fresh = await open(facts)
        await ContentCache.shared.keep(fresh, for: facts.url)
        return fresh
    }

    /// Read a file again from its bytes, ignoring anything remembered.
    public static func readFresh(_ facts: FileFacts) async -> FileContent {
        let fresh = await open(facts)
        await ContentCache.shared.keep(fresh, for: facts.url)
        return fresh
    }

    /// Open a file by kind, ending with `unopenable` marked when nothing fit.
    static func open(_ facts: FileFacts) async -> FileContent {
        if facts.fileExtension.lowercased() == "pdf" {
            if let content = try? await readPDF(facts.url) { return content }
        }
        let type = UTType(filenameExtension: facts.fileExtension)
        if let type, type.conforms(to: .audiovisualContent) {
            if let content = try? await VideoReader.read(facts) { return content }
        }
        if let type, type.conforms(to: .image) {
            if let content = try? await readImage(facts.url) { return content }
        }
        if let text = try? readPrefix(of: facts.url), !text.isEmpty {
            var content = FileContent()
            content.text = text
            if let code = Codes.find(in: text) { content.codes = code }
            return content
        }
        var unreadable = FileContent()
        unreadable.unopenable = true
        return unreadable
    }

    /// A short prefix of a text file, so a big log doesn't have to be read whole.
    static func readPrefix(of url: URL) throws -> String {
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        let prefix = data.prefix(64 * 1024)
        guard let text = String(data: prefix, encoding: .utf8) else {
            throw CocoaError(.fileReadInapplicableStringEncoding)
        }
        defer { _ = text }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Read a PDF's words, title and headings — page kind from BestShot's paper heuristics.
    public static func readPDF(_ url: URL) async throws -> FileContent {
        guard let document = PDFDocument(url: url) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        var content = FileContent()
        content.pageCount = document.pageCount
        content.documentTitle = documentAttributes(of: document).title
        if document.isLocked { content.locked = true }
        var words: [String] = []
        var headings: [String] = []
        var scannedPages = 0
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            let pageWords = pageWords(in: page.string ?? "")
            words.append(contentsOf: pageWords)
            if let text = page.string {
                let tall = text.split(separator: "\n").filter { $0.count < 60 && $0 == $0.uppercased() }.map(String.init)
                headings.append(contentsOf: tall)
            }
            if (page.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines).count < 12 { scannedPages += 1 }
        }
        content.text = words.joined(separator: " ")
        content.scanned = document.pageCount > 0 && scannedPages == document.pageCount
        content.headings = headings
        if let code = Codes.find(in: content.text) { content.codes = code }
        return content
    }

    /// Title, author, creator and dates from a PDF's document attributes.
    static func documentAttributes(of document: PDFDocument) -> (title: String?, author: String?, creator: String?) {
        let attributes = document.documentAttributes ?? [:]
        let title = (attributes[PDFDocumentAttribute.titleAttribute] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let author = attributes[PDFDocumentAttribute.authorAttribute] as? String
        let creator = attributes[PDFDocumentAttribute.creatorAttribute] as? String
        return (title, author, creator)
    }

    /// The headings of one PDF page: short lines with no sentence end, or bullet lines.
    static func headings(of page: PDFPage) -> [String] {
        guard let string = page.string else { return [] }
        var found: [String] = []
        string.enumerateLines { line, _ in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, trimmed.count < 80 else { return }
            let bare = trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "•‣⁃·▪▫–—*-"))
            if bare != trimmed && !bare.isEmpty {
                found.append(bare)
                return
            }
            guard trimmed.first?.isUppercase == true, !trimmed.hasSuffix("."), !trimmed.hasSuffix(",") else { return }
            found.append(trimmed)
        }
        return found
    }

    /// Read one image's labels, hints, faces and EXIF facts.
    public static func readImage(_ url: URL) async throws -> FileContent {
        guard let image = CGImageSourceCreateWithURL(url as CFURL, nil),
              let shot = CGImageSourceCreateImageAtIndex(image, 0, nil) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return try await readImage(shot, url: url, image: image)
    }

    /// The reading that comes out of one image, Vision labels and EXIF included.
    static func readImage(_ shot: CGImage, url: URL, image: CGImageSource) async throws -> FileContent {
        var content = FileContent()
        content.pictureSize = CGSize(width: shot.width, height: shot.height)
        if let look = await bestReading(of: shot, starting: nil) {
            content.text = look.lines.joined(separator: " ")
            content.imageLabels = look.rowLines
        }
        if let faces = await Eyes.faces(in: shot) {
            content.faceCount = faces.count
            content.largestFace = faces.max() ?? 0
        }
        fill(metadata: image, into: &content)
        return content
    }

    /// Copy a still's EXIF facts — when taken, where, which camera, which software.
    static func fill(metadata image: CGImageSource, into content: inout FileContent) {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(image, 0, nil) as? [CFString: Any] else { return }
        let exif = (properties[kCGImagePropertyExifDictionary] as? [CFString: Any]) ?? [:]
        let tiff = (properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]) ?? [:]
        let gps = (properties[kCGImagePropertyGPSDictionary] as? [CFString: Any]) ?? [:]
        content.taken = (exif[kCGImagePropertyExifDateTimeOriginal] as? String).flatMap(date(fromEXIF:))
            ?? (properties[kCGImagePropertyTIFFDateTime] as? String).flatMap(date(fromEXIF:))
        content.camera = (tiff[kCGImagePropertyTIFFModel] as? String)
            ?? (properties[kCGImagePropertyExifUserComment] as? String)
        content.software = (tiff[kCGImagePropertyTIFFSoftware] as? String)
        if let latitude = gps[kCGImagePropertyGPSLatitude] as? Double,
           let longitude = gps[kCGImagePropertyGPSLongitude] as? Double {
            content.latitude = (gps[kCGImagePropertyGPSLatitudeRef] as? String == "S") ? -latitude : latitude
            content.longitude = (gps[kCGImagePropertyGPSLongitudeRef] as? String == "W") ? -longitude : longitude
        }
    }

    /// One EXIF timestamp, "yyyy:MM:dd HH:mm:ss", as a Date.
    static func date(fromEXIF string: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.date(from: string)
    }

    /// Words on one page of a scanned document, as far as Vision can read them.
    static func bestReading(of image: CGImage, starting: Eyes.Reading?) async -> Eyes.Reading? {
        await Eyes.reading(in: image, quick: false, orientation: .up, languages: nil, extra: false, seconds: nil)
    }

    /// Read more of a file than the quick pass did: pages or the whole thing when it is short.
    public static func deepen(_ facts: FileFacts, _ content: FileContent) async -> FileContent {
        var deeper = content
        if facts.fileExtension.lowercased() == "pdf" {
            let pages = content.pageCount ?? 0
            if pages == 0, let again = try? await readPDF(facts.url) {
                deeper = again
            } else if pages > 1, pages <= 3 {
                deeper.text = deeper.text + " " + (await pdftkWords(facts.url))
                deeper.headings = deeper.headings + (await pdftkHeadings(facts.url))
                deeper.text = deeper.text.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return deeper
        }
        if deeper.text.isEmpty && deeper.imageLabels.isEmpty {
            let scanned = await scannedPageWords(facts)
            deeper.text = scanned.text
            deeper.scanned = scanned.scanned
            deeper.headings = scanned.headings
        }
        return deeper
    }

    /// Whole-PDF words again, for the few-page case where every page was already open.
    static func pdftkWords(_ url: URL) async -> String {
        guard let document = PDFDocument(url: url) else { return "" }
        var words: [String] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            words.append(contentsOf: pageWords(in: page.string ?? ""))
        }
        return words.joined(separator: " ")
    }

    /// Whole-PDF headings again, matching the page-level method.
    static func pdftkHeadings(_ url: URL) async -> [String] {
        guard let document = PDFKit.PDFDocument(url: url) else { return [] }
        var headings: [String] = []
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            if let text = page.string {
                let tall = text.split(separator: "\n").filter { $0.count < 60 && $0 == $0.uppercased() }.map(String.init)
                headings.append(contentsOf: tall)
            }
        }
        return headings
    }

    /// Fallback words from a scanned document's pages, Vision read line by line.
    static func scannedPageWords(_ facts: FileFacts) async -> (text: String, scanned: Bool, headings: [String]) {
        guard let image = CGImageSourceCreateWithURL(facts.url as CFURL, nil),
              let shot = CGImageSourceCreateImageAtIndex(image, 0, nil) else { return ("", false, []) }
        guard let look = await bestReading(of: shot, starting: nil) else { return ("", true, []) }
        let words = look.lines.joined(separator: " ")
        return (words, true, look.lines.filter { line in line.count < 60 && line == line.uppercased() })
    }

    /// Words worth keeping from a page's raw string.
    static func pageWords(in string: String) -> [String] {
        string.split(whereSeparator: \.isNewline)
            .flatMap { $0.split(whereSeparator: \.isWhitespace) }
            .map { String($0).trimmingCharacters(in: .punctuationCharacters) }
            .filter { !$0.isEmpty && $0.count > 1 }
    }
}

enum QueryReader {
    /// Evidence (session 35): the symbol is read(_:now:calendar:) -> SearchQuery
    /// (0x10058ca1c, 5652 bytes, with a static themeWords: [String: Theme]
    /// built by closure #1 at 0x100590e40 and six-plus closures). The body is
    /// still to be decoded; callers (CommandReader.read) get an empty query.
    static func read(_ text: String, now: Date = Date.now, calendar: Calendar = .current) -> SearchQuery {
        SearchQuery(text: text, words: [], kinds: [], looseKinds: [], looseWords: [], narrowing: [],
                    themes: [], askedKinds: [], wordsCanAnswer: false, extensions: [], dates: nil,
                    understood: [])
    }
}

/// Reading a rule put into words. Evidence: static RuleReader.read(String) -> Rule?
/// 0x10055ebd4, RuleReader.rule(_:about:action:folder:) -> Rule?,
/// RuleReader.understand(String) async -> Rule? 0x10055e638 (the path the
/// Settings "Your rules" pane's add() awaits). Bodies OPEN.
public enum RuleReader {
    public static func read(_ text: String) -> Rule? { nil }

    public static func rule(_ words: String, about kinds: String, action: Rule.Action, folder: String) -> Rule? { nil }

    public static func understand(_ text: String) async -> Rule? { nil }
}
