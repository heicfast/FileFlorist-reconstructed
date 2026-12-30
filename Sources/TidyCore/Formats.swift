import Foundation
import CoreGraphics
import ImageIO
import QuickLookThumbnailing

// TidyCore/Formats.swift — what a file's format says: previews, packages and plain text

/// Readers for the formats that carry more than text: mail, archives, passes, books.
enum Formats {

    // MARK: - Kinds of format

    /// Extensions that hold rows and columns.
    static let spreadsheets: Set<String> = ["xlsx", "xlsm", "xls", "xlt", "csv", "tsv", "numbers", "ods"]

    /// Extensions that hold slides.
    static let presentations: Set<String> = ["pptx", "ppt", "pps", "pot", "key", "odp"]

    /// The Microsoft formats from before Office opened its files up; their words
    /// live behind Quick Look, not in anything a reader can reach.
    static let oldOffice: Set<String> = ["xls", "xlt", "ppt", "pps", "pot"]

    /// Extensions whose words can be read straight from their bytes.
    static let readable: Set<String> = spreadsheets
        .union(presentations)
        .union(oldOffice)
        .union(["pages", "odt", "eml", "emlx", "ics", "vcf", "pkpass", "epub", "zip", "webarchive"])

    // MARK: - Reading by format

    /// Read the formats that need a reader of their own; nil when this format
    /// is none of File Florist's special cases.
    static func read(_ facts: FileFacts) async -> FileContent? {
        let kind = facts.fileExtension.lowercased()
        guard readable.contains(kind) else { return nil }
        var content = FileContent()
        switch kind {
        case "xlsx", "xlsm":
            content.text = xlsx(facts.url) ?? ""
        case "csv", "tsv":
            content.text = (try? ContentReader.readPrefix(of: facts.url)) ?? ""
        case "pptx":
            if let held = pptx(facts.url) {
                content.text = held.0
                content.documentTitle = held.1
            }
        case "odt", "ods", "odp":
            content.text = openDocument(facts.url) ?? ""
        case "pages", "numbers", "key":
            if let image = iWorkPreview(facts.url), let lines = await Eyes.lines(in: image, quick: false) {
                content.text = lines.joined(separator: "\n")
            }
        case "xls", "xlt", "ppt", "pps", "pot":
            if let image = await quickLookPicture(facts.url, longestSide: 1600, within: 12),
               let lines = await Eyes.lines(in: image, quick: false) {
                content.text = lines.joined(separator: "\n")
            }
        case "eml", "emlx":
            content = email(facts.url) ?? content
        case "ics":
            content = calendar(facts.url) ?? content
        case "vcf":
            content = contact(facts.url) ?? content
        case "pkpass":
            content = pass(facts.url) ?? content
        case "epub":
            content = book(facts.url) ?? content
        case "zip":
            content = archive(facts.url) ?? content
        case "webarchive":
            content = webArchive(facts.url) ?? content
        default:
            break
        }
        content.text = ContentReader.tidy(String(content.text.prefix(6000)))
        if let title = content.documentTitle { content.documentTitle = String(title.prefix(300)) }
        if let sender = content.sender { content.sender = String(sender.prefix(120)) }
        return content
    }

    /// The picture Quick Look makes of a file, bounded by time so one odd file
    /// can't hold up a whole sort.
    static func quickLookPicture(_ url: URL, longestSide: CGFloat, within seconds: Double) async -> CGImage? {
        // The pixels cross the continuation inside a small class: CGImage is an
        // opaque pointer, so a box carries it where values can't.
        final class Picture: @unchecked Sendable {
            let image: CGImage
            init(_ image: CGImage) { self.image = image }
        }
        let size = CGSize(width: longestSide, height: longestSide)
        let held = try? await withTimeout(seconds: seconds) {
            try await withCheckedThrowingContinuation { continuation in
                let request = QLThumbnailGenerator.Request(fileAt: url, size: size,
                                                           scale: 1, representationTypes: .all)
                QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { thumbnail, error in
                    if let image = thumbnail?.cgImage {
                        continuation.resume(returning: Picture(image))
                    } else if let inside = iWorkPreview(url) {
                        // iWork files keep a ready-made preview in their bundle.
                        continuation.resume(returning: Picture(inside))
                    } else {
                        continuation.resume(throwing: error ?? CocoaError(.fileReadUnknown))
                    }
                }
            }
        }
        return held?.image
    }

    // MARK: - Packages

    /// A Safari web archive: the page's words, its title, and its headings.
    static func webArchive(_ url: URL) -> FileContent? {
        guard let bytes = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: bytes, format: nil) as? [String: Any],
              let main = plist["WebMainResource"] as? [String: Any],
              let data = main["WebResourceData"] as? Data,
              let html = String(data: data, encoding: .utf8) else { return nil }
        var content = FileContent()
        content.documentTitle = texts(html, tag: "title").first
        content.text = strip(html)
        content.headings = texts(html, tag: "h1") + texts(html, tag: "h2")
        return content
    }

    /// An ebook: its title from the package, and the words of its opening chapters.
    static func book(_ url: URL) -> FileContent? {
        guard let held = ZipReader(url: url) else { return nil }
        guard let container = held.read("META-INF/container.xml").flatMap({ String(data: $0, encoding: .utf8) }),
              let mark = container.range(of: "full-path=\"") else { return nil }
        // The package's own path, read from inside the container's tag range.
        let packagePath: (Range<String.Index>) -> String? = { open in
            let rest = container[open.upperBound...]
            guard let shut = rest.firstIndex(of: "\"") else { return nil }
            return String(rest[..<shut])
        }
        guard let name = packagePath(mark),
              let opf = held.read(name).flatMap({ String(data: $0, encoding: .utf8) }) else { return nil }
        var content = FileContent()
        content.documentTitle = texts(opf, tag: "dc:title").first ?? texts(opf, tag: "title").first
        let pages = held.names.filter { $0.hasSuffix(".xhtml") || $0.hasSuffix(".html") }
        var words: [String] = []
        for page in pages.sorted() {
            guard let raw = held.read(page).flatMap({ String(data: $0, encoding: .utf8) }) else { continue }
            let plain = strip(raw)
            if !plain.isEmpty { words.append(plain) }
            if words.count >= 5 { break }
        }
        guard !words.isEmpty else { return nil }
        content.text = words.joined(separator: " ")
        content.pageCount = max(pages.count, 1)
        return content
    }

    /// A boarding pass or ticket from Apple Wallet, read from its JSON.
    static func pass(_ url: URL) -> FileContent? {
        guard let held = ZipReader(url: url),
              let bytes = held.read("pass.json"),
              let pass = try? JSONSerialization.jsonObject(with: bytes) as? [String: Any] else { return nil }
        var content = FileContent()
        content.documentTitle = (pass["description"] as? String) ?? (pass["organizationName"] as? String)
        var words: [String] = []
        if let held = pass["eventTicket"] as? [String: Any] {
            words.append(contentsOf: ticketWords(held))
        }
        for key in ["boardingPass", "coupon", "storeCard", "generic"] {
            if let style = pass[key] as? [String: Any] {
                words.append(contentsOf: ticketWords(style))
                break
            }
        }
        guard !(words.isEmpty && content.documentTitle == nil) else { return nil }
        content.text = words.joined(separator: " ")
        return content
    }

    /// The words of one pass style: what it's for, where, and when.
    static func ticketWords(_ style: [String: Any]) -> [String] {
        var words: [String] = []
        for row in (style["headerFields"] as? [[String: Any]]) ?? [] {
            if let value = row["value"] as? String { words.append(value) }
        }
        for row in (style["primaryFields"] as? [[String: Any]]) ?? [] {
            if let value = row["value"] as? String { words.append(value) }
        }
        for row in (style["secondaryFields"] as? [[String: Any]]) ?? [] {
            if let value = row["value"] as? String { words.append(value) }
        }
        return words.filter { !$0.isEmpty }
    }

    // MARK: - Single files

    /// One email: who sent it, what it's about, and what it says.
    static func email(_ url: URL) -> FileContent? {
        guard let raw = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let (headers, body) = splitHeaders(raw)
        guard !headers.isEmpty else { return nil }
        var content = FileContent()
        content.sender = headers["from"].map(decodeWords)
        content.documentTitle = headers["subject"].map(decodeWords)
        content.text = bodyText(body, contentType: headers["content-type"] ?? "text/plain",
                                encoding: headers["content-transfer-encoding"] ?? "7bit")
        return content
    }

    /// A zip: what it holds, as the names of its contents.
    static func archive(_ url: URL) -> FileContent? {
        guard let held = ZipReader(url: url), !held.names.isEmpty else { return nil }
        var content = FileContent()
        content.text = held.names.joined(separator: " ")
        content.pageCount = held.names.count
        return content
    }

    /// One contact card: the name up front, the details as words.
    static func contact(_ url: URL) -> FileContent? {
        guard let raw = try? String(contentsOf: url, encoding: .utf8),
              raw.uppercased().contains("BEGIN:VCARD") else { return nil }
        var content = FileContent()
        content.documentTitle = displayName(raw)
        var words: [String] = []
        for line in raw.split(separator: "\n") {
            guard let colon = line.firstIndex(of: ":") else { continue }
            words.append(String(line[line.index(after: colon)...]))
        }
        content.text = words.joined(separator: " ")
        return content
    }

    /// One calendar invitation: the event's name, and where and when it happens.
    static func calendar(_ url: URL) -> FileContent? {
        guard let raw = try? String(contentsOf: url, encoding: .utf8),
              raw.uppercased().contains("BEGIN:VCALENDAR") else { return nil }
        // Folded lines unfold, then the fields that name the event come out.
        let lines = raw.replacingOccurrences(of: "\r\n ", with: "")
            .replacingOccurrences(of: "\r\n", with: "\n")
            .split(separator: "\n")
        let field: (String) -> String? = { line in
            guard let colon = line.firstIndex(of: ":") else { return nil }
            let name = String(line[..<colon]).uppercased()
            let wanted: Set<String> = ["SUMMARY", "LOCATION", "DESCRIPTION", "DTSTART", "DTEND"]
            guard wanted.contains(where: { name.hasPrefix($0) }) else { return nil }
            return String(line[line.index(after: colon)...])
        }
        var content = FileContent()
        var found: [String] = []
        for line in lines {
            guard let value = field(String(line)) else { continue }
            if line.uppercased().hasPrefix("SUMMARY") { content.documentTitle = value }
            found.append(value)
        }
        guard !found.isEmpty else { return nil }
        content.text = found.joined(separator: " ")
        return content
    }

    /// The "Key: Value" pairs at the head of a file, for headers and plists of text.
    static func fields(_ url: URL) -> [(String, String)] {
        guard let raw = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        let pair: (Substring) -> (String, String)? = { line in
            guard let colon = line.firstIndex(of: ":") else { return nil }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            return key.isEmpty ? nil : (key, value)
        }
        return raw.split(separator: "\n").compactMap(pair)
    }

    // MARK: - Message bodies

    /// A message body made readable: each part decoded, markup stripped away.
    static func bodyText(_ body: String, contentType: String, encoding: String) -> String {
        // One part of a multipart body, carrying its own type and encoding.
        let part: (String) -> (type: String, text: String)? = { piece in
            let (head, raw) = splitHeaders(piece)
            let type = head["content-type"] ?? "text/plain"
            let code = head["content-transfer-encoding"] ?? "7bit"
            return (type, carried(raw, encoding: code))
        }
        if let edge = contentType.components(separatedBy: ";").first(where: { $0.contains("boundary=") }) {
            let boundary = edge.drop { $0 != "=" }.dropFirst().trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            var words: [String] = []
            for piece in body.components(separatedBy: "--" + boundary) {
                guard let (type, text) = part(piece), type.hasPrefix("text/"), !text.isEmpty else { continue }
                words.append(type.contains("html") ? unescape(strip(text)) : text)
            }
            return words.joined(separator: "\n")
        }
        let text = carried(body, encoding: encoding)
        return contentType.contains("html") ? unescape(strip(text)) : text
    }

    /// A transferred body decoded by the way it was carried: quoted-printable or base64.
    static func carried(_ raw: String, encoding: String) -> String {
        let code = encoding.lowercased()
        if code == "quoted-printable", let plain = quotedPrintable(raw) { return plain }
        if code == "base64" {
            let washed = raw.replacingOccurrences(of: "\n", with: "").replacingOccurrences(of: "\r", with: "")
            if let data = Data(base64Encoded: washed), let text = String(data: data, encoding: .utf8) {
                return text
            }
        }
        return raw
    }

    /// An RFC 822 message split into its headers and its body.
    static func splitHeaders(_ raw: String) -> ([String: String], String) {
        var headers: [String: String] = [:]
        var lines: [String] = []
        var lastKey = ""
        var inBody = false
        for line in raw.split(separator: "\n", omittingEmptySubsequences: false) {
            let bare = line.trimmingCharacters(in: .whitespaces)
            if !inBody {
                if bare.isEmpty { inBody = true; continue }
                if (line.hasPrefix(" ") || line.hasPrefix("\t")) && !lastKey.isEmpty {
                    // A folded header continues the one above it.
                    headers[lastKey] = (headers[lastKey] ?? "") + " " + bare
                    continue
                }
                if let colon = line.firstIndex(of: ":") {
                    let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
                    let value = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                    headers[key] = value
                    lastKey = key
                    continue
                }
            }
            if inBody { lines.append(String(line)) }
        }
        return (headers, lines.joined(separator: "\n"))
    }

    /// Quoted-printable decoded, or nil when the escapes don't hold together.
    static func quotedPrintable(_ raw: String) -> String? {
        var bytes: [UInt8] = []
        var rest = Substring(raw)
        while let equals = rest.range(of: "=") {
            for scalar in rest[..<equals.lowerBound].utf8 { bytes.append(scalar) }
            let after = rest[equals.upperBound...]
            if after.hasPrefix("\r\n") || after.hasPrefix("\n") {
                // A soft break: the line simply carries on.
                rest = after.drop { $0 == "\r" || $0 == "\n" }
                continue
            }
            guard let byte = UInt8(after.prefix(2), radix: 16) else { return nil }
            bytes.append(byte)
            rest = after.dropFirst(2)
        }
        for scalar in rest.utf8 { bytes.append(scalar) }
        return String(bytes: bytes, encoding: .utf8)
    }

    /// Encoded words — "=?utf-8?B?...?=" — decoded to plain text.
    static func decodeWords(_ raw: String) -> String {
        var out = ""
        var rest = Substring(raw)
        while let opening = rest.range(of: "=?") {
            out += rest[..<opening.lowerBound]
            let inside = rest[opening.upperBound...]
            guard let closing = inside.range(of: "?="),
                  let mark = inside[..<closing.lowerBound].lastIndex(of: "?") else {
                out += inside
                return out
            }
            let scheme = inside[mark...].dropFirst().prefix(1).lowercased()
            let payload = inside[inside.index(mark, offsetBy: 2)..<closing.lowerBound]
            if scheme == "b", let data = Data(base64Encoded: String(payload)),
               let text = String(data: data, encoding: .utf8) {
                out += text
            } else if scheme == "q",
                      let text = quotedPrintable(String(payload).replacingOccurrences(of: "_", with: " ")) {
                out += text
            } else {
                out += rest[..<closing.upperBound]
            }
            rest = rest[closing.upperBound...]
        }
        return out + rest
    }

    // MARK: - Markup

    /// The raw insides of every element with the given tag, markup and all.
    static func rawElements(_ html: String, tag: String) -> [String] {
        var found: [String] = []
        var rest = Substring(html)
        while let start = rest.range(of: "<\(tag)") {
            let opened = rest[start.upperBound...]
            guard let shut = opened.firstIndex(of: ">") else { break }
            let body = rest[rest.index(after: shut)...]
            guard let close = body.range(of: "</\(tag)") else { break }
            found.append(String(body[..<close.lowerBound]))
            rest = body[close.upperBound...]
        }
        return found
    }

    /// The readable text of every element with the given tag, entities unescaped.
    static func texts(_ html: String, tag: String) -> [String] {
        rawElements(html, tag: tag).map { unescape(strip($0)) }
    }

    /// All markup removed, leaving the words the page prints.
    static func strip(_ html: String) -> String {
        var out = ""
        var rest = Substring(html)
        while let open = rest.firstIndex(of: "<") {
            out += rest[..<open]
            let after = rest[rest.index(after: open)...]
            guard let shut = after.firstIndex(of: ">") else { rest = ""; break }
            rest = after[after.index(after: shut)...]
        }
        out += rest
        return out.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// HTML entities turned back into the characters they stand for.
    static func unescape(_ raw: String) -> String {
        var out = raw
        let entities = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"",
                        "&apos;": "'", "&#39;": "'", "&nbsp;": " "]
        for (entity, plain) in entities {
            out = out.replacingOccurrences(of: entity, with: plain)
        }
        return out
    }

    // MARK: - Offices

    /// The shared strings of a spreadsheet, read from inside its zip.
    static func xlsx(_ url: URL) -> String? {
        guard let held = ZipReader(url: url),
              let sheet = held.read("xl/sharedStrings.xml").flatMap({ String(data: $0, encoding: .utf8) }) else { return nil }
        let words = texts(sheet, tag: "t")
        guard !words.isEmpty else { return nil }
        return words.joined(separator: " ")
    }

    /// The words of a presentation, with its title slide kept apart.
    static func pptx(_ url: URL) -> (String, String?)? {
        guard let held = ZipReader(url: url) else { return nil }
        var slides: [String] = []
        for name in held.names.sorted() where name.hasPrefix("ppt/slides/slide") && name.hasSuffix(".xml") {
            guard let slide = held.read(name).flatMap({ String(data: $0, encoding: .utf8) }) else { continue }
            let words = texts(slide, tag: "a:t")
            if !words.isEmpty { slides.append(words.joined(separator: " ")) }
        }
        guard !slides.isEmpty else { return nil }
        return (slides.joined(separator: " "), slides.first)
    }

    /// The words of an OpenDocument file, from the part that holds them.
    static func openDocument(_ url: URL) -> String? {
        guard let held = ZipReader(url: url),
              let inside = held.read("content.xml").flatMap({ String(data: $0, encoding: .utf8) }) else { return nil }
        let words = texts(inside, tag: "text:h") + texts(inside, tag: "text:p")
        guard !words.isEmpty else { return nil }
        return words.joined(separator: " ")
    }

    /// The preview picture stored inside an iWork bundle, for files Quick Look
    /// would rather draw than read.
    static func iWorkPreview(_ url: URL) -> CGImage? {
        guard let held = ZipReader(url: url) else { return nil }
        for name in ["QuickLook/Preview.jpg", "QuickLook/Preview.tiff", "preview.jpg"] {
            guard let bytes = held.read(name),
                  let source = CGImageSourceCreateWithData(bytes as CFData, nil) else { continue }
            if let image = CGImageSourceCreateImageAtIndex(source, 0, nil) { return image }
        }
        return nil
    }

    // MARK: - Names

    /// A contact card's name, from its FN line, or its N line put back in order.
    static func displayName(_ raw: String) -> String? {
        var formatted: String?
        var parts: [String]?
        for line in raw.split(separator: "\n") {
            if line.hasPrefix("FN:") { formatted = String(line.dropFirst(3)) }
            if line.hasPrefix("N:") {
                parts = line.dropFirst(2).split(separator: ";")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
            }
        }
        if let formatted, !formatted.isEmpty { return formatted }
        guard let parts, parts.contains(where: { !$0.isEmpty }) else { return nil }
        let family = parts.first ?? ""
        let given = parts.count > 1 ? String(parts[1]) : ""
        let name = [given, family].filter { !$0.isEmpty }.joined(separator: " ")
        return name.isEmpty ? nil : name
    }
}
