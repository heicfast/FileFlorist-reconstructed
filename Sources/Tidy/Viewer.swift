import SwiftUI

// Tidy/FolderView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/MainView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
// Tidy/Viewer.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct FileView: View {
    let url: URL
    let at: Double?
    init(url: URL, at: Double?) {
        self.url = url
        self.at = at
    }
    var body: some View {
        VStack { }
    }
}

struct PDFPages: Equatable {
    let url: URL
    init(url: URL) {
        self.url = url
    }
}

struct PhotoView: View {
    let url: URL
    init(url: URL) {
        self.url = url
    }
    var body: some View {
        VStack { }
    }
}

struct Previewing: Equatable {
    let url: URL
    let among: [URL]
    let at: Double?
    init(url: URL, among: [URL], at: Double?) {
        self.url = url
        self.among = among
        self.at = at
    }
}

struct QuickLookView: View {
    let url: URL
    init(url: URL) {
        self.url = url
    }
    var body: some View {
        VStack { }
    }
}

struct ViewerOverlay: View {
    @Environment(AppModel.self) private var _model
    let shown: Previewing
    @State private var appeared = false
    @State private var insight = false

    init(shown: Previewing) {
        self.shown = shown
    }

    // Evidence (file hash 912E27E06042CFB19FFDF5B958CBC6D3, owner Tidy/Updates):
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
            Color(Studio.shadow)
                .opacity(appeared ? 0.5 : 0)
                .ignoresSafeArea(.all, edges: .all)
                .onTapGesture(count: 1) {
                    _model.previewing = nil
                }
                .accessibilityHidden(true)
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
