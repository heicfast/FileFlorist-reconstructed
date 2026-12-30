import Foundation
import CoreGraphics

// TidyCore/PaperPictures.swift — reconstructed from binary reflection metadata
// Evidence: __swift5_fieldmd + __swift5_types + demangled symbols

public enum PaperPictures {
    /// The kind of paper a page picture shows, by the page classifier (Core ML through Vision).
    /// Evidence (session 39): `kind(ofPage:)` 0x10053bad0 + resume 0x10053bae8 and closure 0x10053b578
    /// run a `VNCoreMLRequest` (centre-crop, `VNImageRequestHandler(cgImage:options: [:])`) through
    /// `Eyes.pictures`, take the first `VNClassificationObservation`'s identifier and confidence,
    /// and map the identifier with `FileCategory(rawValue:)`. The model holder and the `Vigil` gate
    /// it runs through are not decoded yet, so no kind is reported.
    public static func kind(ofPage image: CGImage) async -> (category: FileCategory, probability: Double)? { nil }
}
