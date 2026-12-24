// Tidy/TidyApp.swift — the app entry, menu-bar face, and dock face
// Evidence: TidyApp{_appDelegate: NSApplicationDelegateAdaptor<AppDelegate>,
// __model: LazyState<AppModel>}, body = WindowGroup(frame...) + Settings +
// Commands (keyboard-shortcut menus, CheckForUpdatesButton); AppDelegate{launchedAtLogin};
// MenuBarLabel{_model, _openWindow, _openSettings}; MenuBarPond{_model, __question};
// DockFace{count}
import SwiftUI
import Sparkle

/// Startup odds and ends.
final class AppDelegate: NSObject, NSApplicationDelegate {
    var launchedAtLogin = false
}

/// File Florist.
@main
struct TidyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var _appDelegate
    @State private var __model = AppModel.shared

    var body: some Scene {
        WindowGroup {
            MainView()
                .frame(minWidth: 1040, minHeight: 680)
                .environment(__model)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            FloristCommands()
        }
        Settings {
            SettingsView()
                .environment(__model)
        }
        // The pond in the menu bar (original scene order: window, settings,
        // menuBarExtra — per the demangled TupleScene type).
        MenuBarExtra {
            MenuBarPond()
                .environment(__model)
                .environment(\.season, __model.season)
        } label: {
            MenuBarLabel()
                .environment(__model)
        }
        .menuBarExtraStyle(.windowed)
    }
}

/// The little pond shown in the menu bar.
struct MenuBarLabel: View {
    @Environment(AppModel.self) private var _model
    @Environment(\.openWindow) private var _openWindow
    @Environment(\.openSettings) private var _openSettings

    var body: some View {
        MenuBarPond()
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
