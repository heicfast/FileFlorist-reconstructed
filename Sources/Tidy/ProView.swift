import SwiftUI
import TidyCore

// Tidy/ProView.swift — the Pro upsell view.
// (StoreLicence, ProOffer, LicenceProblem, Access, ProSheet, ProPane and KeyPage
//  live in PersonalContext.swift per the original .o symbol map.)

struct ProView: View {
    let offer: ProOffer

    var body: some View {
        ProSheet(offer: offer)
    }
}
