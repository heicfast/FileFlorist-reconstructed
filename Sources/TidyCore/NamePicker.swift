// TidyCore/NamePicker.swift — keeping the model's name honest to the file

import Foundation

/// Checks that a name keeps what the file itself says.
public enum NamePicker {

    /// Words too vague to insist a name keeps them.
    public static let vague: Set<String> = [
        "document", "file", "image", "photo", "picture", "scan",
        "new", "untitled", "unknown", "misc", "various", "stuff",
        "things", "other", "general", "personal", "work", "important"
    ]

    /// The words each kind owns in a name, commonest first.
    public static let kindsOwnWords: [FileCategory: [String]] = [
        .invoice: ["invoice", "bill", "vat"],
        .receipt: ["receipt", "till"],
        .bankStatement: ["bank statement", "statement", "bank"],
        .taxDocument: ["tax return", "tax", "return"],
        .contract: ["contract", "agreement"],
        .idDocument: ["passport", "licence", "license", "id"],
        .ticket: ["ticket", "boarding pass", "pass"],
        .resume: ["cv", "résumé", "resume"],
        .studyMaterial: ["notes", "revision", "study"],
        .document: ["letter", "report", "memo"],
        .screenshot: ["screenshot", "capture"],
        .photo: ["photo", "picture"],
        .graphic: ["poster", "logo", "artwork"],
        .spreadsheet: ["spreadsheet", "sheet", "budget"],
        .presentation: ["slides", "deck"],
        .ebook: ["book", "novel"],
        .installer: ["installer", "setup"],
        .archive: ["archive", "backup"],
        .audio: ["podcast", "recording", "track"],
        .video: ["video", "footage", "clip"],
        .code: ["source", "script"]
    ]

    /// Whether the model's answer keeps the subject the pictures saw.
    public static func keepsSubject(model: String, rules: String, content: FileContent) -> Bool {
        // what the pictures say it's of
        let seen = content.imageHints + content.imageLabels
        guard !seen.isEmpty else { return true }
        // how strongly each was seen; your rules count double, vague words not at all
        let strength: (String) -> Double = { subject in
            var weight = Double(seen.filter { $0.localizedCaseInsensitiveContains(subject) }.count)
            if rules.localizedCaseInsensitiveContains(subject) { weight += 2 }
            if vague.contains(subject.lowercased()) { weight = -1 }
            return weight
        }
        guard let subject = seen.max(by: { strength($0) < strength($1) }) else { return true }
        guard strength(subject) > 0 else { return true }
        return model.localizedCaseInsensitiveContains(subject)
    }

    /// Whether the answer keeps what the file is.
    static func keepsWhatItIs(model: String, rules: String, content: FileContent) -> Bool {
        // what the reader decided it is, if it decided
        if let printed = content.pageKind, !printed.isEmpty {
            return model.localizedCaseInsensitiveContains(printed)
        }
        // otherwise: the first kind word the file's own words say
        let said = ([content.text] + content.headings).joined(separator: " ").lowercased()
        let yours = rules.lowercased()
        let owns = kindsOwnWords.values.flatMap { $0 }.sorted { $0.count > $1.count }
        let saysIt: (String) -> Bool = { word in said.contains(word) || yours.contains(word) }
        guard let it = owns.first(where: saysIt) else { return true }
        return model.localizedCaseInsensitiveContains(it)
    }

    /// Whether the answer keeps who sent it.
    static func keepsSender(model: String, rules: String, content: FileContent, category: FileCategory) -> Bool {
        // only post needs its sender in the name
        guard category.carriesAmount || category == .document || category == .contract else { return true }
        guard let sender = content.sender, !sender.isEmpty else { return true }
        return model.localizedCaseInsensitiveContains(sender)
    }

    /// Whether the answer keeps the heading it printed.
    static func keepsHeading(model: String, rules: String, content: FileContent, category: FileCategory) -> Bool {
        guard let heading = content.headings.first, !heading.isEmpty else { return true }
        // the whole heading is a lot to ask: its longest word will do
        let key = heading.split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
            .max(by: { $0.count < $1.count }) ?? heading[...]
        return model.localizedCaseInsensitiveContains(String(key))
    }

    /// Whether the answer keeps a person the file is about.
    static func keepsSomeone(model: String, rules: String, content: FileContent, category: FileCategory) -> Bool {
        // who made it, or who it's to
        guard let someone = content.artist ?? NameDetails.addressee(content), !someone.isEmpty else { return true }
        return model.localizedCaseInsensitiveContains(someone)
    }

    /// The best name the model's answer can give, or none when it can't.
    static func best(model: String, rules: String?, content: FileContent, category: FileCategory) -> String {
        // one line, trimmed: a name is not a paragraph
        let answer = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !answer.isEmpty, !NameQuality.isUnclear(answer) else { return "" }
        // the answer must keep what the file itself says, each kind its own way
        let yours = rules ?? ""
        var keeps: Bool
        switch category {
        case .photo, .graphic, .screenshot:
            keeps = keepsSubject(model: answer, rules: yours, content: content)
        case .invoice, .receipt, .bankStatement, .taxDocument, .idDocument,
             .ticket, .resume, .studyMaterial, .document, .contract:
            keeps = keepsWhatItIs(model: answer, rules: yours, content: content)
                && keepsSender(model: answer, rules: yours, content: content, category: category)
                && keepsHeading(model: answer, rules: yours, content: content, category: category)
        case .audio:
            keeps = keepsSomeone(model: answer, rules: yours, content: content, category: category)
        case .video:
            keeps = keepsSubject(model: answer, rules: yours, content: content)
        default:
            keeps = true
        }
        guard keeps else { return "" }
        return answer
    }
}
