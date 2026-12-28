import SwiftUI
import Observation
import TidyCore

// Tidy/Browser.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

@Observable
final class Browser {
    var location: URL
    var items: [BrowserItem] = []
    var leftOut = 0
    var loading = false
    var selection: Set<URL> = []
    var filter = ""
    var style: Style = .list
    var order: Order = .name
    let defaults: UserDefaults
    var back: [URL] = []
    var ahead: [URL] = []
    let watcher: FolderWatcher

    init(location: URL, defaults: UserDefaults, watcher: FolderWatcher) {
        self.location = location
        self.defaults = defaults
        self.watcher = watcher
    }

    enum Style: String, CaseIterable { case icon, list }
    enum Order: String, CaseIterable { case name, modified, kind, size }

    // MARK: - Actions (from demangled symbol table)
    func go(to url: URL, selecting: String?, remember: Bool) { }
    func goUp() { }
    func reload() { }
}

struct BrowserItem: Equatable, Identifiable {
    let url: URL
    let isFolder: Bool
    let modified: Date
    let size: Int64
    let kind: String
    var id: URL { url }
}

struct BrowserView: View {
    var body: some View {
        VStack { }
    }
    // MARK: - Actions (from demangled symbol table)
    func go(to: URL, selecting: String, remember: String) { }
    func goUp(_ string: String) { }
    func reload(_ string: String) { }

}
