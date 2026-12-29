import Foundation
import ImageIO
import AVFoundation

// TidyCore/Capture.swift — reconstructed from the binary's symbols (the unit
// has no reflection metadata: an enum with four statics and no stored state).
// Capture.photo 0x1003e19b0, inName 0x1003e21a4, exifDate 0x1003e7914,
// video(AVURLAsset) async 0x1003e7b1c (13 resume parts). Callers:
// BestShot.(fresh in …) resumes (5), ContentReader.readImage (1),
// Tidier.moment (inName 0x1005c3e80), the Stitch… resumes (1) (3) (6) (7) (9)
// (10), EventCover.note, and an implicit closure #2 (video).

/// The capture facts behind a file: when it was taken and where.
public enum Capture {

    /// What a photo's own metadata says. Evidence: 0x1003e19b0-0x1003e21a4.
    /// - `CGImageSourceCreateWithURL(url as CFURL, nil)` (0x1003e1a24; nil →
    ///   (nil, nil, nil) through the return at 0x1003e1b80),
    ///   `CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]`
    ///   (0x1003e1a44; the NSDictionary dynamic cast 0x1003e1a64 + the
    ///   conditional bridge 0x1003e1ab8; a failed cast returns the nils).
    /// - `exif = raw[kCGImagePropertyExifDictionary] as? [CFString: Any]` (the
    ///   find 0x1003e1ae4, cast 0x1003e1b24), then `tiff` from
    ///   kCGImagePropertyTIFFDictionary (0x1003e1bc8, cast 0x1003e1c08).
    /// - The stamp is taken from Exif when the KEY is there — only a missing
    ///   key falls through to TIFF (0x1003e1d84 → 0x1003e1c90); a value that
    ///   is not a String does not (0x1003e1d1c → 0x1003e1d5c, straight on to
    ///   GPS) — i.e. the `??` is on the dictionary results, the `as? String`
    ///   after it.
    /// - When the stamp is text: `exifDate(text, offset: exif?[
    ///   kCGImagePropertyExifOffsetTimeOriginal] as? String)` (the offset find
    ///   0x1003e1d40, String cast 0x1003e1d18, the call 0x1003e1e64).
    /// - GPS (0x1003e1eb4-): `gps = raw[kCGImagePropertyGPSDictionary] as?
    ///   [CFString: Any]` (cast 0x1003e1f20; failing cast → return with nil
    ///   coordinates, 0x1003e2068); latitude = `gps[kCGImagePropertyGPSLatitude]
    ///   as? Double` (0x1003e1f70), longitude likewise (0x1003e1fc0) — a
    ///   missing one leaves both nil (0x1003e2060); "S" (0x1003e201c-0x1003e2090,
    ///   fneg 0x1003e20a4) negates the latitude, "W" (0x1003e2118) the longitude.
    public static func photo(_ url: URL) -> (taken: Date?, latitude: Double?, longitude: Double?) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let raw = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            return (nil, nil, nil)
        }
        let exif = raw[kCGImagePropertyExifDictionary] as? [CFString: Any]
        let tiff = raw[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        var taken: Date? = nil
        if let stamp = exif?[kCGImagePropertyExifDateTimeOriginal] ?? tiff?[kCGImagePropertyTIFFDateTime],
           let text = stamp as? String {
            taken = exifDate(text, offset: exif?[kCGImagePropertyExifOffsetTimeOriginal] as? String)
        }
        var latitude: Double? = nil
        var longitude: Double? = nil
        if let gps = raw[kCGImagePropertyGPSDictionary] as? [CFString: Any],
           let north = gps[kCGImagePropertyGPSLatitude] as? Double,
           let east = gps[kCGImagePropertyGPSLongitude] as? Double {
            latitude = (gps[kCGImagePropertyGPSLatitudeRef] as? String == "S") ? -north : north
            longitude = (gps[kCGImagePropertyGPSLongitudeRef] as? String == "W") ? -east : east
        }
        return (taken, latitude, longitude)
    }

    /// The date a file NAME carries — "IMG_20240101_123045", "2024-01-01 at
    /// 12.30.45", "DSC0012 T1230" and the like. Evidence: 0x1003e21a4.
    /// - `try? NSRegularExpression(pattern: options: [])` (alloc 0x1003e22c8,
    ///   @nonobjc init 0x1003e22e4 with options 0; an error is released and nil
    ///   returned, 0x1003e22ec-0x1003e22f4). The pattern is the 118-char
    ///   literal at 0x1006d1540.
    /// - `firstMatch(in:options:range:)` over the whole name (NSRange built
    ///   with `_NSRange.init(_:in:)` 0x1003e23e8, options 0; no match → nil).
    /// - `numbers = (1..<7).compactMap { group in Range(match.range(at: group),
    ///   in: name).map { Int(name[$0]) } }` — groups 1…6 (w22 starts at 1,
    ///   loop while ≠ 7, 0x1003e2424-0x1003e244c); a group with no range or no
    ///   integer is skipped (0x1003e246c-0x1003e2470, `_parseInteger<Substring,
    ///   Int>` 0x1003e2560).
    /// - `guard numbers.count == 6, numbers[3] <= 23, numbers[4] <= 59,
    ///   numbers[5] <= 59` (0x1003e25bc-0x1003e25e4; failing → nil).
    /// - `Calendar.current` (0x1003e25ec) and `DateComponents(calendar: .current,
    ///   timeZone: .current, year: numbers[0], month: numbers[1], day:
    ///   numbers[2], hour: numbers[3], minute: numbers[4], second: numbers[5])`
    ///   (0x1003e26e0; era nil = (0, tag 1), the seven trailing fields nil) —
    ///   `TimeZone.current` makes no call on this SDK (always-emit-into-client
    ///   constant), hence `.current` by inference — then
    ///   `Calendar.current.date(from:)` (0x1003e26f4).
    public static func inName(_ name: String) -> Date? {
        let pattern = #"((?:19|20)\d{2})[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12]\d|3[01])(?:[ _T-]|\s+at\s+)(\d{2})[.:_-]?(\d{2})[.:_-]?(\d{2})"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: name, options: [], range: NSRange(..<name.endIndex, in: name)) else {
            return nil
        }
        let numbers = (1..<7).compactMap { group -> Int? in
            guard let range = Range(match.range(at: group), in: name) else { return nil }
            return Int(name[range])
        }
        guard numbers.count == 6, numbers[3] <= 23, numbers[4] <= 59, numbers[5] <= 59 else { return nil }
        let parts = DateComponents(calendar: .current, timeZone: .current,
                                   year: numbers[0], month: numbers[1], day: numbers[2],
                                   hour: numbers[3], minute: numbers[4], second: numbers[5])
        return Calendar.current.date(from: parts)
    }

    /// An Exif timestamp ("2024:01:01 10:00:00", with "+05:30" when the offset
    /// is known) as a date. Evidence: 0x1003e7914-0x1003e7b1c.
    /// - `DateFormatter()` (init 0x1003e798c) with `locale = Locale(identifier:
    ///   "en_US_POSIX")` (the 11-char literal 0x1003e7994-0x1003e79ac, the
    ///   Locale init 0x1003e79b4, setLocale 0x1003e79d8).
    /// - `dateFormat = offset == nil ? "yyyy:MM:dd HH:mm:ss" : "yyyy:MM:dd
    ///   HH:mm:ssXXX"` (the two literals at 0x1006d15c0/0x1006d15e0, lengths
    ///   19 and 19 + 3, csel on the offset's word 0x1003e7a08-0x1003e7a10;
    ///   setDateFormat 0x1003e7a3c).
    /// - `date(from: text + (offset ?? ""))` — one append whose right side is
    ///   the empty small string when the offset is nil (csel x25/x26 at
    ///   0x1003e7a14-0x1003e7a1c, String.append 0x1003e7a68), then
    ///   `dateFromString:` 0x1003e7a94 bridged 0x1003e7ab8.
    public static func exifDate(_ text: String, offset: String?) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = offset == nil ? "yyyy:MM:dd HH:mm:ss" : "yyyy:MM:dd HH:mm:ssXXX"
        return formatter.date(from: text + (offset ?? ""))
    }

    /// The capture facts of a video, from its asset. Evidence: static
    /// video(__C.AVURLAsset) async -> (taken: Date?, latitude: Double?,
    /// longitude: Double?) 0x1003e7b1c, resume parts (1)-(13) 0x1003e7c0c-
    /// 0x1003e85c0; reached through the implicit closure #2 of the Stitch
    /// unit's await resume (1). Body OPEN — the result below is a placeholder.
    public static func video(_ asset: AVURLAsset) async -> (taken: Date?, latitude: Double?, longitude: Double?) {
        (nil, nil, nil)
    }
}
