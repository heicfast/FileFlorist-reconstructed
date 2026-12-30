// PDFKit stub (local typecheck harness only — never shipped).
// Real-API shapes: PDFDocument(url:) is failable non-throwing; PDFPage.string
// and PDFDocument.string are optional String properties.
import Foundation
@_exported import CoreGraphics
@_exported import AppKit

public class PDFDocument {
    public init?(url: URL) { fatalError() }
    public init() { fatalError() }
    public var pageCount: Int { fatalError() }
    public var string: String? { fatalError() }
    public var title: String? { fatalError() }
    public var author: String? { fatalError() }
    public var subject: String? { fatalError() }
    public var creator: String? { fatalError() }
    public var producer: String? { fatalError() }
    public var creationDate: Date? { fatalError() }
    public var modificationDate: Date? { fatalError() }
    public var keywords: [String]? { fatalError() }
    public var isEncrypted: Bool { fatalError() }
    public var isLocked: Bool { get { fatalError() } set { fatalError() } }
    /// The URL the document was opened from (the updateNSView round-trip check).
    public var documentURL: URL? { fatalError() }
    public func unlock(withPassword password: String) -> Bool { fatalError() }
    public func page(at index: Int) -> PDFPage? { fatalError() }
    public func page(for string: String) -> PDFPage? { fatalError() }
    public var documentAttributes: [PDFDocumentAttribute: Any]? { get { fatalError() } set { fatalError() } }
    public func insert(_ page: PDFPage, at index: Int) {}
    public func removePage(at index: Int) {}
    public func write(to url: URL) -> Bool { fatalError() }
    public func write(to url: URL, withOptions options: [AnyHashable: Any]) -> Bool { fatalError() }
    public func index(for page: PDFPage) -> Int { fatalError() }
}
public class PDFPage {
    public var string: String? { fatalError() }
    public func thumbnail(of size: CGSize, for box: PDFDisplayBox) -> AppKit.NSImage { fatalError() }
    /// macOS 10.13+: the page's attributed text (ContentReader.headings(of:)).
    public var attributedString: NSAttributedString? { fatalError() }
    public var bounds: CGRect { get { fatalError() } set { fatalError() } }
    public func characterBounds(at index: Int) -> CGRect { fatalError() }
    public func bounds(for box: PDFDisplayBox) -> CGRect { fatalError() }
}
public enum PDFDisplayBox: Sendable {
    case mediaBox, cropBox, bleedBox, trimBox, artBox
}
public struct PDFDocumentAttribute: Hashable, Sendable, RawRepresentable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let titleAttribute = PDFDocumentAttribute(rawValue: "Title")
    public static let authorAttribute = PDFDocumentAttribute(rawValue: "Author")
    public static let subjectAttribute = PDFDocumentAttribute(rawValue: "Subject")
    public static let creatorAttribute = PDFDocumentAttribute(rawValue: "Creator")
    public static let producerAttribute = PDFDocumentAttribute(rawValue: "Producer")
    public static let creationDateAttribute = PDFDocumentAttribute(rawValue: "CreationDate")
    public static let modificationDateAttribute = PDFDocumentAttribute(rawValue: "ModDate")
    public static let keywordsAttribute = PDFDocumentAttribute(rawValue: "Keywords")
}
public class PDFSelection {
    public var string: String? { fatalError() }
    public func string(at index: Int) -> String? { fatalError() }
}

// MARK: - PDFView (Viewer.swift's PDFPages evidence)
public class PDFView {
    public var document: PDFDocument? { get { fatalError() } set { fatalError() } }
    public var autoScales: Bool { get { fatalError() } set { fatalError() } }
    public var displayMode: PDFDisplayMode { get { fatalError() } set { fatalError() } }
    public var backgroundColor: AppKit.NSColor? { get { fatalError() } set { fatalError() } }
    public init(frame: CGRect) {}
    public convenience init() { self.init(frame: .zero) }
}
public enum PDFDisplayMode: Int { case singlePage = 0, singlePageContinuous = 1, twoUp = 2, twoUpContinuous = 3 }

/// The imported typed-enum global the binary binds (_PDFDocumentTitleAttribute, 0x1003cb314).
public let PDFDocumentTitleAttribute = PDFDocumentAttribute(rawValue: "Title")
