// stub module QuickLook (local typecheck harness only — never shipped)
@_exported import AppKit
@_exported import SwiftUI

public class QLPreviewView {
    public init(frame: CGRect, style: QLPreviewViewStyle) {}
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

