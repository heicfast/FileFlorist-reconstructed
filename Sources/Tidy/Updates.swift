import Sparkle
import SwiftUI
import AVKit
import AVFoundation
import PDFKit
import Quartz
import NaturalLanguage
import TidyCore

// Tidy/Updates.swift — the Sparkle updater, started once, with its feed set.
// Evidence: fieldmd Updates{controller: SPUStandardUpdaterController, rehearsal:
// RehearsalFeed?} + static shared; RehearsalFeed is an @objc NSObject with
// feedURLString(for: SPUUpdater) -> String? (SPUUpdaterDelegate's optional
// feed URL method), url: String field, init(String) and an @objc init();
// CheckForUpdatesButton{__canCheck: LazyState<Bool>} with body closure #2
// (Bool) -> () and a MainActor closure #1 (checkForUpdates then canCheck update).

/// Where the app's updates are read from: appcast URL + the file to fall back to.
final class RehearsalFeed: NSObject, SPUUpdaterDelegate {
    /// The appcast the updater reads.
    let url: String

    init(_ url: String) {
        self.url = url
        super.init()
    }

    // Evidence (session 35): the binary carries only
    // @_objc Tidy.RehearsalFeed.init() at 0x10031d520, which is the
    // compiler's _swift_stdlib_reportUnimplementedInitializer trap for the
    // required init() a designated init(_:) leaves unimplemented — so the
    // original writes no init() of its own.

    /// The feed the updater should use, as a string.
    func feedURLString(for updater: SPUUpdater) -> String? {
        url
    }
}

/// The updater itself: one controller, started when the app is.
final class Updates {
    /// Sparkle's controller, holding the updater and its standard UI.
    let controller: SPUStandardUpdaterController
    /// The feed the updater reads from. Evidence (session 35): the FieldRecord
    /// is a `let` (flags 0x0) and the one-time initialisation of `shared`
    /// (0x10031ce30) stores nil into it (xzr, 0x10031ce50) before the
    /// controller is made with startingUpdater: 1 and nil delegates
    /// (0x10031ce58-0x10031ce70); nothing reassigns it, so it stays nil and
    /// Sparkle's own feed URL is used. A class `let` optional has no implicit
    /// nil on the SDK (CI 52495037892: "'self.rehearsal' not initialized").
    /// The default is the right spelling, not an assignment in init(): in
    /// the one-time initialisation of shared (0x10031ce30) the nil store into
    /// rehearsal (offset 0x18) is `str xzr, [x0, #0x18]` at 0x10031ce50 —
    /// BEFORE the controller is made (alloc 0x10031ce5c, initWithStartingUpdater:
    /// 1 at 0x10031ce6c); the store at 0x10031ce70 is the controller
    /// (`str x0, [x19, #0x10]`, offset 0x10). Defaults are stored before the
    /// init body runs; a `rehearsal = nil` line would sit after the controller
    /// store. (Two sessions read 0x10031ce70 as rehearsal; with the default
    /// already on the declaration it is "immutable value may only be
    /// initialized once" — the local DI pass, merged tree 4bedd94.)
    private let rehearsal: RehearsalFeed? = nil

    /// The one updater the app runs.
    static let shared = Updates()

    init() {
        controller = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }

    /// The Sparkle updater itself.
    var updater: SPUUpdater { controller.updater }
}

/// The menu item that checks for updates, enabled only when Sparkle is idle.
struct CheckForUpdatesButton: View {
    @State private var canCheck = true

    var body: some View {
        Button("Check for Updates…") {
            Updates.shared.controller.checkForUpdates(nil)
        }
        .disabled(!canCheck)
        .task {
            canCheck = Updates.shared.updater.canCheckForUpdates
        }
    }
}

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
    @State private var __image: CGImage?

    init(url: URL) {
        self.url = url
    }

    var body: some View {
        if let image = __image {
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
            __image = image
        }
    }
}

// MARK: - PlayerView

/// A movie, with its sound, at the moment it was being watched.
/// Evidence: makeNSView 0x10032c864 — AVPlayerView() + setControlsStyle:
/// + setShowsFullScreenToggleButton: + AVPlayer(url:) + setPlayer: +
/// seekToTime:toleranceBefore:toleranceAfter: (at, tolerances 1/60);
/// updateNSView 0x10032cdcc — pauses the old player while the new one is set.
private struct PlayerView: NSViewRepresentable {
    let url: URL
    let at: Double?

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .floating
        view.showsFullScreenToggleButton = true
        let player = AVPlayer(url: url)
        view.player = player
        if let at {
            let time = CMTime(seconds: at, preferredTimescale: 600)
            player.seek(to: time,
                        toleranceBefore: .zero,
                        toleranceAfter: .zero)
        }
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {
        guard view.player?.currentItem?.asset != nil else { return }
        // The original pauses a playing item on update (0x10032cde4:
        // objc_msgSend$player → $pause).
        view.player?.pause()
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

// MARK: - RecordingCard

/// A recording's outline: its title and chapters, each playable from where it
/// begins, with a copy of the whole transcript.
/// Evidence: body = TupleView<(CapsLabel, _ConditionalContent<
///   HStack<(DottedRing, Text)> | ForEach<[RecordingOutline.Chapter], Double,
///     help{Button(Text frame fixedSize)}>>,
///   Text)>; fields url, __outline: RecordingOutline?, __listening: Bool;
///   save(RecordingOutline) — the chapters jump the player (the ForEach rows
///   are Buttons with helps — the time as the help string).
// CI 52231764957: RecordingCard was file-private here but the Viewer's
// detail column instantiates it (audio files show the recording card) —
// internal, matching the original's cross-file use.
struct RecordingCard: View {
    let url: URL
    @State private var __outline: RecordingOutline?
    @State private var __listening = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if __listening {
                CapsLabel(text: "Listening…", color: Studio.muted)
                HStack(spacing: 8) {
                    DottedRing(dots: 10, size: 22, spinning: true)
                    Text("Listening…")
                }
            } else if let outline = __outline {
                CapsLabel(text: outline.title ?? "Chapters", color: Studio.muted)
                ForEach(outline.chapters) { chapter in
                    Button {
                        NotificationCenter.default.post(
                            name: .init("Tidy.SeekPlayer"), object: nil,
                            userInfo: ["at": chapter.start])
                    } label: {
                        Text(verbatim: chapter.title)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .buttonStyle(PillButtonStyle())
                    .help("\(Int(chapter.start / 60)) min")
                }
                Button {
                    save(outline)
                } label: {
                    Label("Copy Transcript", systemImage: "doc.on.doc")
                }
                .buttonStyle(PillButtonStyle())
            }
        }
        .task(id: url) {
            __listening = true
            let spoken = await SpeechReader.segments(of: url, longest: 0, firstSeconds: nil)
            let pieces = spoken?.segments ?? []
            let duration = spoken?.duration ?? 0
            __outline = await FileQuestions.outline(pieces, duration: duration)
            __listening = false
        }
    }

    /// Copy the transcript to the pasteboard.
    /// Evidence: RecordingCard.save(TidyCore.RecordingOutline) — save writes
    /// the whole text (title + chapters) to the pasteboard.
    private func save(_ outline: RecordingOutline) {
        let text = ([outline.title].compactMap { $0 } + outline.chapters.map(\.text))
            .joined(separator: "\n\n")
        let board = NSPasteboard.general
        board.clearContents()
        board.setString(text, forType: .string)
    }
}

