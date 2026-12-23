import Foundation
import Compression

// TidyCore/Fuzz.swift — fuzzing the florist: files that say nothing, or say it wrong

/// A fuzzer for the sorter: it makes files full of noise — random bytes, thin PDFs,
/// zips of nonsense — then runs the tidier over them again and again, watching that
/// nothing hangs, crashes, or claims to be sure about nothing at all.
public enum Fuzz {

    // MARK: - Making the noise

    /// Fill a folder with a small corpus of hostile files: random bytes, an empty file,
    /// a thin PDF, a zip of oddments. Returns how many files were made.
    public static func make(in folder: URL) throws -> Int {
        let manager = FileManager.default
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)

        // Random bytes, so readers meet files that say nothing at all.
        let random: (Int) -> Data = { count in
            var bytes = [UInt8](repeating: 0, count: count)
            var generator = SystemRandomNumberGenerator()
            for index in bytes.indices {
                bytes[index] = UInt8.random(in: .min ... .max, using: &generator)
            }
            return Data(bytes)
        }

        var made = 0
        func put(_ name: String, _ data: Data) throws {
            try data.write(to: folder.appendingPathComponent(name), options: .atomic)
            made += 1
        }

        try put("noise.bin", random(2048))
        try put("empty.txt", Data())
        try put("thin.pdf", pdf([
            "Fuzz", "A page of almost nothing", " ", "The end"
        ]))
        try put("oddments.zip", zip([
            ("noise.bin", random(512)),
            ("note.txt", Data("A file inside a file, saying nothing much.".utf8)),
            ("empty.pdf", pdf([]))
        ]))
        for number in 0..<6 {
            try put("fuzz-\(number).dat", random(64 * (number + 1)))
        }
        return made
    }

    // MARK: - Running the sorter

    /// Sort the folder over and over until the seconds run out, and report what
    /// happened: how many answers, how many unsure, and, when verbose, each answer.
    public static func run(_ folder: URL, settings: TidySettings,
                           seconds: Double, verbose: Bool) async -> String {
        let tidier = Tidier(settings: settings, lessons: Lessons())
        let files = ((try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil)) ?? [])
            .filter { !$0.hasDirectoryPath }
        guard !files.isEmpty else { return "Nothing to sort in \(folder.lastPathComponent)." }

        let deadline = Date().addingTimeInterval(max(0, seconds))
        var rounds = 0
        var answers = 0
        var unsure = 0
        var lines: [String] = []
        while Date() < deadline {
            rounds += 1
            for file in files {
                let left = max(1, deadline.timeIntervalSinceNow)
                let proposal = await tidier.firstAnswer(for: file, in: folder, within: left)
                answers += 1
                if !proposal.sure { unsure += 1 }
                if verbose { lines.append("\(file.lastPathComponent) — \(proposal.category.label)") }
            }
        }
        let share = answers > 0 ? Int((Double(unsure) / Double(answers)) * 100) : 0
        var report = ["\(rounds) round\(rounds == 1 ? "" : "s") over \(files.count) file\(files.count == 1 ? "" : "s"): "
                      + "\(answers) answers, \(unsure) unsure (\(share)%)"]
        report.append(contentsOf: lines)
        return report.joined(separator: "\n")
    }

    // MARK: - File shapes

    /// A small, real, one-page PDF whose page says the given lines.
    public static func pdf(_ lines: [String]) -> Data {
        var content = "BT /F1 12 Tf 72 720 Td 16 TL\n"
        for line in lines {
            let safe = line
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "(", with: "\\(")
                .replacingOccurrences(of: ")", with: "\\)")
            content += "(\(safe)) Tj T*\n"
        }
        content += "ET"
        let objects = [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
                + "/Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>",
            "<< /Length \(content.utf8.count) >>\nstream\n\(content)\nendstream",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
        ]
        var out = Data("%PDF-1.4\n".utf8)
        var offsets: [Int] = []
        for (index, object) in objects.enumerated() {
            offsets.append(out.count)
            out.append(Data("\(index + 1) 0 obj\n\(object)\nendobj\n".utf8))
        }
        let start = out.count
        out.append(Data("xref\n0 \(objects.count + 1)\n0000000000 65535 f \n".utf8))
        for offset in offsets {
            out.append(Data(String(format: "%010d 00000 n \n", offset).utf8))
        }
        out.append(Data(("trailer\n<< /Size \(objects.count + 1) /Root 1 0 R >>\n"
                         + "startxref\n\(start)\n%%EOF").utf8))
        return out
    }

    /// A real ZIP archive holding the given entries, each deflated as ZIP entries are.
    public static func zip(_ entries: [(String, Data)]) -> Data {
        var out = Data()
        var central: [(name: String, crc: UInt32, size: Int, squeezed: Int, method: UInt16, at: Int)] = []
        for (name, raw) in entries {
            // Only deflate when it helps; empty and incompressible entries are stored as they are.
            let deflated = deflate(raw)
            let deflating = !raw.isEmpty && deflated.count < raw.count
            let squeezed = deflating ? deflated : raw
            let method: UInt16 = deflating ? 8 : 0
            let crc = checksum(raw)
            let at = out.count
            put32(&out, 0x04034b50)              // local file header
            put16(&out, 20)                      // version needed
            put16(&out, 0)                       // flags
            put16(&out, method)                  // deflated, or stored as it is
            put16(&out, 0); put16(&out, 0)       // time, date
            put32(&out, crc)
            put32(&out, UInt32(squeezed.count))  // size as stored
            put32(&out, UInt32(raw.count))       // size as it was
            put16(&out, UInt16(name.utf8.count))
            put16(&out, 0)                       // extra length
            out.append(Data(name.utf8))
            out.append(squeezed)
            central.append((name, crc, raw.count, squeezed.count, method, at))
        }
        let directory = out.count
        for entry in central {
            put32(&out, 0x02014b50)                      // central directory header
            put16(&out, 20); put16(&out, 20)             // made by, needed
            put16(&out, 0); put16(&out, entry.method)    // flags, method
            put16(&out, 0); put16(&out, 0)               // time, date
            put32(&out, entry.crc)
            put32(&out, UInt32(entry.squeezed))
            put32(&out, UInt32(entry.size))
            put16(&out, UInt16(entry.name.utf8.count))
            put16(&out, 0); put16(&out, 0)               // extra, comment
            put16(&out, 0); put16(&out, 0)               // disk, inner attributes
            put32(&out, 0)                               // outer attributes
            put32(&out, UInt32(entry.at))
            out.append(Data(entry.name.utf8))
        }
        let directorySize = out.count - directory
        put32(&out, 0x06054b50)                          // end of directory
        put16(&out, 0); put16(&out, 0)                   // this disk, disk with directory
        put16(&out, UInt16(central.count))
        put16(&out, UInt16(central.count))
        put32(&out, UInt32(directorySize))
        put32(&out, UInt32(directory))
        put16(&out, 0)                                   // comment length
        return out
    }

    /// Bytes squeezed the way ZIP entries are: raw DEFLATE, with no header around it.
    public static func deflate(_ data: Data) -> Data {
        guard !data.isEmpty else { return Data() }
        let capacity = data.count + data.count / 2 + 256
        var output = Data(count: capacity)
        let written = output.withUnsafeMutableBytes { spare -> Int in
            guard let base = spare.baseAddress else { return 0 }
            return data.withUnsafeBytes { raw -> Int in
                guard let source = raw.baseAddress else { return 0 }
                return compression_encode_buffer(
                    base.assumingMemoryBound(to: UInt8.self), capacity,
                    source.assumingMemoryBound(to: UInt8.self), data.count,
                    nil, COMPRESSION_ZLIB)
            }
        }
        return output.prefix(written)
    }

    // MARK: - Inside

    /// The checksum every ZIP entry carries, counted the way ZIP counts it.
    static let crcTable: [UInt32] = (0..<256).map { seed in
        var value = UInt32(seed)
        for _ in 0..<8 {
            value = value & 1 == 1 ? 0xEDB88320 ^ (value >> 1) : value >> 1
        }
        return value
    }

    static func checksum(_ data: Data) -> UInt32 {
        var sum: UInt32 = 0xFFFFFFFF
        for byte in data {
            sum = crcTable[Int((sum ^ UInt32(byte)) & 0xFF)] ^ (sum >> 8)
        }
        return sum ^ 0xFFFFFFFF
    }

    static func put16(_ data: inout Data, _ value: UInt16) {
        data.append(contentsOf: [UInt8(value & 0xFF), UInt8(value >> 8)])
    }

    static func put32(_ data: inout Data, _ value: UInt32) {
        data.append(contentsOf: [UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF),
                                 UInt8((value >> 16) & 0xFF), UInt8(value >> 24)])
    }
}
