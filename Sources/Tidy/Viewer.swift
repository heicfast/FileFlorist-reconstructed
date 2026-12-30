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
//     @State image: CGImage?}; PDFPages {url}; QuickLookView {url};
//     Previewing {url, among: [URL], at: Double?}; private PlayerView {url,
//     at: Double?}; InsightPanel {url, @Environment model, @State
//     text: String, points: [String]?, reading: Bool, written:
//     NLLanguage?, translating: Bool, translated: String?,
//     translationProblem: String?}; DetailsCard {url, @Environment model,
//     @State details: KeyDetails?, @State reminded: String?};
//     RecordingCard {url, @State outline: RecordingOutline?,
//     @State listening: Bool}.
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
    @Environment(AppModel.self) private var model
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
                    model.previewing = nil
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
                    model.previewing = nil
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
    /// they walk `among` and re-set `model.previewing`.
    @MainActor
    private func step(_ direction: Int) {
        let next = index + direction
        guard shown.among.indices.contains(next) else { return }
        model.previewing = Previewing(url: shown.among[next], among: shown.among, at: shown.at)
    }
}

// MARK: - InsightPanel

/// What a file says: three points, key details, a recording's chapters, and a
/// translation when it was written in another language.
/// Evidence: the body tree decoded above; LazyState-stored @State fields text/points/
/// reading/written/translating/translated/translationProblem;
/// translate(from:) closure #1 async — NLLanguageRecognizer →
/// LanguageTranslator (the panel shows the translated text or a problem
/// line). Strings from the binary: "Sum up and translate" (CapsLabel),
/// "Listening…", "Copy Transcript", "Read on this Mac. Nothing is uploaded.",
/// "There are no words in this file to sum up.", "File Florist couldn't sum
/// this one up.", "No speech this Mac can read in this recording…".
private struct InsightPanel: View {
    let url: URL
    @Environment(AppModel.self) private var model
    // fieldmd: every InsightPanel state is SwiftUI.LazyState — the 26.4 SDK's @State
    // macro stores `__name: LazyState<T>` (the initial-value thunks are named
    // `Tidy.InsightPanel.(…text…State…initialStoredValue…)`, i.e. plain `@State`).
    @State private var text = ""
    @State private var points: [String]?
    @State private var reading = false
    @State private var written: NLLanguage?
    @State private var translating = false
    @State private var translated: String?
    @State private var translationProblem: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                CapsLabel(text: "Sum up and translate", color: Studio.muted)
                if reading {
                    HStack(spacing: 8) {
                        DottedRing(dots: 10, size: 22, spinning: true)
                        Text("Listening…")
                    }
                } else if let points = points, !points.isEmpty {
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
                    Text(verbatim: text)
                        .textSelection(.enabled)
                }
                DetailsCard(url: url)
                if url.pathExtension.lowercased() == "m4a"
                    || url.pathExtension.lowercased() == "mp3"
                    || url.pathExtension.lowercased() == "wav"
                    || url.pathExtension.lowercased() == "aiff" {
                    RecordingCard(url: url)
                }
                if written != nil {
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        CapsLabel(text: "In your language", color: Studio.muted)
                        if translating {
                            Text("Translating…")
                                .foregroundStyle(Studio.muted)
                        } else if let problem = translationProblem {
                            Text(verbatim: problem)
                                .foregroundStyle(Studio.muted)
                        } else if let translated = translated {
                            Text(verbatim: translated)
                                .textSelection(.enabled)
                        }
                        Button {
                            if let written = written {
                                translate(from: written)
                            }
                        } label: {
                            Label("Translate Again", systemImage: "character.bubble")
                        }
                        .buttonStyle(PillButtonStyle())
                        .disabled(translating)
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
    /// fills points/text; then NLLanguageRecognizer (the written
    /// NLLanguage? field) and the translate(from:) closure when it's foreign.
    private func read() async {
        reading = true
        let text = (try? String(contentsOf: url, encoding: .utf8))
            // CI 52231764957: the real SDK's NSAttributedString(url:options:)
            // is the throwing init WITH documentAttributes (the original calls
            // exactly that — ffmain 38449 init(url:options:documentAttributes:));
            // spell the nil argument and optional-chain the try? result.
            ?? (try? NSAttributedString(url: url, options: [:], documentAttributes: nil))?.string
            ?? ""
        let name = url.lastPathComponent
        points = await FileQuestions.summary(of: text, name: name)
        self.text = points == nil ? "There are no words in this file to sum up." : text
        reading = false
        // Recognise the language the file was written in.
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        written = recognizer.dominantLanguage
        if let written = written, written != .english {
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
            translating = true
            translationProblem = nil
            let source = Locale.Language(identifier: written.rawValue)
            let target = Locale.Language(identifier: Locale.current.identifier)
            let outcome = await Translator.translate(self.text, from: source, to: target)
            switch outcome {
            case .translated(let translated):
                self.translated = translated
            case .needsLanguage(let message), .unsupported(let message):
                translationProblem = message
            }
            translating = false
        }
    }
}

// MARK: - the showings (L90-250) — these types live in this file in the
// binary (debug map unit Tidy/Viewer.swift); they were reconstructed in
// Updates.swift before and moved here 2026-12-30.

// MARK: - FileView

/// One file, shown in the best way its kind allows.
/// Evidence: body = Group { photo ? PhotoView : PlayerView }
///   : pdf ? PDFPages : QuickLookView }.frame(maxWidth:.infty, maxHeight:.infty).
struct FileView: View {
    let url: URL
    var at: Double?

    init(url: URL, at: Double?) {
        self.url = url
        self.at = at
    }

    /// Which of the four showings fits this file.
    /// Evidence: the two nested _ConditionalContent branches — photo vs
    /// video (AVPlayerView), PDF vs other (QuickLook); the extension probes
    /// the pathExtension (small-string compares in the closure tree).
    private var isPhoto: Bool {
        ["jpg", "jpeg", "png", "heic", "heif", "tiff", "tif", "gif", "webp"]
            .contains(url.pathExtension.lowercased())
    }

    private var isPDF: Bool {
        url.pathExtension.lowercased() == "pdf"
    }

    private var isVideo: Bool {
        ["mov", "mp4", "m4v", "avi", "mkv"].contains(url.pathExtension.lowercased())
    }

    var body: some View {
        Group {
            if isVideo {
                // The video branch: PhotoView when the file is a still
                // image the system can show; PlayerView for movies.
                PlayerView(url: url, at: at)
            } else if isPhoto {
                PhotoView(url: url)
            } else if isPDF {
                PDFPages(url: url)
            } else {
                QuickLookView(url: url)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - PhotoView

/// A photo, decoded off the main thread.
/// Evidence: body closure = _ConditionalContent<
///   transition(.opacity) aspectRatio(nil, .fit) Image(decorative:) |
///   DottedRing(dots: 10, size: 22, spinning: true)>; the load closure is
///   async (#2 () async -> () in body.getter) writing the CGImage through
///   CGImageSourceCreateWithData; the else branch's constants — mov w8, #1
///   (spinning true), mov w27, #0xa (dots 10), mov x9, #0x4036000000000000
///   (size 22.0) at 0x100324478-0x100324484.
struct PhotoView: View {
    let url: URL
    @State private var image: CGImage?

    init(url: URL) {
        self.url = url
    }

    var body: some View {
        if let image = image {
            // CI 52231764957: the real SDK has no single-argument
            // Image(decorative:) — the original's PhotoView closure
            // (0x100324330) materialises the call as fmov d0,#1.0 (scale 1)
            // + mov w1,#0 (orientation .up): Image(decorative:scale:orientation:).
            Image(decorative: image, scale: 1)
                .resizable()
                .aspectRatio(nil, contentMode: .fit)
                .transition(.opacity)
        } else {
            DottedRing(dots: 10, size: 22, spinning: true)
                .transition(.opacity)
        }
    }

    /// The decode task: reads the file's bytes and takes the first image.
    /// Evidence: closure #2 async in body.getter — CGImageSourceCreateWithData
      /// then CGImageSourceCreateImageAtIndex; the frame's .task(id: url) wraps it.
    private func loadImage() async {
        guard let data = try? Data(contentsOf: url) else { return }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return }
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        await MainActor.run {
            self.image = image
        }
    }
}

// MARK: - PlayerView (L90-...)

/// A movie, with its sound, at the moment it was being watched.
/// makeNSView 0x10032c864: AVPlayerView() → setControlsStyle: 2 (.floating) →
/// setShowsFullScreenToggleButton: YES → AVPlayer(url:) → setPlayer: →
/// seek(to: CMTime(seconds: at, preferredTimescale: 600), toleranceBefore:
/// .zero, toleranceAfter: .positiveInfinity) when `at` is set
/// (kCMTimeZero / kCMTimePositiveInfinity loads at 0x1007530b8/b0).
/// updateNSView 0x10032c980: the playing URL is read back from
/// player?.currentItem?.asset as? AVURLAsset → url; a different one gets a
/// fresh AVPlayer(url:). No pause, no seek here.
private struct PlayerView: NSViewRepresentable {
    let url: URL
    var at: Double?

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .floating
        view.showsFullScreenToggleButton = true
        let player = AVPlayer(url: url)
        view.player = player
        if let at {
            player.seek(to: CMTime(seconds: at, preferredTimescale: 600),
                        toleranceBefore: .zero,
                        toleranceAfter: .positiveInfinity)
        }
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {
        let playing = (view.player?.currentItem?.asset as? AVURLAsset)?.url
        if playing != url {
            view.player = AVPlayer(url: url)
        }
    }
}

// MARK: - PDFPages

/// A PDF, page by page.
/// Evidence: makeNSView 0x100324b48 — PDFView() + setAutoScales: YES +
/// setDisplayMode: + setBackgroundColor: clearColor + PDFDocument(url:) +
/// setDocument:; updateNSView re-checks the documentURL.
struct PDFPages: NSViewRepresentable, Equatable {
    let url: URL

    init(url: URL) {
        self.url = url
    }

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.backgroundColor = .clear
        view.document = PDFDocument(url: url)
        return view
    }

    func updateNSView(_ view: PDFView, context: Context) {
        if view.document?.documentURL != url {
            view.document = PDFDocument(url: url)
        }
    }
}

// MARK: - QuickLookView

/// Anything else, through Quick Look.
/// Evidence: makeNSView 0x100325128 — QLPreviewView(frame:style:) +
/// setAutostarts: YES + setShouldCloseWithWindow: YES + setPreviewItem: (url
/// as QLPreviewItem); updateNSView re-sets previewItem (0x100325454); close
/// on dismantle (0x100325558).
struct QuickLookView: NSViewRepresentable {
    let url: URL

    init(url: URL) {
        self.url = url
    }

    func makeNSView(context: Context) -> QLPreviewView {
        // The original's makeNSView (0x100325128-138): initWithFrame:style:
        // is FAILABLE on the real SDK — the binary checks the nil (cbnz) and
        // falls back to a plain init(). shouldCloseWithWindow is set with
        // w2=#0 — FALSE (the earlier session note saying YES misread the
        // register; the disassembly is the ground truth).
        let view = QLPreviewView(frame: .zero, style: .normal) ?? QLPreviewView()
        view.autostarts = true
        view.shouldCloseWithWindow = false
        view.previewItem = url as QLPreviewItem
        return view
    }

    func updateNSView(_ view: QLPreviewView, context: Context) {
        view.previewItem = url as QLPreviewItem
    }

    static func dismantleNSView(_ view: QLPreviewView, coordinator: ()) {
        view.close()
    }

}

// MARK: - Previewing

/// One file stepped through, with its neighbours.
struct Previewing: Equatable {
    var url: URL
    var among: [URL]
    var at: Double?

    init(url: URL, among: [URL], at: Double?) {
        self.url = url
        self.among = among
        self.at = at
    }
}

// MARK: - RecordingCard (L370-424; private in the binary)

/// A recording's outline: its title and chapters, each playable from where it
/// begins, with the transcript to copy or save.
/// Body 0x100329ff8 = VStack(alignment: .leading, spacing: 10) { CapsLabel,
/// ConditionalContent<HStack<(DottedRing, Text)> | ForEach<[Chapter], Double,
/// help<…>> | Text>, HStack<TupleView<(Button<Text>, Button<Text>)>>
/// .buttonStyle(ButtonStyle) }.task(id: url, priority: .userInitiated)
/// (_TaskValueModifier2<URL>, the 26.4 SDK form).
private struct RecordingCard: View {
    let url: URL
    @State private var outline: RecordingOutline?
    @State private var listening = false

    static func time(_ seconds: Double) -> String {
        String(format: "%d:%02d", Int(seconds / 60), Int(seconds.truncatingRemainder(dividingBy: 60)))
    }

    @MainActor var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            CapsLabel(text: "What's said", color: Studio.serif)
            if listening {
                HStack(alignment: .center, spacing: 8) {
                    DottedRing(dots: 10, size: 13, spinning: true)
                    Text("Listening…")
                        .font(.system(size: 13 * Studio.textScale))
                        .foregroundStyle(Studio.muted)
                }
            } else if let outline = self.outline {
                ForEach(outline.chapters, id: \.start) { chapter in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(Self.time(chapter.start))
                            .font(.custom("HiraginoSans-W4", size: 11.5).monospacedDigit())
                            .foregroundStyle(Studio.accentText)
                            .frame(width: 44, alignment: .leading)
                        Text(chapter.title)
                            .font(.system(size: 13 * Studio.textScale))
                            .foregroundStyle(Studio.ink)
                    }
                    .help(chapter.title)   // OPEN: the help string is the chapter's text (0x10032b1b4)
                }
                HStack(spacing: 8) {
                    Button("Copy Transcript") {
                        let board = NSPasteboard.general
                        board.clearContents()
                        _ = board.setString(outline.transcript, forType: .string)
                    }
                    Button("Save…") { save(outline) }
                }
                .buttonStyle(DefaultButtonStyle())
            } else {
                Text("No speech this Mac can read in this recording. Transcripts need Apple's speech model, which comes with Dictation.")
                    .font(.system(size: 12.5 * Studio.textScale))
                    .foregroundStyle(Studio.muted)
            }
        }
        .task(id: url) {
            listening = true
            outline = nil
            let spoken = await SpeechReader.segments(of: url, longest: 7170, firstSeconds: nil)
            let outline = await FileQuestions.outline(spoken?.segments ?? [], duration: spoken?.duration ?? 0)
            withAnimation(Studio.snap) { listening = false }
            withAnimation(Studio.snap) { self.outline = outline }
        }
    }

    /// L424: a save panel next to the recording, " transcript.txt", plain
    /// text; the chapters as "m:ss] title" lines, then the transcript.
    /// (The exact text assembly is partly OPEN: appends at 0x10032c0dc-0x10032c220
    /// are "\n\n", String(format: "%d:%02d"), "] ", chapter title, "\n",
    /// "\n\n", transcript, "\n".)
    private func save(_ outline: RecordingOutline) {
        let panel = NSSavePanel()
        panel.directoryURL = url.deletingLastPathComponent()
        panel.nameFieldStringValue = url.deletingPathExtension().lastPathComponent + " transcript.txt"
        panel.allowedContentTypes = [.plainText]
        guard panel.runModal() == .OK, let target = panel.url else { return }
        var text = outline.title ?? url.deletingPathExtension().lastPathComponent
        text += "\n\n"
        for chapter in outline.chapters {
            text += Self.time(chapter.start) + "] " + chapter.title + "\n"
        }
        text += "\n\n" + outline.transcript + "\n"
        try? text.write(to: target, atomically: true, encoding: .utf8)
    }
}
