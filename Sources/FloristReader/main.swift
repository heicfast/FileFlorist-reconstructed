import Foundation

// FloristReader/main.swift — reconstructed from the original helper binary
// Symbol evidence:
//   FloristReader (top level): ready(Request) -> Answer, send(Answer),
//     work: DispatchQueue, turns: DispatchSemaphore, output: NSFileHandle,
//     writing: NSLock, main throws -> ()
//   Request: Codable (init(from:))
//   Answer: Codable + Equatable (CodingKeys synthesized)

/// What the host app asked the helper to read.
struct Request: Codable {
    var url: URL
    var detail: Bool
}

/// What the helper read out of one file.
struct Answer: Codable, Equatable {
    var text: String
    var error: String?
}

@main
struct FloristReader {
    static let work = DispatchQueue(label: "florist.reader")
    static let turns = DispatchSemaphore(value: 1)
    static let writing = NSLock()
    static let output = FileHandle.standardOutput

    static func ready(_ request: Request) -> Answer {
        guard let text = try? String(contentsOf: request.url, encoding: .utf8) else {
            return Answer(text: "", error: "unreadable")
        }
        return Answer(text: String(text.prefix(4096)), error: nil)
    }

    static func send(_ answer: Answer) {
        writing.lock()
        defer { writing.unlock() }
        if let data = try? JSONEncoder().encode(answer),
           let line = String(data: data, encoding: .utf8) {
            output.write((line + "\n").data(using: .utf8)!)
        }
    }

    static func main() throws {
        let input = String(data: FileHandle.standardInput.readDataToEndOfFile(),
                          encoding: .utf8) ?? ""
        for line in input.split(separator: "\n") {
            guard let data = line.data(using: .utf8),
                  let request = try? JSONDecoder().decode(Request.self, from: data) else { continue }
            send(ready(request))
        }
    }
}
