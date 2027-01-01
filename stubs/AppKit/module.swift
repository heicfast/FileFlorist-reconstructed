// AppKit stub (local typecheck harness only — never shipped) — just the surface Tidy uses.
import Foundation
@_exported import CoreGraphics
@_exported import SwiftUI
@_exported import UniformTypeIdentifiers

public class NSMenu {
    public init(title: String) {}
    public func addItem(_ item: NSMenuItem) {}
    public func addItem(withTitle title: String, action: Selector?, keyEquivalent: String) -> NSMenuItem { NSMenuItem() }
}
public class NSMenuItem {
    public init() {}
    public init(title: String, action: Selector?, keyEquivalent: String) {}
    public var target: AnyObject? { get { fatalError() } set { fatalError() } }
    public var representedObject: Any? { get { fatalError() } set { fatalError() } }
    public var isEnabled: Bool { get { fatalError() } set { fatalError() } }
    public static func separator() -> NSMenuItem { NSMenuItem() }
}
public class NSApplication {
    public var keyWindow: NSWindow? { nil }
    // real API: every window the app has (MenuBarPond.closeMenu scans them)
    public var windows: [NSWindow] { [] }
    public static let shared = NSApplication()
    public var currentEvent: NSEvent? { nil }
    public func terminate(_ sender: Any?) {}
    public func orderFrontStandardAboutPanel(_ sender: Any?) {}
    public func activate(ignoringOtherApps: Bool) {}
    public func activate() {}
    public var dockTile: NSDockTile { NSDockTile() }
    public struct ModalResponse: ExpressibleByIntegerLiteral, Equatable {
        public var rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public init(integerLiteral value: Int) { self.rawValue = value }
        public static let OK = ModalResponse(rawValue: 1)
        public static let `continue` = ModalResponse(rawValue: 0)
        public static let cancel = ModalResponse(rawValue: 0)
    }
}
/// Local stub only — the dock badge surface (DockBadge.show uses badgeLabel).
public class NSDockTile {
    public var badgeLabel: String?
}
public class NSStatusItem {
    public var button: NSStatusBarButton? { fatalError() }
    public var menu: NSMenu? { get { fatalError() } set { fatalError() } }
    public var isVisible: Bool { get { fatalError() } set { fatalError() } }
    public var length: CGFloat { get { fatalError() } set { fatalError() } }
    public func showMenu(_ menu: NSMenu) {}
}
public class NSStatusBarButton: NSView {}
public class NSStatusBar {
    public static let systemStatusBar = NSStatusBar()
    public func statusItem(withLength length: CGFloat) -> NSStatusItem { NSStatusItem() }
}
// Not @MainActor in the stub: the Linux harness has no MainActor View.body/
// NSViewRepresentable to call it from (Pond.swift's CALayer tree rides on it)
// Sendable checks the macOS SDK accepts (CI green).
open class NSView {
    open var bounds: CGRect { get { fatalError() } }
    open func setFrameSize(_ newSize: CGSize) {}
    open var frame: CGRect { get { fatalError() } set { fatalError() } }
    open var wantsLayer: Bool { get { fatalError() } set { fatalError() } }
    // real API: open var layer: CALayer? — the pond's world layer mounts here
    open var layer: CALayer? { get { fatalError() } set { fatalError() } }
    open var needsDisplay: Bool { get { fatalError() } set { fatalError() } }
    open var needsLayout: Bool { get { fatalError() } set { fatalError() } }
    open var isFlipped: Bool { false }
    public init(frame: CGRect) {}
    public required init?(coder: NSCoder) { nil }
    open func addSubview(_ view: NSView) {}
    open var autoresizingMask: NSAutoresizingMaskOptions = []
    // SDK shapes (SeeThroughWindow.Clearer walks the chain and clears subviews)
    open var superview: NSView? { nil }
    open var subviews: [NSView] { [] }
    open func removeFromSuperview() {}
    open func setNeedsDisplay(_ invalid: Bool) {}
    open func lockFocus() {}
    open func unlockFocus() {}
    open func layout() {}
    open func hitTest(_ point: CGPoint) -> NSView? { nil }
    open func draw(_ dirtyRect: CGRect) {}
    // real API: the inherited convenience init (the pond's FileSphere makes
    // its view with PondView(), 0x100228a80 objc_msgSend$init)
    public convenience init() { self.init(frame: .zero) }
    open var window: NSWindow? { nil }
    open var layerContentsRedrawPolicy: NSViewLayerContentsRedrawPolicy { get { .duringViewResize } set { } }
    open func viewDidMoveToWindow() {}
}

public enum NSViewLayerContentsRedrawPolicy: UInt, Sendable {
    case duringViewResize = 0, beforeViewResize = 1, afterViewResize = 2, onSetNeedsDisplay = 3
}

/// Foundation's NSValue box gains the AppKit geometry initialisers (the pond
/// packs CGPoints and CATransform3Ds into CAKeyframeAnimation values).
extension NSValue {
    public convenience init(caTransform3D: CATransform3D) { self.init() }
}
public class NSAffineTransform {
    public init() {}
    public func translateX(by delta: CGFloat, yBy delta2: CGFloat) {}
    public func rotate(byDegrees angle: CGFloat) {}
    public func concat() {}
}
public class NSGraphicsContext {
    // Real AppKit: `current` is a settable class property; save/restore are
    // CLASS methods (NSGraphicsContext.saveGraphicsState()).
    public static var current: NSGraphicsContext? { get { nil } set { } }
    public init?(bitmapImageRep: NSBitmapImageRep) { nil }
    public convenience init(cgContext: CGContext, flipped: Bool) { self.init() }
    public init() {}
    public var cgContext: CGContext { CGContext() }
    public class func saveGraphicsState() {}
    public class func restoreGraphicsState() {}
}
public class NSImage {
    public init?(contentsOf url: URL) { nil }
    public init?(cgImage: CGImage, size: CGSize) { nil }
    public init(size: NSSize) {}
    public var size: CGSize { get { fatalError() } set { fatalError() } }
    public func cgImage(forProposedRect: UnsafeMutablePointer<CGRect>?, context: UnsafeMutableRawPointer?, hints: [NSImageRep.Hint: Any]?) -> CGImage? { nil }
    public func lockFocus() {}
    public var isTemplate: Bool { get { false } set {} }
    public func addRepresentation(_ rep: NSImageRep) {}
    public func unlockFocus() {}
    public func draw(in rect: CGRect) {}
    // real API: NSImage(systemSymbolName:accessibilityDescription:) is the failable
    // factory for +imageWithSystemSymbolName:accessibilityDescription: (bake 0x1002e06f8),
    // withSymbolConfiguration(_:) for +imageWithSymbolConfiguration: (0x1002e0764)
    public convenience init?(systemSymbolName name: String, accessibilityDescription: String?) { nil }
    public func withSymbolConfiguration(_ configuration: NSImage.SymbolConfiguration) -> NSImage? { nil }
    public class NSImageRep {
        public enum Hint: Hashable {}
    }
    // real API: the symbol configuration is nested — NSImage.SymbolConfiguration
    // (CI 53033271520: "'NSImageSymbolConfiguration' has been renamed to
    // 'NSImage.SymbolConfiguration'")
    public class SymbolConfiguration {
        // +configurationWithPointSize:weight: (bake 0x1002e074c)
        public init(pointSize: CGFloat, weight: NSFont.Weight = .regular) {}
    }
}
public class NSPasteboard {
    public static let general = NSPasteboard()
    public func clearContents() {}
    public func writeObjects(_ objects: [Any]) -> Bool { false }
    public func declareTypes(_ types: [NSPasteboard.PasteboardType], owner: Any?) -> Int { 0 }
    public func setString(_ string: String, forType type: NSPasteboard.PasteboardType) -> Bool { false }
    public func readObjects(forClasses classes: [AnyObject], options: [AnyHashable: Any] = [:]) -> [Any]? { nil }
    public struct PasteboardType: Hashable, Sendable, RawRepresentable {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let fileURL = PasteboardType(rawValue: "fileURL")
        public static let string = PasteboardType(rawValue: "string")
        public static let URL = PasteboardType(rawValue: "URL")
    }
}
public class NSWorkspace {
    public var accessibilityDisplayShouldReduceMotion: Bool { false }
    public func activate(ignoringOtherApps: Bool) {}
    public static let shared = NSWorkspace()
    public func open(_ url: URL) {}
    public func activateFileViewerSelecting(_ urls: [URL]) {}
    public func activateFileViewerSelectingURLs(_ urls: [URL]) {}
    /// SDK shape (macOS 10.7+): a Spotlight search shown in Finder (the
    /// search page's "Search in Finder" button).
    public func showSearchResults(forQueryString queryString: String) {}
    /// SDK shape (macOS 11+): the system's icon for a content type — the
    /// Swift name of iconForContentType: is icon(for:) (FileIcon.for reads it).
    public func icon(for contentType: UTType) -> NSImage { NSImage(size: NSSize(width: 1, height: 1)) }
    public func recycle(_ urls: [URL]) {}
    /// SDK shape (macOS 10.15+): opens the URLs in the app bundle at `applicationURL`.
    public func open(_ urls: [URL], withApplicationAt applicationURL: URL, configuration: NSWorkspace.OpenConfiguration, completionHandler: ((NSRunningApplication?, Error?) -> Void)? = nil) {}
    public struct OpenConfiguration {
        public init() {}
        public var activates = true
    }
    public func selectFile(_ fullPath: String?, inFileViewerRootedAtPath rootPath: String) -> Bool { false }
    public var notificationCenter: NotificationCenter { fatalError() }
    // real API (Foundation exports these next to NSWorkspace): the volume
    // mount/unmount notifications AppModel.watchForCameraCards observes, and
    // the key of the mounted URL in the notification's userInfo.
    public static let didMountNotification = Notification.Name("NSWorkspaceDidMountNotification")
    public static let volumeURLUserInfoKey: String = "NSWorkspaceVolumeURLUserInfoKey"
    public static let didUnmountNotification = Notification.Name("NSWorkspaceDidUnmountNotification")
    // real API: set/remove a file or folder's custom icon (EventCover.apply /
    // remove: setIcon:forFile:options: with options 0 → [])
    open func setIcon(_ image: NSImage?, forFile path: String, options: NSWorkspaceIconOptions = []) -> Bool { false }
    // real API: the file/folder icon (used as the pond tile's stand-in image)
    public func icon(forFile path: String) -> NSImage { NSImage(size: NSSize(width: 1, height: 1)) }
}
public protocol NSApplicationDelegate: AnyObject {}
public class NSApplicationDelegateAdaptorAlias {}
public typealias NSViewController = NSView
/// Local stub only — mirrors the macOS API surface the app uses for the
/// "Add Folder…" picker (NSOpenPanel.runModal + url).
public class NSOpenPanel {
    public init() {}
    public var canChooseDirectories = false
    public var canChooseFiles = false
    public var allowsMultipleSelection = false
    public var message = ""
    public var prompt = ""
    public var url: URL?
    public func runModal() -> NSApplication.ModalResponse { .OK }
}
public enum NSModalResponse {
    public static let OK = 1
    public static let cancel = 0
}
public class NSLayoutConstraint {
    public class func activate(_ constraints: [NSLayoutConstraint]) {}
    public class func constraints(withVisualFormat format: String, options: Int = 0, metrics: [String: Any]? = nil, views: [String: Any]) -> [NSLayoutConstraint] { [] }
}
public class NSClickGestureRecognizer {}
public let NSApp = NSApplication.shared

// NSRunningApplication: the two members the sources use (Island.revealInFinder
// yields to Finder first; Spotlight/Island code lists running apps by bundle id).
public class NSRunningApplication {
    public class func runningApplications(withBundleIdentifier bundleIdentifier: String) -> [NSRunningApplication] { [] }
    /// SDK shape (macOS 14+): `yieldActivation(toApplicationWithBundleIdentifier:) -> Bool`.
    @discardableResult public class func yieldActivation(toApplicationWithBundleIdentifier bundleIdentifier: String) -> Bool { false }
}

public class NSWindow {
    public var contentMinSize: CGSize = .zero
    public var contentMaxSize: CGSize = CGSize(width: 10000, height: 10000)
    public var minSize: CGSize = .zero
    public var screen: NSScreen? { nil }
    // real API: visibility, and NSObject's className (MenuBarPond.closeMenu scans the windows)
    public var isVisible: Bool { false }
    public var backingScaleFactor: CGFloat { 2 }
    public var className: String { "NSWindow" }
    public struct StyleMask: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
        public static let borderless = StyleMask(rawValue: 1)
        public static let titled = StyleMask(rawValue: 2)
        public static let closable = StyleMask(rawValue: 4)
        public static let miniaturizable = StyleMask(rawValue: 8)
        public static let resizable = StyleMask(rawValue: 16)
        public static let fullSizeContentView = StyleMask(rawValue: 1 << 15)
        public static let nonactivatingPanel = StyleMask(rawValue: 64) }
    public struct BackingStoreType { public static let buffered = BackingStoreType() }
    public struct Level: Hashable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
        public static let normal = Level(rawValue: 0)
        public static let floating = Level(rawValue: 3) }
    public struct TitleVisibility { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
        public static let visible = TitleVisibility(rawValue: 0)
        public static let hidden = TitleVisibility(rawValue: 1) }
    public struct CollectionBehavior: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
        public static let canJoinAllSpaces = CollectionBehavior(rawValue: 1)
        public static let fullScreenAuxiliary = CollectionBehavior(rawValue: 0x40)
        public static let ignoresCycle = CollectionBehavior(rawValue: 0x10) }
    public struct SharingType: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
        public static let none = SharingType(rawValue: 0) }
    public init() {}
    public var isOpaque: Bool { get { false } set { } }
    public var backgroundColor: NSColor? { get { nil } set { } }
    public var ignoresMouseEvents: Bool { get { false } set { } }
    public var hasShadow: Bool { get { false } set { } }
    public var isReleasedWhenClosed: Bool { get { true } set { } }
    public var level: Level { get { Level(rawValue: 0) } set { } }
    public var collectionBehavior: CollectionBehavior { get { CollectionBehavior(rawValue: 0) } set { } }
    public var sharingType: SharingType { get { SharingType(rawValue: 0) } set { } }
    public var appearance: NSAppearance? { get { nil } set { } }
    public var contentView: NSView? { get { nil } set { } }
    /// SDK shape: `func invalidateShadow()` (SeeThroughWindow.Clearer calls it last).
    public func invalidateShadow() {}
    public var styleMask: StyleMask { get { StyleMask(rawValue: 0) } set { } }
    public var identifier: NSUserInterfaceItemIdentifier? { get { nil } set { } }
    public var titlebarAppearsTransparent: Bool { get { false } set { } }
    public var titleVisibility: TitleVisibility { get { TitleVisibility(rawValue: 0) } set { } }
    public var isMovableByWindowBackground: Bool { get { false } set { } }
    public var hidesOnDeactivate: Bool { get { false } set { } }
    public var frame: CGRect { get { CGRect(x: 0, y: 0, width: 560, height: 400) } set { } }
    public var contentRect: CGRect { CGRect(x: 0, y: 0, width: 560, height: 400) }
    public func setContentSize(_ size: NSSize) {}
    public func setFrameOrigin(_ point: NSPoint) {}
    public func makeKeyAndOrderFront(_ sender: Any?) {}
    public func orderFrontRegardless() {}
    public func orderOut(_ sender: Any?) {}
    public func close() {}
    public func setFrame(_ frame: CGRect, display flag: Bool) {}
}
/// SwiftUI's NSHostingController, declared here (AppKit re-exports SwiftUI)
/// so the SwiftUI stub stays free of an AppKit import cycle (the stub's
/// NSViewController is the NSView alias above).
public class NSHostingController<Content: View>: NSViewController {
    public init(rootView: Content) { super.init(frame: .zero) }
    public required init?(coder: NSCoder) { nil }
}
public class NSPanel: NSWindow {
    public init(contentRect: CGRect, styleMask: NSWindow.StyleMask, backing: NSWindow.BackingStoreType, defer flag: Bool) { super.init() }
    public init(contentViewController controller: NSViewController) { super.init() }   // SDK label (CI 52481316556)
    public var isFloatingPanel: Bool { get { false } set { } }
}

/// The screens AppKit knows about (Island.preparePanel's geometry source).
public class NSScreen {
    public init() {}
    public var frame: CGRect { CGRect(x: 0, y: 0, width: 1024, height: 768) }
    public var visibleFrame: CGRect { CGRect(x: 0, y: 25, width: 1024, height: 743) }
    public var safeAreaInsets: NSEdgeInsets { NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0) }
    public static var screens: [NSScreen] { [NSScreen()] }
    public static var mainScreen: NSScreen? { NSScreen() }
    public static var main: NSScreen? { NSScreen() }
}

public struct NSEdgeInsets { public var top, left, bottom, right: CGFloat
    public init(top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) {
        self.top = top; self.left = left; self.bottom = bottom; self.right = right } }

public class NSEvent {
    public static var mouseLocation: CGPoint { CGPoint(x: 0, y: 0) }
    public struct ModifierFlags: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let shift = ModifierFlags(rawValue: 1 << 17)
        public static let command = ModifierFlags(rawValue: 1 << 20)
    }
    public var modifierFlags: ModifierFlags { [] }
}

public class NSColor {
    public func withAlphaComponent(_ alpha: CGFloat) -> NSColor { NSColor() }
    public convenience init?(named name: String) { self.init() }
    public var cgColor: CGColor { CGColor(red: 0, green: 0, blue: 0, alpha: 1) }
    public static let systemPink = NSColor()
    public static let systemYellow = NSColor()
    public static let systemRed = NSColor()
    public static let systemGreen = NSColor()
    public static let systemBlue = NSColor()
    public static let controlAccentColor = NSColor()
    public static let controlBackgroundColor = NSColor()
    public static let white = NSColor()
    public static let black = NSColor()
    public static let clear = NSColor()
    public init() {}
    /// The dynamic colour the app's palette is built from.
    public init(name: String?, dynamicProvider: @escaping (NSAppearance) -> NSColor) {}
    /// Direct component init (the palette's hex unpacking target).
    public init(srgbRed: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public init(calibratedWhite: CGFloat, alpha: CGFloat) {}
    public init(white: CGFloat, alpha: CGFloat) {}
    public func setFill() {}
    public func setStroke() {}
}
public class NSAppearance {
    public init() {}
    public init?(named name: NSAppearance.Name) {}
    public init?(named name: String) { nil }
    public func bestMatch(from names: [NSAppearance.Name]) -> NSAppearance.Name? { nil }
}
extension NSAppearance {
    public struct Name: Hashable, Sendable {
        public let raw: String
        public init(_ raw: String) { self.raw = raw }
        public static var aqua: NSAppearance.Name { NSAppearance.Name("aqua") }
        public static var darkAqua: NSAppearance.Name { NSAppearance.Name("darkAqua") }
        public static var vibrantDark: NSAppearance.Name { NSAppearance.Name("vibrantDark") }
    }
}
/// Real AppKit: NSSize is CGSize (Foundation's Linux overlay already exports the alias).
public typealias NSSize = CGSize
public struct NSRect { public var origin: CGPoint, size: NSSize; public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) { origin = CGPoint(x: x, y: y); size = NSSize(width: width, height: height) } }
public class NSBezierPath {
    public init() {}
    public init(ovalIn rect: NSRect) {}
    public init(roundedRect rect: NSRect, xRadius: CGFloat, yRadius: CGFloat) {}
    public var lineWidth: CGFloat { get { fatalError() } set { fatalError() } }
    public func appendOval(in rect: NSRect) {}
    public func transform(using transform: AffineTransform) {}
    public func fill() {}
    public func stroke() {}
    public func move(to point: CGPoint) {}
    public func line(to point: CGPoint) {}
    public func close() {}
}

// Added session 20: attributed practice text.
extension NSAttributedString.Key {
    public static var font: NSAttributedString.Key { NSAttributedString.Key(rawValue: "NSFont") }
    public static var foregroundColor: NSAttributedString.Key { NSAttributedString.Key(rawValue: "NSColor") }
}

/// A font, for NSAttributedString keys. macOS shape.
public class NSFont: Sendable {
    public static func systemFont(ofSize fontSize: CGFloat) -> NSFont { NSFont() }
    public static func systemFont(ofSize fontSize: CGFloat, weight: NSFont.Weight) -> NSFont { NSFont() }
    public static func boldSystemFont(ofSize fontSize: CGFloat) -> NSFont { NSFont() }
    public let pointSize: CGFloat = 0
    public struct Weight: Sendable, Hashable {
        public static let regular = Weight()
        public static let medium = Weight()
        public static let semibold = Weight()
        public static let bold = Weight()
    }
    private init() {}
}

extension NSPanel: Equatable, Hashable {
    public static func == (lhs: NSPanel, rhs: NSPanel) -> Bool { lhs === rhs }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self).hashValue) }
}

/// SwiftUI's dynamic colour adoption: NSColor participates as a ShapeStyle
/// (how the real macOS SwiftUI bridges dynamic AppKit colours).
extension NSColor: ShapeStyle {}
public typealias NSColorSpaceName = NSColorSpaceNameValue
public struct NSColorSpaceNameValue: ExpressibleByStringLiteral, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(stringLiteral value: String) { self.rawValue = value }
    public static let deviceRGB = NSColorSpaceNameValue(rawValue: "NSDeviceRGBColorSpace")
}
public class NSBitmapImageRep: NSImage.NSImageRep {
    public init?(bitmapDataPlanes: UnsafeMutablePointer<UnsafeMutableRawPointer?>?, pixelsWide: Int, pixelsHigh: Int, bitsPerSample: Int, samplesPerPixel: Int, hasAlpha: Bool, isPlanar: Bool, colorSpaceName: NSColorSpaceName, bytesPerRow: Int, bitsPerPixel: Int) { nil }
    // Real AppKit: init?(cgImage:) and representation(using:properties:) with
    // the nested FileType (.png / .jpeg / …).
    public init(cgImage: CGImage) {}
    public enum FileType { case tiff, png, jpeg, gif, bmp }
    public func representation(using storageType: FileType, properties: [String: Any]) -> Data? { nil }
}
// Real AppKit overlays: CGRect.fill() / clip().
public extension CGRect {
    func fill() {}
    func clip() {}
}
extension NSString {
    public func draw(at point: CGPoint, withAttributes attrs: [NSAttributedString.Key: Any]?) {}
}


public extension NSApplication {
    func setActivationPolicy(_ policy: ActivationPolicyAlias) {}
}
public enum ActivationPolicyAlias {
    case regular, accessory, prohibited
}

/// SwiftUI's AppKit hosting view (the Island panel's content host).
public struct NSHostingSizingOptions: OptionSet {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let intrinsicContentSize = NSHostingSizingOptions(rawValue: 1)
    public static let minSize = NSHostingSizingOptions(rawValue: 2)
    public static let maxSize = NSHostingSizingOptions(rawValue: 4)
    public static let preferredContentSize = NSHostingSizingOptions(rawValue: 8)
}
public class NSHostingView<Content>: NSView {
    public var sizingOptions: NSHostingSizingOptions = [.intrinsicContentSize]
    // real SDK: the init is @preconcurrency — Island.preparePanel() (nonisolated) calls it and CI is green
    @preconcurrency public required init(rootView: Content) { super.init(frame: CGRect(x: 0, y: 0, width: 0, height: 0)) }
    public required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}

public class NSSavePanel: NSOpenPanel {
    public var nameFieldStringValue: String { get { "" } set { } }
    /// SDK shape: `var directoryURL: URL?` (NSSavePanel, 10.6+) — RecordingCard.save sets the folder.
    public var directoryURL: URL? { get { nil } set { } }
    /// SDK shape: `[UTType]` (session 39 — was `[Any]`, which hid .commaSeparatedText/.zip).
    public var allowedContentTypes: [UTType] { get { [] } set { } }
}

// real AppKit/Foundation surface used by AppModel (CI 52481316556 / harness)
// SDK shapes (CI 52490255176 renamed the C globals): UserDefaults.argumentDomain is
// a Foundation static; NSWorkspace.volumeURLUserInfoKey a static on NSWorkspace.
public struct NSUserInterfaceItemIdentifier: Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
}

public struct NSWorkspaceIconOptions: OptionSet {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
}
// macOS 26 SDK: NSWorkspace.openSystemSettingsLoginItems() (objc_msgSend$openSystemSettingsLoginItems at 0x100273164 in SettingsView's login row)
public extension NSWorkspace {
    func openSystemSettingsLoginItems() {}
}

/// The global (any-user) defaults domain name (`NSUserDefaults.globalDomain`).
public let NSGlobalDomain: String = "NSGlobalDomain"
public extension UserDefaults { static let globalDomain: String = "NSGlobalDomain" }

public extension NSApplication {
    static let didBecomeActiveNotification = Foundation.Notification.Name("NSApplicationDidBecomeActiveNotification")
}

/// Trackpad haptics (macOS 10.11+). Only the two patterns the app plays.
/// Evidence: `defaultPerformer` + `performFeedbackPattern:performanceTime:`
/// (w2 = 1 .alignment in Haptics.land 0x1001ef4f8, w2 = 2 .levelChange in
/// Haptics.seal 0x1001ef280, performanceTime 1 .now in both).
open class NSHapticFeedbackManager {
    public enum FeedbackPattern: Int {
        case generic = 0
        case alignment = 1
        case levelChange = 2
    }
    public enum PerformanceTime: Int {
        case `default` = 0
        case now = 1
        case click = 2
    }
    public struct Performer {
        public init() {}
        public func perform(_ pattern: FeedbackPattern, performanceTime: PerformanceTime) {}
    }
    public static let defaultPerformer = Performer()
}

public struct NSAutoresizingMaskOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let width = NSAutoresizingMaskOptions(rawValue: 1 << 1)
    public static let height = NSAutoresizingMaskOptions(rawValue: 1 << 4)
}
