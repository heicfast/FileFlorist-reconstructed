# Tour engine — decoded notes (session cut by step budget)

Binary: analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist
Only Sources/Tidy/Tour.swift was edited (see bottom). Scratch tools: /tmp/tour/{filt.sh,nominal.py,fields.py} (ephemeral).

## VERIFIED

### TourStop.lesson(for:) 0x100318b28
- Loop over all 11 cases (cmp x28,#0xb at 0x100318ba0); every case is appended EXCEPT case 8 (intelligence).
- intelligence appended iff `ldrb w8,[x19,#0x39]` (settings.useAppleIntelligence) == 1 AND
  `(aiStatus | 2) == 3` i.e. aiStatus ∈ {1 notEnabled, 3 preparing} (0x100318c58-0x100318cb0).
- Order: start(0) pond(1) card(2) sort(3) undo(4) search(5) autoSort(6) insights(7) intelligence(8) finder(9) finish(10).
  10 stops when AI ready; "LESSON · n OF 10" = firstIndex(of:)+1 / tourStops.count (TourCard.label 0x10030d900).

### AppModel.moveTour(by:) 0x10030a040
- Guard: tour != nil (0x10030a318 cmp #0xb) and tourStops.firstIndex(of: tour) found (loop 0x10030a3a0).
- next = idx + step; `next < 0 || next >= tourStops.count` → endTour() (0x10030a8c4-0x10030a8c8). Not clamped.
- Side effects by next stop: stops 1...4 (pond/card/sort/undo): ensure practice folder is in `folders`
  (PracticeFiles.folder(for: profile) at 0x1002359f4; appended via SidebarItem case 1 if missing);
  stop 7 (insights): selection = .insights (0x10030ac60-0x10030ac88); stop 10 (finish): same folder
  ensure + selection = practice folder (0x10030ad04-0x10030af28).
- Then openGroup = nil (0x10030af40-0x10030afb4), `defaults.set(next.rawValue, forKey: "tourAt")`
  (small-string 0x7441_7275_6f74 "tourAt" at 0x10030afc0-0x10030afe4), `withAnimation(settle) { tour = next }`
  (closure #2 0x10030b048 — body not decoded, inferred).

### TourOverlay.body 0x100310a40
- `folderState` getter 0x100312ccc; head computes `hasProposals = (folderState?.proposals.count ?? 0) != 0`
  (ldr x19,[x8,#0x10] = array count; cset ne 0x100310b6c).
- `.onChange(of: model.tour, initial: false) { _done = nil; _opened = false }` — closure #3 0x100313d5c
  (LazyState<TourStop?>.setter with tag 0xb, LazyState<Bool>.setter with 0).
- 4 `.task(id:name:executorPreference:priority:)` (priority .userInitiated; synthesized name
  "View.task @ Tidy/Tour.swift:<line><id.description>"):
  - #4 0x100313e54 — id = hasProposals (Bool). `if tour == .pond && hasProposals { finish(.pond, after: 6.0) }`
    (0x100313f68 ccmp; 6.0 = 0x400199999999999A at 0x100313f78).
  - #5 0x100314268 — finder watcher: guard tour == .finder; initial sleep (folded Duration const
    0x0429d069189e0000, value NOT decoded); loop: if profile.field0 && (static byte 0x1007682f0 == 1 ||
    FIFinderSyncController.isExtensionEnabled) → `withAnimation(snap) { _done = .finder }` (nested #1 0x100314e08)
    and exit — NO moveTour call; else if cancelled || tour != .finder → exit; sleep 1.5 s; repeat.
  - #6 0x100314ed8 — intelligence watcher: guard tour == .intelligence; loop: `model.aiStatus = <fn 0x10035a208>()`
    (setter via withMutation 0x100315324); if aiStatus == .ready(0) → `finish(.intelligence, after: 2.5)`
    (0x10031538c-0x100315400); else sleep 1.5 s; repeat.
  - #12 0x100316cb8 — NOT decoded (9 resume points).
- 7 onChange: #3 (TourStop?, no-arg) above; #7 (String?,String?) 0x100315d54; #8 0x100315ef4;
  #9 (Int,Int) 0x100316028; #10 0x100316170; #11 0x100316370 (+ nested async #1 0x100316a04);
  #13 (Int,Int) 0x100317794 — all NOT decoded. Which values they observe is NOT decoded either.

### finish(_:after:) 0x100313fac
`withAnimation(snap) { _done = stop }` (closure #1 0x100317908) then
`Task { try? await Task.sleep(for: .seconds(after)); guard model.tour == stop else { return }; model.moveTour(by: 1) }`
(closure #2 0x1003179e0; guard 0x100317c34; moveTour(by:1) 0x100317c54).
=> The lesson AUTO-ADVANCES after a task completes; buttons are not required.

### FolderState (original) — 19 fields
proposals, scanning, done, total, alreadyTidy, pending, sphere, waitingBeyond, listedCount, sorted, sorting,
lastBatch, duplicates, groups, seen, error, celebrating, closerLeft, edited. Layout is runtime-computed
(metadata completion fn 0x100065b80 → swift_initStructMetadata, 19 fields); our AppModel.swift has only 9.

## NOT FINISHED (ran out of steps)
- Closures #7-#13 and task #12 (likely the card/sort/undo/search/autoSort watchers) — raw dumps in
  /tmp/tour/closures_7_13.txt are over-filtered and useless; re-run `ff.py dis` on them.
- TourCard buttons getter 0x10030e76c closures #1-#10 (Back/Skip/Next/End Lesson actions) — not re-verified.
- moveTour closure #2 body; "snap"/"settle" animation identities.

## Edits made to Sources/Tidy/Tour.swift
- body: `.task(id: hasProposals) { await run(hasProposals:) }` replaces `.task(id: _model.tour) { run(stop:) }`.
- new `hasProposals` computed property; `finish(_:after:)` now sets `__done` under `withAnimation(.snap)` and
  calls `_model.moveTour(by: 1)` after the delay; `run` only handles `.pond` with 6.0 s (old 1.2 s/`total>0`
  polling — the cause of the 1-second jump — removed; the unverified `.sort` history polling was removed too).
