# Tidier.sharpened(_:in:) 0x1005ba6d0 + 16 resumes — call skeleton (session 42, read not yet integrated)

Dump: `Tidier.sharpened.dump.txt`. Sizes: entry 728, (1) 564, (2) 100, (3) 72, (4) 3600,
(5) 100, (6) 160, (7) 292, (8) 48, (9) 108, (10) 36, (11) 2540, (12) 496, (13) 96,
(14) 228, (15) 80, (16) 2164.

- entry 0x1005ba6d0: allocates the async context (Proposal, ModelAnswer?, Known?, Judgement?,
  FileContent, FileFacts, ContinuousClock.Instant…) and switches → (1).
- (1) 0x1005ba9a8: `FileInspector.facts(for: proposal.original)` 0x1005ba9d8;
  `FileManager.default.fileExists(atPath: proposal.original.path)` 0x1005baa18 — missing →
  the proposal is destroyed and a copy of it is returned (0x1005baa84-0x1005bab50); present →
  tail-call `ContentReader.read(facts)` 0x1005baa80 → (2) 0x1005babdc tail-calls
  `ContentReader.deepen(facts, content)` 0x1005bac3c → (3) 0x1005bac40 switches → (4).
- (4) 0x1005bac88: `spokenTitle(facts, deeper)` 0x1005bad10 (tag 1 = nil → 0x1005bae4c);
  `Tidier.known(facts, deeper)` 0x1005bad70 and `(Known?, Known?)` equality against the
  proposal's known (0x1005bad74-0x1005baf60, `Known.__derived_struct_equals` 0x1005baf60);
  `modelReady` 0x1005bafc8; `FileContent.isEmpty` 0x1005bafd4; `canLook(at:)` 0x1005bafe0
  (0x1005bb01c = the "no model" exit); TaskLocal get 0x1005bb004 (replay);
  `wordsDisagree(with:…)` 0x1005bb078; `build(facts, deeper, judged:, folder:)` 0x1005bb0bc;
  `Classifier.judge` 0x1005bb110; `doubts(…)` 0x1005bb168; `moment` 0x1005bb1a8.
- (5)/(6): `NameQuality.isUnclear` 0x1005bbb90; (7): `ContinuousClock.now` 0x1005bbc54 and
  `Instant.<` 0x1005bbc60 (a deadline still ahead?); (9)/(10): small.
- (11) 0x1005bbd80: TaskLocal get 0x1005bbe18, a trace string built with four `append`s
  (0x1005bbea4-0x1005bbf88); `Classifier.fixedCategory` 0x1005bc05c;
  `ModelJudge.settled(category, facts, content)` 0x1005bc0b4 (async) → (12) 0x1005bc76c:
  `AnswerBook.key(_: _: wantsName:)` 0x1005bc7a8, `Classifier.judge` 0x1005bc7bc,
  `Lessons.exampleTitles(for:)` 0x1005bc7c4, `AnswerBook.answer(for:, work:)` 0x1005bc940
  (the closure is the ModelJudge.judge at 0x1005bc910) → (13)/(14): `lowercased` 0x1005bca54
  and `Set.contains` 0x1005bca60 (an example title check) → (15)/(16) 0x1005bcaf0: TaskLocal get
  0x1005bcb54, the trace note "model, asked again: " + `category.rawValue` 0x1005bcb84-0x1005bcba0,
  more appends, `wordsDisagree(with: judged, …)` 0x1005bce24, `build(… judged: …)` 0x1005bce68,
  a `[String]` grown 0x1005bcef4 (doubts).
