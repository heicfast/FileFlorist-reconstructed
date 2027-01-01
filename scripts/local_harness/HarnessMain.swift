// scripts/local_harness/main.swift — runs the rebuilt naming rules on Linux
//
// The macOS CI run is the only place the real app runs (Vision, PDFKit and
// friends), but most of the rules are plain Swift and Foundation. This
// harness compiles the Linux-transformed TidyCore copy (what typecheck.sh
// leaves in /tmp/tc/TidyCore) together with the stub modules into one
// executable, so a change to the naming rules can be tried on the demo
// files in seconds instead of one 30-55 minute CI run.
//
//   bash scripts/local_harness.sh <folder or file>...
//
// For every file it prints what the reader found and what the rules would
// call it (Tidier.build with no model answer — the "basic rules" banner
// the CI runner shows).
import Foundation
import UniformTypeIdentifiers

@main
struct Harness {
    static func main() async {
        let tidier = Tidier(settings: TidySettings(), lessons: Lessons())
        for path in CommandLine.arguments.dropFirst() {
            let url = URL(fileURLWithPath: path)
            var files: [URL] = []
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue {
                files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
                files.sort { $0.path < $1.path }
            } else {
                files = [url]
            }
            for file in files where file.pathExtension.lowercased() != "ds_store" {
                var facts = FileInspector.facts(for: file)
                // LaunchServices is not here: the extension table of the UTType stub stands in for it
                if facts.type == nil { facts.type = UTType(filenameExtension: file.pathExtension) }
                let content = await ContentReader.read(facts)
                print("== \(file.lastPathComponent)  [\(facts.fileExtension)] type=\(facts.type?.identifier ?? "nil") screenshot=\(facts.isScreenshot) origins=\(facts.origins)")
                print("   documentTitle=\(content.documentTitle ?? "nil") headings=\(content.headings)")
                print("   text=\(content.text.prefix(160).replacingOccurrences(of: "\n", with: "⏎"))")
                print("   labels=\(content.imageLabels) hints=\(content.imageHints) taken=\(content.taken.map { "\($0)" } ?? "nil")")
                if ProcessInfo.processInfo.environment["FF_PROBE"] == "1" {
                    let lines = content.text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                    print("   titleLike=\(TextClues.titleLikeLines(in: content.text, limit: 25))")
                    print("   formTitle=\(BasicNamer.formTitle(content.text) ?? "nil") logName=\(NameDetails.logName(lines) ?? "nil") plainKind=\(NameDetails.plainKind(content).map { "\($0.name)/\($0.kind)" } ?? "nil")")
                    print("   sender=\(Letterhead.sender(content) ?? "nil") kindHeading=\(Letterhead.kindHeading(content) ?? "nil") headline=\(Letterhead.title(sender: Letterhead.sender(content).map(Letterhead.clean) ?? "", kind: Letterhead.kindHeading(content)?.lowercased() ?? ""))")
                    print("   firstDate=\(TextClues.firstDate(in: content.text, now: Date(timeIntervalSince1970: 1_797_555_200)).map { "\($0)" } ?? "nil") total=\(TextClues.totalAmount(in: content.text) ?? "nil")")
                }
                if ProcessInfo.processInfo.environment["FF_PROBE"] == "1" {
                    print("   unclear2: report=\(NameQuality.isUnclear("report")) final=\(NameQuality.isUnclear("final")) rf=\(NameQuality.isUnclear("report final")) Rf=\(NameQuality.isUnclear("Report final")) notes=\(NameQuality.isUnclear("notes")) untitled=\(NameQuality.isUnclear("untitled")) probe=\(NameQuality.isUnclear("probe-heading"))")
                    print("   unclear: name=\(NameQuality.isUnclear(facts.name)) base=\(NameQuality.isUnclear(facts.baseName)) renameFiles=\(tidier.settings.renameFiles) onlyUnclear=\(tidier.settings.onlyUnclearNames)")
                }
                let reading = Classifier.judge(facts, content)
                print("   judge: \(reading.category) \(reading.certainty)")
                if let d = BasicNamer.describe(facts, content) {
                    if ProcessInfo.processInfo.environment["FF_PROBE"] == "1" {
                        let t1 = TitleBlock.completed(d.title, facts, content, category: d.category)
                        let t2 = NameDetails.completed(t1, facts, content, category: d.category)
                        let t3 = NamePatterns.apply(t2, category: d.category, text: content.text)
                        print("   ladder: titleBlock=\(t1) nameDetails=\(t2) patterns=\(t3) fileName=\(NameBuilder.fileName(for: d, facts: facts, settings: TidySettings()) ?? "nil")")
                    }
                    print("   describe: title=\(d.title) date=\(d.date.map { "\($0)" } ?? "nil") amount=\(d.amount ?? "nil") category=\(d.category) settled=\(d.settled) summary=\(d.summary)")
                } else {
                    print("   describe: nil")
                }
                let trace = ProcessInfo.processInfo.environment["FF_TRACE"] == "1" ? Tidier.Trace() : nil
                let p = await Tidier.$trace.withValue(trace) { tidier.build(facts, content, judged: nil, folder: url) }
                if let trace { for line in trace.lines { print("   trace: \(line)") } }
                print("   build: \(p.newName)  → \(p.destinationFolder?.lastPathComponent ?? "-")  category=\(p.category) sure=\(p.sure) why=\(p.why) doubts=\(p.doubts)")
            }
        }
    }
}
