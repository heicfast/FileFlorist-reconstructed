// Accelerate stub (local typecheck harness only — never shipped).
// The three vDSP overlay entry points MeaningSearch uses. MeaningSearch.unit
// (0x1004be7f4) calls vDSP_svesq (sumOfSquares) and vDSP_vsmul (multiply(_:)
// with a scalar); rank (0x1004b911c) and FileQuestions.related (0x100413508)
// call vDSP_dotpr (dot(_:_:)).
public enum vDSP {
    public static func sumOfSquares(_ vector: [Float]) -> Float {
        vector.reduce(0) { $0 + $1 * $1 }
    }
    public static func multiply(_ scalar: Float, _ vector: [Float]) -> [Float] {
        vector.map { $0 * scalar }
    }
    public static func dot(_ a: [Float], _ b: [Float]) -> Float {
        zip(a, b).reduce(0) { $0 + $1.0 * $1.1 }
    }
}
