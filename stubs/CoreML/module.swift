// CoreML stub (local typecheck harness only — never shipped).
// API surface taken from the original binary's selectors (featureValueWithDouble:,
// featureValueForName:, featureNames, dictionaryValue, type 6 = dictionary,
// setComputeUnits:, predictionFromFeatures:error:) + the macOS 26 SDK shapes.
import Foundation

public class MLModelConfiguration {
    public init() {}
    public var computeUnits: MLComputeUnits = .cpuOnly
}
public struct MLComputeUnits: Sendable {
    public static let cpuOnly = MLComputeUnits()
    public static let cpuAndGPU = MLComputeUnits()
    public static let all = MLComputeUnits()
    public static let cpuAndNeuralEngine = MLComputeUnits()
}
public class MLModel {
    // the harness has no model files: the load fails as it would for a missing resource
    public init(contentsOf url: URL, configuration: MLModelConfiguration? = nil) throws { throw NSError(domain: "CoreML stub", code: 1) }
    public func prediction(from features: MLDictionaryFeatureProvider) throws -> MLModelPrediction { fatalError() }
}
public class MLDictionaryFeatureProvider {
    public init(dictionary: [String: Any]) throws { fatalError() }
    public func featureValue(for name: String) -> MLFeatureValue? { fatalError() }
}
public enum MLFeatureType: Int, Sendable {
    case invalid = 0, int64, double, string, dictionary, sequence, multiArray, image, pixelBuffer
}
public class MLFeatureValue {
    public init(double: Double) { fatalError() }
    public init(string: String) { fatalError() }
    public init(int64: Int64) { fatalError() }
    public var type: MLFeatureType { fatalError() }
    public var doubleValue: Double { fatalError() }
    public var dictionaryValue: [AnyHashable: Any] { fatalError() }
}
public class MLModelPrediction {
    public var featureNames: Set<String> { fatalError() }
    public func featureValue(for name: String) -> MLFeatureValue? { fatalError() }
}
