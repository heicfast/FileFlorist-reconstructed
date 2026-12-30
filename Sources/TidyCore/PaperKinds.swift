import Foundation

// TidyCore/PaperKinds.swift — what the paper-kind reader says a page is.
// Evidence: the binary exports PaperKinds.{available, fineKind, kind, whereLoaded}
// (REMAINING.md P1); only `kind(of:)` is placed so far.

public enum PaperKinds {
    /// The kind a page's text leans to, with its probability.
    /// The unspecialized body is 0x10053a35c (<Arg[1] = Dead>, 2296 B): it
    /// returns x0 = the FileCategory tag, x1 = the probability bits.
    /// OPEN: body not decoded (0x10053a35c) — callers: Tidier.doubts (0x1005cbcf0),
    /// Tidier.build's `??` autoclosure 0x1005c4ba0.
    static func kind(of text: String) -> (category: FileCategory, probability: Double)? {
        nil
    }
}
