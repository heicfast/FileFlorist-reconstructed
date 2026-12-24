// Tidy/Studio.swift — the app's paint box and motion box
// Evidence: static Tidy.Studio.{accent, accentText, bloom(Animation), bounce,
// canvasBottom, canvasTop, card, cardBorder, done, float, gentle, glow, ink,
// muted, onInk, pageIn, petalBase, petalTip, serif, settle, shadow, slot,
// snap, textScale: CGFloat=1.0, vermilion}; Color(light: UInt32, dark: UInt32)
// init via NSColor(name:dynamicProvider:) with bestMatch(from: [.aqua,
// .darkAqua]) == .darkAqua selection and NSColor(srgbRed:green:blue:alpha:1)
// components (hex >> 16, >> 8, & 0xFF over 255) — per the specialized closure
// names (light/dark hex pairs) and the shared lazy-accessor thunk table at
// 0x1002d4344. Spring(response:dampingFraction:) constants from the outlined
// _WZ initializers: snap .32/.78, bloom .62/.74, float .48/.86, bounce .36/1.2,
// gentle .45/.92, pageIn .46/.92, settle .55/.84.
import SwiftUI
import TidyCore

/// A colour that flips its ink with the window's look.
extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(NSColor(name: nil, dynamicProvider: { look in
            let hex = look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255,
                           alpha: 1)
        }))
    }
}

/// The studio the paper shop paints from.
enum Studio {
    /// The gold of a pressed flower.
    static let accent = Color(light: 0xD6A15E, dark: 0xA9692E)
    /// The same gold, tuned to sit on ink.
    static let accentText = Color(light: 0xD6A15E, dark: 0x8E561F)
    /// Under everything, the back of the drawer.
    static let shadow = Color(light: 0x000000, dark: 0x3A2A16)
    /// The rim a card makes against the canvas.
    static let cardBorder = Color(light: 0x393530, dark: 0xE4DCCB)
    /// A card's paper.
    static let card = Color(light: 0x26231F, dark: 0xFBF9F4)
    /// Ink that has faded a little.
    static let muted = Color(light: 0xB5AC9C, dark: 0x6E675A)
    /// The ink the shop writes with.
    static let ink = Color(light: 0xEEE8DC, dark: 0x2A2723)
    /// Ink's own highlight, for text on ink.
    static let onInk = Color(light: 0x1C1A17, dark: 0xFBF9F4)
    /// The shop's serif accent, warm on both looks.
    static let serif = Color(light: 0xE2B47A, dark: 0x94602A)
    /// The very bottom of the canvas.
    static let canvasBottom = Color(light: 0x191714, dark: 0xF1EBDF)
    /// The top of the canvas, a step lighter.
    static let canvasTop = Color(light: 0x1C1A17, dark: 0xF6F2EA)
    /// A slot a card has just left.
    static let slot = Color(light: 0x2D2924, dark: 0xEDE6D7)
    /// Where the pond light lands.
    static let glow = Color(light: 0x2B261E, dark: 0xEFE2CC)
    /// The red stamp on a finished bundle.
    static let vermilion = Color(light: 0xE35D4E, dark: 0xC8332A)
    /// The pale edge of a petal.
    static let petalTip = Color(light: 0xE9C27A, dark: 0xEED39A)
    /// The body of a petal.
    static let petalBase = Color(light: 0x8A5A22, dark: 0xB27A2C)
    /// A job the florist has tied off.
    static let done = Color(light: 0x6BCF95, dark: 0x186A45)

    /// Text scales against this mark.
    static let textScale: CGFloat = 1.0

    /// A quick settle, like paper landing.
    static let snap = Animation.spring(response: 0.32, dampingFraction: 0.78)
    /// A petal unfolding.
    static let bloom = Animation.spring(response: 0.62, dampingFraction: 0.74)
    /// The koi drifting under the surface.
    static let float = Animation.spring(response: 0.48, dampingFraction: 0.86)
    /// A card dropping back into its slot.
    static let bounce = Animation.spring(response: 0.36, dampingFraction: 1.2)
    /// The pond settling after a stone.
    static let gentle = Animation.spring(response: 0.45, dampingFraction: 0.92)
    /// A page being turned in.
    static let pageIn = Animation.spring(response: 0.46, dampingFraction: 0.92)
    /// Everything finding its shelf.
    static let settle = Animation.spring(response: 0.55, dampingFraction: 0.84)
}

// ---------------------------------------------------------------------------
// Reconstructed-from-reflection stubs kept for the build (to be re-filed
// against the original's per-file hash discriminants in later passes).
// ---------------------------------------------------------------------------

enum Appearance: String, CaseIterable {
    case system
    case light
    case dark
}

enum Motion: String, CaseIterable {
    case full
    case quick
    case off
}

struct Thumbnails: Equatable {
    var lock: NSLock
    var images: String
    var waiting: String
    var failed: String
    var movedFrom: String
    var baked: String
    var plain: String
    var baking: DispatchQueue
    init(lock: NSLock, images: String, waiting: String, failed: String, movedFrom: String, baked: String, plain: String, baking: DispatchQueue) {
        self.lock = lock
        self.images = images
        self.waiting = waiting
        self.failed = failed
        self.movedFrom = movedFrom
        self.baked = baked
        self.plain = plain
        self.baking = baking
    }
    static func == (l: Thumbnails, r: Thumbnails) -> Bool { true }
}

struct DottedRing: View {
    var body: some View { VStack { } }
}

struct FileTile: View {
    var body: some View { VStack { } }
}

struct StudioCanvas: Equatable {
}

struct PillButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack { }
    }
}

struct MixedTitle: View, Equatable {
    var body: some View { VStack { } }
}

struct CapsLabel: View {
    var body: some View { VStack { } }
}

struct StudioCard: View {
    var body: some View { VStack { } }
}

struct RollingNumber: Equatable {
}

struct FolderChip: Equatable {
    let name: String
    let category: String
    init(name: String, category: String) {
        self.name = name
        self.category = category
    }
}

struct RevealText: Equatable {
    let text: String
    let delay: Double
    init(text: String, delay: Double) {
        self.text = text
        self.delay = delay
    }
}

struct GlyphReveal: View {
    let progress: Double
    init(progress: Double) {
        self.progress = progress
    }
    var body: some View {
        VStack { }
    }
}
