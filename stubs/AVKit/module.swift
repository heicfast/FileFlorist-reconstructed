// AVKit stub for local typecheck (macOS CI has the real module).
import AppKit
import AVFoundation

public class AVPlayerView {
    public var controlsStyle: Int { get { 0 } set { } }
    public var showsFullScreenToggleButton: Bool { get { false } set { } }
    public var player: AVPlayer? { get { nil } set { } }
    public init(frame: CGRect) {}
    public convenience init() { self.init(frame: .zero) }
}
