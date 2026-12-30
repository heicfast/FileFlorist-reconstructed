# ModelJudge core — ask / once / verdict / judge / lines / serviceFault (session 42 (15))

Decoded from the original binary's `TidyCore/ModelJudge` unit (debug map); addresses are the binary's. The same evidence lives as doc comments on the reconstructed source in `Sources/TidyCore/ModelJudge.swift`.

- **Where the book lookup lives.** `closure #1 @Sendable () async -> Judgement? in ModelJudge.judge`
  (0x1004c50d0 + 15 resumes) is the `AnswerBook.shared.answer(for:)` *work* closure: the only
  `AnswerBook.key` call of `Tidier.sharpened`'s dump (0x1005bc7a8) is `judge` inlined there, so the
  lookup is `judge`'s, not `sharpened`'s. `judge` = `AnswerBook.shared.answer(for: key) { guard let
  type = facts.type else { return nil }; let style = lessons.styleExamples(for: Classifier.judge(…).category);
  movie → aboutVideo(_:wantsName:style:) / audio → aboutRecording(_:style:) / image → aboutPicture(…)
  / wantsName → aboutDocument(_:style:) / else `lane.run { try? verdict(hint: nil) }` (the last one
  uses verdict's own prompt-closure forwarder 0x1004f6b24 and tokens 0x5a = 90) }`. `sharpened`
  now just calls `judge`; the about* functions are stubs with the right signatures (next in the
  loop). `Lessons.styleExamples(for:)` 0x1004a8a70: newest-matching-first, `prefix(3).map { "Not
  “\(suggested)” but “\(chosen)”." }`.
- **Instruction constants** (one-time initialisers 0x1004c4db4/0x1004c4e44/0x1004c4ed4/0x1004c4f70/
  0x1004c5000, storage 0x100775fb8…0x100776008): `documents` = 1644-byte literal + rules,
  `pictures` = 446 + rules, `writtenPictures` = `pictures` (through its once token) + the 160-byte
  "The words written in a picture…" suffix, `videos` = 852 + rules, `recordings` = 62 + rules. The
  rules tail (0x1006d5170, 261) is appended as a *literal* by four of them — a separate constant the
  optimiser inlined and the linker then stripped, so its name is gone (`rules` stands in, OPEN).
  (The local 6.4.4 folds `literal + literal` at compile time — verified — so the original's second
  operand was not a literal at each site.)
- **`lines(about:_:style:room:words:)`** 0x1004ee164 (5512 B) decoded whole: name line, "Came from: "
  (`origins.prefix(2)`, ", "), "Downloaded from \(site).", screenshot line (`isScreenshot` and
  `type.conforms(to: .image)` — the VWT `getEnumTagSinglePayload(&type, 1, UTType)` nil check, then
  `conforms` with `to:` in the swiftself register), "Length: " + `BasicNamer.durationText` with ",
  filmed vertically/horizontally" by `pictureSize` width < height, title/pages/camera/artist/note/
  chapters (`prefix(12)`, "; ") lines, the sounds block (speech/music ≥ 0.1, `others.prefix(2)`,
  "It has little sound."/"Sounds in it: …"), "It has no sound." (no sounds, no spoken, a movie),
  "What is said in it:" (`[\(MeaningSearch.clock(start))] \(text)` pieces or `content.said`, kept to
  `min(room, 2600)`), "Someone speaks in it, …" (`speechUnclear`), subtitles (`min(room, 1200)`),
  `words:\n"""\n\(text.prefix(room))` when `room >= 101`, the style (`prefix(3)`, "\n"), joined "\n".
- **`once<A>`** (specialisation 0x1004e25f0 + 0x1004e2618): `SystemLanguageModel(useCase: .general,
  guardrails: .permissiveContentTransformations)`, `LanguageModelSession(model:, tools: [],
  instructions:)`, seed nil → `.greedy` else `.random(top: 30, seed:)`, `GenerationOptions(sampling:,
  temperature: nil, maximumResponseTokens: tokens)`; macOS 27 + images → `Attachment(image:orientation:
  nil)`s in a `@PromptBuilder` closure (`PromptBuilder.buildBlock(String, [Attachment])` 0x1004e4600)
  through `respond(generating:includeSchemaInPrompt: true, options:prompt:)`, else
  `respond(to:generating:includeSchemaInPrompt: true, options:)`; `.content` returned. **`ask<A>`**
  (closure #1 0x1004dea64 + 16): `withTimeout(Double(images.count) * 6 + 20) { withTimeout(…) {
  once(prompt(5200), seed: nil) } }`; failure → TidyError.timedOut → `health.timedOut()` +
  `TidyError.timedOut` thrown anew; another TidyError → `serviceFault` ? `failed()` + rethrow :
  rethrow; `exceededContextWindowSize` → `withTimeout` again with `prompt(1800)`; any other error →
  again with `prompt(3000), seed: 7`; success (first try or a retry) → `health.recovered()`
  (trouble = 0, failures = 0, restingUntil = nil — an inlined actor method, name OPEN). `withTimeout`
  is `TidyCore.withTimeout<A>(seconds:_:)` (already in Tidier.swift). `serviceFault` 0x1004eda38:
  not a GenerationError → true; `.unsupportedLanguageOrLocale/.decodingFailure/.unsupportedGuide/
  .guardrailViolation/.exceededContextWindowSize/.refusal` → false; the rest → true.
- **`verdict`**: `hint.map { "\nAnother reader thought this is \(AIKind($0)). Look again,
  carefully, at what it is for." } ?? ""`, `lane.run { ask(AIVerdict.self, instructions: documents,
  prompt: { lines(about: facts, content, style: [], room: $0, words: "Text in the file") + line },
  images: [], tokens: 90) }`, `Judgement(category: FileCategory(kind), title: nil, …, summary:
  purpose.trimmingCharacters(in: .whitespacesAndNewlines), …)`. `AIKind.init(FileCategory)`
  (0x1004ee150, `csel tag, 9, lo`) and the identity `FileCategory.init(AIKind)` written as
  extensions in Models.swift. `pictureRoom` = `Int(environment["FLORIST_PICTURE_ROOM"] ?? "")`,
  `pictureSide` = `… ?? 1024` (`mov w20, #0x400`).
- **CI SDK constraints.** The CI's Xcode 26.0.1 has the macOS 26.0 SDK: `Attachment`/`Prompt` (26.4)
  and the three newer `GenerationError` cases are absent, so `once`'s image branch and those cases
  sit under `#if compiler(>=6.4)` (as `visionCapable()`); `ask`'s `.refusal` match is written
  without a payload so it compiles against either SDK shape. The stub module gained
  `GenerationOptions(sampling:)`, `SamplingMode.random(top:seed:)`, `GenerationError`,
  `Attachment`/`Prompt`/`PromptBuilder` (plain `buildBlock`s — a result builder cannot be used as an
  attribute from a `.swiftmodule` on this toolchain, so `once` spells `PromptBuilder.buildBlock(prompt,
  attachments)` out, the very call the original's builder closure makes) and the three `respond`
  forms. `ModelJudge.swift` imports CoreGraphics for `CGImage`.
- **Tooling.** `scripts/cstr_gap.py` now reads `"""` literals (Swift's indentation rule, `ml()`);
  the baseline without it was 541 → 522 with it → 500 after this session's sources (ModelJudge 36 → 14).
  Gates on this tree: TidyCore 0 errors/16 warnings, Tidy 0 errors/8 warnings.
