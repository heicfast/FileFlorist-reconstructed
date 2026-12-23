// TidyCore/KeyDetails.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct KeyDetails: Codable, Equatable, Sendable {
    public let vendor: String?
    public let number: String?
    public let amount: String?
    public let value: Double?
    public let currency: String?
    public let date: Foundation.Date?
    public let due: Foundation.Date?
    public let expires: Foundation.Date?
    public init(vendor: String?, number: String?, amount: String?, value: Double?, currency: String?, date: Foundation.Date?, due: Foundation.Date?, expires: Foundation.Date?) {
        self.vendor = vendor
        self.number = number
        self.amount = amount
        self.value = value
        self.currency = currency
        self.date = date
        self.due = due
        self.expires = expires
    }
}

public struct KeyDetails: Codable, Equatable, Sendable {
    public let vendor: String?
    public let number: String?
    public let amount: String?
    public let value: Double?
    public let currency: String?
    public let date: Foundation.Date?
    public let due: Foundation.Date?
    public let expires: Foundation.Date?
    public init(vendor: String?, number: String?, amount: String?, value: Double?, currency: String?, date: Foundation.Date?, due: Foundation.Date?, expires: Foundation.Date?) {
        self.vendor = vendor
        self.number = number
        self.amount = amount
        self.value = value
        self.currency = currency
        self.date = date
        self.due = due
        self.expires = expires
    }
}

public struct KeyDetails: Codable, Equatable, Sendable {
    public let vendor: String?
    public let number: String?
    public let amount: String?
    public let value: Double?
    public let currency: String?
    public let date: Foundation.Date?
    public let due: Foundation.Date?
    public let expires: Foundation.Date?
    public init(vendor: String?, number: String?, amount: String?, value: Double?, currency: String?, date: Foundation.Date?, due: Foundation.Date?, expires: Foundation.Date?) {
        self.vendor = vendor
        self.number = number
        self.amount = amount
        self.value = value
        self.currency = currency
        self.date = date
        self.due = due
        self.expires = expires
    }
}


public struct TaxPack: Codable, Equatable {
    public var year: String
    public var files: [String]
    public init(year: String, files: [String]) {
        self.year = year
        self.files = files
    }
}

