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
        // A reading whose words were not missed is kept for next time
        // (resume (6) 0x1003c8720: FileContent's field 20, wordsMissed, through
        // the field-offset entry at +0x60 — `ldrb` 0x1003c8740, `tbz` →
        // ContentCache.keep 0x1003c87ac; a missed reading is not kept, so the
        // next read tries again). Run 411 showed the rebuilt without this: 87
        // helper reads and no cache hit, the same page OCR'd 21 times while
        // every rescan re-read the folder; the original's rescans were served
        // from the cache.
        if !fresh.wordsMissed { await ContentCache.shared.keep(fresh, for: facts.url) }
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

    /// Read one still picture: a quick look at its words first, then a full read
    /// when the words look worth it, then what it shows, who is in it, and where
    /// and when it was taken.
    /// Evidence: readImage(URL) 0x1003cccec, body 0x1003cce74 — FileContent.init
    /// (0x1003ccea0); picture(url, longestSide: 2400) (0x1003cceac; a nil picture
    /// returns the empty content, 0x1003cd00c — nothing is thrown);
    /// Capture.photo(url) (0x1003cceec; taken through the field offset 0x34,
    /// latitude 0x38, longitude 0x3c). The extension, lowercased (0x1003cd114-
    /// 0x1003cd120), is looked up in two static lists: ["heic", "heif", "jpg",
    /// "jpeg", "dng"] (0x1007326b8, flag at frame +0x4b9) and the same plus
    /// "webp" (0x100732728, flag +0x4ba). A file of the first kind gets
    /// Eyes.lines(in: picture, quick: true) (0x1003cd2e0, quick = 1 at
    /// 0x1003cd2c0); otherwise the lines start empty (0x1003cd2e4). Resume (3)
    /// 0x1003cd528: no lines → wordsMissed = true (0x1003cd690); lines whose
    /// characters (joined with "", 0x1003cd5a4) number fewer than twelve
    /// (cmp #0xc, 0x1003cd5d8) → wordsMissed = false, text = tidy(lines joined
    /// with "\n", 0x1003cd70c-0x1003cd750), straight on to the labels. Twelve or
    /// more: the lines are kept (0x1003cd5e4) and the picture is read in full
    /// through the words gate — the read is Eyes.reading's shape inlined: the
    /// gate's restingUntil is compared with ContinuousClock.now (0x1003cd8e0-
    /// 0x1003cd9d8; resting → "first reading: none" in the judge's trace,
    /// wordsMissed = true, no headings, empty text, 0x1003cda10); otherwise
    /// turns.enter only when waitsForWarmUp is set (0x1003cdd04-0x1003cdd88),
    /// seconds = hasAnswered ? 8 : 60 (fcsel 0x1003ce1c4 — a gate that has never
    /// answered may wait for a cold model), and ReaderHelper.read(picture,
    /// orientation: .up, quick: true, languages: Eyes.languages or nil,
    /// seconds:) (0x1003ce1f0) — without a helper, Eyes.onOwnThread(through:
    /// words, seconds: nil, counts: true) (0x10061b170 → 0x1003fb47c). A nil
    /// answer is a miss (Vigil.silent 0x100404618, then turns.leave 0x1003df658)
    /// and takes the "none" path; an answer resets the gate (misses = 0,
    /// restingUntil = nil, hasAnswered = true, 0x1003ce260-0x1003ce2e8, then
    /// turns.leave 0x1003ce374). With eight or more words and junk ≤ 0.3
    /// (0x1003ce438-0x1003ce458) the reading stands; otherwise bestReading(of:
    /// picture, starting:) runs (0x10061a978 → 0x1003d6160) and the better one
    /// is kept: the new one only when it has more words and more letters than
    /// the first's letters plus an eighth of them, at most six (0x1003cf660-
    /// 0x1003cf6e8). The reading's row lines become the text and its headings
    /// the headings (0x1003ceceb0-0x1003ceb68); with more than two words
    /// Codes.read(in: picture) runs (0x1003ceb7c, 0x10061a2b0 → 0x1003aec5c) and
    /// its codes are kept (0x1003d0ab4). A picture that is not a screenshot
    /// whose reading has forty or more words, twelve or more lines and junk
    /// under 0.35 is a photo of a paper (paper = true, 0x1003cea9c-0x1003ceb0c
    /// and again 0x1003cfcf8-0x1003cfd78, FileInspector.facts(for:) 0x1004086c8
    /// for isScreenshot). Before that test the original looks for a page in
    /// the picture (Eyes.onOwnThread → Shown?, 0x10061b1e0 → 0x1003fcadc,
    /// through the pictures gate 0x1003ce9bc) unless the words already read
    /// like a document (0x1003ce880-0x1003ce9b8: not a webp-like file, or
    /// fewer than three words, or — for a file outside both lists — eight or
    /// more words, junk ≤ 0.35, at most one non-ASCII letter and garbled >
    /// 0.3), and a page found is read once more through bestReading(of:
    /// starting:) (0x1003cfe1c-0x1003cfe8c); the rebuilt skips the detector,
    /// whose page is the picture itself. Then
    /// wordsMissed = false and text = tidy(row lines joined with "\n")
    /// (0x1003d0ae0-0x1003d0ba4). The labels follow: Eyes.labels(in: picture)
    /// (0x10061b1b0 → 0x100407a4c) through the pictures gate; resume (22)
    /// 0x1003d0c48 keeps those above 0.35 (0x3eb33333, 0x1003d0cac), in order,
    /// cut to eight (0x1003d0db4) → imageLabels (+0x20, 0x1003d0e8c); those
    /// above 0.1 (0x3dcccccd) and up to 0.35 (fccmp 0x1003d0eec-0x1003d0ef4)
    /// → PictureWords.hints (0x100554158), cut to four (0x1003d1098) →
    /// imageHints (+0x28, 0x1003d10d0). Then Eyes.faces(in: picture) (0x10061b190
    /// → 0x1003faa30, pictures gate): faceCount = the boxes' count (+0x68,
    /// 0x1003d1260) and largestFace = their maximum or 0 (+0x70, 0x1003d1294).
    /// pictureSize is never written here. The rebuilt used to read the
    /// full-size image and put the text's row lines into imageLabels; run
    /// 53099083810 showed the cost ("Photo document.jpg" where the original
    /// writes "Photo of palm tree.jpg").
    static func readImage(_ url: URL) async throws -> FileContent {
        var content = FileContent()
        guard let shot = picture(url, longestSide: 2400) else { return content }
        let photo = Capture.photo(url)
        content.taken = photo.taken
        content.latitude = photo.latitude
        content.longitude = photo.longitude
        let ext = url.pathExtension.lowercased()
        let cameraLike = ["heic", "heif", "jpg", "jpeg", "dng"].contains(ext)
        let stillLike = ["heic", "heif", "jpg", "jpeg", "webp", "dng"].contains(ext)
        let quick = cameraLike ? await Eyes.lines(in: shot, quick: true) : nil
        var shown: [String] = []
        if let quick, quick.joined().count >= 12 {
            shown = quick
            var reading = await firstLook(at: shot)
            if let start = reading, !(start.words >= 8 && start.junk <= 0.3) {
                let best = await bestReading(of: shot, starting: start)
                if let best {
                    // The longer reading wins only when it is also the fuller one.
                    let allowance = min(6, max(start.letters, 0) / 8)
                    reading = best.words > start.words && best.letters > start.letters + allowance ? best : start
                }
            }
            if let reading {
                shown = reading.rowLines
                content.headings = reading.headings
                if reading.words > 2 { content.codes = await Codes.read(in: shot) }
                // Forty words on a dozen clean lines, and not a screenshot: a photo of a paper.
                let wordsSayPaper = reading.words >= 40 && reading.lines.count >= 12 && reading.junk < 0.35
                if wordsSayPaper {
                    content.paper = !FileInspector.facts(for: url).isScreenshot
                }
            } else {
                content.wordsMissed = true
                shown = []
            }
        } else {
            content.wordsMissed = quick == nil
            shown = quick ?? []
        }
        content.text = tidy(shown.joined(separator: "\n"))
        let labels = (await Eyes.labels(in: shot)) ?? []
        content.imageLabels = labels.filter { $0.confidence > 0.35 }.prefix(8).map(\.name)
        content.imageHints = Array(PictureWords.hints(
            labels.filter { $0.confidence > 0.1 && $0.confidence <= 0.35 }.map(\.name)).prefix(4))
        let faces = (await Eyes.faces(in: shot)) ?? []
        content.faceCount = faces.count
        content.largestFace = faces.max() ?? 0
        return content
    }

    /// One read through the words gate, the way readImage does it: a resting
    /// gate answers nothing without a miss; the turnstile is taken only while
    /// the reader may wait for a cold model; a gate that has never answered
    /// gets a minute, one that has answered eight seconds; the answer is the
    /// helper's (quick, the reader's languages, held upright). An answer
    /// clears the gate's misses; a miss is counted and the turn is given back
    /// either way. Evidence: 0x1003cd8e0-0x1003cd9d8 (restingUntil against
    /// ContinuousClock.now), 0x1003cdd04-0x1003cdd88 (waitsForWarmUp decides
    /// turns.enter), 0x1003ce134-0x1003ce1f0 (hasAnswered, the 8 / 60 seconds,
    /// ReaderHelper.read), 0x1003ce260-0x1003ce374 (the reset and the leave),
    /// 0x1003cec74-0x1003cecac (Vigil.silent, then the leave).
    static func firstLook(at shot: CGImage) async -> Eyes.Reading? {
        let resting = await Eyes.words.isResting
        guard !resting else { return nil }
        if Eyes.waitsForWarmUp { await Eyes.words.turns.enter() }
        let seconds: Double = await Eyes.words.hasAnswered ? 8 : 60
        let reading = await ReaderHelper.shared?.read(shot, orientation: .up, quick: true,
                                                     languages: Eyes.languages.isEmpty ? nil : Eyes.languages,
                                                     seconds: seconds)
        if let reading {
            await Eyes.words.answered()
        } else {
            await Eyes.words.silent()
        }
        await Eyes.words.turns.leave()
        return reading
    }

    /// A picture scaled down for reading, turned the way its camera held it.
    /// Evidence: the specialization <Arg[2] = Dead> of picture(_:longestSide:)
    /// 0x1003dec04 — CGImageSourceCreateWithURL(url, nil) (0x1003dec30), nil
    /// when the source is nil or CGImageSourceGetCount < 1 (0x1003dec48-
    /// 0x1003dec50), else CGImageSourceCreateThumbnailAtIndex(source, 0,
    /// [kCGImageSourceCreateThumbnailFromImageAlways: true,
    /// kCGImageSourceCreateThumbnailWithTransform: true,
    /// kCGImageSourceThumbnailMaxPixelSize: longestSide]) (0x1003dec80-
    /// 0x1003ded80).
    static func picture(_ url: URL, longestSide: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              CGImageSourceGetCount(source) >= 1 else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longestSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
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

