// UniformTypeIdentifiers stub (local typecheck harness only).
import Foundation

public struct UTType: Hashable, Sendable {
    // The harness (scripts/local_harness.sh) has no type database: every type
    // carries its identifier, conforms(to:) walks the parent table, and the
    // extension table stands in for LaunchServices. Local only — never shipped.
    public let id: String
    public init() { id = "public.data" }
    init(_ id: String) { self.id = id }
    public static let package = UTType("com.apple.package")
    public static let bundle = UTType("com.apple.bundle")
    public static let jpeg = UTType("public.jpeg")
    public static let png = UTType("public.png")
    public static let heic = UTType("public.heic")
    public static let tiff = UTType("public.tiff")
    public static let rawImage = UTType("public.camera-raw-image")
    public static let webP = UTType("org.webmproject.webp")
    public static let pdf = UTType("com.adobe.pdf")
    public static let movie = UTType("public.movie")
    public static let audio = UTType("public.audio")
    public static let image = UTType("public.image")
    public static let text = UTType("public.text")
    public static let item = UTType("public.item")
    public static let folder = UTType("public.folder")
    public static let archive = UTType("public.archive")
    public static let plainText = UTType("public.plain-text")
    public static let utf8PlainText = UTType("public.utf8-plain-text")
    public static let utf16ExternalPlainText = UTType("public.utf16-external-plain-text")
    public static let rtf = UTType("public.rtf")
    public static let rtfd = UTType("public.rtfd")
    public static let html = UTType("public.html")
    public static let xml = UTType("public.xml")
    public static let json = UTType("public.json")
    public static let sourceCode = UTType("public.source-code")
    public static let swiftSource = UTType("public.swift-source")
    public static let yaml = UTType("public.yaml")
    public static let gif = UTType("com.compuserve.gif")
    public static let bmp = UTType("com.microsoft.bmp")
    public static let livePhoto = UTType("com.apple.live-photo")
    public static let svg = UTType("public.svg-image")
    public static let diskImage = UTType("public.disk-image")
    public static let executable = UTType("public.executable")
    public static let url = UTType("public.url")
    public static let bookmark = UTType("com.apple.bookmark")
    public static let calendarEvent = UTType("com.apple.ical.ics")
    public static let vCard = UTType("public.vcard")
    public static let spreadsheet = UTType("public.spreadsheet")
    public static let presentation = UTType("public.presentation")
    public static let ebook = UTType("public.ebook")
    public static let quickTimeMovie = UTType("com.apple.quicktime-movie")
    public static let mpeg4Movie = UTType("public.mpeg-4")
    public static let appleProtectedMPEG4Audio = UTType("com.apple.protected-mpeg-4-audio")
    public static let wav = UTType("com.microsoft.waveform-audio")
    public static let mp3 = UTType("public.mp3")
    public static let zip = UTType("public.zip-archive")
    public static let gzip = UTType("org.gnu.gnu-zip-archive")
    public static let tar = UTType("public.tar-archive")
    public static let aiff = UTType("public.aiff-audio")
    public static let audiovisualContent = UTType("public.audiovisual-content")
    public static let mpeg4Audio = UTType("public.mpeg-4-audio")
    public static let id3 = UTType("org.id3.id3")
    public static let data = UTType("public.data")
    public static let javaScript = UTType("com.netscape.javascript-source")
    public static let pythonScript = UTType("public.python-script")
    public static let shellScript = UTType("public.shell-script")
    public static let cSource = UTType("public.c-source")
    public static let objectiveCSource = UTType("public.objective-c-source")
    public init?(filenameExtension ext: String) {
        guard let id = UTType.extensions[ext.lowercased()] else { return nil }
        self.init(id)
    }
    public init?(filenameExtension ext: String, conformingTo parent: UTType) {
        guard let t = UTType(filenameExtension: ext), t.conforms(to: parent) else { return nil }
        self = t
    }
    public init?(mimeType mime: String) {
        let table = ["application/pdf": "com.adobe.pdf", "text/html": "public.html", "text/plain": "public.plain-text",
                     "text/csv": "public.comma-separated-values-text", "application/json": "public.json", "application/xml": "public.xml"]
        guard let id = table[mime] else { return nil }
        self.init(id)
    }
    public func conforms(to other: UTType) -> Bool {
        var cur: String? = id
        while let c = cur {
            if c == other.id { return true }
            cur = UTType.parents[c]
        }
        return false
    }
    public var localizedDescription: String { id }
    public var identifier: String { id }
    public var preferredFilenameExtension: String? { UTType.extensions.first { $0.value == id }?.key }
    static let extensions: [String: String] = [
        "pdf": "com.adobe.pdf", "html": "public.html", "htm": "public.html", "rtf": "public.rtf", "rtfd": "public.rtfd", "txt": "public.plain-text", "md": "public.plain-text", "markdown": "public.plain-text", "csv": "public.comma-separated-values-text", "tsv": "public.tab-separated-values-text", "json": "public.json", "xml": "public.xml", "yaml": "public.yaml", "yml": "public.yaml", "swift": "public.swift-source", "py": "public.python-script", "js": "com.netscape.javascript-source", "sh": "public.shell-script", "c": "public.c-source", "h": "public.c-header", "m": "public.objective-c-source", "docx": "org.openxmlformats.wordprocessingml.document", "doc": "com.microsoft.word.doc", "xlsx": "org.openxmlformats.spreadsheetml.sheet", "numbers": "com.apple.numbers.numbers", "key": "com.apple.keynote.key", "pptx": "org.openxmlformats.presentationml.presentation", "ppt": "com.microsoft.powerpoint.ppt", "pages": "com.apple.iwork.pages.pages", "zip": "public.zip-archive", "gz": "org.gnu.gnu-zip-archive", "tgz": "org.gnu.gnu-zip-tar-archive", "tar": "public.tar-archive", "dmg": "public.disk-image", "pkg": "com.apple.installer-package-archive", "epub": "org.idpf.epub", "jpg": "public.jpeg", "jpeg": "public.jpeg", "png": "public.png", "heic": "public.heic", "heif": "public.heif", "tif": "public.tiff", "tiff": "public.tiff", "gif": "com.compuserve.gif", "bmp": "com.microsoft.bmp", "webp": "org.webmproject.webp", "dng": "com.adobe.raw-image", "svg": "public.svg-image", "mp4": "public.mpeg-4", "mov": "com.apple.quicktime-movie", "m4v": "public.mpeg-4", "avi": "public.avi", "mp3": "public.mp3", "wav": "com.microsoft.waveform-audio", "m4a": "public.mpeg-4-audio", "aac": "public.aac-audio", "aiff": "public.aiff-audio", "ics": "com.apple.ical.ics", "vcf": "public.vcard", "webloc": "com.apple.web-internet-location"
    ]
    static let parents: [String: String] = [
        "public.plain-text": "public.text", "public.utf8-plain-text": "public.plain-text", "public.utf16-external-plain-text": "public.plain-text", "public.html": "public.text", "public.rtf": "public.text", "public.rtfd": "public.text", "public.xml": "public.text", "public.json": "public.text", "public.yaml": "public.text", "public.source-code": "public.text", "public.swift-source": "public.source-code", "com.netscape.javascript-source": "public.source-code", "public.python-script": "public.source-code", "public.shell-script": "public.source-code", "public.c-source": "public.source-code", "public.objective-c-source": "public.source-code", "public.comma-separated-values-text": "public.plain-text", "public.text": "public.data", "public.data": "public.item", "public.content": "public.data", "com.adobe.pdf": "public.data", "public.jpeg": "public.image", "public.png": "public.image", "public.heic": "public.image", "public.tiff": "public.image", "public.camera-raw-image": "public.image", "org.webmproject.webp": "public.image", "com.compuserve.gif": "public.image", "com.microsoft.bmp": "public.image", "public.svg-image": "public.image", "public.image": "public.data", "public.movie": "public.audiovisual-content", "com.apple.quicktime-movie": "public.movie", "public.mpeg-4": "public.movie", "public.audiovisual-content": "public.data", "public.audio": "public.audiovisual-content", "com.microsoft.waveform-audio": "public.audio", "public.mp3": "public.audio", "public.aiff-audio": "public.audio", "public.mpeg-4-audio": "public.audio", "com.apple.protected-mpeg-4-audio": "public.audio", "public.zip-archive": "public.archive", "org.gnu.gnu-zip-archive": "public.archive", "public.tar-archive": "public.archive", "public.archive": "public.data", "public.disk-image": "public.archive", "public.spreadsheet": "public.data", "public.presentation": "public.data", "public.ebook": "public.data", "public.executable": "public.data", "public.url": "public.text", "com.apple.bookmark": "public.data", "com.apple.ical.ics": "public.text", "public.vcard": "public.text", "com.apple.package": "public.folder", "com.apple.bundle": "public.package", "com.apple.live-photo": "public.package", "org.openxmlformats.wordprocessingml.document": "public.data", "org.openxmlformats.spreadsheetml.sheet": "public.spreadsheet", "org.openxmlformats.presentationml.presentation": "public.presentation"
    ]
}
extension UTType {
    public static let commaSeparatedText = UTType("public.comma-separated-values-text")
}
