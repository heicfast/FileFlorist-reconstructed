# Remaining Work Map — 2026-12-30 (session 42, refreshed after the GREEN run 52733835039)

Everything not yet at zero parity, prioritized, with the exact lists and the tool
that produces each. Regenerate any list with the cited script (`FF_REPO=$PWD`,
needs `capstone`). Fresh snapshots are committed under `analysis/`. The parallel
decode session is active — Section A dropped 66 → 62 while this map was written.

## P0 — CI GREEN: run 52733835039 (778d202) passed all 29 steps end-to-end

Eight error classes were closed across the sessions (the trail in
PARITY-REPORT.md): 1) CGPDF/CGImage scope (1710d80 import CoreGraphics);
2) the ContentReader NSString bridge (bcf61e9); 3) `.titleAttribute` base
(beb7747); 4) `CGPDFDocumentGetCatalog` → `catalog` (beb7747); 5) the currency
locale under `#if compiler(>=6.3)` (062370d + the InsightsView site this
session); 6) Swift-3-obsoleted ObjC constants `PDFDocumentTitleAttribute`/
`NSFontAttributeName` (0178c57); 7) `SMAppService.mainAppService` → `mainApp` +
`NSGlobalDomain` → `UserDefaults.globalDomain` (9fed218); 8) the invented
`SNResultsStreamObserving` → the SDK's `SNResultsObserving` (778d202).

**Known residual: 306 warnings, 8 unique sites** — worth cleaning next since the
original builds at zero warnings: Text `+` deprecations (CleanupView.swift:113,
143; Studio.swift:242, 245 — the original may predate the deprecation or use
interpolation), `try` on non-throwing expressions (NameDetails.swift:108, 112 —
the original's `try?` there marks a throwing overload), the unsafeBitCast
tuple-pointer in Cleanup.swift:139, and the unused `head` at
InsightsView.swift:441. Verify each against the binary before changing — the
warning is sometimes the evidence of a still-wrong spelling.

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
  `SearchIndex.{update, clear, count, all, mostFiles}`; `ContentCache.{count, save, use}`
  (`PaperKinds` whole unit decoded in session 42 (12));
  `PrintedCode.settles` (`writtenAmount`, `SpokenTitle.title`, `ScreenApps.name` decoded in
  session 42); `Proposal.{renames, tagName, target}`;
  `Eyes.{silences, waitsForWarmUp}`; singletons: `FileContent.{isEmpty, theme}`,
  `FileInspector.arrivals`, `FileQuestions.answer(_:from:)`, `KeyDetails.isEmpty`,
  `PhotoLooks.use`, `RecordingOutline.transcript`, `SimilarPhotos.id`,
  `TaxPack.totals`, `Theme.of` (a ~3 KB scoring routine,
  half read — the parallel session's named next target), `TidySettings.{folders,
  Separator.character}` (`Tidier.certainKind` + `Tidier.trace` made public
  in 66ca711).
- In flight per the parallel session's own notes: Theme.of, KeyDetails.isEmpty next.

## P0 — SDK gaps: the original was built against a newer SDK than CI's macOS 26

- `SystemLanguageModel.default.capabilities.contains(.vision)` (macOS 27, FoundationModels'
  `LanguageModelCapabilities`): declared in the original's SDK, absent from the CI runner's
  macOS 26 SDK (run 52748900345: "value of type 'SystemLanguageModel' has no member
  'capabilities'"). `Tidier.visionCapable()` makes the ask only under `#if compiler(>=6.4)`
  and returns false otherwise — OPEN: the exact condition that matches the original toolchain
  (same Swift 6.3.3 compiler, newer SDK), so a build on the original's SDK would need the
  guard widened.

## P1 — Original strings absent from our sources: 500/1371 (36%)

`python3 -I scripts/cstr_gap.py` / `analysis/CSTR_GAP.txt` (per-string with the
referencing function address). Worst units:

| Unit | Missing | Note |
|---|---|---|
| Tidy/FolderView | 46/75 | folder/browsing UI |
| TidyCore/PictureTitle | 46/52 | picture-title word/casing tables |
| Tidy/Welcome | 4/34 | collapsed in the parallel decode (was 34/34) |
| Tidy/OverviewView | 16/50 | overview cards (partly decoded in 494363b) |
| Tidy/SearchView | 22/25 | search UI |
| TidyCore/ModelJudge | 14/56 | `lines(about:)`, `ask`/`once`/`serviceFault`, `verdict`, `judge`, the instruction constants, `pictureRoom`/`pictureSide`, `AITheme`'s guide decoded (session 42); left: `aboutVideo` (3), `aboutRecording` (1), `aboutPicture` (7), `AIKind.init`'s macro-made 'Unexpected value "' (synthesised by `@Generable`) |
| TidyCore/Insights | 42/55 | insight bodies |
| TidyCore/Formats | 14/21 | |
| TidyCore/NameDetails | 14/21 | |
| Tidy/Permissions | 12/28 | worst pixel-diff stage (30.1 rms) |
| Tidy/Tour | 10/37 | tour stops 8–9 (17.5% pixel diff) |
| TidyCore/Scoreboard | 28/33 | harness report strings |
| TidyCore/TextClues | 15/15 | TidyCore/Classifier 8/8, NameQuality 3/3, Cleanup 7/7, VideoReader 7/7, BasicNamer 5/5 — whole units of format strings |

Each string carries the referencing function address — decode the function, then
write the string verbatim. 612 is down from 903 (session 39) → 712 (1710d80) → 707 (33ed879) →
612 → 541 (Tidier 1/37 after `sharpened`/`spokenTitle`/`wantsCloserLook`; Lessons 0/2) → 522
(`cstr_gap.py` now reads `"""` literals with Swift's indentation rule) → 500 (ModelJudge 36 → 14)
→ 403 (SESSIONS 40 (39): QueryReader.read/dates, MeaningSearch's reasons, SpotlightSearch's
predicate clauses) — steady progress, keep the loop. The Tidier gap also caught a wording slip: `build`'s doubt
is "…but its own description doesn't say so." (the binary), not "didn't" — fixed.

## P1 — Function bodies: 378 stub-suspect + 378 missing functions

`scripts/fn_parity.py` / `analysis/FN_PARITY.json` (rows carry addr/size/ratio/site).

- **378 stub-suspect** (compiled size ÷ body-lines ≥ 8; async functions count only their entry, so
  decoded `Tidier.sharpened` (728 B entry, 16 resumes) and `ModelJudge.settled` (200 B + 7) still
  show here): top offenders by size —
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
- **378 missing functions** (no source candidate; `ModelJudge.settled`/`verdict` now have
  candidates): dominated by `AppModel`
  property `didset` observers (`settingsChanged` 2988 B, `_selection.didset`,
  `_previewing.didset` 1636 B, `pumpCloserLooks` 1420 B, …) — the original's
  `@Observable` didSet side-effects; plus `SidebarItem.init(saved:folders:)`
  (1344 B) and the Tidy view bodies. Full list in `analysis/FN_PARITY.json`
  (`missing` array; filter `size > 0`).

## P2 — UI pixel parity (green run 52733835039) + the VLM-named defects

Structurally rendering everywhere; the fresh VLM pass over the side-by-side
stills names the concrete defects behind the metrics (left = original,
right = rebuilt):

1. **05-permissions** (rms 29.73/11.95%): the cards' description text column is
   narrower in ours — the permission buttons take more right-side space, so every
   card wraps at different points; the "Not on this Mac" element renders as pill
   button chrome in ours vs plain right-aligned text in the original; the "Your
   folders" icon is a heavier/filled glyph vs the original's lighter outline;
   cards slightly taller with more inner padding.
2. **20-tour-stop9** (rms 26.79/17.13%): the TRIPS insight card ("TRIPS / TRIP
   COMING UP / 1 / Most: December, 1") behind the lesson sheet is missing; the
   dashed divider is absent; the lesson footer's "Turn On…" button is missing
   (only Back/Skip); extra page dots under the description; the practice-row
   count badge (10) shows in ours.
3. **08–12 main window** (rms 14.84/3.32%): a systematic ~10–20 px vertical
   offset of the whole right-side content with slightly larger scale (search
   field, Folders header, banner, lesson card all sit lower/larger); the gold
   blob/fish illustration is larger with different placement; a visible vertical
   scrollbar in ours.
4. **01 first-window** (rms 29.15/10.41%): welcome/hero chrome — still to VLM.
5. **03 key-entered** (rms 27.28/8.25%): KeyPage/licence field styling.
6. **06 page-folders is the best** (12.75/0.96%).

Method note: composites are left=original, right=rebuilt (`compare_stages.py`);
metrics in `verification/stage-metrics.json` of each run; regenerate the VLM
inventory with `z-ai vision` on the side-by-side PNGs before coding a fix.

## P2 — Named open structural items (from SESSIONS.md, still open)

- `AppModel.(read in _8EE52FBD…)` — a 10 KB function + ~20 KB of closure resumes;
  its content pass is closed (resume 6 = `SpotlightSearch.files(containing:in:)`,
  SESSIONS 40 (39)), and its naming task is decoded to the instruction (SESSIONS 40
  (42)/(43)): stored in `_scans` (0x10001fecc / cancel 0x10001c444), width 2 or
  min(cores/2, 6) (0x100022224), the `async let` duplicates → `Duplicates.findAll(in:)`
  (0x100026468 → 0x1005ad264), the per-answer fresh/seen batches (0x100027ec8) and
  the flush's `seen`/`done`/`alreadyTidy` writes (0x100026520). Still open: the
  flush's per-proposal test (0x1000268a8) beyond `Proposal.moves`.
- `sortArrivals`' run is rebuilt on its closure (SESSIONS 40 (43)): the rescan before
  the reads, `handledArrivals.insert` per file, `working(on: 0)` when no run is
  left, `show([])`, `Notifier.tidied` awaited when `sendsNotifications && !profile.
  isTest`, `_arrivalsAgain.remove(url) != nil` → re-run, a failed apply's reason →
  `message`. Still open: the `Task` at 0x10004340c inside the closure (another
  `_arrivalsAgain.remove`, a `Date?` equality, `tidyArrivals` at 0x1000436e0) and
  resume (5) 0x100043460.
- `ContentReader.read` keeps a fresh reading when `!wordsMissed` (0x1003c87ac;
  SESSIONS 40 (44)); runs 407–411 re-OCR'd every page on every rescan (87 reads,
  no cache hit in run 411) and the arrival runs queued behind the naming reads.
- **The original files the ten practice files within 19 s of their creation and
  the rebuilt does not (the pond's lesson 2 vs 3).** Run 415's timing: the
  rebuilt's first watcher event for any folder is at 69 s (the watcher restart
  when the Demo folder joins `folders`), its practice arrival run then files all
  ten in 1.8 s — too late for the pond (captured at ~18 s). The original's tree
  at Return + 19 s already shows every file filed with content-derived names,
  and its 24 landing frames never show a tile. The trigger is not identified:
  both apps' `startPractice` make the files before appending the folder
  (0x100236498), both watchers start `kFSEventStreamEventIdSinceNow` with flags
  0x17 (0x100423fcc/0x100423fd0), `_folders.didset` (0x100004ffc) does not tidy,
  `selection`'s setter does not tidy, `sort` (0x10002b6f0) has only UI callers,
  and `tidyArrivals` (0x100017520) is called from init, runScheduledTidy
  (0x1000184ec, the scheduled mode), folderChanged and sortArrivals' closure.
  `practiseInTour`'s closure (0x100319828) is the tour overlay's body task, not
  a model action. Next: trace the original at run time (its sort log does not
  exist) — e.g. a `dtrace`/`fs_usage` on the practice folder in the CI run, or
  compare the watcher's first callback time in both apps through a temporary
  rebuilt-only log line against the harness's timestamps.
- **Run 416 (c646c52): the rebuilt files all 20 Demo files and all 10 practice
  files** (30 applies; the per-file lines of 91504d5 show the slow steps are the
  two videos, ~4 s and ~11 s, and three PDFs at 3–5 s; the rest ~10 ms). The
  practice files were filed at 12–21 s this run — inside the pond's window —
  so the late start of run 415 is not constant; its trigger is still the open
  question above.
- **Ten of the twenty Demo files still differ in name or folder** (run 416
  after-sort trees): the original reads pictures and videos by content —
  `Images/Nature/Photo of palm tree.jpg`, `Images/Pets & animals/Photo of
  dinosaur.heic`, `Images/Selfies & people/Photo of clothing.jpg`,
  `Screenshots/Screenshot of illustrations 2026-12-30.png`,
  `Video/Nature/Video of grass 2026-12-30.mp4`, `Video/clip_0001.avi` (kept),
  `Documents/Quarterly report 2026-03-12.docx`,
  `Documents/Sort the downloads folder 2026-01-01.md`,
  `Documents/Hex Description Hex Description 2026-01-01.txt` (Latin-1) and
  `Duplicates/document.pdf`; the rebuilt answers `Photo document.jpg`,
  `Photo document.heic`, `Screenshot 2026-12-30.png`,
  `Video/Camera clips/Video 10 s.mp4`, `Video.avi`, `Report final.docx`,
  `Ideas document.md`, `The following are the graphical letter.txt` and no
  duplicate. Since then: `ContentReader.readImage(URL)` decoded whole and
  written (8d6d8aa, SESSIONS 41 eleventh entry), `BasicNamer.describe`'s
  picture / film / sound branches and `pictureTitle` (5d3fad9, twelfth
  entry), no topic for documents (2f8459c), no "at <label>" where-word and
  no letter-less title (b41ce0e). Run 53110483522 (5d3fad9): the screenshot
  ("Screenshot of illustrations 2026-12-30.png") and the themes match; the
  photos still differ — "14 at outdoor photo.jpg" vs "Photo of palm tree.jpg"
  (the rebuilt's subject for IMG_0001 is "blue sky", the original's "palm
  tree": check `PictureWords.specific`'s broad list against the binary's
  0x100553bb0, and the labels Vision returns for the 2400-px thumbnail),
  "Photo of coyote wolf at animal.jpg" (fixed in b41ce0e, to be verified),
  "I i video.mp4" vs "Video of grass 2026-12-30.mp4" (the film's printed
  title "I i" comes from the frame OCR; the original's printed title for a
  film must be empty — decode the printed-title computation at describe
  0x100363700–0x100363c78). Documents: "Report final.docx" vs "Quarterly
  report 2026-03-12.docx", "Ideas document.md" vs "Sort the downloads folder
  2027-01-01.md", "Lorem Ipsum is simply dummy document.pdf" vs a file left
  alone, "The following are the graphical letter.txt" vs "Hex Description
  Hex Description 2027-01-01.txt", "Dummy PDF file document.pdf" vs "Dummy
  PDF file 2027-01-01.pdf", "Saved page document 2.html" vs "Saved page
  2027-01-01.html", "Date amount vendor document 2026-11-02.csv" vs
  export.csv left alone, no Duplicates/document.pdf — all in describe's
  document branch: the printed title (formTitle 0x1003651f4: split on a
  closure, at most ten words, `Classifier.has(pattern, in: Classifier.plain
  (word))` against a lazily built pattern list), the kind-word check
  (0x100364438–0x1003647fc) and the date/amount after it.
  Still open in readImage: (a) the optional comparison at
  0x1003ccf40–0x1003cd22c — two values copied through Date's value witnesses
  and compared with `==`; equal and both non-nil forces the first extension
  flag false (0x1003cd230); the second operand is read at `temp + ldrsw
  [Date?.Type metadata + 0x30]` (0x1003ccf64; the cache at 0x10076fd30 is
  `DateVSg_ADtMd`, a metatype) — which two dates is not understood; (b) the
  page detector: `Eyes.onOwnThread(through: pictures) { Shown? }` (0x10061b1e0
  → 0x1003fcadc) for pictures whose words do not read like a document
  (0x1003ce880–0x1003ce9b8), a found page read again through
  `bestReading(of:starting:)` (0x1003cfe1c–0x1003cfe8c, resume 26
  0x1003d00c4) — `Eyes.page(in:)` is a stub in the rebuilt; (c)
  `Codes.read(in:)` 0x1003aec5c is a stub returning []: VNDetectBarcodesRequest
  with symbologies [aztec, dataMatrix, microPDF417, microQR, pdf417, QR]
  (0x1003a7d48–0x1003a7e04, `payloadStringValue` per result 0x1003a8040),
  through the pictures gate with 8 s (0x1003aedb8), then per payload
  `gstInvoice` → trimmed `boardingPass` → `sepa` / `swiss` / `pix` / upi (URL
  components) and a Set<PrintedCode> dedupe (0x1003aee9c–0x1003af854);
  `pix` 0x1003adcc4 decoded: EMV fields "00" == "01", "59" payee, "54"
  amount, "53" == "986" → currency "BRL", kind tag 4; (d) the in-process
  read paths (`Eyes.onOwnThread`, `usesHelper == false`) are not modelled;
  (e) the demo read's time against the original's 13 s is not yet compared
  for the thumbnail build.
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

- TextClues, the rest of the date layer (SESSIONS 40 continued 27): `worldTotal(in:)`
  0x1005aaf04 — pattern = head 0x1006d88f0 + the 50 total words at 0x100747b08
  (rechnungsbetrag, gesamtbetrag, endbetrag, gesamt, summe, montant ttc, total ttc,
  net à payer, montant dû, importe a pagar, importe total, total a pagar, totale, valor a
  pagar, valor total, te betalen, totaal, ご請求金額, 請求金額, お支払金額, 合計金額, 合計, 应付金额,
  合计, 总计, 총 금액, 청구 금액, 합계, к оплате, итого, المجموع, ödenecek tutar, genel toplam,
  toplam, total tagihan, jumlah tagihan, jumlah, कुल, total) through
  `NSRegularExpression.escapedPattern(for:)` joined "|" + 0x1006d8920 + currency
  0x1006d8860 + `)\s?(` + number 0x1006d88a0 + `)|(` + number + `)\s?(` + currency +
  `))(?![\d.,]*\d)`; per match groups 1/4 (currency) and 2/3 (amount), re-matched with
  the escaped currency, `amount()`, the 7 pair literal at 0x100747e28 (US$→$, Rp.→Rp,
  AED →AED), the 3-pair table 0x100747f28, a NumberFormatter in en_US_POSIX.
  `paperDayFirst` 0x1005a7984: votes over (group 1, group 2) numbers, then the US
  state+ZIP pattern 0x1006d8b50 and the currency pattern 0x1006d8be0 as tie-breakers.
  `dates(in:)` closure #6 0x1005a3b70 (4 KB): the birth flag's consumer, the
  `\d{4}|\b(jan|…|dec)` follow-up, `reread` 0x1005a4b34.
- Insights: `taxYear` (c00dc86), `videos` (672866b), `memories` (with the new
  `Context.months(_:date:value:)`, 0x100459960) and `expiring` (0410be1) are decoded to
  the call. `spending` (0x1004720a4) and `bills` (0x100450ed8) are decoded whole and
  rewritten (fourth entry of continued 41); `trips` (0x1004737fc) is decoded whole
  (fifth entry), and `Context.when` / `Insights.day` were rewritten from the binary
  (relative "in N days" phrasing; `.day().month(.abbreviated).year()`); `screenshots`
  (0x100478a94) and `storage` (0x10047a508) are decoded whole (sixth entry), and
  `tax` (0x10045364c) and `studies` (0x100476ef8) likewise (seventh entry: `taxYear`
  returns a String and labels "FY yyyy-yy" from the printed start year, the calendar
  fallback is the bare year unless `indian`; the known-papers list 0x1007374c8 and
  its "Not here yet" section inserted at index 0; `months` carries the defaults
  `\.date` and `{ _ in 1 }`). Every Insights builder is now the binary's; no
  placeholder figure labels remain.
  `found` (0x100450734) is decoded whole and written: the file pre-filter (a file
  without a category is dropped when `mine`, the billing names, holds its payee
  lowercased) and the sort's tie-break (declaration order, equivalent to the stable
  sort). Open in the dead-branch residue:
  the two-slot `(Date?, Date?)` temp whose second slot is stored nil in expiring
  (0x100470348-0x100470388) and bills (0x100451320) — the source shape that lowers
  this way is not identified; the effective reads are `details.expires` and
  `details.due`.
- AppModel.insightFiles(withDetails:) and currentKind(for:) are decoded whole and
  written (third entry of continued 41), and InsightsView's task closure / show()
  follow the binary (billingNames from UserDefaults; two passes, cached then read;
  loading starts true; show compares kinds, lines and sections; the second pass
  re-reads billingNames (0x10018ed20) and reuses the first now and calendar). Open
  around them: `show`'s exact condition (`loading || changed`, read from the branch
  at 0x10018eec4-0x10018f4e8).
- VideoReader.look(at:seconds:) is decoded whole (665fac8 / d610da2 / c3c6bd8): samples,
  stillness, pick, the gated task group and the content assembly all follow the binary;
  FramePicker lives in FramePicker.swift with difference / usable / fingerprint /
  sameFrames / sameWords (c3c6bd8), and Duplicates.findAll settles the video runs by
  frames and words. Still open there: whether a run's reference length is its last
  member (`run.last`, as written) or its first — the loop at 0x1005b5550 copies the
  reference from a saved slot, and which element fills it was not traced.
- Insights.studies (0x100476ef8, 7168 B) is decoded whole and written (seventh
  entry): nil under four files; `Dictionary(grouping:) { subject(of: $0.title) ??
  "Other" }` sorted by count descending then key ascending; "Due soon" / "the next
  30 days" rows from `details.date` 0…30 days before now; "By subject" rows with
  "latest " + day(max date ?? now), fraction count / first group's count, files by
  date descending; line "Most notes: key (N)." + " Next due: …"; relevance
  (a file dated within 30 days ? 0.7 : 0.4) + (recent empty ? 0 : 0.2); figure
  recent.count with "subject"/"subjects"; minis "notes and assignments" and "due in
  the next 30 days".
- Insights board views (eighth entry): `MiniFigure.body`, `MiniFigures.body`,
  `RowRule.body`, `InsightsView.card`, the lead's rows and `DashHeader.body` are
  decoded and written. `AppModel.access` (0x10023a978) is decoded and written
  (ninth entry): `licence != nil || storeLicence != nil || earlyFriend` →
  licensed.
- Search page (ninth/tenth entry): `SearchView.body`, `SearchRow`, `AnswerCard`,
  `CommandCard` (body, destination(_:), destination) and `AppModel.run(_:on:)`
  are decoded and written (5551b46). Open: the AnswerCard source-tile overlay
  0x100258524 (FileTile + 12pt medium name, paddings 5 / 11); `SplitSheet.body`;
  stage 28 still shows no chips/rows in the rebuilt because its folder scan
  stalls (next bullet).
- Folder scan stall (blocks stages 13–28 of the rebuilt): diagnosed from the
  samples of run 53095849978 — the whole cooperative pool parked in Vision's
  `VNControlledCapacityTasksQueue dispatchGroupWait` under `Eyes.faces` /
  `Eyes.labels` (one face request, two classify requests, never answered).
  Fixed in ef852f3 by performing those two requests on a dispatch queue; the
  run for ef852f3 shows whether stages 13–28 now match. If Vision still never
  answers on the runner, the pictures gate fills (size 4) and labels/faces
  never arrive — then the original's `Eyes.look(through:)` deadline and
  `Vigil.restingUntil` (rest a minute after two misses; the rebuilt's
  `reading(in:)` never checks it) are the next things to reconstruct.
- CI drive: `reset_state` now also clears the bundle's row in usernoted's
  db2/db so the rebuilt's permissions page starts "Allow…" like the original's
  (the original's sorting-page request left com.fileflorist.app denied).
- Tour popover as a window: the original's dumps carry the lesson as a second
  AXWindow (empty title, the main window after it); the rebuilt draws it as an
  overlay in the main window (run 53077475090 stages 13–23). The lesson index
  also runs one ahead in the rebuilt (3 of 10 at the pond, 9 of 10 on the
  board).

## P3 — Environment realities (not code)

- macos-26 runner-pool evictions: dispatches get claimed-then-cancelled with zero
  steps; redispatch. Never treat a cancelled run as a build result.
- Byte-identical Mach-O parity is impossible from this Linux host — the honest
  proxies are symbol coverage (85.4% today), the codegen probe diffs, and the
  resource/UI metrics above.
- The local Linux toolchain may be absent in a fresh sandbox
  (`scripts/toolchain_setup.sh` — 740 MB typecheck-only install); the Python
  audits always work (`FF_REPO=$PWD`, `pip install capstone`).
