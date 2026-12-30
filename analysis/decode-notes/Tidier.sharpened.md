# Tidier.sharpened(_:in:) — decoded (session 42)

Entry 0x1005ba6d0 (728 B) + 16 resumes: (1) 0x1005ba9a8 564, (2) 0x1005babdc 100, (3) 0x1005bac40 72,
(4) 0x1005bac88 3600, (5) 0x1005bba98 100, (6) 0x1005bbafc 160, (7) 0x1005bbb9c 292, (8) 0x1005bbcc0 48,
(9) 0x1005bbcf0 108, (10) 0x1005bbd5c 36, (11) 0x1005bbd80 2540, (12) 0x1005bc76c 496, (13) 0x1005bc95c 96,
(14) 0x1005bc9bc 228, (15) 0x1005bcaa0 80, (16) 0x1005bcaf0 2164. Dump: `Tidier.sharpened.dump.txt`.

## ABI facts settled here
- Async context slots (entry): 0x108 result buffer (x0 arg), 0x110 proposal (x1), 0x118 folder (x2, a
  pointer: Foundation's URL is passed indirectly under library evolution), 0x120 self (x20). Allocations
  follow: 0x128 Moment?, 0x138 Proposal, 0x140 Instant?, 0x158/0x160 Instant, 0x168/0x170 ModelAnswer?,
  0x188/0x190 ModelAnswer, 0x1a8/0x1b0 Known, 0x1c0 (Known?, Known?), 0x1c8/0x1d0 Known?,
  0x1e8 Judgement, 0x1f0…0x208 Judgement? ×4, 0x220/0x228 FileContent, 0x248/0x250 FileFacts.
- The merged outlined copy/take helpers take (src x0, dest x1, metadata x2) — for the `Optional<T>`
  variants (src, dest, cache-variable x2, mangled-name-ref x3) — they end in `vwt.initializeWithCopy/
  Take(dest = x1, src = x0, metadata)` (0x1005c8f88 / 0x1005c8fcc / 0x1005ceb74 / 0x1005ceb2c). The
  dump labels them "…of TidyCore.Tidier.ModelAnswer?" because the merged generic kept that name; the
  real type is in the (cache, ref) pair: (0x100770560, 0x10061a4b0) Judgement?, (0x100772050,
  0x10061c9e0) Known?, (0x1007747b0, 0x100621a00) (Known?, Known?), (0x1007747d0, 0x1006210a10)
  ModelAnswer?, (0x100773148, 0x10061f1e0) Moment?. The metadata argument of the non-generic ones is
  the type's *accessor* function (`…VMa`), e.g. 0x1004c3d64 Judgement, 0x100500e28 FileContent,
  0x100506e00 FileFacts, 0x1005082ac Proposal, 0x1005c724c ModelAnswer, 0x100498b48 Known.
- storeEnumTagSinglePayload: whichCase 0 = `.some`, 1 = `.none`; getEnumTag returns 0 for some, 1 for
  none (0x1005baeb4 store 0 after writing the payload; 0x1005bacfc store 1 for nil).
- Proposal field offset vector (Proposal metadata + 0x10 + 4*i): +0x28 field 6 `sure`, +0x30 field 8
  `doubts`, +0x40 field 12 `rule`, +0x44 field 13 `moment`, +0x48 field 14 `occasion`. Judgement's:
  +0x18 field 2 `date`, +0x1c field 3 `amount`, +0x20 field 4 `summary`. ModelAnswer's: +0x14 `said`,
  +0x18 `sure`. ModelHealth: `trouble` (offset global 0x100775de0), `restingUntil` (0x10076f240).
- Small strings read LSB→MSB: "model said: " (12, 0xEC), " | title: " (10), " | summary: " (12),
  ", agrees: " (10), "-" (0xE1), "true"/"false" (counts 4/5 swapped into the second word by csel).

## Flow (source order)
1. `guard FileManager.default.fileExists(atPath: proposal.original.path) else { return proposal }`
   ((1) 0x1005ba9a8-0x1005baa30; the miss copies the proposal into the result buffer 0x1005baa84-0x1005baa98).
   `let facts = FileInspector.facts(for: proposal.original)`; `let content = await ContentReader.read(facts)`
   (tail call 0x1005baa80); `let deeper = await ContentReader.deepen(facts, content)` (0x1005bac3c).
2. (4): `var heard: Judgement? = nil; var said: FileCategory? = nil; var sure = true; var troubled = false`.
   `if let spoken = spokenTitle(facts, deeper) { heard = spoken }` (0x1005bad10-0x1005baeb4 → tail).
   `else if Self.known(facts, deeper) == .none, modelReady, !deeper.isEmpty || canLook(at: facts) {`
   (0x1005bad70-0x1005bb018; any failure → the no-model exit 0x1005bb01c → the tail with heard nil).
3. replay (0x1005bb38c-0x1005bb9a0): `if let replay = Self.replay, let answer = replay.answer {`
   heard = answer.judged (assign-copy 0x1005bb410); said = answer.said; sure = answer.sure (0x1005bb3fc);
   trace note "model said: \(said?.rawValue ?? "-") | title: \(heard?.title ?? "-") | summary:
   \(heard?.summary ?? "-"), agrees: \(sure ? "true" : "false")" (0x1005bb4dc-0x1005bb628, appended under
   the Trace's lock to `noted` 0x1005bb630-0x1005bb6a0); `if !(heard?.category == said && sure)` (0x1005bb6ac-
   0x1005bb6e0) → note "model, asked again: \(heard?.category?.rawValue ?? "-"), agrees: …" (0x1005bb718-
   0x1005bb7e8); `Self.trace?.answered = ModelAnswer(judged: heard, said: said, sure: sure)` (0x1005bb8d0-
   0x1005bb9a0) → the tail.
4. model: (5) `let troubleBefore = await AppleIntelligence.health.trouble` (on the actor, 0x1005bbac0);
   (6) `let wantsName = wantsName(facts)` inlined (renameFiles [self+0], onlyUnclearNames [+0x28],
   isScreenshot +0x34, isUnclear 0x1005bbb90 → [0x2e6]); (7) `if let until = await
   AppleIntelligence.health.restingUntil, ContinuousClock.now < until` (0x1005bbbf8-0x1005bbc84):
   resting → (8) 0x1005bbcc0 `await health.trouble += 1` (x10+1, overflow brk #1), (9) 0x1005bbcf0
   `heard = nil` (storeEnumTag 1 + assign-take); else → (12) 0x1005bc76c:
   `let key = AnswerBook.key(facts, deeper, wantsName: wantsName)` (0x1005bc7a8), `let examples =
   lessons.exampleTitles(for: Classifier.judge(facts, deeper).category)` (0x1005bc7c4, `<Arg[1] =
   Exploded>`: x1 = &lessons), `var answer = await AnswerBook.shared.answer(for: key) { await
   ModelJudge.judge(facts, deeper, wantsName: wantsName, lessons: lessons) }` (0x1005bc940; the closure
   context 0x1005bc884 captures facts, deeper, wantsName byte and lessons; the thunk is the partial apply
   forwarder 0x100622aa8) → (13) 0x1005bc95c → (14) 0x1005bc9bc: `if let title = answer?.title,
   examples.contains(title.lowercased()) { answer?.title = nil }` (0x1005bca3c-0x1005bca9c), `heard = answer`
   (0x1005bca14) → (10) 0x1005bbd5c `let troubleAfter = await AppleIntelligence.health.trouble`.
5. (11) 0x1005bbd80: `troubled = heard == nil && troubleBefore < troubleAfter` (0x1005bbdbc-0x1005bbdd0);
   note "model said: \(heard?.category?.rawValue ?? "-") | title: … | summary: …" (0x1005bbe24-0x1005bbf90);
   `said = heard?.category` (0x1005bc01c-0x1005bc030); `if let category = said, Classifier.fixedCategory(
   facts) == nil` (0x1005bc040-0x1005bc068) → `ModelJudge.settled(category, facts, deeper)` (0x1005bc0b4,
   resume (15)) → (16) 0x1005bcaf0: `heard?.category = settled` (0x1005bcc78-0x1005bcc98, the write only
   when heard is some); `if settled == said, !settledSure` → note "model, asked again: \(settled.rawValue),
   agrees: \(settledSure ? "true" : "false")" (0x1005bcb14-0x1005bcc04); `sure = settledSure` (0x1005bcdd4);
   `Self.trace?.answered = ModelAnswer(judged: heard, said: said, sure: settledSure)` (0x1005bccf4-
   0x1005bcdc4); without a settle: `trace.answered = ModelAnswer(judged: heard, said: said, sure: true)`
   (0x1005bc0e0-0x1005bc1b0).
6. the tail, three copies (0x1005bb02c, 0x1005bc1b4, 0x1005bcdc8): `var made = build(facts, deeper,
   judged: heard, folder: folder)`; `let disagree = wordsDisagree(with: heard, facts, deeper)`;
   `made.sure = made.sure && !disagree && sure` (+0x28 byte: `bic` then `and`); `if troubled, made.sure,
   made.rule == nil` (the +0x40 field's bridge word 0): `made.sure = false; made.doubts.append("Apple
   Intelligence couldn’t answer this time, so this file waits for you to check.")` (0x1006d9550, 72),
   `Self.trace?.note("model had trouble: waits")` (0x1006d95d0, 24); `if made.doubts.isEmpty` (+0x30
   count): `made.doubts = doubts(facts, deeper, reading: Classifier.judge(facts, deeper), judged:
   said ?? heard?.category, lessonDoubt: nil)` (0x1005bb0f8-0x1005bb168: w2/w3 = judge's packed
   (category, certainty), w4 = said/heard's tag (0x16 = none), x5-x7 = 0); `made.moment = moment(facts,
   deeper)` (+0x44 assign-take); `made.occasion = proposal.occasion` (+0x48, two words, the old bridge
   released); `return following(rulesFor: made, in: folder)` (0x1005bb204).

Written to Sources/TidyCore/Tidier.swift (`sharpened(_:in:)`). Skeleton: `Tidier.sharpened.skeleton.md`.
