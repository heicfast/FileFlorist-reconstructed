// CoreML stub (local typecheck harness only — never shipped).
import Foundation

public class MLModelConfiguration {
    public init() {}
    public var computeUnits: MLComputeUnits { get { fatalError() } set { fatalError() } }
}
public struct MLComputeUnits: Sendable {
    public static let cpuOnly = MLComputeUnits()
    public static let cpuAndGPU = MLComputeUnits()
    public static let all = MLComputeUnits()
    public static let cpuAndNeuralEngine = MLComputeUnits()
}
public class MLModel {
    public init(contentsOf url: URL, configuration: MLModelConfiguration?) throws { fatalError() }
    public func prediction(from features: MLDictionaryFeatureProvider) throws -> MLDictionaryFeatureProvider { fatalError() }
}
public class MLDictionaryFeatureProvider {
    public init(dictionary: [String: Any]) throws { fatalError() }
    public func featureValue(for name: String) -> MLFeatureValue? { fatalError() }
}
public class MLFeatureValue {
    public var doubleValue: Double { fatalError() }
}
