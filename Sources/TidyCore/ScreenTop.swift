import Foundation
import CoreGraphics

// TidyCore/ScreenTop.swift — the notch geometry, measured per screen.
// Evidence (ScreenTop.measure 0x100585588, fully disassembled this session):
//   public static func measure(screenWidth: CGFloat, safeTop: CGFloat?,
//                              left: CGFloat?, right: CGFloat?,
//                              menuBar: CGFloat?) -> ScreenTop
//   • safeTop nil-or-≤0 → .none, width 150 (0x4062C00000000000 = 150.0,
//     the mov/movk pair at 0x10058566c-0x100585674), height = menuBar.
//   • left/right nil (the tag-byte cmp #1 at 0x1005855b4/0x1005855c4) or the
//     span screenWidth-left-right ≤ 0 (b.le 0x10058566c) → .notch, width 150.
//   • span ≥ 3 × safeTop (d3 = 3.0 × safeTop at 0x1005855e0-e8; b.pl at
//     0x1005855ec) → .notch with the MEASURED span (d0 = screenWidth -
//     left - right at 0x1005855d0-d8).
//   • otherwise a small cutout — the camera capsule:
//       scale  = clamp(safeTop / 40.0, 0.8, 1.25)
//                (÷40.0 at 0x1005855f0-f8, min 1.25 at 0x1005855fc,
//                 fcsel ≥0.8 at 0x100585614-0x100585618)
//       width  = min(span + 30.0, (scale × 108.0).rounded())
//                (30.0 at 0x10058561c; 108.0 = 0x405B000000000000 at
//                 0x100585624-2c; frinta at 0x100585634; fcsel ls at
//                 0x10058563c)
//       height = (scale × 33.0).rounded()
//                (33.0 = 0x4040800000000000 at 0x100585640-4c; frinta
//                 at 0x100585650)
//       top    = scale × 6.5  (0x100585654-58)
//     kind = .capsule (mov w0, #2 at 0x10058565c).
// Kind case order (fieldmd): none, notch, capsule.
// The panel consults it from Island.preparePanel (call at 0x1001ac648).

public struct ScreenTop {
    public var kind: Kind
    public var width: CGFloat
    public var height: CGFloat
    public var top: CGFloat

    public enum Kind {
        case none
        case notch
        case capsule
    }

    public init(kind: Kind, width: CGFloat, height: CGFloat, top: CGFloat) {
        self.kind = kind
        self.width = width
        self.height = height
        self.top = top
    }

    /// Where the kept area ends. Evidence: TidyCore.ScreenTop.bottom.getter
    /// 0x10058557c is `fadd d0, d1, d2` — top + height.
    public var bottom: CGFloat { top + height }

    /// Measures the notch geometry for one screen.
    /// Evidence: 0x100585588 (see file header for the full decode).
    public static func measure(screenWidth: CGFloat, safeTop: CGFloat?,
                               left: CGFloat?, right: CGFloat?,
                               menuBar: CGFloat?) -> ScreenTop {
        // No safe-area top: a plain menu bar, nothing to hug.
        guard let safeTop, safeTop > 0 else {
            return ScreenTop(kind: .none, width: 150, height: menuBar ?? 0, top: 0)
        }
        // The menu-bar manager's side insets decide the span.
        guard let left, let right else {
            return ScreenTop(kind: .notch, width: 150, height: menuBar ?? 0, top: 0)
        }
        let span = screenWidth - left - right
        if span <= 0 {
            return ScreenTop(kind: .notch, width: 150, height: menuBar ?? 0, top: 0)
        }
        // A wide cutout is the notch itself; the width is the measured span.
        if span >= 3 * safeTop {
            return ScreenTop(kind: .notch, width: span, height: menuBar ?? 0, top: 0)
        }
        // A small cutout is a camera capsule: shrink to fit.
        let scale = min(max(safeTop / 40.0, 0.8), 1.25)
        return ScreenTop(kind: .capsule,
                         width: min(span + 30.0, (scale * 108.0).rounded()),
                         height: (scale * 33.0).rounded(),
                         top: scale * 6.5)
    }
}
