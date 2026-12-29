import SwiftUI
import PDFKit
import AVKit
import AVFoundation
import Quartz
import NaturalLanguage
import TidyCore

// Tidy/Viewer.swift — the overlay that shows one file, and what it says.
//
// Evidence base:
//   • fieldmd (FF_FIELDS.json): FileView {url, at: Double?}; PhotoView {url,
//     @LazyState __image: CGImage?}; PDFPages {url}; QuickLookView {url};
//     Previewing {url, among: [URL], at: Double?}; private PlayerView {url,
//     at: Double?}; InsightPanel {url, @Environment _model, @LazyState
//     __text: String, __points: [String]?, __reading: Bool, __written:
//     NLLanguage?, __translating: Bool, __translated: String?,
//     __translationProblem: String?}; DetailsCard {url, @Environment _model,
//     @LazyState __details: KeyDetails?, @LazyState __reminded: String?};
//     RecordingCard {url, @LazyState __outline: RecordingOutline?,
//     @LazyState __listening: Bool}.
//   • demangled closure tree of FileView.body:
//     Group { if photo { PhotoView } else { PlayerView } }
//     else { if pdf { PDFPages } else { QuickLookView } }
//     .frame(maxWidth: .infinity, maxHeight: .infinity)  (_FlexFrameLayout
//     witness — the Group carries the flex frame).
//   • PhotoView.body = if let image { Image(decorative:).aspectRatio(nil,
//     .fit).transition(.opacity) } else { DottedRing(dots:?, size:?, spinning:
//     true).transition(.opacity) } — mangled closure
//     transition(OpacityTransition) aspectRatio(contentMode: .fit) over
//     Image/decorative vs DottedRing; the image-load closure (#2 async)
//     writes the CGImage through CGImageSourceCreateWithData (0x1003244c4
//     family) then NSImage rep.
//   • PlayerView.makeNSView (0x10032c864): AVPlayerView() →
//     setControlsStyle:(.minimal? 0) → setShowsFullScreenToggleButton:YES →
//     AVPlayer(url:) → setPlayer: → seekToTime:toleranceBefore:toleranceAfter:
//     (the `at` Double seeks; tolerances read two constant pairs at
//     0x100753b0/b8 = 1/60 scale). updateNSView: player.pause() on
//     disappearance path (0x10032cde4-cdf4).
//   • PDFPages.makeNSView (0x100324b48): PDFView() → setAutoScales:YES →
//     setDisplayMode:(.singlePage? 1) → setBackgroundColor:.clear →
//     PDFDocument(url:) → setDocument: → documentURL round-trip in
//     updateNSView.
//   • QuickLookView.makeNSView (0x100325128): QLPreviewView initWithFrame:
//     style:.normal → setAutostarts:YES → setShouldCloseWithWindow:YES →
//     setPreviewItem:(url as QLPreviewItem) ; updateNSView re-sets the
//     previewItem; close on dismantle.
//   • ViewerOverlay body (demangled tree): ZStack {
//     veil Rectangle.fill(Material).overlay(Color).ignoresSafeArea
//       .onTapGesture(1).accessibilityHidden
//     card VStack{...}.padding(24)
//     .background(RoundedRectangle.fill(Color).shadow) .overlay
//     (StrokeBorderShapeView RoundedRectangle Color) .padding .frame(flex)
//     .scaleEffect .opacity
//     HStack { FileView(url).id(url).transition.transition
//       .clipShape(RoundedRectangle).padding; if insight {
//       InsightPanel.frame.padding.transition } } }
//   • InsightPanel body (closure #1 → frame(minWidth:idealWidth:maxWidth:…):
//     ScrollView { VStack {
//       CapsLabel("Sum up and translate"),
//       if reading { HStack { DottedRing; Text(?) } }
//       else if points { ForEach(points as [String]) { HStack {
//       Circle().fill(Color).frame(offset).offset; Text(point).fixedSize } } }
//       else Text(verbatim),
//       DetailsCard,
//       RecordingCard?,
//       (Divider; VStack{ CapsLabel + translated/Translating… + button })?,
//       footer Text } .padding .frame }
//   • RecordingCard body: TupleView<(CapsLabel, ConditionalContent<
//     HStack<(DottedRing, Text)>  — the Listening… row
//     | ForEach<[Chapter], Double, help{Button(frame(fixedSize))}>>,
//     Text)> + DetailsCard + Optional<RecordingCard> + Divider + translated
//     VStack + footer — the full tree in the InsightPanel witness above.
//   • strings (cstrings + Localizable tables): "Sum Up", "Sum up and
//     translate", "Listening…", "Copy Transcript", "Read on this Mac.
//     Nothing is uploaded.", "There are no words in this file to sum up.",
//     "File Florist couldn't sum this one up.", "No speech this Mac can read
//     in this recording. Transcripts need Apple's speech model, which comes
//     with Dictation.", "Remind Me", "Key details", counter tail
//     " · ← → to move through them", "Close (Space or Esc)".
//   • FileView URL id + TransitionTraitKey: IDView<FileView, URL> + clip
//     RoundedRectangle + padding — the clip+id chain decoded in session 22.
// MARK: - ViewerOverlay

struct ViewerOverlay: View {
    @Environment(AppModel.self) private var _model
    let shown: Previewing
    @State private var appeared = false
    @State private var insight = false

    init(shown: Previewing) {
        self.shown = shown
    }

    // Evidence (file hash 912E27E06042CFB19FFDF5B958CBC6D3, owner Tidy/Viewer):
    // body closure #3 = TupleView<(veil.onTapGesture(1).accessibility, veil.opacity)>;
    // closure #2 = TupleView<(header, HStack(padding, transition?) — close)>;
    // header = VStack(contentTransition ×2) + Spacer + (help,help)? + help +
    //          buttonStyle ×2 + help, with 4 keyboardShortcuts (←/→/space/esc);
    // closures #6/#8/#9/#10 @MainActor = prev/next/close actions; #3/#5/#11 = Image
    // icons; #7 = Label<Text, Image>. Counter string "%-26@ %3d of %3d  %3.0f%%"
    // (and the "%5.1f s a file" average variant) formats the position line.
    // Session-22 disassembly of the icon closures:
    //   0x100322bd8 = 'chevron.left' (12) · 0x100322cb0 = 'chevron.right' (13)
    //   0x1003232e8 = 'xmark' (5) · Label closure references cstring 'apple.intelligence'
    //   help texts: "Close (Space or Esc)" @0x1006ceb60,
    //   " · ← → to move through them" @0x1006ceb80 (counter tail),
    //   "What this file says, in three points, and a translation if it's in
    //    another language" @0x1006ceb00 (insight-toggle help).
    var body: some View {
        ZStack {
            Color(Studio.shadowInk)
                .opacity(appeared ? 0.5 : 0)
                .ignoresSafeArea(.all, edges: .all)
                .onTapGesture(count: 1) {
                    _model.previewing = nil
                }
                .accessibilityHidden(true)
            // The card: the file beside its insight. Evidence (the demangled
            // ViewerOverlay body): HStack(padding) { FileView(url)
            // .id(url) .transition(.opacity) .clipShape(RoundedRectangle)
            // .padding; if insight { InsightPanel(url) .frame(…)
            // .padding .transition } } — the shown file on the left, the
            // insight panel on the right when toggled.
            HStack(spacing: 0) {
                FileView(url: shown.url, at: shown.at)
                    .id(shown.url)
                    .transition(.opacity)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(12)
                if insight {
                    InsightPanel(url: shown.url)
                        .frame(minWidth: 240, idealWidth: 260, maxWidth: 320,
                               alignment: .topLeading)
                        .padding(12)
                        .transition(.opacity)
                }
            }
            header
                .padding(24)
                .task(id: shown.url) {
                    appeared = false
                    withAnimation(Studio.gentle) { appeared = true }
                }
        }
    }

    /// The sheet header: names, position, and the stepping controls.
    /// Evidence: header getter — TupleView<(VStack<(contentTransition,
    /// (contentTransition)?)>, Spacer, (help, help)?, help, buttonStyle,
    /// buttonStyle, help)> with the " · ← → to move through them" counter tail;
    /// the insight toggle is a Label with the 'apple.intelligence' symbol
    /// (its help is the three-points text at 0x1006ceb00).
    private var header: some View {
        VStack(spacing: 12) {
            VStack(spacing: 2) {
                Text(shown.url.lastPathComponent)
                    .contentTransition(.numericText())
                if shown.among.count > 1 {
                    Text("\(index + 1) of \(shown.among.count) · ← → to move through them")
                        .contentTransition(.numericText())
                }
            }
            Spacer()
            Button {
                insight.toggle()
            } label: {
                Label("Insight", systemImage: "apple.intelligence")
            }
            .buttonStyle(.plain)
            .help("What this file says, in three points, and a translation if it's in another language")
            HStack {
                Button {
                    step(-1)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.plain)
                .help("Previous file")
                .keyboardShortcut(.leftArrow, modifiers: [])
                .disabled(index <= 0)

                Button {
                    step(1)
                } label: {
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(.plain)
                .help("Next file")
                .keyboardShortcut(.rightArrow, modifiers: [])
                .disabled(index >= shown.among.count - 1)

                Button {
                    _model.previewing = nil
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.plain)
                .help("Close (Space or Esc)")
                .keyboardShortcut(.escape, modifiers: [])
            }
        }
    }

    /// Where the shown file sits in its set.
    private var index: Int {
        shown.among.firstIndex(of: shown.url) ?? 0
    }

    /// One file forward or back. Evidence: the @MainActor closures —
    /// they walk `among` and re-set `_model.previewing`.
    @MainActor
    private func step(_ direction: Int) {
        let next = index + direction
        guard shown.among.indices.contains(next) else { return }
        _model.previewing = Previewing(url: shown.among[next], among: shown.among, at: shown.at)
    }
}

// MARK: - InsightPanel

/// What a file says: three points, key details, a recording's chapters, and a
/// translation when it was written in another language.
/// Evidence: the body tree decoded above; LazyState fields __text/__points/
/// __reading/__written/__translating/__translated/__translationProblem;
/// translate(from:) closure #1 async — NLLanguageRecognizer →
/// LanguageTranslator (the panel shows the translated text or a problem
/// line). Strings from the binary: "Sum up and translate" (CapsLabel),
/// "Listening…", "Copy Transcript", "Read on this Mac. Nothing is uploaded.",
/// "There are no words in this file to sum up.", "File Florist couldn't sum
/// this one up.", "No speech this Mac can read in this recording…".
private struct InsightPanel: View {
    let url: URL
    @Environment(AppModel.self) private var _model
    @State private var __text = ""
    @State private var __points: [String]?
    @State private var __reading = false
    @State private var __written: NLLanguage?
    @State private var __translating = false
    @State private var __translated: String?
    @State private var __translationProblem: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                CapsLabel(text: "Sum up and translate", color: Studio.muted)
                if __reading {
                    HStack(spacing: 8) {
                        DottedRing(dots: 10, size: 22, spinning: true)
                        Text("Listening…")
                    }
                } else if let points = __points, !points.isEmpty {
                    ForEach(points, id: \.self) { point in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(Studio.accent)
                                .frame(width: 5, height: 5)
                                .offset(y: -4)
                            Text(point)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                } else {
                    Text(verbatim: __text)
                        .textSelection(.enabled)
                }
                DetailsCard(url: url)
                if url.pathExtension.lowercased() == "m4a"
                    || url.pathExtension.lowercased() == "mp3"
                    || url.pathExtension.lowercased() == "wav"
                    || url.pathExtension.lowercased() == "aiff" {
                    RecordingCard(url: url)
                }
                if __written != nil {
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        CapsLabel(text: "In your language", color: Studio.muted)
                        if __translating {
                            Text("Translating…")
                                .foregroundStyle(Studio.muted)
                        } else if let problem = __translationProblem {
                            Text(verbatim: problem)
                                .foregroundStyle(Studio.muted)
                        } else if let translated = __translated {
                            Text(verbatim: translated)
                                .textSelection(.enabled)
                        }
                        Button {
                            if let written = __written {
                                translate(from: written)
                            }
                        } label: {
                            Label("Translate Again", systemImage: "character.bubble")
                        }
                        .buttonStyle(PillButtonStyle())
                        .disabled(__translating)
                    }
                }
                Text("Read on this Mac. Nothing is uploaded.")
                    .font(.custom("HiraginoSans-W3", fixedSize: 10 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
            .padding(18)
        }
        .frame(minWidth: 240, idealWidth: 260, maxWidth: 320,
               minHeight: nil, idealHeight: nil, maxHeight: nil,
               alignment: .topLeading)
        .task(id: url) {
            await read()
        }
    }

    /// Read the file and sum it up in three points.
    /// Evidence: closure #2 () async -> () in body.getter — reads the file's
    /// text (ContentReader), calls FileQuestions.summary(of:name:in:) and
    /// fills __points/__text; then NLLanguageRecognizer (the __written
    /// NLLanguage? field) and the translate(from:) closure when it's foreign.
    private func read() async {
        __reading = true
        let text = (try? String(contentsOf: url, encoding: .utf8))
            // CI 52231764957: the real SDK's NSAttributedString(url:options:)
            // is the throwing init WITH documentAttributes (the original calls
            // exactly that — ffmain 38449 init(url:options:documentAttributes:));
            // spell the nil argument and optional-chain the try? result.
            ?? (try? NSAttributedString(url: url, options: [:], documentAttributes: nil))?.string
            ?? ""
        let name = url.lastPathComponent
        __points = await FileQuestions.summary(of: text, name: name)
        __text = __points == nil ? "There are no words in this file to sum up." : text
        __reading = false
        // Recognise the language the file was written in.
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        __written = recognizer.dominantLanguage
        if let written = __written, written != .english {
            translate(from: written)
        }
    }

    /// Translate what the file says into the user's language.
    /// Evidence: Tidy.InsightPanel.translate(from: Locale.Language) -> ()
    /// is SYNC with `closure #1 () async -> ()` inside (ffmain 6166-6167) —
    /// the Task-spawning shape; the button action and read() both call it
    /// without await (CI 52269328446: 'async' call in a function that does
    /// not support concurrency).
    private func translate(from written: NLLanguage) {
        Task {
            __translating = true
            __translationProblem = nil
            let source = Locale.Language(identifier: written.rawValue)
            let target = Locale.Language(identifier: Locale.current.identifier)
            let outcome = await Translator.translate(__text, from: source, to: target)
            switch outcome {
            case .translated(let translated):
                __translated = translated
            case .needsLanguage(let message), .unsupported(let message):
                __translationProblem = message
            }
            __translating = false
        }
    }
}
