// Tidy/Studio.swift — the app's paint box and motion box
// Evidence: static Tidy.Studio.{accent, accentText, bloom(Animation), bounce,
// canvasBottom, canvasTop, card, cardBorder, done, float, gentle, glow, ink,
// muted, onInk, pageIn, petalBase, petalTip, serif, settle, shadow, slot,
// snap, textScale: CGFloat=1.0, vermilion}; Color(light: UInt32, dark: UInt32)
// init via NSColor(name:dynamicProvider:) with bestMatch(from: [.darkAqua,
// .aqua]) == .darkAqua selecting the FIRST (light:) parameter and
// NSColor(srgbRed:green:blue:alpha:1) components (hex >> 16, >> 8, & 0xFF over
// 255) — per the specialized closure names (light/dark hex pairs) and the
// shared lazy-accessor thunk table at 0x1002d4344. NOTE (disasm 0x1002d5584-
// 0x1002d55fc): darkAqua keeps w25 = the light: hex; aqua falls through to the
// dark: hex — so light: is the dark-look value and dark: the light-look one;
// with the default appearance (.light → ColorScheme.light → aqua) the canvas
// resolves to the cream paper tones seen in the original's screenshots.
// Spring(response:dampingFraction:) constants from the outlined
// _WZ initializers: snap .32/.78, bloom .62/.74, float .48/.86, bounce .36/1.2,
// gentle .45/.92, pageIn .46/.92, settle .55/.84.
import SwiftUI
import TidyCore

/// A colour that flips its ink with the window's look.
extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(NSColor(name: nil, dynamicProvider: { look in
            let hex = look.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? light : dark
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

// ---- component bodies (decoded session 13) ----

// (StudioCanvas lives here: its body getter 0x1002d73fc references
// "Tidy/Studio.swift" and owns the private `paper` TupleView with the
// LinearGradient canvasTop→canvasBottom + radial pond glow + WashiGrain +
// Seigaiha, wrapped in .drawingGroup(opaque:colorMode:) and .ignoresSafeArea,
// .accessibilityHidden(true)).

/// The canvas every page is painted on.
/// Evidence: body getter 0x1002d73fc — LinearGradient(Gradient(colors:
/// [canvasTop, canvasBottom]), .top, .bottom); RadialGradient glow
/// (startRadius 10, endRadius 520); WashiGrain; Seigaiha;
/// drawingGroup + ignoresSafeArea(.all) + accessibilityHidden.
struct StudioCanvas: View {
    @State private var drawnBehind = false

    var body: some View {
        paper
            .drawingGroup(opaque: true, colorMode: .extendedLinear)
            .ignoresSafeArea(.all, edges: .all)
            .accessibilityHidden(true)
    }

    /// The layered paper of the canvas.
    private var paper: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [Studio.canvasTop, Studio.canvasBottom]),
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(gradient: Gradient(colors: [Studio.glow.opacity(0.82), Studio.glow.opacity(0)]),
                           center: UnitPoint(x: 0.5, y: -0.1),
                           startRadius: 10,
                           endRadius: 520)
            WashiGrain()
            Seigaiha()
        }
    }
}

/// The shop's serif headline: before + accent + after.
/// Evidence: fields before/accent/after: String, size: CGFloat,
/// localizesAccent/translated: Bool; font HiraMinProN-W6 (prior decode).
struct MixedTitle: View, Equatable {
    let before: String
    let accent: String
    let after: String
    let size: CGFloat
    let localizesAccent: Bool
    let translated: Bool

    var body: some View {
        HStack(spacing: 0) {
            Text(before)
                .foregroundStyle(Studio.ink)
            Text(accent)
                .foregroundStyle(Studio.serif)
            Text(after)
                .foregroundStyle(Studio.ink)
        }
        .font(.custom("HiraMinProN-W6", fixedSize: size * Studio.textScale))
    }
}

/// A small caps label under titles.
/// Evidence: fields text: String, color: Color; font HiraginoSans-W5 9.5.
struct CapsLabel: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.custom("HiraginoSans-W5", fixedSize: 9.5 * Studio.textScale))
            .foregroundStyle(color)
    }
}

/// The pill the shop's buttons wear.
/// Evidence: fields prominent: Bool, large: Bool.
struct PillButtonStyle: PrimitiveButtonStyle {
    let prominent: Bool
    let large: Bool

    init(prominent: Bool = false, large: Bool = false) {
        self.prominent = prominent
        self.large = large
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.custom("HiraginoSans-W6", fixedSize: (large ? 14 : 12) * Studio.textScale))
            .foregroundStyle(prominent ? Studio.onInk : Studio.ink)
            .padding(.horizontal, large ? 18 : 12)
            .padding(.vertical, large ? 10 : 7)
            .background(Capsule().fill(prominent ? Studio.accent : Studio.card))
            .overlay(Capsule().strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
    }
}

/// A ring of dots that spins while work happens.
/// Evidence: fields dots: Int, size: CGFloat, spinning: Bool,
/// @Environment(\.accessibilityReduceMotion).
struct DottedRing: View {
    let dots: Int
    let size: CGFloat
    let spinning: Bool
    @Environment(\.accessibilityReduceMotion) private var _reduceMotion

    var body: some View {
        ZStack {
            ForEach(0..<max(dots, 1), id: \.self) { index in
                Circle()
                    .fill(Studio.muted)
                    .frame(width: size / 3, height: size / 3)
                    .offset(y: -size / 2)
                    .rotationEffect(.degrees(Double(index) * 360 / Double(max(dots, 1))))
                    .opacity(index == 0 ? 1 : 0.45)
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(spinning && !_reduceMotion ? 360 : 0))
        .animation(spinning && !_reduceMotion ? Animation.linear(duration: 1.4).repeatForever(autoreverses: false) : nil, value: spinning)
    }
}

/// A card on the canvas.
struct StudioCard<Content: View>: View {
    let radius: CGFloat
    let highlighted: Bool
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(18)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Studio.card))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(highlighted ? Studio.accent.opacity(0.8) : Studio.cardBorder,
                              style: StrokeStyle(lineWidth: 1)))
    }
}

/// A number that counts up, unless asked to be quiet.
struct RollingNumber: View {
    let value: Int
    @Environment(\.quietNumbers) private var _quietNumbers

    var body: some View {
        Text("\(value)")
            .monospacedDigit()
    }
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
