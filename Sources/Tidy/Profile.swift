import SwiftUI
import TidyCore

// Tidy/Profile.swift — where the app keeps its state: defaults, history, index.
// Evidence: __swift5_fieldmd (Profile{defaults: NSUserDefaults, history: HistoryStore,
// searchIndex: URL, isTest: Bool}) + demangled symbols.

struct Profile: Equatable {
    let defaults: UserDefaults
    let history: HistoryStore
    let searchIndex: URL
    let isTest: Bool

    init(defaults: UserDefaults, history: HistoryStore, searchIndex: URL, isTest: Bool) {
        self.defaults = defaults
        self.history = history
        self.searchIndex = searchIndex
        self.isTest = isTest
    }

    static func == (l: Profile, r: Profile) -> Bool {
        l.searchIndex == r.searchIndex && l.isTest == r.isTest
    }

    /// The support folder the app reads and writes: ~/Library/Application Support/Tidy.
    static func supportURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support")
        let url = base.appendingPathComponent("Tidy", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func searchIndexURL() -> URL {
        supportURL().appendingPathComponent("SearchIndex.tidy")
    }
}
