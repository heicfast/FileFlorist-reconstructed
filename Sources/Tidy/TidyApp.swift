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
// → .environment(\.season, Season.resolved(on: .now, region: Locale.current.region?.identifier))
// → .tint(Studio.accent) → .preferredColorScheme(appearance switch) →
// .frame(minWidth: 860, minHeight: 560) — FlexFrameLayout constants 860.0/560.0.
// AppDelegate{launchedAtLogin}; MenuBarLabel{model-in-env}; MenuBarPond{question};
// DockFace{count}. Env keys _Key_animationsOff/_Key_quickAnimations/
// _Key_quietNumbers (file hash 7284AA88…) all default false.
import SwiftUI
import Sparkle

/// Startup odds and ends.
final class AppDelegate: NSObject, NSApplicationDelegate {
    var launchedAtLogin = false
}

/// Motion and look switches that flow through the environment.
extension EnvironmentValues {
    /// Petals and koi hold still — the user asked for calm.
    @Entry var animationsOff = false
    /// A middle gear: quick fades, no long flights.
    @Entry var quickAnimations = false
    /// Numbers without counting-up theatrics.
    @Entry var quietNumbers = false
    /// How large the shop writes.
    @Entry var textSize: AppModel.TextSize = .regular
}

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
                .environment(\.season, Season.resolved(on: .now, region: Locale.current.region?.identifier))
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
struct MenuBarPond: View {
    @Environment(AppModel.self) private var _model
    @State private var __question = ""

    var body: some View {
        KoiMark(width: 14, swims: true)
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
