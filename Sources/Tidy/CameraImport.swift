import SwiftUI

// Tidy/CameraImport.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct ImportOffer: Equatable {
    let volume: String
    let files: String
    init(volume: String, files: String) {
        volume = volume
        files = files
    }
}

struct ImportSheet: View {
    let offer: ImportOffer
    init(offer: ImportOffer) {
        offer = offer
    }
    var body: some View {
        VStack { }
    }
}
