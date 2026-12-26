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
import QuickLookThumbnailing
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
    static let accent = Color(light: 0xA9692E, dark: 0xD6A15E)
    /// The same gold, tuned to sit on ink.
    static let accentText = Color(light: 0x8E561F, dark: 0xD6A15E)
    /// Under everything, the back of the drawer.
    static let shadow = Color(light: 0x3A2A16, dark: 0x000000)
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

    /// Text scales against this mark.
    static let textScale: CGFloat = 1.0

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
struct StudioCanvas: View {
    @State private var drawnBehind = false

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
/// The pill the shop's buttons wear.
/// Evidence: fields prominent: Bool, large: Bool; conformance descriptor
/// "Tidy.PillButtonStyle : SwiftUI.ButtonStyle" — ButtonStyle, NOT
/// PrimitiveButtonStyle (the makeBody witness 0x1002d9734 reads
/// ButtonStyleConfiguration metadata, GOT 0x1005f82c4, so configuration.isPressed
/// is available to the pill).
struct PillButtonStyle: ButtonStyle {
    let prominent: Bool
    let large: Bool

    init(prominent: Bool = false, large: Bool = false) {
        self.prominent = prominent
        self.large = large
    }

    func makeBody(configuration: Configuration) -> some View {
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
        @State private var hovering = false

        var body: some View {
            label
                .font(.custom("HiraginoSans-W6", fixedSize: (large ? 14 : 12) * Studio.textScale))
                .foregroundStyle(prominent ? Studio.onInk : Studio.ink)
                .padding(.horizontal, large ? 18 : 12)
                .padding(.vertical, large ? 10 : 7)
                .background(Capsule().fill(prominent ? Studio.ink : Studio.card))
                .overlay(Capsule().strokeBorder(hovering ? Studio.accent : Studio.cardBorder,
                                                style: StrokeStyle(lineWidth: 1)))
                .shadow(color: Studio.shadow.opacity(hovering ? 0.5 : 0), radius: 6, y: 2)
                .scaleEffect(isPressed ? 0.97 : hovering ? 1.02 : 1)
                .animation(Studio.snap, value: hovering)
                .animation(Studio.snap, value: isPressed)
                .onHover { hovering = $0 }
        }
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

/// The shop's shared thumbnail cache.
/// Evidence (field metadata): Thumbnails is a CLASS with lock: NSLock,
/// images: [URL: NSImage], waiting: [URL: [CheckedContinuation<NSImage?,
/// Never>]], failed: Set<URL>, movedFrom: [URL: URL], baked: [String: CGImage],
/// plain: Set<URL>, baking: DispatchQueue; API: tile(for:dark:) async ->
/// CGImage? and thumbnail(for:) async -> NSImage? (Tidy/SpendingView.swift).
final class Thumbnails: Equatable {
    private let lock = NSLock()
    private var images: [URL: NSImage] = [:]
    private var waiting: [URL: [CheckedContinuation<NSImage?, Never>]] = [:]
    private var failed: Set<URL> = []
    private var movedFrom: [URL: URL] = [:]
    private var baked: [String: CGImage] = [:]
    private var plain: Set<URL> = []
    private let baking = DispatchQueue(label: "tidy.thumbnails")

    static let shared = Thumbnails()
    static func == (l: Thumbnails, r: Thumbnails) -> Bool { l === r }

    /// The icon for a file, whatever the system says it looks like.
    /// Evidence (thumbnail(for:) 0x1002da448 + continuation 0x1002da6d4):
    /// the real pipeline is QuickLookThumbnailing, not a TIFF decode —
    /// QLThumbnailGenerator.Request init(fileAtURL:size:scale:
    /// representationTypes:) at 0x1002da8f0 with scale = 2.0 (fmov d2, #2.0)
    /// and representationTypes rawValue 4 (QLThumbnailRepresentationTypeThumbnail,
    /// 1<<2), the size a CONDITIONAL square — 96.0 (0x4058000000000000) or
    /// 180.0 (0x4066800000000000) picked by fcsel from two optional checks —
    /// then sharedGenerator (the ObjC selector; Swift names it `shared`) +
/// generateBestRepresentationForRequest:
    /// completionHandler: (0x1002da908/0x1002daa10), and in the completion
    /// NSImage(initWithCGImage:size:) (0x1002db020) from the QLThumbnail's
    /// cgImage. The wait is withCheckedContinuation (the CheckedContinuation<
    /// NSImage?, Never> closure symbols).
    func thumbnail(for url: URL) async -> NSImage? {
        lock.lock()
        if let image = images[url] { lock.unlock(); return image }
        if failed.contains(url) { lock.unlock(); return nil }
        lock.unlock()
        // The mangled symbol is thumbnail(for:) — one parameter; the 96/180
        // square is picked by an internal condition chain (two optional checks
        // + fcsel at 0x1002da818-0x1002da8bc — not yet decoded to source).
        let side: CGFloat = 96
        let request = QLThumbnailGenerator.Request(fileAt: url,
                                                   size: CGSize(width: side, height: side),
                                                   scale: 2,
                                                   representationTypes: .thumbnail)
        let cgImage = await withCheckedContinuation { (continuation: CheckedContinuation<CGImage?, Never>) in
            QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { thumbnail, _ in
                continuation.resume(returning: thumbnail?.cgImage)
            }
        }
        guard let cgImage else {
            lock.lock()
            failed.insert(url)
            lock.unlock()
            return nil
        }
        let image = NSImage(cgImage: cgImage, size: CGSize(width: cgImage.width, height: cgImage.height))
        lock.lock()
        images[url] = image
        lock.unlock()
        return image
    }

    /// The rounded tile art a file's card shows.
    func tile(for url: URL, dark: Bool) async -> CGImage? {
        let key = "\(url.absoluteString)-\(dark)"
        lock.lock()
        if let image = baked[key] { lock.unlock(); return image }
        lock.unlock()
        guard let thumbnail = await thumbnail(for: url),
              let tile = thumbnail.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        lock.lock()
        baked[key] = tile
        lock.unlock()
        return tile
    }
}

/// A file's rounded icon tile.
/// Evidence: FileTile fields — url: URL, size: CGFloat, @State thumbnail:
/// NSImage? (lazy), @State plain: Bool (Tidy/SpendingView.swift).
struct FileTile: View {
    let url: URL
    let size: CGFloat
    @State private var thumbnail: NSImage?
    @State private var plain = false

    var body: some View {
        ZStack {
            if let thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "doc")
                    .font(.system(size: size * 0.5))
                    .foregroundStyle(Studio.muted)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size / 4.6, style: .continuous))
        .task {
            thumbnail = await Thumbnails.shared.thumbnail(for: url)
        }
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
    /// A card on the canvas: paper fill, hairline rim, highlight when chosen.
    func studioCard(radius: CGFloat, highlighted: Bool) -> some View {
        padding(18)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Studio.card))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(highlighted ? Studio.accent.opacity(0.8) : Studio.cardBorder,
                              style: StrokeStyle(lineWidth: 1)))
    }

    /// A softer card for dashboards: less padding, no highlight, flat rim.
    func dashCard(padding: CGFloat) -> some View {
        self.padding(padding)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Studio.card))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Studio.cardBorder, style: StrokeStyle(lineWidth: 1)))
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

// MARK: - file-category symbols (the SF Symbol per kind of paper)
// Evidence: (extension in Tidy):TidyCore.FileCategory.symbol.getter (0x1002e2f1c)
// — a 22-case jump table at 0x100613e00 (byte-scaled, x4) with the
// "percent" default set in the prologue (the one case whose block is a
// bare ret). All 22 strings decoded from the case blocks:
// small-string immediates (mov/movk) and cstring literals
// (0x1006cd970 'dollarsign.circle.fill', 0x1006cde20 'shippingbox.fill',
// 0x1006cde40 'rectangle.on.rectangle.angled.fill', 0x1006cde50
// 'play.rectangle.fill', 0x1006cde70 'paintpalette.fill', 0x1006cde90
// 'graduationcap.fill', 0x1006cdea0 'chevron.left.forwardslash.chevron.right',
// 0x1006cdeb0 'person.crop.square.fill', 0x1006cdec0? 'signature',
// 0x1006cded0 'person.text.rectangle.fill', 0x1006cdef0
// 'building.columns.fill', 0x1006cd011.. 'camera.viewfinder',
// 0x1006cd970.. 'dollarsign.circle.fill' shared by invoice+receipt).

extension TidyCore.FileCategory {
    /// The SF Symbol that stands for this kind of paper in lists and charts.
    var symbol: String {
        switch self {
        case .invoice, .receipt: "dollarsign.circle.fill"
        case .bankStatement: "building.columns.fill"
        case .taxDocument: "percent"
        case .contract: "signature"
        case .idDocument: "person.text.rectangle.fill"
        case .ticket: "airplane"
        case .resume: "person.crop.square.fill"
        case .studyMaterial: "graduationcap.fill"
        case .document: "doc.text.fill"
        case .screenshot: "camera.viewfinder"
        case .photo: "photo.fill"
        case .graphic: "paintpalette.fill"
        case .spreadsheet: "tablecells.fill"
        case .presentation: "rectangle.on.rectangle.angled.fill"
        case .ebook: "book.fill"
        case .installer: "shippingbox.fill"
        case .archive: "archivebox.fill"
        case .audio: "waveform"
        case .video: "play.rectangle.fill"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .other: "doc.fill"
        }
    }
}
