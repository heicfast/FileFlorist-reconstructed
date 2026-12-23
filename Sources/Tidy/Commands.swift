import SwiftUI
import AppKit

// Tidy/Commands.swift — the menu-bar commands hung off the app's scenes
// (Finder's "Sort with File Florist" / "Smart Rename with File Florist" are
// Info.plist NSServices — sortWithTidy / smartRenameWithFlorist — and arrive
// through FinderService, not through this menu.)

/// The menu-bar commands: updates in the app menu, undo, and the File Florist menu.
struct FloristCommands: Commands {
    @Environment(AppModel.self) private var _model

    var body: some Commands {
        CommandGroup(replacing: .checkForUpdates) {
            CheckForUpdatesButton()
        }
        CommandGroup(after: .appInfo) {
            Button("Open File Florist") { _model.windowRequest += 1 }
                .keyboardShortcut("o", modifiers: [.command, .shift])
            Divider()
            Button("File Florist Website") {
                NSWorkspace.shared.open(URL(string: "https://fileflorist.com")!)
            }
            Button("Email Support…") {
                NSWorkspace.shared.open(URL(string: "mailto:hello@fileflorist.com")!)
            }
        }
        CommandGroup(after: .newItem) {
            Button("Put Back Where It Was") { _model.record("undoLastSort") }
                .keyboardShortcut("z", modifiers: [.command])
        }
        CommandMenu("File Florist") {
            Button(_model.automaticSince.isEmpty ? "Turn On Auto-sort" : "Turn Off Auto-sort") {
                _model.automaticSince = _model.automaticSince.isEmpty ? Date.now.description : ""
            }
            .keyboardShortcut("a", modifiers: [.command, .shift])
            .task { FocusWatch.ask() }   // ask once, so quiet-during-Focus can work later
            Divider()
            Button("Make Practice Files") { _model.make("practiceFiles") }
            Button("Write a Rule in Your Own Words…") { _model.receive("writeRule") }
            Divider()
            Button("Browse any folder") { _model.receive("browse") }
            Button("Go to Every File Sorted") { _model.windowRequest += 1 }
            Button("Take the Tour") { _model.moveTour("start") }
            Button("Clean Up…") { _model.findCleanup("") }
            Button("Quit File Florist") { NSApp.terminate(nil) }
        }
    }
}
