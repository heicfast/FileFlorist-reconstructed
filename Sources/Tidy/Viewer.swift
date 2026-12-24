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
    let shown: Previewing
    init(shown: Previewing) {
        self.shown = shown
    }
    var body: some View {
        VStack { }
    }
}
