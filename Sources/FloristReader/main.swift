// FloristReader/main.swift — reconstructed from binary evidence
// Evidence: CLI helper symbols (printf/format strings, argv handling)
import Foundation

@main
struct ReaderHelper {
    static func main() {
        let args = CommandLine.arguments
        guard args.count > 1 else {
            FileHandle.standardError.write("usage: florist-reader <file>\n".data(using: .utf8)!)
            exit(1)
        }
        let url = URL(fileURLWithPath: args[1])
        if let data = try? String(contentsOf: url, encoding: .utf8) {
            print(data.prefix(4096))
        }
    }
}
