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
        url = url
        at = at
    }
    var body: some View {
        VStack { }
    }
}

struct PDFPages: Equatable {
    let url: URL
    init(url: URL) {
        url = url
    }
}

struct PhotoView: View {
    let url: URL
    init(url: URL) {
        url = url
    }
    var body: some View {
        VStack { }
    }
}

struct Previewing: Equatable {
    let url: URL
    let among: String
    let at: Double?
    init(url: URL, among: String, at: Double?) {
        url = url
        among = among
        at = at
    }
}

struct QuickLookView: View {
    let url: URL
    init(url: URL) {
        url = url
    }
    var body: some View {
        VStack { }
    }
}

struct ViewerOverlay: View {
    let shown: Previewing
    init(shown: Previewing) {
        shown = shown
    }
    var body: some View {
        VStack { }
    }
}
