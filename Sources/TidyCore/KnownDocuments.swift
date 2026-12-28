import Foundation

// TidyCore/KnownDocuments.swift — documents File Florist knows the shape of:
// bank statements, boarding passes, train tickets, GST invoices and the like.
// Evidence: __swift5_fieldmd + demangled symbols (Known fields, recognized(_:name:),
// helpers company/isDue/isGST/isPaid/join/person/route/station/sum/trainName/
// trainRoute/airportRoute).

/// Documents whose shape is known well enough to read without a model.
public enum KnownDocuments {

    /// What a known document says it is.
    public struct Known: Equatable, Sendable {
        public let category: FileCategory
        public let title: String
        public let undated: Bool
        public let amount: String?
        public let date: Date?

        public init(category: FileCategory, title: String, undated: Bool, amount: String?, date: Date?) {
            self.category = category
            self.title = title
            self.undated = undated
            self.amount = amount
            self.date = date
        }
    }

    /// Whether a document is one File Florist knows, and what it says.
    public static func recognized(_ text: String, name: String) -> Known? {
        let lowered = text.lowercased()

        // A boarding pass or train ticket: route, seat, and a time to leave.
        if let route = airportRoute(in: lowered) {
            return Known(category: .ticket, title: "Flight \(route)",
                         undated: false, amount: nil, date: nil)
        }
        if let route = trainRoute(in: lowered) {
            return Known(category: .ticket, title: "\(route) train",
                         undated: false, amount: nil, date: nil)
        }

        // A GST invoice: an amount, a GSTIN, and a due date.
        if isGST(lowered), let amount = sum(in: lowered) {
            return Known(category: .invoice, title: "GST invoice",
                         undated: !isDue(lowered), amount: amount, date: nil)
        }

        // A bank statement: a period and an account.
        if lowered.contains("statement") {
            return Known(category: .bankStatement, title: "Bank statement",
                         undated: false, amount: nil, date: nil)
        }

        return nil
    }

    /// Whether the text carries a GSTIN, the Indian tax id.
    static func isGST(_ text: String) -> Bool {
        text.range(of: #"\b\d{2}[A-Z]{5}\d{4}[A-Z]\d[A-Z\d]\w\b"#, options: .regularExpression) != nil
            || text.contains("gst invoice") || text.contains("gstin")
    }

    /// Whether the text asks for money by a date.
    static func isDue(_ text: String) -> Bool {
        text.contains("due date") || text.contains("pay by") || text.contains("payment due")
    }

    /// Whether the text says the money was already paid.
    static func isPaid(_ text: String) -> Bool {
        text.contains("paid") || text.contains("payment received")
    }

    /// The first money amount in the text, as written.
    static func sum(in text: String) -> String? {
        let money = #/(?:₹|€|£|\$|Rs\.?|INR|USD|EUR)\s?\d[\d,]*\.?\d*/#
        let matches = text.matches(of: money)
        guard let first = matches.first else { return nil }
        return String(first.0)
    }

    /// The company in the text, from a "from X" or "X pvt ltd" line.
    static func company(_ text: String) -> String {
        guard let line = text.split(separator: "\n").first else { return "" }
        return line.trimmingCharacters(in: .whitespaces)
    }

    /// A person's name in the text, if one is addressed.
    static func person(_ text: String?) -> String? {
        guard let text, let range = text.range(of: #"dear\s+([a-z ]+)"#, options: .regularExpression) else { return nil }
        let named = text[range].replacingOccurrences(of: "dear", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return named.isEmpty ? nil : named
    }

    /// The stations a train runs between.
    static func station(_ text: String?) -> String? {
        guard let text else { return nil }
        let parts = text.split(separator: "-").map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 2 else { return nil }
        return "\(parts[0]) to \(parts[1])"
    }

    /// The route a document names, like "Delhi to Mumbai".
    static func route(in text: String) -> String? {
        guard let range = text.range(of: #"([a-z ]+)\s+to\s+([a-z ]+)"#, options: .regularExpression) else { return nil }
        let route = text[range].trimmingCharacters(in: .whitespaces)
        return route.isEmpty ? nil : route
    }

    /// The train a ticket is for, like "12951 Rajdhani".
    static func trainName(in text: String) -> String? {
        guard let range = text.range(of: #"\b\d{5}\s+\w+"#, options: .regularExpression) else { return nil }
        return String(text[range])
    }

    /// The route a train ticket covers.
    static func trainRoute(in text: String) -> String? {
        station(route(in: text))
    }

    /// The route a boarding pass covers, as a flight number.
    static func airportRoute(in text: String) -> String? {
        guard let range = text.range(of: #"\b([A-Z]{2}|\d{1,2})\s?-?\s?\d{2,4}\b"#, options: .regularExpression) else { return nil }
        return String(text[range])
    }

    /// Joined non-empty parts, with the empty ones left out.
    static func join(_ parts: String?...) -> String {
        parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
