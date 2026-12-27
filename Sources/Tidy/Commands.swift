import SwiftUI
import AppKit

// Tidy/Commands.swift — the menu-bar commands hung off the app's scenes
// (Finder's "Sort with File Florist" / "Smart Rename with File Florist" are
// Info.plist NSServices — sortWithTidy / smartRenameWithFlorist — and arrive
// through FinderService, not through this menu.)

/// The menu-bar commands: updates in the app menu, undo, and the File Florist menu.
struct FloristCommands: Commands {
    // The original reads the model through the AppModel.shared singleton here
    // (menus don't inherit the window's environment — its symbol exists in the
    // original binary: static Tidy.AppModel.shared).
    var _model = AppModel.shared

    var body: some Commands {
        // Placements locked by disassembly of the original's CommandsBuilder
        // closure (~0x1002f0000): appInfo -> init(after:) for the updates group;
        // help -> init(replacing:) for the links group; undoRedo -> init(after:)
        // for the put-back group. (The SDK has no .checkForUpdates placement.)
        CommandGroup(after: .appInfo) {
            CheckForUpdatesButton()
        }
        CommandGroup(replacing: .help) {
            Button("Open File Florist") { _model.windowRequest += 1 }
            Divider()
            Button("File Florist Website") {
                NSWorkspace.shared.open(URL(string: "https://fileflorist.com")!)
            }
            Button("Email Support…") {
                NSWorkspace.shared.open(URL(string: "mailto:hello@fileflorist.com")!)
            }
        }
        CommandGroup(after: .undoRedo) {
            Button("Put Back Where It Was") { _model.undoLastSort(in: _model.folders.first ?? URL(fileURLWithPath: "/")) }
                .keyboardShortcut("z", modifiers: [.command])
        }
        CommandMenu("File Florist") {
            Button(_model.automaticSince == nil ? "Turn On Auto-sort" : "Turn Off Auto-sort") {
                _model.automaticSince = _model.automaticSince == nil ? Date.now : nil
            }
            .keyboardShortcut("a", modifiers: [.command, .shift])
            // Evidence (session 22): FocusWatch.ask() has exactly TWO callers
            // in the original binary — AppModel._quietDuringFocus's willSet
            // (0x1000083e8) and NotificationsPane.body (0x1002924e8). It is
            // NEVER asked at launch: the driven run's stage 01 shows the
            // original with no Focus/TCC panel, while our old
            // `.task { FocusWatch.ask() }` popped one over the welcome screen.
            // (Removed from here; see AppModel.quietDuringFocus.didSet.)
            Divider()
            Button("Make Practice Files") { _model.make(.card, from: URL(fileURLWithPath: "/"), title: "Practice") }
            Button("Write a Rule in Your Own Words…") { _model.receive([]) }
            Divider()
            Button("Browse any folder") { _model.showWindow(.browse) }
            Button("Go to Every File Sorted") { _model.windowRequest += 1 }
            Button("Take the Tour") { _model.startTour() }
            Button("Clean Up…") { _model.findCleanup() }
            Button("Quit File Florist") { NSApp.terminate(nil) }
        }
    }
}
