// FinderSync stub (local typecheck harness only — never shipped).
import Foundation
@_exported import CoreGraphics
@_exported import AppKit

open class FIFinderSync {
    public init() {}
    public init?(coder: NSCoder) { nil }
    open func beginObservingDirectory(at url: URL) {}
    open func endObservingDirectory(at url: URL) {}
    open func requestBadgeIdentifier(for url: URL) {}
    open func menu(for menuKind: FIMenuKind) -> NSMenu? { nil }
    public var directoryURLs: Set<URL> { get { fatalError() } set { fatalError() } }
}

open class FIFinderSyncController {
    public class var isExtensionEnabled: Bool { false }
    public class func showExtensionManagementInterface() {}
    public class func `default`() -> FIFinderSyncController { FIFinderSyncController() }
    public class func start() {}
    public var directoryURLs: Set<URL> { get { fatalError() } set { fatalError() } }
    public func setBadgeIdentifier(_ identifier: String, for url: URL) {}
    public func setBadgeImage(_ image: CGImage, label: String?, forBadgeIdentifier identifier: String) {}
    public func setBadgeToolbarIcon(_ image: CGImage?, forBadgeIdentifier identifier: String) {}
    public var toolbarItem: AnyObject? { fatalError() }
}

public struct FIMenuKind: Sendable {
    public static let contextualMenuForItems = FIMenuKind()
    public static let contextualMenuForContainer = FIMenuKind()
    public static let toolbarItemMenu = FIMenuKind()
}
