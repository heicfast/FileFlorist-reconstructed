# Remaining Work Map — 2026-12-30 (session 42 snapshot, refreshed at fd7a18d)

Everything not yet at zero parity, prioritized, with the exact lists and the tool
that produces each. Regenerate any list with the cited script (`FF_REPO=$PWD`,
needs `capstone`). Fresh snapshots are committed under `analysis/`. The parallel
decode session is active — Section A dropped 66 → 62 while this map was written.

## P0 — CI: all 5 error classes of run 52723595404 closed; runs in flight

- bcf61e9 (parallel): the ContentReader NSString-bridge trio — `attributed.string
  as NSString`, the NSString `enumerateSubstrings(in: NSRange(…), options:
  .byLines)` overload, `attribute(NSFontAttributeName, at: substringRange.location, …)`.
- beb7747 (parallel): `attributes[PDFDocumentTitleAttribute]` (the imported
  global — the original binds `_PDFDocumentTitleAttribute` at 0x1003cb314, and
  the SDK types `documentAttributes` as `[AnyHashable: Any]?`) and
  `document.catalog` (the SDK rename of `CGPDFDocumentGetCatalog`).
- 062370d (parallel): the currency locale under `#if compiler(>=6.3)` — the
  CI's Swift 6.3.3 SDK no longer takes `locale:` in the currency initializer;
  the 6.2 branch keeps the original's spelling.
- This session (session 42): the same `#if` split applied to the one site
  062370d did not reach — `Tidy/InsightsView.swift` `describe(.money)` (the
  `.currency(code: code, locale:)` that would have failed the Tidy module's
  compile on the very next run).

- 6th error class (run 52727743832 on a9a83c4): the ObjC attribute constants are
  Swift-3-obsoleted — `PDFDocumentTitleAttribute` → `PDFDocumentAttribute.
  titleAttribute`, `NSFontAttributeName` → `NSAttributedString.Key.font` — closed
  in 0178c57.
- 7th error class (run 52729212588 on 0178c57): `SMAppService.mainAppService` →
  `mainApp` (6 sites) and `NSGlobalDomain` → `UserDefaults.globalDomain` — closed
  in 9fed218 (stubs follow).
- 8th error class (run 52731590275 on 9fed218): `SNResultsStreamObserving` was
  invented — the SDK protocol is `SNResultsObserving` (the binary's ObjC protocol
  refs are `__OBJC_PROTOCOL_$_SNResultsObserving`) — closed in 778d202; run
  **52733835039** (778d202) is the live probe.

Pattern to know: the binary's own selectors/constant spellings are what the decode
naturally writes, but the macOS SDK marks many ObjC constants Swift-3-obsoleted —
when a run fails on "'X' has been renamed to 'Y'", the fix is the SDK's Y (same
runtime member); keep the selector evidence in the doc comments.

Watch for runner-pool cancellations (redispatch — not failures); cancel queued
runs pinned to older heads when dispatching a fresher one.

## P1 — Public API, Section A: 50 exported members we don't have

`python3 -I scripts/api_parity.py` / `analysis/API_PARITY.txt` (66 → 62 → 50 as
the parallel session decodes). Four whole types plus 46 members of existing
types. Decode each with `api_decode.py` (the sessions 40–41 method), then make
them public:

- **Whole types missing**: `Engine` (reading, version), `Journal` (make),
  `ReadingHelperStatus` (describe — note `ReaderHelper.swift:57` already carries a
  `ReadingHelperStatus.describe` decode at 0x100557e38), `HighlightReel`
  (exists in `BestShot.swift` but internal: fps/width/height/make are exported).
  (`SpeechLanguages`+`Language` landed in fd7a18d; `SearchIndex.mostFiles` exists
  but is internal — flip to public after decoding.)
- **Clusters**: `Scoreboard.{run, golden, explain, calibration, differences,
  regressions, time, namedByHeading}` (8 — Fuzz.swift's harness family);
  `SearchIndex.{update, clear, count, all, mostFiles}`; `PaperKinds.{available,
  fineKind, kind, whereLoaded}`; `ContentCache.{count, save, use}`;
  `PrintedCode.{settles, writtenAmount}`; `Proposal.{renames, tagName, target}`;
  `Eyes.{silences, waitsForWarmUp}`; singletons: `FileContent.{isEmpty, theme}`,
  `FileInspector.arrivals`, `FileQuestions.answer(_:from:)`, `KeyDetails.isEmpty`,
  `PhotoLooks.use`, `RecordingOutline.transcript`, `SimilarPhotos.id`,
  `SpokenTitle.title`, `TaxPack.totals`, `Theme.of` (a ~3 KB scoring routine,
  half read — the parallel session's named next target), `TidySettings.{folders,
  Separator.character}`, `Tidier.certainKind` + `Tidier.trace` (exist but
  internal).
- In flight per the parallel session's own notes: Theme.of, KeyDetails.isEmpty next.

## P1 — Original strings absent from our sources: 612/1371 (45%)

`python3 -I scripts/cstr_gap.py` / `analysis/CSTR_GAP.txt` (per-string with the
referencing function address). Worst units:

| Unit | Missing | Note |
|---|---|---|
| Tidy/FolderView | 47/75 | folder/browsing UI |
| TidyCore/PictureTitle | 47/52 | picture-title word/casing tables |
| Tidy/Welcome | 4/34 | collapsed in the parallel decode (was 34/34) |
| Tidy/OverviewView | 17/50 | overview cards (partly decoded in 494363b) |
| Tidy/SearchView | 23/25 | search UI |
| TidyCore/ModelJudge | 39/56 | judgement prompts/results |
| TidyCore/Tidier | 36/37 | incl. `sharpened` suspend-resume strings |
| Tidy/Permissions | 12/28 | worst pixel-diff stage (30.1 rms) |
| Tidy/Tour | 10/37 | tour stops 8–9 (17.5% pixel diff) |
| TidyCore/Scoreboard | 29/33 | harness report strings |
| TidyCore/TextClues | 15/15 | TidyCore/Classifier 8/8, NameQuality 3/3, Cleanup 7/7, VideoReader 7/7, BasicNamer 5/5 — whole units of format strings |

Each string carries the referencing function address — decode the function, then
write the string verbatim. 612 is down from 903 (session 39) → 712 (1710d80) → 707 (33ed879) —
steady progress, keep the loop.

## P1 — Function bodies: 373 stub-suspect + 388 missing functions

`scripts/fn_parity.py` / `analysis/FN_PARITY.json` (rows carry addr/size/ratio/site).

- **373 stub-suspect** (compiled size ÷ body-lines ≥ 8): top offenders by size —
  `AppModel.recheckLicence()` (308 B), `Tidier.certainKind` (312 B),
  `LayerClock.run` (220 B), `PageArrival.body` (368 B), `VideoReader.read`
  (336 B), `SortDownloadsIntent.perform` (220 B), `BestShot.sets` (300 B),
  `AnswerBook.answer` (292 B), `FileQuestions.outline` (480 B),
  `Scoreboard.run` (524 B), `DetailReader.read` (744 B), `Fuzz.run` (480 B),
  `AppModel.enterLicence` (384 B), `SearchIndex.read` (656 B),
  `HighlightReel.make` (496 B), `ZipReader.read` (228 B), `Codes.eInvoice`
  (632 B — body decoded; gated by the P0 fix), `Translator.translate` (348 B),
  `Journal.make` (412 B), `PDFSplitter.parts` (264 B), `ReaderHelper.read`
  (496 B), `ReadingHelperStatus.describe` (676 B), `Formats.read` (296 B).
- **388 missing functions** (no source candidate): dominated by `AppModel`
  property `didset` observers (`settingsChanged` 2988 B, `_selection.didset`,
  `_previewing.didset` 1636 B, `pumpCloserLooks` 1420 B, …) — the original's
  `@Observable` didSet side-effects; plus `SidebarItem.init(saved:folders:)`
  (1344 B) and the Tidy view bodies. Full list in `analysis/FN_PARITY.json`
  (`missing` array; filter `size > 0`).

## P2 — UI pixel parity (green run 52519690623)

Structurally rendering everywhere (no blank screens); remaining visual gaps ranked:

1. **05-permissions** rms 30.05 / 12.0% — Permissions pane text/controls.
2. **20-tour-stop9** rms 29.75 / 17.5% — tour late-stop content.
3. **19-tour-stop8** rms 22.94 / 13.5%.
4. **03-key-entered** rms 27.0 / 8.2% — KeyPage/licence field styling.
5. **01/02 first-window** rms 24.8 / 7.1% — welcome/hero chrome.
6. **13–18, 21, 23 tour** rms ~21–23 / 5–7% — consistent moderate drift (fonts/
   gradients/spacing).
7. **06 page-folders 13.5/1.0%, 08–12 15.5/3.4%** — closest.

Method note: composites are left=original, right=rebuilt (`compare_stages.py`);
metrics in `verification/stage-metrics.json` of each run. Use the VLM on the
side-by-side PNGs to name the concrete differences before coding.

## P2 — Named open structural items (from SESSIONS.md, still open)

- `AppModel.(read in _8EE52FBD…)` — a 10 KB function + ~20 KB of closure resumes
  partially decoded (SESSIONS 35 (18)).
- `Sources/Tidy/HistoryView.swift` — 34 string literals not in the original
  (labels invented around a correct structural frame; SESSIONS 35 (19)).
- `PondView.rebuildTiles` structure; the remaining `_model`/`model` storage
  naming; missing stored-properties list (SearchIndex, Still, Turns, Vigil, the AI
  types' `PartiallyGenerated` structs).
- `MainView.swift` still holds restructure leftovers that belong in sibling files.
- Welcome column width: 620 px original vs 608.75 ours; footer dots x 362 vs 354;
  ~5 px vertical offset; Bloom colour/geometry; canvas gradient falloff
  (SESSIONS 36 evidence).
- 13 functions still lack the `split(omittingEmptySubsequences: true,
  whereSeparator: \.isNewline)` the original makes (list in SESSIONS 39).
- Sparkle `_CodeSignature` layout normalization (canonical `Versions/B` path) —
  the one non-binary resource-audit diff.

## P3 — Environment realities (not code)

- macos-26 runner-pool evictions: dispatches get claimed-then-cancelled with zero
  steps; redispatch. Never treat a cancelled run as a build result.
- Byte-identical Mach-O parity is impossible from this Linux host — the honest
  proxies are symbol coverage (85.4% today), the codegen probe diffs, and the
  resource/UI metrics above.
- The local Linux toolchain may be absent in a fresh sandbox
  (`scripts/toolchain_setup.sh` — 740 MB typecheck-only install); the Python
  audits always work (`FF_REPO=$PWD`, `pip install capstone`).
