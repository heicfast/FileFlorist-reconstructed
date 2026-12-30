// UniformTypeIdentifiers stub (local typecheck harness only).
import Foundation

public struct UTType: Hashable, Sendable {
    public init() {}
    public static let package = UTType()
    public static let bundle = UTType()
    public static let jpeg = UTType()
    public static let png = UTType()
    public static let heic = UTType()
    public static let tiff = UTType()
    public static let rawImage = UTType()
    public static let webP = UTType()
    public static let pdf = UTType()
    public static let movie = UTType()
    public static let audio = UTType()
    public static let image = UTType()
    public static let text = UTType()
    public static let item = UTType()
    public static let folder = UTType()
    public static let archive = UTType()
    public static let plainText = UTType()
    public static let utf8PlainText = UTType()
    public static let utf16ExternalPlainText = UTType()
    public static let rtf = UTType()
    public static let rtfd = UTType()
    public static let html = UTType()
    public static let xml = UTType()
    public static let json = UTType()
    public static let sourceCode = UTType()
    public static let swiftSource = UTType()
    public static let yaml = UTType()
    public static let gif = UTType()
    public static let bmp = UTType()
    public static let livePhoto = UTType()
    public static let svg = UTType()
    public static let diskImage = UTType()
    public static let executable = UTType()
    public static let url = UTType()
    public static let bookmark = UTType()
    public static let calendarEvent = UTType()
    public static let vCard = UTType()
    public static let spreadsheet = UTType()
    public static let presentation = UTType()
    public static let ebook = UTType()
    public static let quickTimeMovie = UTType()
    public static let mpeg4Movie = UTType()
    public static let appleProtectedMPEG4Audio = UTType()
    public static let wav = UTType()
    public static let mp3 = UTType()
    public static let zip = UTType()
    public static let gzip = UTType()
    public static let tar = UTType()
    public static let aiff = UTType()
    public static let audiovisualContent = UTType()
    public static let mpeg4Audio = UTType()
    public static let id3 = UTType()
    public static let data = UTType()
    public static let javaScript = UTType()
    public static let pythonScript = UTType()
    public static let shellScript = UTType()
    public static let cSource = UTType()
    public static let objectiveCSource = UTType()
    public init?(filenameExtension: String) { fatalError() }
    public init?(filenameExtension: String, conformingTo: UTType) { fatalError() }
    public init?(mimeType: String) { fatalError() }
    public func conforms(to other: UTType) -> Bool { fatalError() }
    public var localizedDescription: String { "" }
    public var identifier: String { fatalError() }
    public var preferredFilenameExtension: String? { fatalError() }
}
extension UTType {
    public static let commaSeparatedText = UTType()
}
