import Foundation

// TidyCore/UndoReport.swift — the worded outcome of putting files back.
// Evidence: TidyCore.UndoReport is an ENUM with three static members:
//   UndoReport.list([String]) -> String
//   UndoReport.summary(missing: [URL], failed: [(file: URL, error: Error)]) -> String?
//   UndoReport.notSorted([(file: URL, error: Error)]) -> String?
// The localized shells live in Tidy; the strings "%lld files couldn't be
// put back: %@. The first said: %@" and "Putting back…" shape the wording.

public enum UndoReport {

    /// A plain list of the files that were put back.
    public static func list(_ names: [String]) -> String {
        names.joined(separator: "\n")
    }

    /// One line about a put-back that met trouble, or nil when all went well.
    /// "%lld files couldn't be put back: %@. The first said: %@"
    public static func summary(missing: [URL], failed: [(file: URL, error: Error)]) -> String? {
        let problems = missing.count + failed.count
        guard problems > 0 else { return nil }
        let first = failed.first?.error.localizedDescription
            ?? missing.first?.lastPathComponent ?? ""
        return "\(problems) files couldn't be put back: \(first). The first said: \(first)"
    }

    /// One line about files that were never sorted in the first place.
    public static func notSorted(_ files: [(file: URL, error: Error)]) -> String? {
        guard !files.isEmpty else { return nil }
        let first = files.first?.error.localizedDescription ?? ""
        return "\(files.count) files couldn't be put back: \(first). The first said: \(first)"
    }
}
