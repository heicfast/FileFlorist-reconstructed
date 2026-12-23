// TidyCore/PhotoLook.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols
import Foundation

public struct PhotoLook: Codable, Equatable, Sendable {
    public let url: URL
    public let taken: Foundation.Date?
    public let print: Vision.FeaturePrintObservation?
    public let score: Float
    public let utility: Bool
    public let bytes: Int
    public init(url: URL, taken: Foundation.Date?, print: Vision.FeaturePrintObservation?, score: Float, utility: Bool, bytes: Int) {
        self.url = url
        self.taken = taken
        self.print = print
        self.score = score
        self.utility = utility
        self.bytes = bytes
    }
}
