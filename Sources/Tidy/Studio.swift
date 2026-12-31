// Tidy/Studio.swift — the app's paint box and motion box
// Evidence: static Tidy.Studio.{accent, accentText, bloom(Animation), bounce,
// canvasBottom, canvasTop, card, cardBorder, done, float, gentle, glow, ink,
// muted, onInk, pageIn, petalBase, petalTip, serif, settle, shadow, slot,
// snap, textScale: CGFloat=1.0, vermilion}; Color(light: UInt32, dark: UInt32)
// init via NSColor(name:dynamicProvider:) with bestMatch(from: [.aqua,
// .darkAqua]) == .darkAqua selection and NSColor(srgbRed:green:blue:alpha:1)
// components (hex >> 16, >> 8, & 0xFF over 255).
//
// Light/dark assignment PROVEN by disassembly (session 15): the dynamicProvider
// specializations at 0x1002d4848… embed the hex pair as decimal constants in
// capture order (dark, light) — the closure compares bestMatch == .darkAqua and
// selects the FIRST constant for darkAqua (csel at 0x1002d49e8: ink → EEE8DC in
// dark look, 2A2723 otherwise). The 17 pairs in specialization order:
//   ink(EEE8DC,2A2723) muted(B5AC9C,6E675A) card(26231F,FBF9F4)
//   cardBorder(393530,E4DCCB) onInk(1C1A17,FBF9F4) accent(D6A15E,A9692E)
//   glow(2B261E,EFE2CC) slot(2D2924,EDE6D7) petalTip(E9C27A,EED39A)
//   accentText(D6A15E,8E561F) serif(E2B47A,94602A) canvasTop(1C1A17,F6F2EA)
//   done(6BCF95,186A45) vermilion(E35D4E,C8332A) shadow(000000,3A2A16)
//   canvasBottom(191714,F1EBDF) petalBase(8A5A22,B27A2C)
// Pixel-verified against the CI screenshots (light runner): Begin pill =
// 0x2A2723 ink fill + 0xFBF9F4 onInk text; cards 0xFBF9F4; canvas #F2EBDD;
// muted captions 0x6E675A — all match.
// Spring(response:dampingFraction:) constants from the outlined
// _WZ initializers (re-verified by disassembly this session): snap .32/.78,
// bloom .62/.74, float .48/.86, bounce .36/.6, gentle .45/.92, pageIn .46/.92,
// settle .55/.84.
import AppKit
import QuickLookThumbnailing
import SwiftUI
import TidyCore
import UniformTypeIdentifiers

/// A colour that flips its ink with the window's look.
extension Color {
    init(light: UInt32, dark: UInt32) {
        // The closure split into a named helper so no single expression
        // overloads the checker (MainView DropHint precedent; same code).
        self.init(NSColor(name: nil, dynamicProvider: { look in
            Color.palette(hex: look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)
        }))
    }

    /// The one-line hex unpacker the palette builds on.
    private static func palette(hex: UInt32) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1)
    }
}

/// The studio the paper shop paints from.
enum Studio {
    /// The gold of a pressed flower.
    static let accent = Color(light: 0xA9692E, dark: 0xD6A15E)
    /// The same gold, tuned to sit on ink.
    static let accentText = Color(light: 0x8E561F, dark: 0xD6A15E)
    /// Under everything, the back of the drawer.
    /// Evidence: `shadow`'s once-initialiser (0x1002d44e4) is the ONLY colour
    /// static the compiler did not merge into the shared canvasTop thunk —
    /// because it calls `SwiftUI.Color.opacity(Double)` (GOT 0x100755510 @
    /// 0x1002d458c) right after `Color.init(nsColor:)` (@0x1002d4570), with
    /// 0x3FB1EB851EB851EC = 0.07 in d0 (mov/movk @0x1002d4578-84), and stores
    /// the result to the slot StudioCard.body loads (0x100775cb0). Without
    /// the 0.07 every card's shadow rendered ~14× too dark: the 1.0.0 stills
    /// darken the canvas by ~8 levels 1 px outside a card, ours by ~80.
    static let shadow = Color(light: 0x3A2A16, dark: 0x000000).opacity(0.07)
    /// The same ink unthinned, for the sites decoded before the 0.07 was
    /// found (Viewer's scrim, the main window's capsule); their binary
    /// colours are still to be read.
    static let shadowInk = Color(light: 0x3A2A16, dark: 0x000000)
    /// The rim a card makes against the canvas.
    static let cardBorder = Color(light: 0xE4DCCB, dark: 0x393530)
    /// A card's paper.
    static let card = Color(light: 0xFBF9F4, dark: 0x26231F)
    /// Ink that has faded a little.
    static let muted = Color(light: 0x6E675A, dark: 0xB5AC9C)
    /// The ink the shop writes with.
    static let ink = Color(light: 0x2A2723, dark: 0xEEE8DC)
    /// Ink's own highlight, for text on ink.
    static let onInk = Color(light: 0xFBF9F4, dark: 0x1C1A17)
    /// The shop's serif accent, warm on both looks.
    static let serif = Color(light: 0x94602A, dark: 0xE2B47A)
    /// The very bottom of the canvas.
    static let canvasBottom = Color(light: 0xF1EBDF, dark: 0x191714)
    /// The top of the canvas, a step lighter.
    static let canvasTop = Color(light: 0xF6F2EA, dark: 0x1C1A17)
    /// A slot a card has just left.
    static let slot = Color(light: 0xEDE6D7, dark: 0x2D2924)
    /// Where the pond light lands.
    static let glow = Color(light: 0xEFE2CC, dark: 0x2B261E)
    /// The red stamp on a finished bundle.
    static let vermilion = Color(light: 0xC8332A, dark: 0xE35D4E)
    /// The pale edge of a petal.
    static let petalTip = Color(light: 0xEED39A, dark: 0xE9C27A)
    /// The body of a petal.
    static let petalBase = Color(light: 0xB27A2C, dark: 0x8A5A22)
    /// A job the florist has tied off.
    static let done = Color(light: 0x186A45, dark: 0x6BCF95)

    /// Text scales against this mark. Not a constant in the original: it is
    /// the global at 0x10076b828, read by 274 sites (every Studio font size
    /// multiplies it) and written by AppModel.init() and AppModel._textSize
    /// .didSet from the [0.92, 1.0, 1.12] table at 0x1006034f8 — the user's
    /// text-size setting. .standard (the default) leaves it at 1.0.
    nonisolated(unsafe) static var textScale: CGFloat = 1.0

    /// A quick settle, like paper landing.
    static let snap = Animation.spring(response: 0.32, dampingFraction: 0.78)
    /// A petal unfolding.
    static let bloom = Animation.spring(response: 0.62, dampingFraction: 0.74)
    /// The koi drifting under the surface.
    static let float = Animation.spring(response: 0.48, dampingFraction: 0.86)
    /// A card dropping back into its slot.
    static let bounce = Animation.spring(response: 0.36, dampingFraction: 0.6)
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
extension EnvironmentValues {
    /// Set when the canvas is already painted behind a sheet (the key's
    /// getter 0x1002d3eac lives in Studio.o; default false — witness
    /// 0x1002d7c08 `strb wzr`).
    @Entry var canvasDrawnBehind = false
}

struct StudioCanvas: View {
    /// fieldmd: StudioCanvas { _drawnBehind: Environment<Bool> } — the
    /// @Environment(\.canvasDrawnBehind) storage (key path stored at
    /// 0x1002afa20 in RenameWindow.body's inlined background closure).
    @Environment(\.canvasDrawnBehind) private var drawnBehind

    var body: some View {
        paper
            .drawingGroup(opaque: true, colorMode: .extendedLinear)
            .ignoresSafeArea(.all, edges: .all)
            .accessibilityHidden(true)
    }

    /// The layered paper of the canvas.
    /// Evidence (paper getter 0x1002d766c, disassembled this session): the
    /// TupleView mangling decodes to FIVE layers — LinearGradient, then TWO
    /// RadialGradients (the `_` in `VyAF14LinearGradientV_AF06RadialO0V_A...`
    /// repeats the RadialGradient type), then Seigaiha, then WashiGrain:
    ///   1. LinearGradient([canvasTop, canvasBottom], .top, .bottom)
    ///   2. RadialGradient([glow.opacity(0.85), .clear], center (0.82, 0.05),
    ///      startRadius 10, endRadius 520) — pond light, top-right
    ///   3. RadialGradient([glow.opacity(0.45), .clear], center (0.9, 0.9),
    ///      startRadius 10, endRadius 448) — warm corner glow, bottom-right
    /// Constants from the mov/movk double packs at 0x1002d7890-0x1002d796c.
    private var paper: some View {
        ZStack {
            LinearGradient(gradient: Gradient(colors: [Studio.canvasTop, Studio.canvasBottom]),
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(gradient: Gradient(colors: [Studio.glow.opacity(0.85), .clear]),
                           center: UnitPoint(x: 0.82, y: 0.05),
                           startRadius: 10,
                           endRadius: 520)
            RadialGradient(gradient: Gradient(colors: [Studio.glow.opacity(0.45), .clear]),
                           center: UnitPoint(x: 0.9, y: 0.9),
                           startRadius: 10,
                           endRadius: 448)
            // The layer order per the paper getter's mangle (0x10069978e):
            // ZStack<TupleView<(LinearGradient, RadialGradient, Seigaiha,
            // WashiGrain)> — Seigaiha sits UNDER the grain.
            Seigaiha()
            WashiGrain()
        }
    }
}

/// The shop's serif headline: before + accent + after.
/// Evidence: fields before/accent/after: String, size: CGFloat,
/// localizesAccent/translated: Bool; font HiraMinProN-W6 (prior decode).
/// The driven run's AX dumps list each MixedTitle as ONE AXStaticText
/// ("A few permissions", "Your Downloads folder is in order") — one Text
/// carrying styled runs (AttributedString), not three side-by-side Texts
/// (our old HStack produced "A few " + "permissions" as separate AX
/// static texts, flagged by the stage-05 VLM diff).
struct MixedTitle: View, Equatable {
    let before: String
    let accent: String
    var after: String
    var size: CGFloat
    var localizesAccent: Bool
    var translated: Bool

    var body: some View {
        // Evidence (stage-05/06/07 AX dumps): the original's mixed headline
        // is ONE AXStaticText ("A few permissions", "Which folders need
        // care?") — Text concatenation (Text + Text), not an HStack of
        // Texts (which AX reports as separate elements).
        // The parenthesization is load-bearing: without it Swift's postfix
        // precedence attaches the .font to the LAST Text run only, and the
        // before/accent runs render in the default body font (the green
        // run's stage-08 bug: "Your Downloads" small sans over "folder is
        // in order" serif, where the original shows one 34pt serif line —
        // pixel bands 2×8px + 1×19px vs the original's single 28px line).
        // Each run carries its own font (body 0x1002d7c1c: three Font.custom
        // calls): the before/after runs are "HiraMinProN-W6" (0x6f72 2d4e
        // 3657 'roN-W6' small-string pair at 0x1002d7d58-0x1002d7d64 and
        // 0x1002d80d4-0x1002d80ec), the accent run is the LIGHTER
        // "HiraMinProN-W3" (0x3357 'W3' at 0x1002d7f14-0x1002d7f1c) — the
        // gold word reads lighter than the ink around it in the original's
        // stills. Size = the `size` field ([x20+0x30] → d8) on the before/
        // after runs; the accent run is size * 1.04 (`fmul d0, d8, d0` with
        // 0x3ff0a3d70a3d70a3 at 0x1002d7ef8-0x1002d7f0c) — the gold word
        // sits a touch larger, like a brushed accent.
        //
        // The whole line then carries four modifiers (type chain
        // ModifiedContent<ModifiedContent<ModifiedContent<Text,
        // _EnvironmentKeyWritingModifier<Int?>>, _EnvironmentKeyWritingModifier<
        // CGFloat>>, Tidy.InkReveal>, witness 0x1002e10a4): `.tracking(-0.3)`
        // (Text.tracking via stub 0x1005f86c0, -0.3 = 0xbfd3333333333333 at
        // 0x1002d8230), `.lineLimit(1)` (Int? = .some(1) at 0x1002d82b4),
        // `.minimumScaleFactor(0.6)` (0x3fe3333333333333 at 0x1002d82c0) and
        // `.modifier(InkReveal())` (LazyState init + the mask modifier at
        // 0x1002d82e4-0x1002d8308). On the 1024-wide runner the hello title
        // measures 228px = 0.6 × its 40pt width — the line sits at its
        // minimum scale there, exactly what this chain produces.
        // The two flags (body 0x1002d7c1c: ldrb [self+0x39] at 0x1002d7d24 /
        // 0x1002d8080, ldrb [self+0x38] at 0x1002d7ea0) say whether each run is
        // already translated: a false one goes through String.localized
        // (0x1002d3858) on the way into the Text.
        (Text(translated ? before : before.localized)
            .font(.custom("HiraMinProN-W6", fixedSize: size))
            .foregroundStyle(Studio.ink)
        + Text(localizesAccent ? accent.localized : accent)
            .font(.custom("HiraMinProN-W3", fixedSize: size * 1.04))
            .foregroundStyle(Studio.serif)
        + Text(translated ? after : after.localized)
            .font(.custom("HiraMinProN-W6", fixedSize: size))
            .foregroundStyle(Studio.ink))
            .tracking(-0.3)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .modifier(InkReveal())
    }
}

extension MixedTitle {

    /// The headline from a localised template with a "%@" hole: the template is
    /// localised first, split at the "%@", the accent dropped in the middle and
    /// what follows kept as the tail. The accent is not localised again and the
    /// before/after runs are already translated.
    /// Evidence: function signature specialization <Arg[3] = Dead> of
    /// static Tidy.MixedTitle.around(_: String, _: String, size: CGFloat) ->
    /// Tidy.MixedTitle 0x1002df564 (the only `around` in the binary; three
    /// callers: Welcome's headline closure 0x1000bff8c, TopBar.title(name:)
    /// 0x10011b04c — six phases — and ReviewSheet's header 0x1001499b4):
    /// String.localized.getter on the first argument (0x1002df598), then
    /// components(separatedBy:) (0x1002df5d0) with the two-character small string
    /// "%@" (0x1002df5a4-0x1002df5ac), first (0x1002df5e0-0x1002df5f0, "" when
    /// nil: x27 = 0, x24 = -0x2000000000000000) and dropFirst().joined(separator: "")
    /// (ArraySlice<String>: Sequence witness 0x1002df654, joined 0x1002df66c) for
    /// the after run; the result stores (before, accent, after, size) plus the
    /// flag pair 0x0100 at +0x38 — localizesAccent false, translated true.
    static func around(_ template: String, _ accent: String, size: CGFloat) -> MixedTitle {
        let parts = template.localized.components(separatedBy: "%@")
        return MixedTitle(before: parts.first ?? "", accent: accent,
                          after: parts.dropFirst().joined(separator: ""),
                          size: size, localizesAccent: false, translated: true)
    }
}

/// A small caps label under titles.
/// Evidence: fields text: String, color: Color; font HiraginoSans-W5 9.5.
struct CapsLabel: View {
    let text: String
    var color: Color

    var body: some View {
        Text(verbatim: text.localized.uppercased())
            .font(.custom("HiraginoSans-W5", fixedSize: 9.5 * Studio.textScale))
            // CapsLabel.body (0x1002d84ac): Font.custom(fixedSize: 9.5) →
            // Text.font → Text.tracking(1.6) (stub 0x1005f86c0, the value
            // 0x3ff999999999999a at 0x1002d858c) → foregroundStyle. The
            // letter-spacing is what spreads "WELCOME TO FILE FLORIST" to
            // 175px on the runner (ours measured 140px without it).
            .tracking(1.6)
            .foregroundStyle(color)
    }
}

/// The pill the shop's buttons wear.
/// Evidence: fields prominent: Bool, large: Bool.
/// The pill the shop's buttons wear.
/// Evidence: fields prominent: Bool, large: Bool; conformance descriptor
/// "Tidy.PillButtonStyle : SwiftUI.ButtonStyle" — ButtonStyle, NOT
/// PrimitiveButtonStyle (the makeBody witness 0x1002d9734 reads
/// ButtonStyleConfiguration metadata, GOT 0x1005f82c4, so configuration.isPressed
/// is available to the pill).
struct PillButtonStyle: ButtonStyle {
    var prominent: Bool
    var large: Bool

    init(prominent: Bool = false, large: Bool = false) {
        self.prominent = prominent
        self.large = large
    }

    func makeBody(configuration: Configuration) -> some View {
        // CI 52231764957: ButtonStyleConfiguration has NO isEnabled member
        // on the macOS 26 SDK — the original reads the enabled state through
        // the environment instead (SwiftUI.EnvironmentValues.isEnabled
        // getter/setter/key-path all appear in its symbol table), so the Pill
        // pulls @Environment(\.isEnabled) itself (the standard custom-style
        // pattern — the nested view sees the button's environment).
        Pill(label: configuration.label, prominent: prominent, large: large,
             isPressed: configuration.isPressed)
    }

    /// The pill itself, with its hover and press feedback.
    /// Evidence: the private Pill (hash EDF41DD3… — Studio.swift's file-private)
    /// carries @State hovering (accessor 0x1002d8b48 — LazyState<Bool>, the
    /// initial value stored via LazyState.wrappedValue init 0x1005f9038) whose
    /// onHover closure (0x1002d965c) writes LazyState.wrappedValue (0x1005f9050);
    /// the body (0x1002d8bd0) references ink×2, onInk, card, accent,
    /// cardBorder, shadow and the snap spring. Pixel ground truth (light
    /// runner): the prominent Begin pill is 0x2A2723 (ink) with 0xFBF9F4
    /// (onInk) text; normal pills are card fill with a cardBorder rim;
    /// hovering lifts the pill with the shadow and the accent rim, pressing
    /// eases it back with the snap spring.
    private struct Pill: View {
        let label: Configuration.Label
        let prominent: Bool
        let large: Bool
        let isPressed: Bool
        /// Evidence: EnvironmentValues.isEnabled getter/setter/key-path
        /// (ffmain 19432-19438) — the original's Pill reads the button's
        /// enabled state from the environment, not from the configuration.
        @Environment(\.isEnabled) private var enabled
        @State private var hovering = false

        var body: some View {
            // Pill.body (0x1002d8bd0), decoded end to end against the genuine
            // 1.0.0 stage-01 still:
            //  • label.font(.custom("HiraginoSans-W6", fixedSize: (large ?
            //    14.5 : 13) * textScale)) — 13.0/14.5 at 0x1002d8d50-58, the
            //    ×textScale fmul at 0x1002d8d64.
            //  • .foregroundStyle(prominent ? onInk : ink) — the branch at
            //    0x1002d8e78-0x1002d8f9c selects the TEXT colour from the
            //    globals 0x10076b870 (onInk) / 0x10076b890 (ink) and the FILL
            //    from 0x10076b890 (ink) / 0x10076b8a8 (card); no `muted`
            //    anywhere in this body.
            //  • .padding(.horizontal, large ? 22 : 16) (0x1002d8d68-70) and
            //    .frame(height: large ? 40 : 32) (0x1002d8d74-7c).
            //  • .background(Capsule().fill(prominent ? ink : card)).
            //  • .overlay(Capsule().strokeBorder(prominent ? .clear :
            //    (hovering ? accent.opacity(0.5) : cardBorder), style:
            //    StrokeStyle(lineWidth: 1))) — Color.clear @0x1002d9068, the
            //    LazyState (hovering) read @0x1002d90a4, accent 0x10076b800
            //    with opacity 0.5 @0x1002d90cc, cardBorder 0x10076b8a0
            //    @0x1002d90e0, StrokeStyle(1, miterLimit 10) @0x1002d9110-24.
            //    (The still's enabled, un-hovered "See It Work First" rim is
            //    E4DCCB = cardBorder, which is what selects this polarity.)
            //  • .shadow(color: shadow, radius: isPressed ? 2 : (hovering ? 10
            //    : 6), x: 0, y: hovering ? 4 : 2) — the colour is the RAW
            //    shadow static (0x10076b898, no opacity call), 2.0/2.0 seeds
            //    @0x1002d9244-48 skipped past when isPressed (tbnz @0x1002d9254),
            //    6/10 and 2/4 selects @0x1002d9284-9c.
            //  • .opacity(enabled ? 1 : 0.45) — Environment<Bool> read
            //    @0x1002d9348, 0x3FDCCCCCCCCCCCCD = 0.45 @0x1002d9350-5c. With
            //    no compositing group SwiftUI fades each layer on its own, which
            //    is exactly what the still shows for the locked Begin: fill
            //    #97928A = ink@0.45 over the canvas, text #C4C0B9 = onInk@0.45
            //    over that fill.
            //  • .scaleEffect(isPressed ? 0.95 : 1) (0x3FEEB851EB851EC @
            //    0x1002d9390-9c), .offset(y: hovering && enabled && !isPressed
            //    ? -1 : 0) (0x1002d93e4-41c), .animation(snap, value:
            //    isPressed) then .animation(snap, value: hovering) (the snap
            //    global 0x10076b810 @0x1002d94cc, the two _AnimationEffect
            //    descriptors 0x10076bc20/c28).
            label
                .font(.custom("HiraginoSans-W6", fixedSize: (large ? 14.5 : 13) * Studio.textScale))
                .foregroundStyle(prominent ? Studio.onInk : Studio.ink)
                .padding(.horizontal, large ? 22 : 16)
                .frame(height: large ? 40 : 32)
                .background(Capsule().fill(prominent ? Studio.ink : Studio.card))
                .overlay(Capsule().strokeBorder(prominent ? Color.clear
                                                            : (hovering ? Studio.accent.opacity(0.5) : Studio.cardBorder),
                                                style: StrokeStyle(lineWidth: 1)))
                .shadow(color: Studio.shadow, radius: isPressed ? 2 : (hovering ? 10 : 6), x: 0, y: hovering ? 4 : 2)
                .opacity(enabled ? 1 : 0.45)
                .scaleEffect(isPressed ? 0.95 : 1)
                .offset(y: hovering && enabled && !isPressed ? -1 : 0)
                .animation(Studio.snap, value: isPressed)
                .animation(Studio.snap, value: hovering)
                .onHover { hovering = $0 }
        }
    }
}

/// A ring of dots that spins while work happens.
/// Evidence: fields dots: Int, size: CGFloat, spinning: Bool,
/// @Environment(\.accessibilityReduceMotion).
struct DottedRing: View {
    var dots: Int
    var size: CGFloat
    var spinning: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        .rotationEffect(.degrees(spinning && !reduceMotion ? 360 : 0))
        .animation(spinning && !reduceMotion ? Animation.linear(duration: 1.4).repeatForever(autoreverses: false) : nil, value: spinning)
    }
}

/// A card on the canvas.
/// The paper card chrome — a ViewModifier in the original (fieldmd: radius:
/// CGFloat, highlighted: Bool; witness `Tidy.StudioCard : SwiftUI.ViewModifier`
/// at 0x1002e1da8), applied by call sites as
/// `content.padding(…).frame(…).modifier(StudioCard(radius:highlighted:))`.
/// Body 0x1002d8698, decoded: background(alignment: .center) {
/// RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Studio.card)
///   .shadow(color: Studio.shadow, radius: highlighted ? 16 : 9, x: 0,
///           y: highlighted ? 6 : 3) } (fmov pairs 3/6 and 9/16 at
/// 0x1002d87d4-e4) then overlay(alignment: .center) { RoundedRectangle(…)
///   .strokeBorder(highlighted ? Studio.accent.opacity(0.55) : Studio.cardBorder,
///                  lineWidth: highlighted ? 1.5 : 1) } (0.55 at 0x1002d890c-18,
/// 1.5/1 at 0x1002d8920/48).
struct StudioCard: ViewModifier {
    var radius: CGFloat
    var highlighted: Bool

    func body(content: Content) -> some View {
        content
            .background(alignment: .center) {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Studio.card)
                    .shadow(color: Studio.shadow, radius: highlighted ? 16 : 9, x: 0, y: highlighted ? 6 : 3)
            }
            .overlay(alignment: .center) {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(highlighted ? Studio.accent.opacity(0.55) : Studio.cardBorder,
                                  lineWidth: highlighted ? 1.5 : 1)
            }
    }
}

extension View {
    /// The usual unhighlighted card. Radii decoded per site: 16 for the dash
    /// cards, the Welcome licence card, the Insights/Spending empty states,
    /// BatchCard, FolderCard, AnswerCard, SplitSheet; 16 for PermissionRow
    /// (16.0 at 0x1002226a0, highlighted = answer == .allowed);
    /// 22 for GroupPanel.
    func studioCard(radius: CGFloat = 16, highlighted: Bool = false) -> some View {
        modifier(StudioCard(radius: radius, highlighted: highlighted))
    }
}

/// A number that counts up, unless asked to be quiet.
struct RollingNumber: View {
    let value: Int
    @Environment(\.quietNumbers) private var quietNumbers

    var body: some View {
        Text("\(value)")
            .monospacedDigit()
    }
}


/// The shop's shared thumbnail cache.
/// Evidence (field metadata): Thumbnails is a CLASS with lock: NSLock,
/// images: [URL: NSImage], waiting: [URL: [CheckedContinuation<NSImage?,
/// Never>]], failed: Set<URL>, movedFrom: [URL: URL], baked: [String: CGImage],
/// plain: Set<URL>, baking: DispatchQueue; API: tile(for:dark:) async ->
/// CGImage? and thumbnail(for:) async -> NSImage? (Tidy/SpendingView.swift).
final class Thumbnails {
    private let lock = NSLock()
    private var images: [URL: NSImage] = [:]
    private var waiting: [URL: [CheckedContinuation<NSImage?, Never>]] = [:]
    private var failed: Set<URL> = []
    private var movedFrom: [URL: URL] = [:]
    private var baked: [String: CGImage] = [:]
    private var plain: Set<URL> = []
    private let baking = DispatchQueue(label: "tidy.thumbnails")

    static let shared = Thumbnails()

    // MARK: - lock-scoped sync helpers (the original's yyXEfU_ closures)
    // Evidence: thumbnail(for:) TY0 (0x1002da4bc) locks ONCE around the
    // cached() closure call (0x1002da4ec lock -> 0x1002da4fc cached closure
    // -> 0x1002da504 unlock); the async body itself never touches the lock
    // except through these closures — which is why the original compiles
    // clean while naive lock/unlock in an async fn is a Swift 6 error.

    /// The cached image under the lock (cached(_:) 0x1002da1c0, its
    /// closure 0x1002da238, inlined into thumbnail(for:)'s first resume):
    /// images[url]; else the image under the path the file moved from
    /// (movedFrom[url] → images[from]); else nil. No failed and no waiting
    /// probe here — those belong to the second look inside the continuation.
    /// Internal: the debug map names the closure "in Tidy.Thumbnails.cached
    /// (Foundation.URL)" with no file discriminator; FileTile.init (0x1002d3de8)
    /// and FileTile's task (0x1002ddb68) call it too.
    func cached(_ url: URL) -> NSImage? {
        lock.withLock {
            if let image = images[url] { return image }
            if let from = movedFrom[url] { return images[from] }
            return nil
        }
    }

    /// The baked-tile probe under the lock (cachedTile closure 0x1002dbae0):
    /// baked["\(dark)\(url.path)"] (Int.description on the Bool extended to
    /// Int, 0x1002dbb58-0x1002dbb74, then url.path appended 0x1002dbb90) — a
    /// hit answers the tile; otherwise movedFrom[url] (self+0x30, the find at
    /// 0x1002dbc38) and a second lookup under the moved-from path's key
    /// (0x1002dbce0-0x1002dbd60); nil otherwise. No failed or plain probe.
    func cachedTile(for url: URL, dark: Bool) -> CGImage? {
        lock.withLock {
            if let tile = baked["\(dark)\(url.path)"] { return tile }
            if let from = movedFrom[url] { return baked["\(dark)\(from.path)"] }
            return nil
        }
    }

    /// True when a file has no art of its own (isPlain closure 0x1002db348):
    /// plain.contains(url) first; then movedFrom[url] — if the file was
    /// moved the ORIGINAL path's plainness is what counts (the closure
    /// re-probes plain with the moved-from URL); false otherwise.
    func isPlain(_ url: URL) -> Bool {
        if plain.contains(url) { return true }
        if let from = movedFrom[url] { return plain.contains(from) }
        return false
    }

    /// Remember that a file moved (closure 0x1002dbdd8, fully inlined at
    /// every call site — SmartRename.apply 0x1002ac8d8–0x1002acbe0,
    /// RenameNow 0x10025000c–0x10025026c: objc lock / find<URL> / copy-or-
    /// resize / unlock): movedFrom[to] = movedFrom[from] ?? from, so a
    /// file moved twice still points at its birthplace.
    func moved(from: URL, to: URL) {
        lock.withLock { movedFrom[to] = movedFrom[from] ?? from }
    }

    /// Drop the caches (release() -> () — the deinit-path cleanup whose
    /// closure survives at 0x1002dc000: releases lock, images, waiting,
    /// failed, movedFrom, baked, plain, baking in ivar order).
    func release() {
        lock.lock()
        defer { lock.unlock() }
        images.removeAll()
        waiting.removeAll()
        failed.removeAll()
        movedFrom.removeAll()
        baked.removeAll()
        plain.removeAll()
    }

    // MARK: - async API

    /// The icon for a file, whatever the system says it looks like.
    /// Evidence (thumbnail(for:) 0x1002da448 + TY0 0x1002da4bc): lock ->
    /// cached(url) closure -> unlock; on a miss the withCheckedContinuation
    /// closure (0x1002da6b0) re-locks around the SECOND probe (0x1002daa68,
    /// a () -> Bool closure: images hit or failed -> resume at once and
    /// answer false; otherwise fetch = waiting[url] == nil, the continuation
    /// joins waiting[url] and fetch is answered), then builds the
    /// QLThumbnailGenerator.Request — size a CONDITIONAL square 96.0 or
    /// 180.0 (fcsel 0x1002da818-0x1002da8bc from two optional checks),
    /// scale 2.0 (fmov d2, #2.0), representationTypes rawValue 4 — and
    /// generateBestRepresentation; the completion (closure #3 0x1002dade8,
    /// weak self) stores the image or the failure and resumes every waiter.
    /// (The earlier reconstruction bridged the join through a semaphore and
    /// an inner Task — a thread-pool deadlock once a folder's tiles all
    /// asked at once: run 52924477996's demo arrivals never woke.)
    func thumbnail(for url: URL) async -> NSImage? {
        if let image = cached(url) { return image }
        return await withCheckedContinuation { (continuation: CheckedContinuation<NSImage?, Never>) in
            let fetch: Bool = lock.withLock {
                if let image = images[url] {
                    continuation.resume(returning: image)
                    return false
                }
                if failed.contains(url) {
                    continuation.resume(returning: nil)
                    return false
                }
                let fetch = waiting[url] == nil
                waiting[url, default: []].append(continuation)
                return fetch
            }
            guard fetch else { return }
            // Size (fcsel 0x1002da818-0x1002da8bc): UTType(filenameExtension:
            // pathExtension.lowercased(), conformingTo: .data) → nil ⇒ 180;
            // conforms(to: .image) ⇒ 96; conforms(to: .movie) ⇒ 96; else 180.
            let type = UTType(filenameExtension: url.pathExtension.lowercased(), conformingTo: .data)
            let picture = type?.conforms(to: .image) == true || type?.conforms(to: .movie) == true
            let side: CGFloat = picture ? 96 : 180
            let request = QLThumbnailGenerator.Request(fileAt: url,
                                                       size: CGSize(width: side, height: side),
                                                       scale: 2,
                                                       representationTypes: .thumbnail)
            QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { [weak self] thumbnail, _ in
                guard let self else { return }
                var image: NSImage?
                var blank = false
                if let thumbnail {
                    // The original's SDK imported both properties implicitly
                    // unwrapped (the binary nil-checks each: 0x1002daedc,
                    // 0x1002db06c, 0x1002db0a0); the macOS 26 SDK types them
                    // non-optional, so the locals carry the optional type.
                    let whole: CGImage? = thumbnail.cgImage
                    image = thumbnail.nsImage
                    if !picture, let whole {
                        let tall: CGImage? = thumbnail.cgImage
                        if let tall, tall.height > tall.width {
                            // 0x1002daee0-0x1002dafd0: the width is scaled by 0.77
                            // (0x3fe851eb851eb852) twice through Int (two
                            // CGImageGetWidth calls, the conversions keep their
                            // range checks) and the crop is made to CGRect.zero —
                            // the movi v0.2d, #0 / movi v1.2d, #0 at
                            // 0x1002dafc4-0x1002dafc8 come AFTER the scvtf into
                            // d2/d3 and zero all four words — so it answers nil
                            // and the whole image is tested.
                            _ = Int(Double(tall.width) * 0.77)
                            _ = Int(Double(tall.width) * 0.77)
                            if let cut = tall.cropping(to: .zero) {
                                image = NSImage(cgImage: cut, size: CGSize(width: cut.width, height: cut.height))
                                blank = Thumbnails.isAllButBlank(cut, threshold: 0.975)
                            } else {
                                blank = Thumbnails.isAllButBlank(whole, threshold: 0.975)
                            }
                        } else {
                            blank = Thumbnails.isAllButBlank(whole, threshold: 0.975)
                        }
                    }
                }
                let waiters: [CheckedContinuation<NSImage?, Never>]
                lock.lock()
                if let image {
                    images[url] = image
                } else {
                    failed.insert(url)
                }
                if blank {
                    plain.insert(url)
                }
                waiters = waiting.removeValue(forKey: url) ?? []
                lock.unlock()
                for waiter in waiters {
                    waiter.resume(returning: image)
                }
            }
        }
    }

    /// The rounded tile art a file's card shows.
    /// Evidence (tile(for:dark:) 0x1002d3ee4, resumes (1) 0x1002d3f5c and
    /// (3) 0x1002d4090): lock -> cachedTile(url, dark) -> unlock, a hit
    /// answers; a miss tail-calls thumbnail(for:) (0x1002d403c); resume (3)
    /// takes the picture or, when there is none, FileIcon.for(url)
    /// (0x1002d40c0), builds the key "\(dark)\(url.path)" (0x1002d40e4-
    /// 0x1002d4128), reads isPlain(url) under the lock (0x1002db348 through
    /// 0x1002d4148-0x1002d4150), takes Thumbnails.glyph(for: url) only when
    /// plain (0x1002d4184-0x1002d418c), then awaits a checked continuation
    /// ("tile(for:)" 0x1002d4204) whose body (closure #1 0x1002db524) runs
    /// `baking.async(group: nil, qos: .unspecified, flags: [])` (0x1002db9b0)
    /// with the inner closure 0x1002db920: url.pathExtension (0x1002db964),
    /// Thumbnails.bake(_:dark:glyph:glyphExtension:pixels:) (the Arg[5]-dead
    /// specialization 0x1002e02f4), the result stored under the key (setValue
    /// 0x10007a4f4 under lock) and the continuation resumed.
    func tile(for url: URL, dark: Bool) async -> CGImage? {
        if let tile = cachedTile(for: url, dark: dark) { return tile }
        let thumbnail = await thumbnail(for: url)
        let picture = thumbnail ?? FileIcon.for(url)
        let key = "\(dark)\(url.path)"
        let plain = lock.withLock { isPlain(url) }
        let glyph = plain ? Thumbnails.glyph(for: url) : nil
        return await withCheckedContinuation { (continuation: CheckedContinuation<CGImage?, Never>) in
            baking.async(group: nil, qos: .unspecified, flags: []) { [weak self] in
                let tile = Thumbnails.bake(picture, dark: dark, glyph: glyph,
                                           glyphExtension: url.pathExtension, pixels: 96)
                if let tile {
                    self?.lock.withLock { self?.baked[key] = tile }
                }
                continuation.resume(returning: tile)
            }
        }
    }

    /// The system-symbol glyph for a file with no art of its own (static
    /// glyph(for:) -> String; the Arg[1]-dead specialisation 0x1002dfd70,
    /// 892 B): UTType(filenameExtension: url.pathExtension.lowercased(),
    /// conformingTo: .data) — nil -> "doc" (0x1002dfd70); conforms(to: .pdf)
    /// -> "doc.richtext" (0x1002dfed8-0x1002dfefc); .spreadsheet
    /// (0x1002dff04) or .commaSeparatedText (0x1002dff30) -> "tablecells"
    /// (0x1002dff60-0x1002dff74); .presentation (0x1002dff9c) ->
    /// "rectangle.on.rectangle" (cstring 0x1006cdd80); .sourceCode
    /// (0x1002dffec), .json (0x1002e0014) or .xml (0x1002e003c) ->
    /// "chevron.left.forwardslash.chevron.right" (0x1006cdda0); .text
    /// (0x1002e0090) -> "doc.text", else "doc" (csel 0x1002e00d8). FileTile's
    /// fill and glyph colours key off the first four names.
    static func glyph(for url: URL) -> String {
        guard let type = UTType(filenameExtension: url.pathExtension.lowercased(), conformingTo: .data) else {
            return "doc"
        }
        if type.conforms(to: .pdf) { return "doc.richtext" }
        if type.conforms(to: .spreadsheet) || type.conforms(to: .commaSeparatedText) { return "tablecells" }
        if type.conforms(to: .presentation) { return "rectangle.on.rectangle" }
        if type.conforms(to: .sourceCode) || type.conforms(to: .json) || type.conforms(to: .xml) {
            return "chevron.left.forwardslash.chevron.right"
        }
        return type.conforms(to: .text) ? "doc.text" : "doc"
    }

    /// True when a CGImage is all but blank (isAllButBlank(_:threshold:) —
    /// static; the Arg[2]-dead specialisation 0x1002e0104, 496 B): a
    /// 24 × 24 RGBA buffer (0x900 bytes, bzero 0x1002e0144) backs a bitmap
    /// context (CGBitmapContextCreate 0x1002e0450: 24 × 24, 8 bits, 96
    /// bytes a row, kCGImageAlphaPremultipliedLast) in the sRGB space;
    /// filled white (CGColorCreateGenericGray 1/1, CGContextFillRect 24 × 24,
    /// 0x1002e01a8-0x1002e01dc), interpolation quality 4 = .high
    /// (0x1002e01e8), the image drawn into (0, 0, 24, 24) (0x1002e0208);
    /// the pixels whose red, green and blue are all ≥ 0xE9 are counted
    /// (0x1002e0248-0x1002e028c) and the answer is threshold < count / 576
    /// (fdiv/fcmp/cset 0x1002e02c8-0x1002e02d0). A nil space or context
    /// answers false (0x1002e02a8).
    static func isAllButBlank(_ image: CGImage, threshold: Double) -> Bool {
        var pixels = [UInt8](repeating: 0, count: 24 * 24 * 4)
        let drawn: Bool = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: buffer.baseAddress, width: 24, height: 24,
                                          bitsPerComponent: 8, bytesPerRow: 24 * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.setFillColor(CGColor(gray: 1, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: 24, height: 24))
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: 24, height: 24), byTiling: false)
            return true
        }
        guard drawn else { return false }
        var light = 0
        for i in stride(from: 0, to: pixels.count, by: 4) {
            if pixels[i] >= 0xE9, pixels[i + 1] >= 0xE9, pixels[i + 2] >= 0xE9 { light += 1 }
        }
        return threshold < Double(light) / 576
    }

    /// Bake a tile (the static bake(_:dark:glyph:glyphExtension:pixels:) —
    /// the Arg[5]-dead specialisation 0x1002e02f4, 2812 B). p = Double(pixels)
    /// (scvtf 0x1002e03bc), margin = p * 0.14 (0x1002e03d4); the bitmap is
    /// Int(p + margin * 2) square — 122 for 96 (fadd/fadd/fcvtzs
    /// 0x1002e03d8-0x1002e0434) — in CGColorSpace(name: .sRGB)! (nil traps,
    /// 0x1002e042c -> brk), 8 bits, premultipliedLast (CGBitmapContextCreate
    /// 0x1002e0450); a nil context answers nil (0x1002e0460). radius = p * 0.2
    /// (0x1002e0474). A shadow is set before the paper: offset (0, -p * 0.05),
    /// blur p * 0.09, CGColorCreateGenericGray(0, 0) (CGContextSetShadowWithColor
    /// 0x1002e04f0: d0 = 0, d1 = -0.05 p, d2 = 0.09 p, x1 = the colour). Its
    /// alpha is 0, so nothing shows; the dark ? 0.45 : 0.16 selected at
    /// 0x1002e04a0 is never read. The paper — CGRect(margin, margin, p, p)
    /// (0x1002e05a8-0x1002e05c4) as a rounded path of cornerWidth/Height =
    /// radius (CGPathCreateWithRoundedRect 0x1002e05c4) — is filled with the
    /// winding rule (0x1002e0608) in CGColorCreateSRGB(dark ? 0.149 : 0.984,
    /// dark ? 0.137 : 0.976, dark ? 0.12 : 0.957, 1) (0x1002e0508-0x1002e058c);
    /// the shadow is cleared (CGContextSetShadow 0/0/0, 0x1002e062c) and the
    /// paper inset by p * 0.07 (CGRectInset 0x1002e065c) is clipped to a
    /// rounded path of radius * 0.7 (0x1002e068c, clip(using:) 0x1002e06c0).
    ///
    /// With a glyph (0x1002e06d0): NSImage(systemSymbolName: glyph,
    /// accessibilityDescription: nil) (0x1002e06f8), then
    /// withSymbolConfiguration(NSImageSymbolConfiguration(pointSize: p * 0.34,
    /// weight: .medium)) (0x1002e074c, 0x1002e0764); a nil at either step
    /// falls through to the picture. The kind is glyph(for: URL(fileURLWithPath:
    /// "x." + (glyphExtension ?? "txt"))) (0x1002e0788-0x1002e0800) and the
    /// inset is filled with its paper colour — "tablecells" 0xE6EFE7/0x24302A,
    /// "rectangle.on.rectangle" 0xF6E8DD/0x33291F, "chevron.left.forwardslash.
    /// chevron.right" 0xE9E7EA/0x2A292C, anything else 0xF1E8D8/0x2E2820
    /// (light/dark; csel 0x1002e086c, 0x1002e0cf0, 0x1002e0d98, 0x1002e0dc4;
    /// the hex unpacking — >> 16, >> 8 & 0xFF, & 0xFF, each over 255 — is
    /// inlined at 0x1002e0884-0x1002e08b8, see srgb(_:alpha:)). The configured
    /// symbol's CGImage is asked for a proposed rect of its own size
    /// (0x1002e08f0-0x1002e090c); nil answers the paper alone (0x1002e0918 ->
    /// 0x1002e0ae0). scale = min(inset.width * 0.46 / width, inset.height *
    /// 0.46 / height) (0x1002e0930-0x1002e0988) and dest = (midX - scale *
    /// width / 2, midY - scale * height / 2, scale * width, scale * height)
    /// (CGImageGetWidth/Height twice each, 0x1002e09a8-0x1002e0a04). Then
    /// beginTransparencyLayer(nil) (0x1002e0a18), interpolation quality 3 =
    /// .medium (0x1002e0a24), the symbol drawn (0x1002e0a44), blend mode 0x12
    /// = .sourceOut (0x1002e0a50) and dest filled with the kind's tint at
    /// alpha 0.9 — "tablecells" 0xA9D3B5/0x3E6B4E, "rectangle.on.rectangle"
    /// 0xE8BE97/0x8A5A33, chevron… 0xC9C4CF/0x4A4650, else 0xE2B47A/0x8E561F
    /// (0x1002e0a54-0x1002e0acc) — endTransparencyLayer (0x1002e0ad4).
    ///
    /// Without a glyph (or a symbol that will not configure; 0x1002e0afc):
    /// image.size proposes the rect (0x1002e0b00) and
    /// image.cgImage(forProposedRect:context:hints:) nil answers the paper
    /// (0x1002e0b28); scale = min(inset.width / width, inset.height / height)
    /// (0x1002e0b40-0x1002e0b84), w and h = scale times the pixel size
    /// (0x1002e0b8c-0x1002e0ba4), quality .medium (0x1002e0bb0), drawn at
    /// (midX - w / 2, midY - h / 2) (0x1002e0bc4-0x1002e0c08). The answer is
    /// CGBitmapContextCreateImage (0x1002e0ae4, 0x1002e0c18).
    static func bake(_ image: NSImage, dark: Bool, glyph: String?, glyphExtension: String?, pixels: Int) -> CGImage? {
        let p = Double(pixels)
        let margin = p * 0.14
        let side = Int(p + margin * 2)
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let radius = p * 0.2
        context.setShadow(offset: CGSize(width: 0, height: -p * 0.05), blur: p * 0.09, color: CGColor(gray: 0, alpha: 0))
        context.setFillColor(CGColor(srgbRed: dark ? 0.149 : 0.984, green: dark ? 0.137 : 0.976,
                                      blue: dark ? 0.12 : 0.957, alpha: 1))
        let paper = CGRect(x: margin, y: margin, width: p, height: p)
        context.addPath(CGPath(roundedRect: paper, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.fillPath(using: .winding)
        context.setShadow(offset: .zero, blur: 0)
        let inset = paper.insetBy(dx: p * 0.07, dy: p * 0.07)
        context.addPath(CGPath(roundedRect: inset, cornerWidth: radius * 0.7, cornerHeight: radius * 0.7, transform: nil))
        context.clip(using: .winding)
        if let glyph,
           let symbol = NSImage(systemSymbolName: glyph, accessibilityDescription: nil),
           let configured = symbol.withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: p * 0.34, weight: .medium)) {
            let kind = Thumbnails.glyph(for: URL(fileURLWithPath: "x." + (glyphExtension ?? "txt")))
            let (paperHex, tintHex): (UInt32, UInt32) = switch kind {
            case "tablecells": (dark ? 0x24302A : 0xE6EFE7, dark ? 0x3E6B4E : 0xA9D3B5)
            case "rectangle.on.rectangle": (dark ? 0x33291F : 0xF6E8DD, dark ? 0x8A5A33 : 0xE8BE97)
            case "chevron.left.forwardslash.chevron.right": (dark ? 0x2A292C : 0xE9E7EA, dark ? 0x4A4650 : 0xC9C4CF)
            default: (dark ? 0x2E2820 : 0xF1E8D8, dark ? 0x8E561F : 0xE2B47A)
            }
            context.setFillColor(Thumbnails.srgb(paperHex))
            context.fill(inset)
            var proposed = CGRect(x: 0, y: 0, width: configured.size.width, height: configured.size.height)
            if let cg = configured.cgImage(forProposedRect: &proposed, context: nil, hints: nil) {
                let scale = min(inset.width * 0.46 / Double(cg.width), inset.height * 0.46 / Double(cg.height))
                let dest = CGRect(x: inset.midX - scale * Double(cg.width) / 2,
                                  y: inset.midY - scale * Double(cg.height) / 2,
                                  width: scale * Double(cg.width),
                                  height: scale * Double(cg.height))
                context.beginTransparencyLayer(auxiliaryInfo: nil)
                context.interpolationQuality = .medium
                context.draw(cg, in: dest, byTiling: false)
                context.setBlendMode(.sourceOut)
                context.setFillColor(Thumbnails.srgb(tintHex, alpha: 0.9))
                context.fill(dest)
                context.endTransparencyLayer()
            }
            return context.makeImage()
        }
        var proposed = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
        guard let cg = image.cgImage(forProposedRect: &proposed, context: nil, hints: nil) else {
            return context.makeImage()
        }
        let scale = min(inset.width / Double(cg.width), inset.height / Double(cg.height))
        let w = scale * Double(cg.width)
        let h = scale * Double(cg.height)
        context.interpolationQuality = .medium
        context.draw(cg, in: CGRect(x: inset.midX - w / 2, y: inset.midY - h / 2, width: w, height: h), byTiling: false)
        return context.makeImage()
    }

    /// A packed 0xRRGGBB as a CoreGraphics colour (inlined into bake at
    /// 0x1002e0884-0x1002e08b8 and 0x1002e0a5c-0x1002e0a98: lsr 16, ubfx 8, 8,
    /// and 0xFF, each converted and divided by 255.0 — no mask on the top
    /// byte — then CGColorCreateSRGB).
    private static func srgb(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(hex >> 16) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: alpha)
    }
}

/// A file's rounded icon tile.
/// Evidence: FileTile fields — url: URL, size: CGFloat, @State thumbnail:
/// NSImage? (LazyState storage), @State plain: Bool (field metadata; the
/// debug map puts the type in Tidy/Studio.swift).
struct FileTile: View {
    let url: URL
    var size: CGFloat
    @State private var thumbnail: NSImage?
    @State private var plain = false

    /// Evidence (init(url:size:) 0x1002d3b98, 788 B): after the memberwise
    /// defaults, `_thumbnail = State(initialValue: Thumbnails.shared.cached(url))`
    /// (lock -> cached closure 0x1002d3de8 -> unlock, then
    /// State.init(initialValue:) 0x1002dc2b8 at 0x1002d3e20) and
    /// `_plain = State(initialValue: Thumbnails.shared.isPlain(url))`
    /// (lock -> isPlain closure 0x1002db348 at 0x1002d3e3c -> unlock).
    init(url: URL, size: CGFloat) {
        self.url = url
        self.size = size
        _thumbnail = State(initialValue: Thumbnails.shared.cached(url))
        _plain = State(initialValue: Thumbnails.shared.isPlain(url))
    }

    /// Evidence (body.getter 0x1002dc514, 3 376 B; MainActor check at
    /// Tidy/Studio.swift:653): corner radius min(max(size * 0.2, 4), 12)
    /// (fmul 0x3fc999999999999a, fmaxnm 4, fminnm 12; 0x1002dc558-0x1002dc57c)
    /// on a .continuous RoundedRectangle (0x1002dc628) filled with
    /// Studio.canvasBottom when `plain` (0x1002dc804), else by
    /// Thumbnails.glyph(for: url): "tablecells" -> Color(light: 0x24302A,
    /// dark: 0xE6EFE7) (0x1002dc700-0x1002dc774), "rectangle.on.rectangle" ->
    /// Color(light: 0x33291F, dark: 0xF6E8DD) (0x1002dd0f8/0x1002dd148),
    /// "chevron.left.forwardslash.chevron.right" -> Color(light: 0x2A292C,
    /// dark: 0xE9E7EA) (0x1002dd15c/0x1002dd1b8), otherwise Color(light:
    /// 0x2E2820, dark: 0xF1E8D8) (0x1002dda30/0x1002dda8c) — each through
    /// NSColor.colorWithName:dynamicProvider: (Color.init(light:dark:)).
    /// .overlay { … } (closure #1 0x1002dd244): `plain` -> Image(systemName:
    /// glyph).font(.system(size: max(size * 0.42, 9), weight: .medium))
    /// (0x1002dd458-0x1002dd4b4, 0x3fdae147ae147ae1 = 0.42)
    /// .foregroundStyle(tint.opacity(0.8)) — tint by glyph: "tablecells"
    /// Color(light: 0xA9D3B5, dark: 0x3E6B4E), "rectangle.on.rectangle"
    /// Color(light: 0xE8BE97, dark: 0x8A5A33), "chevron…" Color(light:
    /// 0xC9C4CF, dark: 0x4A4650), else Color(light: 0xE2B47A, dark: 0x8E561F)
    /// — .transition(.opacity); else a thumbnail -> Image(nsImage:).resizable
    /// (capInsets: .zero, resizingMode: .stretch).interpolation(.high)
    /// .transition(.opacity) (0x1002dd704-0x1002dd7f4); else Image(nsImage:
    /// FileIcon.for(url)).resizable(...).padding(size * 0.12)
    /// (EdgeInsets(_all:) 0x3fbeb851eb851eb8, 0x1002dd848-0x1002dd8d4).
    /// .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    /// (0x1002dc95c), .overlay(RoundedRectangle(cornerRadius: radius,
    /// style: .continuous).strokeBorder(Studio.cardBorder, lineWidth: 0.75))
    /// (StrokeStyle(lineWidth: 0.75) at [x29-0xc0] 0x1002dca08; the _Inset
    /// stores lineWidth × 0.5 = the strokeBorder inset, 0x1002dca5c — the
    /// same codegen as StudioCard.body 0x1002d89ac), .frame(width: size,
    /// height: size) (0x1002dcb80),
    /// .animation(.easeOut(duration: 0.2), value: thumbnail == nil)
    /// (0x1002dcbc0-0x1002dcc1c), .task(id: url, priority: .userInitiated)
    /// (Tidy/Studio.swift:678; closure #2 0x1002dda9c + resumes).
    var body: some View {
        let radius = min(max(size * 0.2, 4), 12)
        let fill: Color
        if plain {
            fill = Studio.canvasBottom
        } else {
            switch Thumbnails.glyph(for: url) {
            case "tablecells": fill = Color(light: 0x24302A, dark: 0xE6EFE7)
            case "rectangle.on.rectangle": fill = Color(light: 0x33291F, dark: 0xF6E8DD)
            case "chevron.left.forwardslash.chevron.right": fill = Color(light: 0x2A292C, dark: 0xE9E7EA)
            default: fill = Color(light: 0x2E2820, dark: 0xF1E8D8)
            }
        }
        return RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(fill)
            .overlay {
                if plain {
                    let glyph = Thumbnails.glyph(for: url)
                    let tint: Color = switch glyph {
                    case "tablecells": Color(light: 0xA9D3B5, dark: 0x3E6B4E)
                    case "rectangle.on.rectangle": Color(light: 0xE8BE97, dark: 0x8A5A33)
                    case "chevron.left.forwardslash.chevron.right": Color(light: 0xC9C4CF, dark: 0x4A4650)
                    default: Color(light: 0xE2B47A, dark: 0x8E561F)
                    }
                    Image(systemName: glyph)
                        .font(.system(size: max(size * 0.42, 9), weight: .medium))
                        .foregroundStyle(tint.opacity(0.8))
                        .transition(.opacity)
                } else if let thumbnail {
                    Image(nsImage: thumbnail)
                        .resizable()
                        .interpolation(.high)
                        .transition(.opacity)
                } else {
                    Image(nsImage: FileIcon.for(url))
                        .resizable()
                        .padding(size * 0.12)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Studio.cardBorder, lineWidth: 0.75))
            .frame(width: size, height: size)
            .animation(.easeOut(duration: 0.2), value: thumbnail == nil)
            .task(id: url, priority: .userInitiated) {
                // Evidence (closure #2 0x1002dda9c + resumes 0x1002ddb08 /
                // 0x1002ddd5c / 0x1002ddda8): Thumbnails.shared.cached(url)
                // under the lock (0x1002ddb54-0x1002ddb74); a hit is stored
                // only when it is not the very same object
                // (`thumbnail !== cached`, 0x1002ddbec-0x1002ddc10); a miss
                // awaits thumbnail(for:) (0x1002ddd40) and stores the answer
                // (0x1002dde14). Either way `plain` is toggled when it
                // differs from Thumbnails.shared.isPlain(url) (0x1002ddc74-
                // 0x1002ddcc8, 0x1002dde78-0x1002ddeec).
                if let cached = Thumbnails.shared.cached(url) {
                    if thumbnail !== cached { thumbnail = cached }
                } else {
                    thumbnail = await Thumbnails.shared.thumbnail(for: url)
                }
                if plain != Thumbnails.shared.isPlain(url) { plain.toggle() }
            }
    }
}



// ---------------------------------------------------------------------------
// The two shared card modifiers the original paints everything onto.
// Evidence: (extension in Tidy):SwiftUI.View.studioCard(radius:highlighted:)
// used by Browser/CommandBar/InsightsView/MainView/SpendingView/Updates/
// TidyCore-MeaningSearch .o files; (extension in Tidy):SwiftUI.View
// .dashCard(padding:) used by Browser/CommandBar/InsightsView/Sounds/
// SpendingView/TidyCore-Insights. Both are View extensions (not wrapper
// structs) — every call site mangles as 0C0PAAE10studioCard.../8dashCard...
// with an opaque .0, so the original writes `.studioCard(radius:highlighted:)`
// / `.dashCard(padding:)` directly after content.
// ---------------------------------------------------------------------------

extension View {
    // studioCard(radius:highlighted:) lives above next to the StudioCard
    // modifier (session 32): it adds NO padding — every original call site
    // pads first (padding → frame → StudioCard in the mangles).

    /// A softer card for dashboards: less padding, no highlight, flat rim.
    /// (extension in SwiftUI):View.dashCard(padding:) 0x1001efd08 — the
    /// padding is the parameter, then StudioCard(radius: 16, highlighted:
    /// false) (the 16.0 at 0x1001efd08/0x1001f08f0).
    func dashCard(padding: CGFloat) -> some View {
        self.padding(padding)
            .studioCard(radius: 16)
    }
}


// MARK: - localized strings (the Tidy String extension + its cache)
// Evidence: (extension in Tidy).String.localized.getter (0x1002d3858) —
// locks an NSLock (_objc_msgSend$lock 0x1005fd180), probes a
// [String: String] (_RawDictionaryStorage.find 0x1000698e8) and fills it
// from the bundle. The cache is Tidy.LocalizedCache (same file-private
// EDF41DD3 pool): static lock: NSLock, static found: [String: String].

/// A memo of the strings the bundle has already resolved.
private enum LocalizedCache {
    static let lock = NSLock()
    static var found: [String: String] = [:]
}

extension String {
    /// The string as this app's language says it — the English text itself
    /// is the key, exactly as the strings files are written.
    var localized: String {
        LocalizedCache.lock.lock()
        defer { LocalizedCache.lock.unlock() }
        if let cached = LocalizedCache.found[self] { return cached }
        let result = Bundle.main.localizedString(forKey: self, value: self, table: nil)
        LocalizedCache.found[self] = result
        return result
    }
}
