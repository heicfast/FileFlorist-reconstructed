import Foundation
import ImageIO
import Vision

// FloristReader/main.swift — reconstructed from the original helper binary
// (Contents/MacOS/FloristReader, 140 080 B). Symbol evidence: main 0x1000011e8,
// send 0x10000189c, ready(Request) -> Answer 0x100001a10; the field records
// (__swift5_fieldmd) give Request {id, image, orientation, quick, languages}
// and Answer {id, lines, heights, tops, lefts, rights, confidence, error}.
// The host app writes one JSON line per picture (ReaderHelper.read) and reads
// one JSON line back; the Vision pass runs here so a slow read never blocks
// the app.

/// What the host app asked the helper to read.
struct Request: Codable {
    var id: Int
    var image: String
    var orientation: UInt32?
    var quick: Bool?
    var languages: [String]?
}

/// What the helper read out of one picture: a line per text observation with
/// its box (Vision's normalized coordinates, `tops` flipped to count from the
/// top), the mean confidence, or why nothing was read.
struct Answer: Codable, Equatable {
    var id: Int
    var lines: [String]
    var heights: [Double]
    var tops: [Double]
    var lefts: [Double]
    var rights: [Double]
    var confidence: Double
    var error: String?
}

@main
struct FloristReader {
    static let work = DispatchQueue(label: "florist-reader", qos: .userInitiated, attributes: .concurrent)
    static let turns = DispatchSemaphore(value: 1)
    static let writing = NSLock()
    static let output = FileHandle.standardOutput

    /// JSON plus a newline, one writer at a time (send 0x10000189c).
    static func send(_ answer: Answer) {
        var data = (try? JSONEncoder().encode(answer)) ?? Data()
        data.append(0x0a)
        writing.lock()
        defer { writing.unlock() }
        output.write(data)
    }

    /// One picture through Vision (ready 0x100001a10). The file is read with
    /// ImageIO (CGImageSourceCreateWithURL / CreateImageAtIndex, options nil);
    /// a picture that will not open is "unreadable picture" (0x100006670).
    /// The request is accurate with language correction, or fast without it
    /// when `quick` (setRecognitionLevel: w22 & 1, setUsesLanguageCorrection:
    /// 1 − quick, 0x100001b08–0x100001b20). A language list turns on automatic
    /// language detection when it is the one constant list the helper knows,
    /// otherwise it becomes the recognizer's languages (0x100001b24–0x100001bfc).
    /// The orientation is kept when it is 1…8, else .up (0x100001c0c–0x100001c24).
    /// Each observation's top candidate is a line; its box gives height,
    /// 1 − maxY (the distance from the top), minX and maxX; the confidences
    /// are summed (fadd d13, 0x100002084) and divided by the line count
    /// (ucvtf / fdiv 0x10000230c). A throwing pass reports "\(error)".
    static func ready(_ request: Request) -> Answer {
        let none = Answer(id: request.id, lines: [], heights: [], tops: [], lefts: [], rights: [], confidence: 0, error: nil)
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: request.image) as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            return Answer(id: request.id, lines: [], heights: [], tops: [], lefts: [], rights: [], confidence: 0, error: "unreadable picture")
        }
        let quick = request.quick == true
        let ask = VNRecognizeTextRequest()
        ask.recognitionLevel = quick ? .fast : .accurate
        ask.usesLanguageCorrection = !quick
        if let languages = request.languages {
            if languages == ["auto"] {
                ask.automaticallyDetectsLanguage = true
            } else if !languages.isEmpty {
                ask.recognitionLanguages = languages
            }
        }
        let raw = request.orientation.map(Int.init) ?? 1
        let orientation = CGImagePropertyOrientation(rawValue: UInt32((1...8).contains(raw) ? raw : 1)) ?? .up
        let handler = VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
        do {
            try handler.perform([ask])
            let results = ask.results ?? []
            var lines: [String] = [], heights: [Double] = [], tops: [Double] = [], lefts: [Double] = [], rights: [Double] = []
            var total = 0.0
            for observation in results {
                guard let top = observation.topCandidates(1).first else { continue }
                lines.append(top.string)
                let box = observation.boundingBox
                heights.append(box.height)
                tops.append(1 - box.maxY)
                lefts.append(box.minX)
                rights.append(box.maxX)
                total += Double(top.confidence)
            }
            guard !lines.isEmpty else { return none }
            return Answer(id: request.id, lines: lines, heights: heights, tops: tops, lefts: lefts, rights: rights,
                          confidence: total / Double(lines.count), error: nil)
        } catch {
            return Answer(id: request.id, lines: [], heights: [], tops: [], lefts: [], rights: [], confidence: 0, error: "\(error)")
        }
    }

    /// Line by line from stdin: decode, take the turn (turns.wait 0x100001700),
    /// read on the work queue and give the turn back (closure 0x1000036d8:
    /// ready, send, signal). The first line out is the greeting — an empty
    /// answer with id 0 — which the host takes as "the helper is up"
    /// (main 0x1000013e0–0x100001408).
    static func main() throws {
        send(Answer(id: 0, lines: [], heights: [], tops: [], lefts: [], rights: [], confidence: 0, error: nil))
        while let line = readLine(strippingNewline: true) {
            guard let data = line.data(using: .utf8),
                  let request = try? JSONDecoder().decode(Request.self, from: data) else { continue }
            turns.wait()
            work.async {
                send(ready(request))
                turns.signal()
            }
        }
    }
}
