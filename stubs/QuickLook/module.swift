// stub module QuickLook (local typecheck harness only — never shipped)
@_exported import AppKit
@_exported import SwiftUI

public class QLPreviewView {
    // real SDK: initWithFrame:style: is FAILABLE (the original's makeNSView
    // nil-checks it and falls back to plain init — 0x100325128-138)
    public init?(frame: CGRect, style: QLPreviewViewStyle) {}
    public init() {}
    public var autostarts: Bool { get { false } set { } }
    public var shouldCloseWithWindow: Bool { get { false } set { } }
    public func close() {}
    public var previewItem: (any QLPreviewItem)? { get { nil } set { } }
    public func refreshPreviewItem() {}
    public func reloadPreviewItem() {}
}

public enum QLPreviewViewStyle: Int { case normal = 0, compact }

public protocol QLPreviewItem {
    var previewItemURL: URL? { get }
    var previewItemTitle: String? { get }
}


// Real QuickLook: NSURL conforms to QLPreviewItem, so `url as QLPreviewItem` compiles.
extension Foundation.URL: QLPreviewItem {
    public var previewItemURL: URL? { self }
    public var previewItemTitle: String? { lastPathComponent }
}
