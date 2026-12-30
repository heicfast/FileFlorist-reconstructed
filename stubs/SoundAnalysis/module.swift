// SoundAnalysis stub (local typecheck harness only — never shipped).
// Only what SoundReader.swift names: SNRequest, SNResult, SNResultsStreamObserving.
import Foundation

open class SNRequest: NSObject, Sendable {}
open class SNResult: NSObject, Sendable {}
public protocol SNResultsStreamObserving: NSObjectProtocol {
    func request(_ request: SNRequest, didProduce result: SNResult)
    func request(_ request: SNRequest, didFinishWithError error: Error)
    func requestDidComplete(_ request: SNRequest)
}
extension SNResultsStreamObserving {
    public func request(_ request: SNRequest, didFinishWithError error: Error) {}
    public func requestDidComplete(_ request: SNRequest) {}
}
