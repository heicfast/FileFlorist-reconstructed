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
    // fieldmd: _model, offer, __destination — i.e. @Environment(AppModel.self)
    // private var model, let offer, @State private var destination: URL?
    // (private symbols …_destination…SwiftUI5StateVy10Foundation3URLVGSgvi 0x1000be954,
    // choose() 0x1000c0a88 — body still a stub).
    @Environment(AppModel.self) private var model
    let offer: ImportOffer
    @State private var destination: URL?
    init(offer: ImportOffer) {
        self.offer = offer
    }
    var body: some View {
        VStack { }
    }
}
