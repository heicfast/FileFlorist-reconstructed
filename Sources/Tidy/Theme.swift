// Tidy/Theme.swift — the colour scheme face of the app
// Evidence: the debug map puts these declarations in Tidy/Theme.o, in this
// emission order: Motion (metadata 0x1002e2cf0), Appearance (0x1002e2e5c),
// the EnvironmentValues getters quietNumbers/animationsOff/quickAnimations
// (0x1002e2ea0 / 0x1002e2eb4 / 0x1002e2ec8), FileCategory.symbol
// (0x1002e2f1c), GlyphReveal (draw 0x1002e36ac, witnesses 0x1002e4238+),
// RevealText (closures 0x1002e42bc+, body 0x1002e44fc), FolderChip
// (0x1002e4648) and FileIcon (one-time initialisers 0x1002e4fbc /
// 0x1002e4fd0, for(_:) 0x1002e5128). The file-private discriminator
// _7284AA88EA89509FDD8611C695AA8174 is this unit's: RevealText's progress
// state, the three environment keys and FileIcon's statics all carry it.
import AppKit
import SwiftUI
import TidyCore
import UniformTypeIdentifiers

// ---------------------------------------------------------------------------
// Motion and look switches that flow through the environment.
// ---------------------------------------------------------------------------

enum Motion: String, CaseIterable {
    case full
    case quick
    case off
}

enum Appearance: String, CaseIterable {
    case system
    case light
    case dark
}

extension EnvironmentValues {
    /// Numbers without counting-up theatrics.
    @Entry var quietNumbers = false
    /// Petals and koi hold still — the user asked for calm.
    @Entry var animationsOff = false
    /// A middle gear: quick fades, no long flights.
    @Entry var quickAnimations = false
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

/// The text renderer behind RevealText.
/// Evidence: GlyphReveal.draw(layout:in:) 0x1002e36ac (2 956 B) — with
/// `progress >= 1` (fcmp at 0x1002e3a08) every line is drawn plain
/// (`GraphicsContext.draw(Text.Layout.Line, options: [])`, 0x1002e3d80);
/// otherwise the layout's lines and runs are walked (the Collection witnesses
/// `Text.LayoutVSlAAMc`, `LineVSlAAMc`, `RunVSlAAMc`) into one array of run
/// slices (`_ArrayBuffer._consumeAndCreateNew<RunSlice>`, 0x1002e4208/0x1002e4228), enumerated
/// ((offset: Int, element: RunSlice) 0x1002e36c6) and each one drawn through
/// a copy of the context (0x1002e3ba4) with, for slice i of n,
/// `t = min(1, max(0, (progress - 0.6 * Double(i) / n) / 0.35))` (0xbfe4cccccccccccd
/// = -0.6 at 0x1002e3b1c, 0x3fd6666666666666 = 0.35 at 0x1002e3b28, the
/// clamps 0x1002e3b94-0x1002e3ba0), `opacity = t` (0x1002e3bbc), the blur
/// `Filter.blur(radius: (1 - t) * 4, options: [])` (fmul with 4.0 at
/// 0x1002e3bc4, 0x1002e3be0) and `translateBy(x: 0, y: (1 - t) * 4)`
/// (0x1002e3c18), then `draw(slice, options: [])` (0x1002e3c3c). It is
/// Animatable (the animatableData witnesses at 0x1002e4280+).
struct GlyphReveal: TextRenderer, Animatable {
    var progress: Double

    init(progress: Double) {
        self.progress = progress
    }

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        if progress >= 1 {
            for line in layout {
                context.draw(line, options: Text.Layout.DrawingOptions())
            }
            return
        }
        let slices = layout.flatMap { $0.flatMap { $0 } }
        let count = Double(slices.count)
        guard count > 0 else { return }
        for (index, slice) in slices.enumerated() {
            let t = min(1, max(0, (progress - 0.6 * Double(index) / count) / 0.35))
            var layer = context
            layer.opacity = t
            let slip = (1 - t) * 4
            layer.addFilter(.blur(radius: slip, options: GraphicsContext.BlurOptions()), options: GraphicsContext.FilterOptions())
            layer.translateBy(x: 0, y: slip)
            layer.draw(slice, options: Text.Layout.DrawingOptions())
        }
    }
}

/// A name that writes itself in: the glyphs fade, sharpen and rise one
/// after another from the left.
/// Evidence (Tidy/Theme.swift ~L140-150): body 0x1002e44fc = `Text(text).
/// textRenderer(GlyphReveal(progress:))` (ModifiedContent<Text,
/// _TextRendererViewModifier<GlyphReveal>>) + an onAppear closure (#1 0x1002e4344,
/// MainActor) that runs `withAnimation(.easeOut(duration: 0.85).delay(delay))
/// { progress = 1 }` (0x3feccccccccccccd at 0x1002e43b4, `Animation.delay`
/// 0x1002e43d0, `LazyState.wrappedValue.setter` in the inner closure
/// 0x1002e442c storing 1.0 at 0x1002e44b0); `progress` starts at 0 (the
/// LazyState initial value closure 0x1002e42bc). Used by IslandContent (the
/// new name, delay 0.1) and StageLabel (a Grid row's Text.renderer).
struct RevealText: View, Equatable {
    let text: String
    var delay: Double
    @State private var progress = 0.0

    init(text: String, delay: Double) {
        self.text = text
        self.delay = delay
    }

    static func == (lhs: RevealText, rhs: RevealText) -> Bool {
        lhs.text == rhs.text && lhs.delay == rhs.delay
    }

    var body: some View {
        Text(text)
            .textRenderer(GlyphReveal(progress: progress))
            .onAppear {
                withAnimation(.easeOut(duration: 0.85).delay(delay)) {
                    progress = 1
                }
            }
    }
}

/// The small capsule naming the folder a proposal moves into.
/// Evidence: fieldmd FolderChip { let name: String; let category: FileCategory }
/// (ReviewSheet's row builds it as `FolderChip?` from proposal.destinationFolder's
/// last path component and the proposal's category — closure 0x10014ab28,
/// 0x10014b24c-0x10014b374; a nil destination or a non-move gives nil). Body
/// 0x1002e4648 (Tidy/Theme): HStack(alignment: .center, spacing: 5) { Image(
/// systemName: "folder.fill").foregroundStyle(Studio.accentText); Text(name).foregroundStyle(
/// Studio.ink) }.font(.system(size: textScale * 11.5, weight: .semibold)).padding(.horizontal,
/// 9).frame(height: 22, alignment: .center).background(Capsule().fill(Studio.card)).overlay(
/// Capsule().strokeBorder(Studio.cardBorder, lineWidth: 1)) — StrokeStyle(lineWidth 1,
/// miterLimit 10) at 0x1002e4bb0, the circular/continuous corner comparison at
/// 0x1002e4c0c. The category is carried but not drawn.
struct FolderChip: View {
    let name: String
    let category: FileCategory

    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            Image(systemName: "folder.fill")
                .foregroundStyle(Studio.accentText)
            Text(name)
                .foregroundStyle(Studio.ink)
        }
        .font(.system(size: Studio.textScale * 11.5, weight: .semibold))
        .padding(.horizontal, 9)
        .frame(height: 22, alignment: .center)
        .background(Capsule().fill(Studio.card))
        .overlay(Capsule().strokeBorder(Studio.cardBorder, lineWidth: 1))
    }
}

// ---------------------------------------------------------------------------
// The system's own icon for a file kind, memoised by extension.
// Evidence: static Tidy.FileIcon.for(_:) (the Arg[1]-dead specialisation
// 0x1002e5128, 860 B) with the file-private statics (lock in _7284AA88…)
// : NSLock and (icons in _7284AA88…) : [String: NSImage]: the key is
// url.pathExtension.lowercased() (0x1002e51c0-0x1002e51c8); lock ->
// icons[key] (0x1002e51f8-0x1002e5268) -> a hit is returned (0x1002e5428);
// a miss asks NSWorkspace.shared.icon(for:) (the SDK's name for
// iconForContentType:, 0x1002e5310) for UTType(filenameExtension:
// conformingTo: .data) (0x1002e5290-0x1002e5304) or for UTType.data when
// the type is nil (0x1002e5334-0x1002e5364), stores it under the lock
// (0x1002e539c-0x1002e5424) and returns it. FileTile's placeholder
// (0x1002dd848) and Thumbnails.tile(for:dark:) (0x1002d40c0) are its callers.
// ---------------------------------------------------------------------------
enum FileIcon {
    private static let lock = NSLock()
    private static var icons: [String: NSImage] = [:]

    static func `for`(_ url: URL) -> NSImage {
        let key = url.pathExtension.lowercased()
        lock.lock()
        let cached = icons[key]
        lock.unlock()
        if let cached { return cached }
        let type = UTType(filenameExtension: key, conformingTo: .data)
        let icon: NSImage
        if let type {
            icon = NSWorkspace.shared.icon(for: type)
        } else {
            icon = NSWorkspace.shared.icon(for: UTType.data)
        }
        lock.lock()
        icons[key] = icon
        lock.unlock()
        return icon
    }
}
