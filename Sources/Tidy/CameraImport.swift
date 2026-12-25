import SwiftUI

// Tidy/CameraImport.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct ImportOffer: Equatable, Identifiable {
    let volume: URL
    let files: [URL]
    init(volume: URL, files: [URL]) {
        self.volume = volume
        self.files = files
    }

    /// Identified by its volume, so .sheet(item:) can present it.
    var id: URL { volume }
}

struct ImportSheet: View {
    let offer: ImportOffer
    init(offer: ImportOffer) {
        self.offer = offer
    }
    var body: some View {
        VStack { }
    }
}
