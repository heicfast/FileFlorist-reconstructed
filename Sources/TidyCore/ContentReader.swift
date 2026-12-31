import Foundation
import AVFoundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers
import Vision

// TidyCore/ContentReader.swift — reading what a file says inside: words, pictures, pages


public enum ContentReader {

    /// The bullets a letterhead or a numbered clause opens with.
    static let bulletMarks: Set<Unicode.Scalar> = Set("•●▪■◆◇○◦►▸★☆✓✔➤◉◎".unicodeScalars)

    /// The kinds File Florist can pull words or pictures out of. Evidence:
    /// canRead 0x1003c8358 → specialization 0x1003d3294: a nil type answers
    /// false (0x1003d3304); `conforms(to:)` with .pdf (0x1003d330c), .image
    /// (0x1003d3334), .text (0x1003d3358), .rtf (0x1003d337c) and .rtfd
    /// (0x1003d33a0), each a `tbnz` to true; else `type.identifier` (0x1003d33e0)
    /// against the static three-string array at 0x100731e10 —
    /// "org.openxmlformats.wordprocessingml.document", "com.microsoft.word.doc",
    /// "org.oasis-open.opendocument.text" (Word and OpenDocument pages, whose
    /// words live behind Quick Look).
    public static func canRead(_ type: UTType?) -> Bool {
        guard let type else { return false }
        if type.conforms(to: .pdf) || type.conforms(to: .image) || type.conforms(to: .text)
            || type.conforms(to: .rtf) || type.conforms(to: .rtfd) { return true }
        return ["org.openxmlformats.wordprocessingml.document", "com.microsoft.word.doc",
                "org.oasis-open.opendocument.text"].contains(type.identifier)
    }

    /// Warm the Vision and PDF machinery before a sorting run, so the first file isn't slow.
    public static func warmUp() async {
        // Touch Vision so the recognizer loads before the first real file.
        _ = VNRecognizeTextRequest()
    }

    /// Read a file, cached when the bytes haven't changed.
    public static func read(_ facts: FileFacts) async -> FileContent {
        if let held = await ContentCache.shared.content(for: facts.url) {
            SortLog.note("content \(facts.name) (cached): \(SortLog.brief(held.text, to: 120))")
            return held
        }
        let fresh = await readFresh(facts)
        SortLog.note("content \(facts.name): \(SortLog.brief(fresh.text, to: 120))")
        return fresh
    }

    /// Read a file again from its bytes, ignoring anything remembered, but never
    /// one that was mid-write when the last run ended.
    static func readFresh(_ facts: FileFacts) async -> FileContent {
        guard let guard_ = ReadingGuard.shared else { return await open(facts) }
        if guard_.isSuspect(facts.url) { return FileContent() }
        guard_.opened(facts.url.path)
        let fresh = await open(facts)
        guard_.closed(facts.url.path)
        return fresh
    }

    /// Open a regular file by its type: the special formats first, then PDF, video,
    /// pictures, sound, web and rich text, then plain text — empty when nothing fits.
    private static func open(_ facts: FileFacts) async -> FileContent {
        var info = stat()
        guard facts.url.path.withCString({ stat($0, &info) }) == 0, info.st_mode & S_IFMT == S_IFREG else {
            return FileContent()
        }
        if let held = try? await Stopwatch.time("read: other formats", { await Formats.read(facts) }) { return held }
        guard let type = facts.type else { return FileContent() }
        if type.conforms(to: .pdf) {
            return (try? await Stopwatch.time("read: PDF", { try await readPDF(facts.url) })) ?? FileContent()
        }
        if type.conforms(to: .movie) {
            guard let seen = try? await Stopwatch.time("read: video, in all", { try await VideoReader.read(facts) }),
                  seen.duration != nil else { return await VideoReader.unopenable(facts) }
            return seen
        }
        if type.conforms(to: .image) {
            return (try? await Stopwatch.time("read: picture", { try await readImage(facts.url) })) ?? FileContent()
        }
        if type.conforms(to: .audio) {
            var content = FileContent()
            let asset = AVURLAsset(url: facts.url)
            content.duration = try? await asset.load(.duration).seconds
            content.sounds = await SoundReader.listen(to: facts.url, duration: content.duration)
            return content
        }
        if type.conforms(to: .html) {
            guard let text = try? readPrefix(of: facts.url) else { return FileContent() }
            var content = FileContent()
            content.text = tidy(stripTags(text))
            return content
        }
        if type.conforms(to: .rtf) || type.conforms(to: .rtfd)
            || ["org.openxmlformats.wordprocessingml.document", "com.microsoft.word.doc",
                "org.oasis-open.opendocument.text"].contains(type.identifier) {
            guard let text = try? NSAttributedString(url: facts.url, options: [:], documentAttributes: nil).string else {
                return FileContent()
            }
            var content = FileContent()
            content.text = tidy(text)
            return content
        }
        if type.conforms(to: .text), let text = try? readPrefix(of: facts.url) {
            var content = FileContent()
            content.text = tidy(text)
            return content
        }
        return FileContent()
    }

    /// The first 64 KiB of a file as text, whatever it holds.
    static func readPrefix(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: 65536) ?? Data()
        return String(decoding: data, as: UTF8.self)
    }

    /// Web page words: scripts, styles and inline tags out, every other tag a line break.
    static func stripTags(_ html: String) -> String {
        html
            .replacingOccurrences(of: "(?s)<(script|style)[^>]*>.*?</\\1>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "(?i)</?(b|i|u|em|strong|span|a|font|small|big|sub|sup|mark|abbr|code)\\b[^>]*>",
                                  with: "", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]+>", with: "\n", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&", options: .regularExpression)
    }

    /// The words that name a paper you travel or pay with, in many languages.
    static let paperWords = [
        "boarding", "gate", "seat", "pnr", "flight", "iban", "upi", "gstin", "irn", "pix", "qr", "e-invoice",
        "bordkarte", "flug", "embarquement", "embarque", "imbarco", "instapkaart", "vlucht", "vuelo", "volo", "voo",
        "搭乗", "登机", "탑승", "посадоч", "рейс", "बोर्डिंग", "उड़ान", "صعود", "biniş", "uçuş", "penerbangan",
        "zahlbar", "überweisung", "virement", "bonifico", "transferencia", "zahlteil", "payable", "pay by", "pay now",
        "scan", "invoice", "bill", "rechnung", "facture", "factura", "fattura", "factuur", "fatura", "faktur",
        "請求", "发票", "청구", "счёт", "счет", "बिल", "فاتورة",
        "ticket", "billet", "billete", "biglietto", "bilhete", "fahrkarte", "乗車券", "火车票", "승차권",
        "билет", "bilet", "tiket",
    ]

    /// A PDF's words, title, headings, page kind and codes: the text layer where there is one,
    /// the camera-like read (OCR, barcodes, page kind) where there is not.
    static func readPDF(_ url: URL) async throws -> FileContent {
        var content = FileContent()
        guard let document = PDFDocument(url: url) else { return content }
        content.pageCount = document.pageCount
        if document.isLocked, !document.unlock(withPassword: "") {
            content.locked = true
            return content
        }
        let attributes = document.documentAttributes ?? [:]
        // documentAttributes is [AnyHashable: Any], so the key needs its base
        // type spelled out (readPDF 0x1003cb314: the overlay static reads the
        // imported global, then AnyHashable.init at 0x1003cb364).
        content.documentTitle = (attributes[PDFDocumentAttribute.titleAttribute] as? String).flatMap(cleanDocumentTitle)
        var text = ""
        for index in 0..<min(3, document.pageCount) where text.count <= 5999 {
            if let page = document.page(at: index), let string = page.string {
                text += string + "\n"
            }
        }
        if document.pageCount >= 4, let page = document.page(at: document.pageCount - 1), let last = page.string {
            text += String(last.prefix(4500)) + "\n"
            text += String(last.suffix(1500))
        }
        if let page = document.page(at: 0) { content.headings = headings(of: page) }
        if text.trimmingCharacters(in: .whitespacesAndNewlines).count < 20 {
            content.scanned = true
            text = ""
        } else if paperWords.contains(where: String(text.prefix(6000)).lowercased().contains),
                  let page = document.page(at: 0),
                  let image = page.thumbnail(of: CGSize(width: 1800, height: 1800), for: .mediaBox)
                      .cgImage(forProposedRect: nil, context: nil, hints: nil) {
            let codes = await Codes.read(in: image)
            if !codes.isEmpty { content.codes = codes }
        }
        var nothingRead = false
        if document.pageCount > 0 {
            for index in 0..<max(document.pageCount, 2) {
                if index == 1 {
                    let lower = text.lowercased()
                    if text.count >= 250, lower.contains("cover sheet"), lower.contains("fax") { break }
                }
                guard let page = document.page(at: index),
                      let image = page.thumbnail(of: CGSize(width: 1800, height: 1800), for: .mediaBox)
                          .cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
                guard let reading = await bestReading(of: image, starting: nil) else {
                    nothingRead = true
                    continue
                }
                text += reading.rowLines.joined(separator: "\n") + "\n"
                if index == 0 {
                    content.headings = reading.headings
                    if let kind = await PaperPictures.kind(ofPage: image) {
                        content.pageKind = kind.category.rawValue
                        content.pageKindProbability = kind.probability
                    }
                }
            }
        }
        content.wordsMissed = nothingRead && text.isEmpty
        if let code = Codes.eInvoice(in: url) { content.codes = (content.codes ?? []) + [code] }
        content.text = tidy(text)
        return content
    }

    /// The lines that stand out on a page: the largest type among its first lines,
    /// largest first, at most four, each without its bullet or initials.
    static func headings(of page: PDFPage) -> [String] {
        guard let attributed = page.attributedString, attributed.length > 0 else { return [] }
        var lines: [(text: String, size: CGFloat)] = []
        // Binary (0x1003d5ab4): attributedString, its length, then `string`
        // and `length` again on it (objc_msgSend$string / $length) and
        // enumerateSubstringsInRange:options:usingBlock: straight on the
        // NSString — a Swift String has no `length` and the overlay's
        // enumerateSubstrings(in:) takes a Range, so the receiver is the
        // bridged NSString (macOS CI 52720072570 failed on the String form).
        let string = attributed.string as NSString
        string.enumerateSubstrings(in: NSRange(location: 0, length: string.length), options: .byLines) { substring, substringRange, _, stop in
            guard let substring else { return }
            let text = substring.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { return }
            // the closure (0x1003d1e50) asks for the font attribute at the
            // substring's own range (its second argument), effectiveRange nil;
            // the NSFontAttributeName global it loads (0x100752870) is what the
            // overlay's Key.font static reads — the Swift name is .font (the C
            // name is "obsoleted in Swift 3"; macOS run 52727743832).
            let font = attributed.attribute(.font, at: substringRange.location, effectiveRange: nil) as? NSFont
            lines.append((text, font?.pointSize ?? 0))
            if lines.count >= 60 { stop.pointee = true }
        }
        guard lines.count >= 2 else { return lines.map(\.text) }
        let sizes = lines.map(\.size).sorted()
        let median = sizes[sizes.count / 2]
        guard median > 0 else { return [] }
        var big = lines.prefix(max(4, lines.count * 2 / 5)).filter { $0.size >= median * 1.2 }
        guard !big.isEmpty else { return [] }
        big.sort { $0.size > $1.size }
        var found: [String] = []
        found.reserveCapacity(min(big.count, 4))
        for line in big.prefix(min(big.count, 4)) {
            let text = line.text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            found.append(withoutMarks(text, inLetterhead: true))
        }
        return found
    }

    /// A line without the marks that say nothing: a leading bullet, and — on a
    /// letterhead — an initials token ("IBM" before "International Business Machines").
    static func withoutMarks(_ text: String, inLetterhead: Bool) -> String {
        var words = text.split(separator: " ").map(String.init)
        if words.count > 1, words[0].unicodeScalars.count == 1, let mark = words[0].unicodeScalars.first,
           bulletMarks.contains(mark) {
            words.removeFirst()
        }
        if inLetterhead, words.count >= 3 {
            let first = words[0]
            if first.count >= 1, first.count < 4, first.allSatisfy({ $0.isLetter && $0.isUppercase }), words[1].count >= 3,
               words[1...].prefix(first.count).compactMap({ $0.first.map { String($0).uppercased() } }).joined() == first {
                words.removeFirst()
            }
        }
        return words.joined(separator: " ")
    }

    /// Text as the model should see it: one line per line, runs of spaces folded,
    /// bullets and initials dropped, and a very long document kept as head and tail.
    static func tidy(_ text: String) -> String {
        var kept: [String] = []
        var seen = 0
        for line in text.split(whereSeparator: \.isNewline) {
            let joined = line.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            guard !joined.isEmpty else { continue }
            seen += 1
            let clean = withoutMarks(joined, inLetterhead: seen < 9)
            guard !clean.isEmpty else { continue }
            kept.append(clean)
        }
        // The binary (0x1003d51d4) skips the loop on an empty `kept` (cbz on the count),
        // takes the bound from the count at loop entry, re-reads the count for the
        // `index + 1 <` guard, and leaves the loop for good after one removal.
        for index in 0..<min(5, kept.count) {
            guard index + 1 < kept.count, isMonogram(kept[index], of: kept[index + 1]) else { continue }
            kept.remove(at: index)
            break
        }
        let whole = kept.joined(separator: "\n")
        guard whole.count >= 6001 else { return whole }
        var part = String(whole.prefix(4500))
        part += "\n…\n"
        part += whole.suffix(1500)
        return part
    }

    /// Whether a line is somebody's initials ("JFK") spelled out by the line after it.
    static func isMonogram(_ line: String, of next: String) -> Bool {
        let text = line.trimmingCharacters(in: .whitespaces)
        if text.count == 1, Classifier.joinsWords(text),
           next.trimmingCharacters(in: .whitespaces).hasPrefix(text), next.count >= 3 {
            return true
        }
        guard text.count >= 1, text.count < 4, text.allSatisfy({ $0.isLetter && $0.isUppercase }) else { return false }
        let initials = Array(next).split(separator: " ").filter { $0.first?.isLetter == true && $0.count > 1 }
        guard initials.count >= text.count else { return false }
        if text.count == 1, initials.count == 1, initials[0].count <= 3 { return false }
        return initials.prefix(text.count).compactMap { $0.first.map { String($0).uppercased() } }.joined() == text
    }

    /// A PDF's title attribute as a document name: Office's "Microsoft Word - " prefixes
    /// and file extensions taken off, web and UNC paths and the unhelpful ones refused.
    static func cleanDocumentTitle(_ title: String) -> String? {
        var text = title.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["Microsoft Word - ", "Microsoft PowerPoint - ", "Microsoft Excel - "] where text.hasPrefix(prefix) {
            text = String(text.dropFirst(prefix.count))
        }
        let ext = (text as NSString).pathExtension.lowercased()
        if ["html", "htm", "php", "asp", "aspx", "jsp", "txt", "png", "jpg", "jpeg", "gif", "svg", "eml", "msg"].contains(ext) {
            return nil
        }
        if text.contains("://") || text.hasPrefix("file:") || text.hasPrefix("/") { return nil }
        if ["doc", "docx", "pages", "ppt", "pptx", "key", "xls", "xlsx", "indd", "pdf"].contains(ext) {
            text = (text as NSString).deletingPathExtension
        }
        text = text.replacingOccurrences(of: "_", with: " ")
        if text.isEmpty || text.count > 119 { return nil }
        if NameQuality.isUnclear(text) { return nil }
        return text
    }

    /// Read one image's labels, hints, faces and EXIF facts.
    static func readImage(_ url: URL) async throws -> FileContent {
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
            // One line per printed line: the sender, the first date and the
            // picture rules all read the text by line (readImage's resume (2)
            // joins the reading's lines at 0x1003cd5ac with the empty
            // separator — its lines carry their own breaks; ours are trimmed).
            content.text = look.lines.joined(separator: "\n")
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

    /// Whether a second, longer listen is worth it: a sound or film that has not
    /// been heard and whose sound is mostly speech (or a page whose words were missed).
    static func canDeepen(_ facts: FileFacts, _ content: FileContent) -> Bool {
        if content.wordsMissed { return true }
        guard let type = facts.type, type.conforms(to: .audio) || type.conforms(to: .movie) else { return false }
        return !content.heard && (content.sounds?.speech ?? 0) >= 0.03
    }

    /// Read more of a file than the quick pass did: a page whose words were missed
    /// is read again (and given up on when they still are), a speech-heavy recording
    /// is transcribed — or, when nothing could be heard, marked unclear when its
    /// sound is mostly speech; the result is kept for next time.
    /// Evidence: deepen 0x1003d1350 + resumes 0x1003d140c (wordsMissed, the inlined
    /// canDeepen, heard = true), 0x1003d16f4 (still wordsMissed -> return),
    /// 0x1003d17cc (keep), 0x1003d1810 (canDeepen 0x1003deddc, heard = true,
    /// segments 7200/180), 0x1003d1994 + 0x1003d1b78 (spoken/heardAll/duration, the
    /// 0.3 unclear branch only on nil), 0x1003d1d20 (speechUnclear), 0x1003d1da8 (keep).
    static func deepen(_ facts: FileFacts, _ content: FileContent) async -> FileContent {
        var deeper = content
        if deeper.wordsMissed {
            deeper = await readFresh(facts)
            if deeper.wordsMissed { return deeper }
            await ContentCache.shared.keep(deeper, for: facts.url)
        }
        guard canDeepen(facts, deeper) else { return deeper }
        deeper.heard = true
        if let heard = try? await Stopwatch.time("listen: speech, in all", {
            await SpeechReader.segments(of: facts.url, longest: 7200, firstSeconds: 180)
        }) {
            deeper.spoken = heard.segments
            deeper.heardAll = heard.whole
            deeper.duration = deeper.duration ?? heard.duration
        } else if (deeper.sounds?.speech ?? 0) >= 0.3, await SpeechReader.unclear(facts.url, firstSeconds: 180) {
            deeper.speechUnclear = true
        }
        await ContentCache.shared.keep(deeper, for: facts.url)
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

public enum QueryReader {
    /// Evidence (session 35): the symbol is read(_:now:calendar:) -> SearchQuery
    /// (0x10058ca1c, 5652 bytes, with a static themeWords: [String: Theme]
    /// built by closure #1 at 0x100590e40 and six-plus closures). The body is
    /// still to be decoded; callers (CommandReader.read) get an empty query.
public     static func read(_ text: String, now: Date = Date.now, calendar: Calendar = .current) -> SearchQuery {
        SearchQuery(text: text, words: [], kinds: [], looseKinds: [], looseWords: [], narrowing: [],
                    themes: [], askedKinds: [], wordsCanAnswer: false, extensions: [], dates: nil,
                    understood: [])
    }
}
