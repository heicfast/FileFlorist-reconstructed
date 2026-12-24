import SwiftUI

// Tidy/SpendingView.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

struct Payment: Equatable {
    let file: URL
    let name: String
    let vendor: String
    let amount: String
    let value: Double
    let currency: String
    let date: Date
    init(file: URL, name: String, vendor: String, amount: String, value: Double, currency: String, date: Date) {
        self.file = file
        self.name = name
        self.vendor = vendor
        self.amount = amount
        self.value = value
        self.currency = currency
        self.date = date
    }
}

struct SpendingView: View {
    let onBack: (() -> ())?
    init(onBack: (() -> ())?) {
        self.onBack = onBack
    }
    var body: some View {
        VStack { }
    }
}

struct ReceiptExport {
    var rows: [String]
}

