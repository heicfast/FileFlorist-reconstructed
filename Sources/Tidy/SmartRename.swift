import SwiftUI
import AppKit
import Observation
import TidyCore

// Tidy/SmartRename.swift — "Smart rename": the review sheet that the AI
// proposes names into before anything moves (plus the private RenameRow).
// Evidence: __swift5_fieldmd (RenameItem {original: URL, suggestion: String?,
// name: String, proposal: Proposal?}, RenameSession {_items, _finished,
// _$observationRegistrar}, SmartRename {panel, reading, session},
// RenameWindow {session, _model: Environment<AppModel>}) and the SmartRename.o
// functions: open 0x1002a658c, close 0x1002aa98c, show 0x1002aaa14,
// read 0x1002ab494, apply 0x1002ac340, RenameWindow.body 0x1002af6c4,
// RenameRow body witness 0x1002b3e14 (constants quoted inline below).

struct RenameItem: Identifiable {
    let original: URL
    var suggestion: String?
    var name: String
    var proposal: Proposal?

    var id: URL { original }
}

@Observable final class RenameSession {
    var items: [RenameItem]
    var finished = false

    init(files: [URL]) {
        items = files.map { RenameItem(original: $0, suggestion: nil, name: "", proposal: nil) }
    }

    /// original is fixed; the other three are `var` (read() writes them, the
    /// row's TextField binds $item.name — fieldmd RenameItem {original, suggestion, name, proposal}).

    /// Every file has a suggestion (the apply button wakes up).
    var ready: Bool {
        for item in items {
            if item.suggestion == nil { return false }
        }
        return true
    }

    /// Only the rows whose name actually differs from the file's.
    var changes: [RenameItem] {
        items.filter { $0.suggestion != nil && $0.name != $0.original.lastPathComponent }
    }
}

struct RenameWindow: View {
    // fieldmd: `let session: RenameSession` (flags 0x0) — RenameSession is an
    // @Observable class, so the view keeps a reference. The ForEach is
    // ForEach<Binding<[RenameItem]>, URL, …> (0x1002b0000/0x1002b0a38) and the
    // view has no _session storage, so the $session projection comes from a
    // local @Bindable copy in body, not from a stored `var`.
    let session: RenameSession
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var session = session
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                Bloom(size: 22, open: true)
                VStack(alignment: .leading, spacing: 2) {
                    CapsLabel(text: "File Florist" + (session.items.count > 1 ? " · \(session.items.count)" : ""),
                              color: Studio.muted)
                    MixedTitle(before: "Smart ", accent: "rename", after: "", size: 22,
                               localizesAccent: true, translated: false)
                }
                Spacer()
            }
            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .center, spacing: 10) {
                    ForEach($session.items) { item in
                        RenameRow(item: item, finished: session.finished, apply: { SmartRename.shared.apply() })
                    }
                }
                .padding(.horizontal, 2)
                .padding(.vertical, 6)
                HStack(alignment: .center) {
                    Text(session.finished
                         ? "Renamed. Undo is in History."
                         : session.ready
                            ? "Nothing moves; only the names change. Undo is in History."
                            : "Reading \(session.items.filter { $0.suggestion != nil }.count) of \(session.items.count)…")
                        .font(.system(size: Studio.textScale * 11.5))
                        .foregroundStyle(Studio.muted)
                        .contentTransition(.opacity)
                    Spacer()
                    Button("Cancel") { SmartRename.shared.close() }
                        .buttonStyle(PillButtonStyle())
                        .keyboardShortcut(.cancelAction)
                    Button {
                        SmartRename.shared.apply()
                    } label: {
                        HStack(alignment: .center, spacing: 7) {
                            Bloom(size: 15, open: true)
                            Text(session.changes.count > 1 ? "Rename \(session.changes.count)" : "Rename")
                        }
                    }
                    .buttonStyle(PillButtonStyle(prominent: true, large: true))
                    .keyboardShortcut(.defaultAction)
                }
                .disabled(!session.ready || session.changes.isEmpty || session.finished)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        }
        .padding(.horizontal, 22)
        .padding(.top, 30)
        .padding(.bottom, 20)
        .frame(minWidth: 520, minHeight: 200, alignment: .center)
        .background(StudioCanvas())
        .overlay {
            PetalShower(trigger: session.finished ? 1 : 0, style: .burst, count: 14)
        }
    }
}

/// One file: its tile, the "was …" caption and either the editable name or
/// the reading ring. Fields from fieldmd: _item: Binding<RenameItem>,
/// finished: Bool, apply: () -> (), _focused: FocusState<Bool>.
private struct RenameRow: View {
    @Binding var item: RenameItem
    let finished: Bool
    let apply: () -> ()
    @FocusState var focused: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            FileTile(url: item.original, size: 46)
                .overlay(alignment: .bottomTrailing) {
                    if finished, item.name != item.original.lastPathComponent {
                        Hanko(text: "済", size: 16, stamps: true)
                            .offset(x: 5, y: 5)
                    }
                }
            VStack(alignment: .leading, spacing: 4) {
                Text("was \(item.original.lastPathComponent)")
                    .font(.system(size: Studio.textScale * 11))
                    .foregroundStyle(Studio.muted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if item.suggestion != nil {
                    TextField("New name", text: $item.name)
                        .font(.custom("HiraginoSans-W5", fixedSize: Studio.textScale * 14))
                        .foregroundStyle(Studio.ink)
                        .focused($focused)
                        .onSubmit { apply() }
                        .padding(.horizontal, 8)
                        .frame(height: 26, alignment: .center)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Studio.canvasTop))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(focused ? Studio.accent.opacity(0.6) : Studio.cardBorder, lineWidth: 1))
                        .transition(.opacity)
                } else {
                    HStack(alignment: .center, spacing: 8) {
                        DottedRing(dots: 8, size: 13, spinning: true)
                        Text("Renamed. Undo is in History.")
                            .font(.system(size: Studio.textScale * 13))
                            .foregroundStyle(Studio.muted)
                    }
                    .frame(height: 26, alignment: .center)
                }
            }
            if item.suggestion != nil, item.name == item.original.lastPathComponent {
                Text("already first")
                    .font(.system(size: Studio.textScale * 11, weight: .medium))
                    .foregroundStyle(Studio.muted)
            }
        }
        .padding(10)
        .modifier(StudioCard(radius: 16, highlighted: false))
    }
}

final class SmartRename {
    static let shared = SmartRename()

    private var panel: NSPanel?
    private var reading: Task<(), Never>?
    var session: RenameSession?

    /// Open the sheet for the regular files among `urls`, or show the Pro
    /// sheet when unlicensed.
    func open(_ urls: [URL]) {
        let files = urls.filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true }
        guard !files.isEmpty else { return }
        guard AppModel.shared.access == .licensed else {
            AppModel.shared.showWindow(nil)
            AppModel.shared.proOffer = ProOffer(feature: nil)
            return
        }
        close()
        let session = RenameSession(files: files)
        self.session = session
        show(session)
        read(session)
    }

    func close() {
        reading?.cancel()
        reading = nil
        panel?.orderOut(nil)
        panel = nil
        session = nil
    }

    /// The floating panel (show 0x1002aaa14): identifier "smart Rename",
    /// styleMask 0x8003 = titled|closable|fullSizeContentView, level 3
    /// (floating), content 560 x min(count * 80 + 210, 620), lifted 8% of
    /// the screen height above centre, centred on the mouse's screen.
    private func show(_ session: RenameSession) {
        let model = AppModel.shared
        let root = RenameWindow(session: session)
            .environment(model)
            .environment(\.animationsOff, model.motion == .off)
            .environment(\.season, model.season.resolved(on: .now, region: Locale.current.region?.identifier))
            .tint(Studio.accent)
            .preferredColorScheme(model.appearance == .system ? nil : model.appearance == .light ? .light : .dark)
        let host = NSHostingController(rootView: root)
        // The binary sends windowWithContentViewController: (0x1002aaf6c) — the
        // selector behind Swift's NSPanel(contentViewController:) (CI 52481939380
        // rejected the ObjC label).
        let panel = NSPanel(contentViewController: host)
        // AppKit types identifier as NSUserInterfaceItemIdentifier (not string-
        // literal expressible — CI 52490255176); exact original spelling OPEN.
        panel.identifier = NSUserInterfaceItemIdentifier(rawValue: "smart Rename")
        panel.styleMask = [.titled, .closable, .fullSizeContentView]
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility = .hidden
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.setContentSize(NSSize(width: 560, height: min(Double(session.items.count) * 80 + 210, 620)))
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        if let screen {
            let visible = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(x: visible.midX - panel.frame.width / 2,
                                         y: visible.midY - panel.frame.height / 2 + visible.height * 0.08))
        }
        self.panel = panel
        if !model.profile.isTest { NSApp?.activate(ignoringOtherApps: true) }
        panel.makeKeyAndOrderFront(nil)
    }

    /// Ask the tidier for each file in turn; every answer lands on its row
    /// inside withAnimation(Studio.snap).
    private func read(_ session: RenameSession) {
        let model = AppModel.shared
        let tidier = Tidier(settings: model.settings, lessons: Lessons())
        reading = Task {
            for i in session.items.indices {
                if Task.isCancelled { return }
                let item = session.items[i]
                let folder = item.original.deletingLastPathComponent()
                var answer = await tidier.firstAnswer(for: item.original, in: folder)
                if answer.sharpens { answer = await tidier.sharpened(answer, in: folder) }
                let name = answer.newName.isEmpty ? item.original.lastPathComponent : answer.newName
                withAnimation(Studio.snap) {
                    session.items[i].proposal = answer
                    session.items[i].suggestion = name
                    session.items[i].name = name
                }
            }
        }
    }

    /// Rename every changed row in place (one batch), keep the extension,
    /// then mark the session finished and let the panel drift away.
    func apply() {
        guard let session = session, session.ready else { return }
        let batch = UUID()
        let model = AppModel.shared
        let settings = model.settings
        var entries: [HistoryEntry] = []
        var failures: [String] = []
        for item in session.changes {
            guard let proposal = item.proposal else { continue }
            var name = NameBuilder.sanitize(item.name)
            let ext = item.original.pathExtension
            if !ext.isEmpty, URL(fileURLWithPath: name).pathExtension.lowercased() != ext.lowercased() {
                name += "." + ext
            }
            var moved = proposal
            moved.newName = name
            moved.destinationFolder = nil
            do {
                let entry = try Organizer.apply(moved, batch: batch, settings: settings)
                Thumbnails.shared.moved(from: item.original, to: entry.to)
                entries.append(entry)
            } catch {
                failures.append(error.localizedDescription)
            }
        }
        model.record(entries)
        if !failures.isEmpty { model.message = failures.joined(separator: "\n") }
        withAnimation(Studio.settle) { session.finished = true }
        reading = Task {
            try? await Task.sleep(for: .seconds(entries.isEmpty ? 0.1 : 0.9))
            close()
        }
    }
}
