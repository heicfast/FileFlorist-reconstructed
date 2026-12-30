// Tidy/TidyApp.swift — the app entry, menu-bar face, and dock face
// Evidence: TidyApp{_appDelegate: NSApplicationDelegateAdaptor<AppDelegate>,
// model: LazyState<AppModel> (private, initial = AppModel.shared)};
// body = Window("File Florist", id: "main") + .windowToolbarStyle(.unified)
// + .defaultSize(width: 1320, height: 840) + .commands + Settings + MenuBarExtra
// (TupleScene order: window, settings, menuBarExtra) — per the demangled
// Scene.commands<defaultSize<windowToolbarStyle<Window<…>>>> chain and the
// Window.init(_:id:content:) / LocalizedStringKey(stringLiteral:) call sites
// (strings "File Florist" + "main" via 4-register small-string construction).
// Content chain (exact): .environment(model) → .environment(\.animationsOff,
// model.motion == .off) → .environment(\.quickAnimations, model.motion == .quick)
// → .environment(\.season, model.season.resolved(on: .now, region: Locale.current.region?.identifier))
// → .tint(Studio.accent) → .preferredColorScheme(appearance switch) →
// .frame(minWidth: 860, minHeight: 560) — FlexFrameLayout constants 860.0/560.0.
// AppDelegate{launchedAtLogin}; MenuBarLabel{model-in-env}; MenuBarPond{question};
// DockFace{count}. Env keys _Key_animationsOff/_Key_quickAnimations/
// _Key_quietNumbers (file hash 7284AA88…) all default false.
import SwiftUI
import Sparkle
import TidyCore

/// Startup odds and ends.
final class AppDelegate: NSObject, NSApplicationDelegate {
    var launchedAtLogin = false
}

// Environment keys: animationsOff / quickAnimations / quietNumbers live in
// Theme.swift, season in Seasons.swift, pondSize in FolderView.swift,
// canvasDrawnBehind in Studio.swift, pageKey in MainView.swift. There is NO
// textSize key in the binary (session 35): text size flows through
// AppModel.textSize and the split view's .id(_model.textSize).

/// File Florist.
@main
struct TidyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var _appDelegate
    @State private var model = AppModel.shared

    var body: some Scene {
        Window("File Florist", id: "main") {
            MainView()
                .environment(model)
                .environment(\.animationsOff, model.motion == .off)
                .environment(\.quickAnimations, model.motion == .quick)
                .environment(\.season, model.season.resolved(on: .now, region: Locale.current.region?.identifier))
                .tint(Studio.accent)
                .preferredColorScheme(model.appearance == .light ? .light : model.appearance == .dark ? .dark : nil)
                .frame(minWidth: 860, minHeight: 560)
        }
        .windowToolbarStyle(.unified)
        .defaultSize(width: 1320, height: 840)
        .commands {
            FloristCommands()
        }
        Settings {
            SettingsView()
                .environment(model)
                .environment(\.animationsOff, model.motion == .off)
                .environment(\.season, model.season)
                .tint(Studio.accent)
                .preferredColorScheme(model.appearance == .light ? .light : model.appearance == .dark ? .dark : nil)
        }
        // The pond in the menu bar (original scene order: window, settings,
        // menuBarExtra — per the demangled TupleScene type).
        MenuBarExtra {
            MenuBarPond()
                .environment(model)
                .environment(\.animationsOff, model.motion == .off)
                .environment(\.season, model.season)
                .tint(Studio.accent)
                .preferredColorScheme(model.appearance == .light ? .light : model.appearance == .dark ? .dark : nil)
        } label: {
            MenuBarLabel()
                .environment(model)
        }
        .menuBarExtraStyle(.window)
    }
}

/// The little pond shown in the menu bar.
/// Evidence (body 0x1002f58b0): the label is an Image carrying an
/// accessibility attachment — ModifiedContent<Image,
/// AccessibilityAttachmentModifier> (0x1002f5b3c) — labelled "File Florist"
/// (the small string at 0x1002f5a00: "Fi"/"le"/" F"/"lo"/"ri"/"st", count
/// 0xEC), and its .task closure reads AppModel.waitingCount (0x1002f611c)
/// and calls DockBadge.show(_:) (0x1002f6130).
struct MenuBarLabel: View {
    @Environment(AppModel.self) private var _model
    @Environment(\.openWindow) private var _openWindow
    @Environment(\.openSettings) private var _openSettings

    var body: some View {
        Image(nsImage: PageBloom.menuBar)
            .accessibilityLabel("File Florist")
            .task {
                DockBadge.show(_model.waitingCount)
            }
    }
}

/// The dock tile's badge count.
/// Evidence: static Tidy.DockBadge.show(y: Swift.Int) -> () — the specialised
/// call at 0x1002f6130 from MenuBarLabel's task closure.
enum DockBadge {
    static func show(_ count: Int) {
        NSApplication.shared.dockTile.badgeLabel = count > 0 ? "\(count)" : nil
    }
}

/// The pond itself, with its sorting question.
/// Evidence (body getter 0x1002f6eb0, full decode session 24): a padded VStack
/// of (MiniPond card, search field, auto-sort toggle, just-sorted tiles?, and a
/// 3-row menu of MenuRow buttons), over a translucent rounded backdrop:
///   padding(18){ VStack{ TupleView<(
///     pond(pending:week:),            // private func, the glass MiniPond card
///     search,                         // private var: the "Ask" TextField
///     autoSort(Binding<Bool>),         // private func: the switch row
///     (justSorted([HistoryEntry]))?,  // private func: FileTile row
///     padding(.horizontal, 18)?,
///     VStack<TupleView<(disabled(MenuRow), MenuRow, MenuRow,
///       keyboardShortcut(MenuRow))>>)   // 3 MenuRows
///   )> } }
///   .frame(width:height:alignment:).background(Rectangle.opacity(HierarchicalShapeStyle))
/// Strings (0x1006cdff0 cluster + the ja table): the pond card's status lines
/// 'Nothing waiting for review' / 'New files wait for you' / 'New files, as
/// they arrive' / 'sorted this week'; MenuRow titles 'New files wait for you'
/// (disabled, reviewWaitingChanges 0x10004d8fc), 'Open File Florist'
/// (showWindow 0x1000462c0), 'Settings…' (showSettings 0x10004d768 — the
/// ja key 'Settings…' exists; the last row carries the ⌘, keyboardShortcut
/// witness). MenuRow (fieldmd): title: String, symbol: String, action: () -> (),
/// @LazyState __hovering — HStack{Image, Text, Spacer} with font, padding,
/// RoundedRectangle background + strokeBorder, contentShape(eoFill:) and a
/// plain-button-like press. closeMenu() hides the extra again.
struct MenuBarPond: View {
    @Environment(AppModel.self) private var _model
    @State private var __question = ""

    var body: some View {
        VStack(spacing: 9) {
            pond(pending: _model.pendingCount, week: _model.sortedThisWeek)
            search
            autoSort(Binding(get: { _model.settings.automatic }, set: { _model.setAutoSort($0) }))
            if !_model.history.isEmpty {
                justSorted(_model.history)
            }
            VStack(spacing: 2) {
                MenuRow(title: String(localized: "New files wait for you"),
                        symbol: "tray.full") {
                    _model.reviewWaitingChanges()
                }
                .disabled(_model.pendingCount == 0)
                MenuRow(title: String(localized: "Open File Florist"),
                        symbol: "macwindow") {
                    _model.showWindow(nil)
                }
                MenuRow(title: String(localized: "Settings…"),
                        symbol: "gearshape") {
                    _model.showSettings(at: nil)
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
        .padding(18)
        .background(
            Rectangle().fill(.quaternary.opacity(0.6))
        )
    }

    /// The glass MiniPond card: the koi pond's status, as the menu-bar face.
    /// Evidence: MiniPond (fieldmd: _scheme) inside GlassEffectContainer with
    /// .glassEffect(.regular, in: RoundedRectangle) — the pond card the
    /// hamburger extra shows. Header strings from 0x1006cdff0.
    private func pond(pending: Int, week: Int) -> some View {
        GlassEffectContainer {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pending > 0
                         ? String(localized: "New files wait for you")
                         : String(localized: "Nothing waiting for review"))
                        .contentTransition(.numericText())
                    if week > 0 {
                        Text(week == 1
                             ? String(localized: "1 file sorted this week")
                             : String(format: String(localized: "%lld files sorted this week"), week))
                            .contentTransition(.numericText())
                    }
                }
                Spacer()
                KoiMark(width: 26, swims: pending > 0)
            }
            .padding(10)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    /// The question row: ask the files, right from the menu bar.
    /// Evidence: the `search` private var builds a TextField with onSubmit
    /// (SubmitTriggers), PlainTextFieldStyle, a Circle background under the
    /// magnifier icon, and an animation on the text — the same "Find a file by
    /// what it is" search the sidebar carries.
    private var search: some View {
        TextField(text: Binding(get: { __question }, set: { __question = $0 })) {
            Label(String(localized: "Ask your files"), systemImage: "magnifyingglass")
        }
        // CI 52231764957: TextFieldStyle has no `.plainTextField` member on
        // the macOS 26 SDK — the original's MiniPond body mangle carries the
        // concrete type SwiftUI.PlainTextFieldStyle (ffmain 15083), whose
        // member spelling is `.plain`.
        .textFieldStyle(.plain)
        .onSubmit(of: .text) { find() }
        .padding(8)
        .background(Capsule().fill(.quinary))
        .animation(Studio.gentle, value: __question.isEmpty)
    }

    /// The question row's submit (private find() 0x1002fc37c, reached from
    /// the `.onSubmit(of: SubmitTriggers, _: () -> ())` of `search` through the
    /// forwarder 0x100306904): the question trimmed of white space
    /// (0x1002fc470); when non-empty (count 0x1002fc4a4): closeMenu (0x1002fc4a8),
    /// `showWindow(nil)` (0x1002fc4ec — the `whichCase: 1` store of `.none`,
    /// the same encoding as SmartRename.open's nil), and the trimmed text is
    /// written back into searchText **when it already equals it** (fast path
    /// 0x1002fc530-0x1002fc53c, the smol check with expecting .equal 0x1002fc54c,
    /// the setter 0x1002fc560) — re-submitting the same words re-fires the
    /// search; then the question is cleared on every path (LazyState
    /// wrappedValue.setter 0x1002fc61c with the empty small string).
    private func find() {
        let text = __question.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            MenuBarPond.closeMenu()
            _model.showWindow(nil)
            if _model.searchText == text { _model.searchText = text }
        }
        __question = ""
    }

    /// The auto-sort switch row.
    /// Evidence: autoSort(Binding<Bool>) builds a Toggle with
    /// SwitchToggleStyle + controlSize(.mini) + labelsHidden — the label
    /// 'New files, as they arrive' (0x1006ce060) stays beside it.
    private func autoSort(_ on: Binding<Bool>) -> some View {
        HStack {
            Text(String(localized: "New files, as they arrive"))
            Spacer()
            Toggle("", isOn: on)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
    }

    /// The files just sorted, as small tiles.
    /// Evidence: justSorted([HistoryEntry]) → a ForEach over the entries with
    /// FileTile(url:size:truncationMode:) + .help(entry) inside a plain button.
    private func justSorted(_ entries: [HistoryEntry]) -> some View {
        HStack(spacing: 6) {
            ForEach(entries.suffix(6)) { entry in
                Button {
                    _model.preview(entry.to, among: [entry.to], at: nil)
                } label: {
                    FileTile(url: entry.to, size: 28)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .buttonStyle(.plain)
                .help(entry.from.lastPathComponent + " → " + entry.to.lastPathComponent)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Closes the menu-bar extra once an action ran. Evidence: the
    /// specialisation <Arg[0] = Dead> of static MenuBarPond.closeMenu()
    /// 0x1003069e0-0x100306c40: `NSApp.windows` (0x100306a10; a nil NSApp is
    /// the SDK's implicit unwrap, brk at 0x100306c48), bridged to [NSWindow];
    /// per window the element is retained and `MainActor.assumeIsolated { … }`
    /// runs — `MainActor.shared.unownedExecutor` (dispatch thunk 0x100306ae4)
    /// + `swift_task_isCurrentExecutor` (0x100306af0) + on failure
    /// `swift_task_reportUnexpectedExecutor("Tidy/TidyApp.swift", 18, 1, 441)`
    /// (0x100306afc-0x100306b14: #fileID, #column 1 — a trailing-closure call
    /// has no `(`, so the default #column is 1 — and #line 441). The check is
    /// inside the loop body, before `isVisible` (0x100306b1c): a `@MainActor`
    /// function emits no such check, and a closure around the whole loop would
    /// check once. Inside: `className` (0x100306b28) `contains("MenuBarExtra")`
    /// (0x100306ba0) → `orderOut(nil)` (0x100306bf0), after which the function
    /// returns (epilogue 0x100306c28) while a non-hit goes to the next window
    /// (0x100306a78/0x100306a80) — the closure reports the hit and the loop
    /// ends on it (a captured `var` is impossible in the @Sendable closure).
    /// Nothing is activated (the `NSApp.activate(ignoringOtherApps: false)`
    /// that stood here had no counterpart). Callers: MenuRow.body's
    /// `@MainActor` closure #1 (0x1003001ec) and MenuBarPond.find()
    /// (0x1002fc4a8) — plain `bl`s.
    static func closeMenu() {
        for window in NSApp.windows {
            let closed = MainActor.assumeIsolated { () -> Bool in
                guard window.isVisible, window.className.contains("MenuBarExtra") else { return false }
                window.orderOut(nil)
                return true
            }
            if closed { break }
        }
    }
}

/// One row of the pond's little menu.
/// Evidence (fieldmd + body mangle 0x1002ffde4): title, symbol, action,
/// @LazyState __hovering; body = HStack{Image.font.foregroundStyle, Text,
/// Spacer}.padding.background(RoundedRectangle fill).overlay(strokeBorder)
/// with contentShape(eoFill:) so the whole row presses.
private struct MenuRow: View {
    let title: String
    let symbol: String
    let action: () -> Void
    @State private var __hovering = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.system(size: 13))
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(nsColor: __hovering ? .controlBackgroundColor : .clear))
        )
        .contentShape(Rectangle(), eoFill: true)
        .onHover { __hovering = $0 }
        .onTapGesture { action() }
    }
}

/// What the dock badge counts.
struct DockFace: View {
    let count: Int

    var body: some View {
        Text("\(count)")
            .font(.caption2)
            .monospacedDigit()
    }
}


// MARK: - the pond's menu-bar face (private, TidyApp.swift)

/// The small pond: sky-to-water gradient, the water picture when PondArt has
/// one, and the petals drifting over it.
/// Evidence (closure 0x1002ff804 in MiniPond.body, witness 0x1002ffc5c):
/// `ZStack(alignment: .center) { LinearGradient(colors: [Studio.canvasTop,
/// Studio.glow.opacity(0.6)], startPoint: .top, endPoint: .bottom); if let
/// water = PondArt.water(size: CGSize(width: 320, height: 144), scale: 2, dark:
/// _scheme == .dark) { Image(decorative: water, scale: 2, orientation: .up)
/// .resizable().scaledToFill() }; DriftingPetals(…) }`; fieldmd: only
/// `_scheme: Environment<ColorScheme>`. The petals' arguments are OPEN.
private struct MiniPond: View {
    @Environment(\.colorScheme) private var _scheme

    @MainActor var body: some View {
        ZStack(alignment: .center) {
            LinearGradient(colors: [Studio.canvasTop, Studio.glow.opacity(0.6)],
                           startPoint: .top, endPoint: .bottom)
            if let water = PondArt.water(size: CGSize(width: 320, height: 144), scale: 2,
                                         dark: _scheme == .dark) {
                Image(decorative: water, scale: 2, orientation: .up)
                    .resizable()
                    .scaledToFill()
            }
            DriftingPetals()
        }
    }
}

// MARK: - the see-through window (private, L451-465)

/// A view that makes the window it lands in a clear shell, so whatever is
/// drawn behind shows through the menu-bar panel.
/// Evidence (unit TidyApp): makeNSView witness 0x1002ff6f8 = `Clearer(frame:)`
/// (`objc_allocWithZone` + `init`); `Clearer` is an NSView subclass with
/// `@objc init(frame:)` (L451, 0x1002ff4dc: `super.init(frame:)` under the
/// executor check), `@objc init?(coder:)` (L451, 0x1002ff5c4) and
/// `@objc viewDidMoveToWindow()` (L452, 0x1002ff440 → 0x1002ff014):
/// `super`; `guard let window`; `isOpaque = false`, `backgroundColor =
/// .clear`; the superview chain is walked into a Set<ObjectIdentifier> and the
/// content view cleared through `clear(_:)` (L465, 0x1002ff248 — recursive over
/// `subviews`, two dynamic casts — OPEN which classes it skips); `hasShadow =
/// false`; `invalidateShadow()`.
private struct SeeThroughWindow: NSViewRepresentable {
    func makeNSView(context: Context) -> Clearer {
        Clearer(frame: .zero)
    }

    func updateNSView(_ nsView: Clearer, context: Context) {}

    final class Clearer: NSView {
        override init(frame: CGRect) {
            super.init(frame: frame)
        }

        required init?(coder: NSCoder) {
            super.init(coder: coder)
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.isOpaque = false
            window.backgroundColor = .clear
            var seen: Set<ObjectIdentifier> = []
            var up = superview
            while let view = up, seen.insert(ObjectIdentifier(view)).inserted {
                up = view.superview
            }
            if let content = window.contentView { clear(content) }
            window.hasShadow = false
            window.invalidateShadow()
        }

        /// L465: clears a view and everything under it (recursion over subviews).
        func clear(_ view: NSView) {
            for subview in view.subviews { clear(subview) }
        }
    }
}
