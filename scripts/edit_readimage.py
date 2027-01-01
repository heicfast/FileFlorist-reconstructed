#!/usr/bin/env python3
"""Replace ContentReader.readImage with the decoded shape (run from the repo root)."""
import pathlib, sys

path = pathlib.Path("Sources/TidyCore/ContentReader.swift")
src = path.read_text()
start = src.index("    /// Read one image's labels, hints, faces and EXIF facts.\n")
end = src.index("    /// A picture scaled down for reading, turned the way its camera held it.\n")
new = '''    /// Read one still picture: a quick look at its words first, then a full read
    /// when the words look worth it, then what it shows, who is in it, and where
    /// and when it was taken.
    /// Evidence: readImage(URL) 0x1003cccec, body 0x1003cce74 — FileContent.init
    /// (0x1003ccea0); picture(url, longestSide: 2400) (0x1003cceac; a nil picture
    /// returns the empty content, 0x1003cd00c — nothing is thrown);
    /// Capture.photo(url) (0x1003cceec; taken through the field offset 0x34,
    /// latitude 0x38, longitude 0x3c). The extension, lowercased (0x1003cd114-
    /// 0x1003cd120), is looked up in two static lists: ["heic", "heif", "jpg",
    /// "jpeg", "dng"] (0x1007326b8, flag at frame +0x4b9) and the same plus
    /// "webp" (0x100732728, flag +0x4ba). A file of the first kind gets
    /// Eyes.lines(in: picture, quick: true) (0x1003cd2e0, quick = 1 at
    /// 0x1003cd2c0); otherwise the lines start empty (0x1003cd2e4). Resume (3)
    /// 0x1003cd528: no lines → wordsMissed = true (0x1003cd690); lines whose
    /// characters (joined with "", 0x1003cd5a4) number fewer than twelve
    /// (cmp #0xc, 0x1003cd5d8) → wordsMissed = false, text = tidy(lines joined
    /// with "\\n", 0x1003cd70c-0x1003cd750), straight on to the labels. Twelve or
    /// more: the lines are kept (0x1003cd5e4) and the picture is read in full
    /// through the words gate — the read is Eyes.reading's shape inlined: the
    /// gate's restingUntil is compared with ContinuousClock.now (0x1003cd8e0-
    /// 0x1003cd9d8; resting → "first reading: none" in the judge's trace,
    /// wordsMissed = true, no headings, empty text, 0x1003cda10); otherwise
    /// turns.enter only when waitsForWarmUp is set (0x1003cdd04-0x1003cdd88),
    /// seconds = hasAnswered ? 8 : 60 (fcsel 0x1003ce1c4 — a gate that has never
    /// answered may wait for a cold model), and ReaderHelper.read(picture,
    /// orientation: .up, quick: true, languages: Eyes.languages or nil,
    /// seconds:) (0x1003ce1f0) — without a helper, Eyes.onOwnThread(through:
    /// words, seconds: nil, counts: true) (0x10061b170 → 0x1003fb47c). A nil
    /// answer is a miss (Vigil.silent 0x100404618, then turns.leave 0x1003df658)
    /// and takes the "none" path; an answer resets the gate (misses = 0,
    /// restingUntil = nil, hasAnswered = true, 0x1003ce260-0x1003ce2e8, then
    /// turns.leave 0x1003ce374). With eight or more words and junk ≤ 0.3
    /// (0x1003ce438-0x1003ce458) the reading stands; otherwise bestReading(of:
    /// picture, starting:) runs (0x10061a978 → 0x1003d6160) and the better one
    /// is kept: the new one only when it has more words and more letters than
    /// the first's letters plus an eighth of them, at most six (0x1003cf660-
    /// 0x1003cf6e8). The reading's row lines become the text and its headings
    /// the headings (0x1003ceceb0-0x1003ceb68); with more than two words
    /// Codes.read(in: picture) runs (0x1003ceb7c, 0x10061a2b0 → 0x1003aec5c) and
    /// its codes are kept (0x1003d0ab4). A picture that is not a screenshot
    /// whose reading has forty or more words, twelve or more lines and junk
    /// under 0.35 is a photo of a paper (paper = true, 0x1003cea9c-0x1003ceb0c
    /// and again 0x1003cfcf8-0x1003cfd78, FileInspector.facts(for:) 0x1004086c8
    /// for isScreenshot). Before that test the original looks for a page in
    /// the picture (Eyes.onOwnThread → Shown?, 0x10061b1e0 → 0x1003fcadc,
    /// through the pictures gate 0x1003ce9bc) unless the words already read
    /// like a document (0x1003ce880-0x1003ce9b8: not a webp-like file, or
    /// fewer than three words, or — for a file outside both lists — eight or
    /// more words, junk ≤ 0.35, at most one non-ASCII letter and garbled >
    /// 0.3), and a page found is read once more through bestReading(of:
    /// starting:) (0x1003cfe1c-0x1003cfe8c); the rebuilt skips the detector,
    /// whose page is the picture itself. Then
    /// wordsMissed = false and text = tidy(row lines joined with "\\n")
    /// (0x1003d0ae0-0x1003d0ba4). The labels follow: Eyes.labels(in: picture)
    /// (0x10061b1b0 → 0x100407a4c) through the pictures gate; resume (22)
    /// 0x1003d0c48 keeps those above 0.35 (0x3eb33333, 0x1003d0cac), in order,
    /// cut to eight (0x1003d0db4) → imageLabels (+0x20, 0x1003d0e8c); those
    /// above 0.1 (0x3dcccccd) and up to 0.35 (fccmp 0x1003d0eec-0x1003d0ef4)
    /// → PictureWords.hints (0x100554158), cut to four (0x1003d1098) →
    /// imageHints (+0x28, 0x1003d10d0). Then Eyes.faces(in: picture) (0x10061b190
    /// → 0x1003faa30, pictures gate): faceCount = the boxes' count (+0x68,
    /// 0x1003d1260) and largestFace = their maximum or 0 (+0x70, 0x1003d1294).
    /// pictureSize is never written here. The rebuilt used to read the
    /// full-size image and put the text's row lines into imageLabels; run
    /// 53099083810 showed the cost ("Photo document.jpg" where the original
    /// writes "Photo of palm tree.jpg").
    static func readImage(_ url: URL) async throws -> FileContent {
        var content = FileContent()
        guard let shot = picture(url, longestSide: 2400) else { return content }
        let photo = Capture.photo(url)
        content.taken = photo.taken
        content.latitude = photo.latitude
        content.longitude = photo.longitude
        let ext = url.pathExtension.lowercased()
        let cameraLike = ["heic", "heif", "jpg", "jpeg", "dng"].contains(ext)
        let stillLike = ["heic", "heif", "jpg", "jpeg", "webp", "dng"].contains(ext)
        let quick = cameraLike ? await Eyes.lines(in: shot, quick: true) : nil
        var shown: [String] = []
        if let quick, quick.joined().count >= 12 {
            shown = quick
            var reading = await firstLook(at: shot)
            if let start = reading, !(start.words >= 8 && start.junk <= 0.3) {
                let best = await bestReading(of: shot, starting: start)
                if let best {
                    // The longer reading wins only when it is also the fuller one.
                    let allowance = min(6, max(start.letters, 0) / 8)
                    reading = best.words > start.words && best.letters > start.letters + allowance ? best : start
                }
            }
            if let reading {
                shown = reading.rowLines
                content.headings = reading.headings
                if reading.words > 2 { content.codes = await Codes.read(in: shot) }
                // Forty words on a dozen clean lines, and not a screenshot: a photo of a paper.
                let wordsSayPaper = reading.words >= 40 && reading.lines.count >= 12 && reading.junk < 0.35
                if wordsSayPaper {
                    content.paper = !FileInspector.facts(for: url).isScreenshot
                }
            } else {
                content.wordsMissed = true
                shown = []
            }
        } else {
            content.wordsMissed = quick == nil
            shown = quick ?? []
        }
        content.text = tidy(shown.joined(separator: "\\n"))
        let labels = (await Eyes.labels(in: shot)) ?? []
        content.imageLabels = labels.filter { $0.confidence > 0.35 }.prefix(8).map(\\.name)
        content.imageHints = Array(PictureWords.hints(
            labels.filter { $0.confidence > 0.1 && $0.confidence <= 0.35 }.map(\\.name)).prefix(4))
        let faces = (await Eyes.faces(in: shot)) ?? []
        content.faceCount = faces.count
        content.largestFace = faces.max() ?? 0
        return content
    }

    /// One read through the words gate, the way readImage does it: a resting
    /// gate answers nothing without a miss; the turnstile is taken only while
    /// the reader may wait for a cold model; a gate that has never answered
    /// gets a minute, one that has answered eight seconds; the answer is the
    /// helper's (quick, the reader's languages, held upright). An answer
    /// clears the gate's misses; a miss is counted and the turn is given back
    /// either way. Evidence: 0x1003cd8e0-0x1003cd9d8 (restingUntil against
    /// ContinuousClock.now), 0x1003cdd04-0x1003cdd88 (waitsForWarmUp decides
    /// turns.enter), 0x1003ce134-0x1003ce1f0 (hasAnswered, the 8 / 60 seconds,
    /// ReaderHelper.read), 0x1003ce260-0x1003ce374 (the reset and the leave),
    /// 0x1003cec74-0x1003cecac (Vigil.silent, then the leave).
    static func firstLook(at shot: CGImage) async -> Eyes.Reading? {
        let resting = await Eyes.words.isResting
        guard !resting else { return nil }
        if Eyes.waitsForWarmUp { await Eyes.words.turns.enter() }
        let seconds: Double = await Eyes.words.hasAnswered ? 8 : 60
        let reading = await ReaderHelper.shared?.read(shot, orientation: .up, quick: true,
                                                     languages: Eyes.languages.isEmpty ? nil : Eyes.languages,
                                                     seconds: seconds)
        if let reading {
            await Eyes.words.answered()
        } else {
            await Eyes.words.silent()
        }
        await Eyes.words.turns.leave()
        return reading
    }

'''
path.write_text(src[:start] + new + src[end:])
print("ok")
