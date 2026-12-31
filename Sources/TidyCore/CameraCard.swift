import Foundation
import UniformTypeIdentifiers

// TidyCore/CameraCard.swift — spotting camera memory cards so photos can be offered for import

public enum CameraCard {

    /// Media files that mean "a camera was here".
    public static let mediaExtensions: Set<String> = [
        "jpg", "jpeg", "heic", "heif", "png", "dng", "cr2", "cr3", "nef", "arw", "raf", "orf",
        "rw2", "mov", "mp4", "m4v", "mts", "avi", "insv", "lrv"
    ]

    /// A volume is a camera card when it carries a DCIM folder.
    static func isCard(at url: URL) -> Bool {
        dcim(on: url) != nil
    }

    /// The DCIM folder on a volume, if there is one.
    public static func dcim(on url: URL) -> URL? {
        let candidates = [url.appendingPathComponent("DCIM"),
                          url.appendingPathComponent("dcim")]
        return candidates.first { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// Every mounted volume that looks like a camera card.
    static func mountPoints() -> [URL] {
        (FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: [.volumeIsReadOnlyKey], options: []) ?? [])
            .filter { !$0.path.hasPrefix("/System") && isCard(at: $0) }
    }

    /// The media files on a card, under its DCIM tree, sorted by date taken.
    public static func media(on url: URL) -> [URL] {
        guard let dcim = dcim(on: url) else { return [] }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dcim.path)) ?? []
        return names
            .map { dcim.appendingPathComponent($0) }
            .filter { isDirectory($0) }
            .flatMap { mediaFiles(in: $0) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// The key a card's import state is remembered under.
    public static func key(for card: URL, on volume: URL) -> String {
        "\(volume.pathComponents.dropFirst(2).joined(separator: "-"))-\(card.lastPathComponent)"
    }

    /// Media files inside one DCIM folder.
    static func mediaFiles(in folder: URL) -> [URL] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.compactMap { name -> URL? in
            let child = folder.appendingPathComponent(name)
            if isDirectory(child) { return nil }
            guard mediaExtensions.contains(name.split(separator: ".").last?.lowercased() ?? "") else { return nil }
            return child
        }
    }

    static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
    }
}
