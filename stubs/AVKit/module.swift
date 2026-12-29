// AVKit stub for local typecheck (macOS CI has the real module).
import AppKit
import AVFoundation

public class AVPlayerView {
    public var controlsStyle: AVPlayerViewControlsStyle { get { [] } set { } }
    public var showsFullScreenToggleButton: Bool { get { false } set { } }
    public var player: AVPlayer? { get { nil } set { } }
    public init(frame: CGRect) {}
    public convenience init() { self.init(frame: .zero) }
}

// Real AVKit: AVPlayerViewControlsStyle is an OptionSet (.floating / .inline / .minimal / .none / .showAll).
public struct AVPlayerViewControlsStyle: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let none: AVPlayerViewControlsStyle = AVPlayerViewControlsStyle(rawValue: 0)
    public static let inline: AVPlayerViewControlsStyle = AVPlayerViewControlsStyle(rawValue: 1)
    public static let floating: AVPlayerViewControlsStyle = AVPlayerViewControlsStyle(rawValue: 2)
    public static let minimal: AVPlayerViewControlsStyle = AVPlayerViewControlsStyle(rawValue: 4)
    public static let showAll: AVPlayerViewControlsStyle = [.inline, .floating]
}
