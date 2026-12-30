# ModelJudge.settled / verdict / Lessons.exampleTitles (session 42)

## settled(_:_:_:) 0x1004d6c74 (200 B) + 7 resumes — written
(1) 0x1004d6d3c: `Classifier.judge` 0x10037eee4 → halfword 0x88; certainty != 2 or reading.category ==
hint → 0x1004d6e38 `(hint, true)` (`orr w0, w23, #0x100` 0x1004d6e6c); `Classifier.fallbackCategory(
facts, nil)` 0x1004d6db4 (a fresh `.none` `FileContent?` 0x1004d6d94) == reading.category and hint ==
0xb (`.photo`) → 0x1004d6e40 `(.photo, true)`; `Stopwatch.on` (0x1007761c8) 1 → `ContinuousClock.now`
0x1005fa04c (0x1004d6e08) else no start (0x1004d6e84); `verdict(facts, content, hint:)` 0x1004d6ec4
(`try?`: error released 0x1004d707c, the lane left 0x1004d6bf0); the `$defer #1` 0x1005a0ff8 with "model:
second opinion" (0x1006d48b0) at 0x1004d6fbc / 0x1004d7064; sure = (verdict.category == reading.category)
0x1004d6fe0-0x1004d6fec / 0x1004d71b8-0x1004d71c4; returns (reading.category, sure) 0x1004d7018 /
0x1004d71f0. Resume (2) 0x1004d6fc8 / (7) 0x1004d71d4 = the Stopwatch's own continuation.

## verdict(_:_:hint:) 0x1004d65f0 (184 B) + 7 resumes — skeleton only (OPEN: needs ask<A>, lines)
- entry: hint byte 0xd9, facts 0x30, content 0x38; allocs: CharacterSet (0x48-0x58, accessor
  0x1005f5e1c), FileContent copy (0x60-0x70), FileFacts copy (0x78-0x88); switch 0x1004d66a8.
- (1) 0x1004d66a8: `var line: String? = nil`; hint some → `"\nAnother reader thought this is " (32,
  0x1006d48d0) + AIKind.init(hint) 0x1004ee150 + ". Look again, carefully, at what it is for." (43,
  0x1006d4900)` (`_print_unlocked` 0x1005fa0ac with DefaultStringInterpolation metadata); `documents`
  one-time global (0x100772b48, init 0x1004c4db4) → 0x90-0x98; closure context 0x1004d6844 (type
  0x10073b858) captures FileFacts copy (0x1004d6858), FileContent copy (0x1004d686c) and line (0x1004d6874);
  `lane` one-time (0x10076f698) → 0xa8; `b Lane.enter()` 0x10035c500 → (2).
- (2) 0x1004d6908: `ask<AIVerdict>(_, instructions: documents 0x90-0x98, prompt: 0x1004fc7c
  (closure #2 0x1004d732c), images: [] 0x100756a28, tokens: 0x5a)` — the generic closure 0x1004dea64 →
  (3) 0x1004d6980 keeps (purpose 0xc8-0xd0, kind 0xda) → (4) 0x1004d6a00 `Lane.leave()` → (5).
- (5) 0x1004d6a3c: `Judgement(category: kind byte straight, title: nil, date: nil, amount: nil,
  summary: purpose.trimmingCharacters(in: .whitespacesAndNewlines) (0x1005f9e78, `CharacterSet.
  whitespacesAndNewlines` 0x1005f5dd4), theme: nil (0xb), videoKind: nil (9), saw: false, heard: nil
  (2), whatItIs: nil, whichOne: nil)` storeEnumTag 0; (6) 0x1004d6bd8 `Lane.leave()` on the throw
  path → (7) 0x1004d6c14 returns the error.
- closure #2 0x1004d732c: `ModelJudge.lines(about: facts, content, style: ["Text in the file" (16,
  0x1006d4910)], …)` 0x1004ee164 + the line appended (0x1004d7388-0x1004d73b8).
- AIVerdict = { purpose: String, kind: AIKind } (reflection 0x1006c0d18); AIKind tags 0-8 = the
  same-named FileCategory cases, `otherDocument` 9 = `document` — hence the straight byte. The
  ModelJudge cluster remains: ask<A> (0x1004dea64…), lines(about:…), aboutDocument/aboutPicture/
  aboutVideo/aboutRecording, judge.

## Lessons.exampleTitles(for:) 0x1004a8d2c (992 B) — written
`renamed.filter { $0.category == category }` (40-byte Renamed elements); per lesson `chosen.lowercased()`
and `that.replacingOccurrences(of: #"^(\d{4}-\d{2}(?:-\d{2})?)(?: to (?:\d{4}-\d{2}-\d{2}|\d{2}))?[ _-]+"#,
with: "", options: .regularExpression).replacingOccurrences(of: #"[ _-]+(\d{4}-\d{2}(?:-\d{2})?)(?: to
(?:\d{4}-\d{2}-\d{2}|\d{2}))?$"#, with: "", options: .regularExpression).lowercased()` (the two 67-char
literals at 0x1006d3960 / 0x1006d39b0; `replacingOccurrences` 0x1005f9e84 with options 0x400), both
appended per lesson as a two-element array (0x1004a8ee0-0x1004a90a8); `Set(_:)` 0x1004a90c8.
