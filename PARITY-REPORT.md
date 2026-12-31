# Parity Report — Reconstructed vs Original (File Florist 1.0.0)

Measured fresh at **HEAD 778d202+ on 2026-12-30 (session 42, after the GREEN run 52733835039)** unless a row names
its session. Scripts cited per row; every number below was re-run this session,
not copied forward. The parallel decode session is active — expect these to move;
regenerate with the cited scripts.

## Headline metrics

| Metric | Result | How measured |
|---|---|---|
| Source-file structure parity | **100%** — 45 Tidy + 69 TidyCore + FloristWidgetFace + FloristWidgets + FloristBadges + FloristReader (118 files, 30,789 lines), file names match the original `.o` unit lists | debug-map `__swift5_reflstr` link-order analysis (`reflstr_groups.py`, `FF_FILE_MAP.json`) |
| Named app types | 338/338 by the name-suffix match — **but 14 private top-level Tidy types present in the field metadata have no source declaration at all** (Tidy.(Name in _DISC): FolderView ×9 [FolderCard, GroupPanel, KeepsakeButton, PondWater, PressableCardStyle, SortedBar, SortedRow, TileButton, TilePeek], SearchView ×2 [AnswerCard, SearchRow], FileMapView FolderPick, Permissions PermissionRow, Vortex FlightSky; Browser's five — BrowserGrid, BrowserIcon, BrowserList, BrowserMenu, Pickable — were reconstructed 2026-12-30 in Browser.swift, L457-565; Viewer's PlayerView and RecordingCard moved from Updates.swift into Viewer.swift where the debug map puts them, decoded and made private; Island's ThumbnailStack and WorkingEars (L691-709, the "Sorting N files" ears) reconstructed in Island.swift — the file now keeps the binary's order IslandView, NotchGlow, WorkingEars, IslandContent, ThumbnailStack; TidyApp's MiniPond and SeeThroughWindow reconstructed in TidyApp.swift); 22 more were declared but not `private` until 2026-12-30 (AutoSortSwitch, CountPill, PageSwitch, SidebarIcon, StatusPill, WhySheet, BoardView, LatelyRow, Notice, ProposalRow, SectionLabel, SphereStage, StageLabel, StatusLine, Stillness, TopBar, BuyChoices, IslandContent, NotchGlow, MenuRow, NudgeRow, TourMark — now private) and 31 nested types still lack it | `__swift5_types` + field metadata (`FF_FIELDS.json`); access level via `scripts/priv_audit.py` (private discriminators → file) |
| Field-level parity (names + types) | exact for every type decoded from `__swift5_fieldmd` | `scripts/ff_fields.py` |
| Field mutability (let/var) | **1231/1233 = 99.8%**; the 2 documented exceptions are intentional (see code) | `scripts/var_parity.py` reads FieldRecord bit 1 |
| Public API — original exports we still lack | **50** members (incl. 4 whole types: `Engine`, `Journal`, `ReadingHelperStatus`; `HighlightReel` under-public) — fd7a18d added `SpeechLanguages`+`Language` whole | export trie vs sources, both directions (`api_parity.py`, snapshot `analysis/API_PARITY.txt`) |
| Public API — over-public (ours public, binary internal) | **1** member (`Occasion.init` — deliberate: AppModel constructs across modules; binary evidence says the memberwise init is not exported) | same |
| Base-function symbol coverage | **774/844 = 91.7%** of the original's base (non-specialization) functions appear by name in the GREEN build's symbol dumps (Tidy 38,961 + TidyCore 24,298 symbol lines) | `parity/*.symbols.txt` artifact of green run 52733835039 vs `fn_parity.py` |
| Function-body density proxy | 461 dense-decoded / 10 partial / **373 stub-suspect** (ratio ≥ 8 B/body-line) of the 844 base functions; **388** further named functions with real code size have no source candidate yet | `scripts/fn_parity.py` (snapshot `analysis/FN_PARITY.json`) |
| Original strings missing from our sources | **328/1371 (24%)** of the original's ≥16-byte `__cstring`s referenced by debug-map functions (worst units: FolderView, SearchView 18/25, Insights 26/55, Tidier, ModelJudge — PictureTitle collapsed 47/52 → 5/52 in 26e4819, SettingsView 82→5 in fd7a18d) | `scripts/cstr_gap.py` (snapshot `analysis/CSTR_GAP.txt`) |
| Our long literals not in the original | 90/1409 = **6.4%** of our ≥16-byte literals are real bytes of the original — the rest are placeholder text in not-yet-decoded view bodies | `scripts/lit_audit.py` (`analysis/LIT_AUDIT.txt`) |
| Vendored resource byte-parity | **23/23 = 100%** in `Resources/` vs the original bundle (2 repo-only extras: Info.plist staging copy + CodeResources) | SHA-256 tree compare, this session |
| App-bundle resource parity (green build 52733835039) | **108/113 byte-identical, 0 missing, 0 extra**; the 5 diffs are exactly the 4 compiled binaries we build + the CodeResources signature manifest | CI `resource_audit.sh` |
| Installer window (DMG) | **99.96% pixel-identical** (rms 1.15, 0.04% changed) | session 33/34 screenshot diff |
| App UI, 23 driven stages | **rms 12.75–29.73, 0.96–17.13% pixels changed**; main-window stage rms 14.84 / 3.32% (improved from 15.47/3.4%); page-folders 12.75/0.96% (best) | `stage-metrics.json` of green run 52733835039 |
| Build status | **GREEN and alive on 4cee7ac (run 52917959733), 7839292 (52912626984), f032d9f (52906071777), 01e1b7d (52907853105) and the five runs before them** — practice tree: the invoices under Finance with the original's exact names, the lease/report/notes under Documents, the receipt photo under Finance (names still differ in three places, see residual gaps); previously GREEN and alive on 0fe347f (run 52865325893) and 3e4811d (run 52870043497): no crash report, every stage's dump populated, the rebuilt's main window at the original's [0,31,1024,674] and its island panel fixed at [132,0,760,224]. Linux gates: TidyCore 0 errors, Tidy 0 errors. Warnings: the deliberate macOS ones only (Text `+` ×4, `try` on non-throwing ×2, Cleanup.swift:139, InsightsView.swift:441) | `typecheck.sh` + CI |
| Byte-level binary parity | Not achievable from a Linux host (different toolchain/entropy); the proxies are the symbol coverage + codegen probe diffs above | — |

## CI error classes — all closed

Run 52723595404 (1710d80) had 5; the state now:

1. Codes.swift CGPDF C-symbols + `CGImage` scope — closed in 1710d80 (`import CoreGraphics`).
2. ContentReader NSString-bridge trio (`enumerateSubstrings` / `string.length` / `enclosing.location`) — closed in bcf61e9: the receiver is the bridged NSString.
3. `.titleAttribute` contextual base — closed in beb7747 as `attributes[PDFDocumentTitleAttribute]` (the imported global; the original binds `_PDFDocumentTitleAttribute` at 0x1003cb314; the SDK types `documentAttributes` as `[AnyHashable: Any]?`).
4. `CGPDFDocumentGetCatalog` → closed in beb7747 as `document.catalog` (the SDK rename; 0x1003a8784).
5. `.currency(code:locale:)` — closed in 062370d under `#if compiler(>=6.3)` (`.currency(code:).locale(.autoupdatingCurrent)` on the CI's Swift 6.3.3; the 6.2 branch keeps the original's spelling), and this session applied the same split to the one site 062370d did not reach: `Tidy/InsightsView.swift` `describe(.money)`. Binary evidence: `Insights.money`'s specialization (0x10046f864) calls `FloatingPointFormatStyle.Currency.init(code:locale:)` directly — stub `…CurrencyV4code6localeAEyx_GSS_AA6LocaleVtcfC` — so a cross-module factory was never inlined; the original spelled the initializer.
6. **6th class, found by run 52727743832 (a9a83c4)**: the ObjC attribute constants are obsoleted in Swift 3 — `PDFDocumentTitleAttribute` → `attributes[PDFDocumentAttribute.titleAttribute]` and `NSFontAttributeName` → `attribute(.font, at: …)` — closed in 0178c57 (the ObjC constants the binary binds at 0x1003cb314 / 0x100752870 are the same string values, so the lookups match either spelling).
7. **7th class, found by run 52729212588 (0178c57)**: `SMAppService.mainAppService` → `mainApp` (6 sites, AppModel.swift) and `NSGlobalDomain` → `UserDefaults.globalDomain` (Browser.swift:293) — closed in 9fed218, stubs follow.
8. **8th class, found by run 52731590275 (9fed218)**: `SNResultsStreamObserving` was invented — the SDK protocol is `SNResultsObserving` (the binary's ObjC protocol references are `__OBJC_PROTOCOL_$_SNResultsObserving`) — closed in 778d202, and **run 52733835039 on that head went GREEN end-to-end (all 29 steps)**.
9. **9th class, found by runs 52735388388 / 52738424553 / 52738473307 (the pond commit)**: the macOS 26 SDK renames Core Animation/AppKit members — `CALayer.presentation()` (not `presentationLayer()`), `affineTransform()` is a method paired with `setAffineTransform(_:)`, `CAAnimation.isAdditive`, `NSView.LayerContentsRedrawPolicy` has no `.none` (the binary stores 0 = `.duringViewResize`), and an NSView subclass cannot be written `PondView()` (`init(layer:)` wins) — closed in the scan-engine commit; the Linux stubs mirror the SDK names.
10. **10th class, found by run 52743771962 (9a597f1, the scan-engine commit)**: `URLResourceKey.contentType` does not exist on macOS — the SDK name is `.contentTypeKey` (Tidier.readingOrder's key set, 3a470b9) — closed in a87884e.
11. **11th class, found by run 52748900345 (fcd5221)**: `SystemLanguageModel.default.capabilities.contains(.vision)` — the binary binds `capabilities` → `LanguageModelCapabilities.Capability` (a macOS 27 SDK API), which the CI's Xcode 26 SDK does not declare even inside `#available(macOS 27, *)`. Closed with `#if compiler(>=6.4)` around the ask (the SDK that declares `capabilities` ships with the 6.4 compiler). `#if hasSymbol(FoundationModels.LanguageModelCapabilities)` was tried (7566058) and is NOT an option: Xcode 26.6's Swift 6.3.3 rejects it as an "invalid conditional compilation expression" (run 52757136266, 46 errors) — hasSymbol needs a newer compiler.

12. **12th class, found by run 52774784537 (d6d20e8)**: `ISO8601DateFormatter.Options` is built from the binary's raw mask `Options(rawValue: 0x113)` (PaperFields), `String.deletingPathExtension` is corelibs-only (`(x as NSString).deletingPathExtension`, Scoreboard), `lock()/unlock()` in async contexts warn (`NSLock.withLock`), and `_ = data.withUnsafeBytes { … }` / `withUnsafeBufferPointer` results are discarded (IndexStore) — closed in 6d46158.
13. **13th class, found by run 52781751088 (6d46158)**: `CGContextSetGrayFillColor` is imported by the 26.x SDK as `setFillColor(gray:alpha:)` (neither `setGray` nor `setGrayFillColor` exists); `GenerationError` is `LanguageModelSession.GenerationError` and the `@Guide` sits on `AIWrittenPicture.theme` (the parallel session's 053822b) — closed in fb5e078.
14. **14th class, found by run 52796526809 (a17d422)**: `activateFileViewerSelectingURLs` → `activateFileViewerSelecting(_:)`; `OS_dispatch_source_vnode` / `OS_dispatch_source_memorypressure` → `DispatchSourceFileSystemObject` / `DispatchSourceMemoryPressure`; `FileManager.SearchPathDirectory.documentsDirectory` → `.documentDirectory`; `String.pathExtension` → `(x as NSString).pathExtension`; `.draggable` needs a `Transferable` payload (the browser row sends an `NSItemProvider` through `.onDrag`, as the original's symbol says); SwiftUI's `popoverCore(…isDetachable:)` is not public (the public `popover(isPresented:attachmentAnchor:arrowEdge:)`); `.background(.regularMaterial, alignment:)` resolves to the View overload (a `Rectangle().fill(.regularMaterial)` is passed instead); `NSHapticFeedbackManager`'s `performFeedbackPattern(_:performanceTime:)` → `perform(_:performanceTime:)`; `NSRunningApplication`'s `yieldActivation` is sent by its selector; `UNUserNotificationCenter.getNotificationSettings()` has only the completion-handler form (a continuation, as the original's 0x10021b1e0 does); `ButtonStyle()` is the protocol on the SDK (`DefaultButtonStyle()`); WelcomeView's `model` (the harness's `_x` wrapper names are not source) — closed in 5256446.
15. **15th class, found by run 52799926088 (0e0c928)**: CoreText's `kCT…AttributeName` are `CFString`s on the SDK (`NSAttributedString.Key(name as String)` through Keepsakes' `ctKey`), `CVPixelBuffer` attribute keys are `String`s, `kCGColorSpaceSRGB` → `CGColorSpace.sRGB`, `CGPDFContextClose` → `context.closePDF()` — closed in 09747fa.

16. **16th class — runtime, found by reading run 52818447878's own evidence (a "green" run)**: the drive steps are `|| true`, so a green run says nothing about the app surviving it. `stage-metrics.json` jumped from 3% to 80–88% changed pixels from stage 08 on, `drive.log` read "dumped elements 08-main-window (0 lines)", and `screenshots/crashes/` held seven reports with one trap: `Range requires lowerBound <= upperBound` in `ContentReader.tidy` (0x1003d4d84) — our `0..<min(5, kept.count - 1)` on a file with no kept lines. The binary skips the loop on an empty array and leaves it after one removal; closed in 4c62507.
17. **17th class — runtime, found by run 52825227354 (4c62507)**: the rebuilt died 21 s after the lesson's Return, at the first FSEvents callback — SIGSEGV in `objc_retain`, FolderWatcher.swift:32. With `UseCFTypes` set the callback receives ONE CFArray; the binary (0x100424ce4) bridges it as an NSArray → `[String]`, our callback walked it as a pointer array. Closed in c3e7970. **Rule added to the workflow:** after every macOS run, read `crashes/*.ips`, `drive.log`'s element counts and `stage-metrics.json` before calling it green.

18. **18th class — runtime, found by run 52837398966 (15f5257)**: the FSEvents and MainActor fixes held (element dumps 06–12 identical to the original's) and the rebuilt then trapped at the tour's pond stop, when the Island panel first appeared: `EXC_BREAKPOINT` in `EnvironmentValues.subscript.getter` ("No Observable object of type AppModel found") under `DynamicViewList.updateValue → EnvironmentBox.update`. Our `IslandView` carried an unused `@Environment(AppModel.self)`; the panel hosts `IslandView(island:)` in a bare `NSHostingView` and the binary's IslandView records are `island` + two LazyState, no environment — removed in 8103967.
19. **19th class — harness, found by the same run**: the demo stage had still never opened a picker for EITHER app — nothing in `drive_app.sh` pressed "Add Folder…" (three "not listed in the panel" lines, and `25-demo-panel` is the main window with no "Open"). The button is pressed and the Open window awaited since a52b361.

20. **20th class — runtime, found by run 52842042447 (a52b361)**: with the environment trap gone the rebuilt trapped four seconds into the pond stop instead — `NSWindow._postWindowNeedsUpdateConstraints` raised ("updateConstraints limit") as the island panel's `NSHostingView` requested a constraint update on every layout pass. The panel is now the binary's 760 × 224 at midX − 380 (0x1001ac7c0) and its hosting view sets `sizingOptions = []` (f8f7723).

21. **21st class — runtime, found by runs 52848335089 (403bf6d), 52852661411 (5720c14) and 52855225543 (0db55d1)**: the constraint loop of class 20 came back in three of four runs although the panel had its 760 × 224 frame and `sizingOptions = []` — always about twenty seconds after the practice sort, as the tour moved from lesson 5 to lesson 6 (`File Florist-2026-12-30-222521.ips`, `-225339.ips`, `-230946.ips`: `NSHostingView.updateConstraints → updateWindowContentSizeExtremaIfNecessary → updateTransform → ViewGraph.invalidateTransform → requestUpdate → setNeedsUpdateConstraints`, the window's limit reached). The one run that survived (52846085752) had the island panel at 0 × 0. The rebuilt's panel was measured at [132, 0, 760, **53**] — the content's own height, so the hosting view was still sizing the panel — where the original's stays [132, 0, 760, 230] from the pond stop to the end of its run. Since 5e9719a the SwiftUI view sits in a plain `NSView` container pinned to the full 760 × 224 with `contentMinSize = contentMaxSize`; awaiting the next run.

22. **22nd class — harness, found by run 52855225543**: the picker now closes for BOTH apps ("Sort This Folder" pressed after the AX row selection) but neither app adds the folder — no "File Florist Demo" sidebar row (`original-25-demo-not-added-elements.txt`, `rebuilt-25-demo-not-added`): the browser's AX selection does not become the panel's URL. Since 5a41bfb the drive first goes through Go to Folder (Cmd+Shift+G, the path typed by `axtool type`, Return — the panel then stands inside the folder and its confirm button hands it back) and only then falls back to the row.

23. **23rd class — build, found by run 52861843213 (2429731)**: two Linux-stub drifts in the new island code — `QLThumbnailRepresentation.cgImage` is a `CGImage` on the macOS 26 SDK (the stub had it optional) and `String` has no `deletingPathExtension` (it is `NSString`'s); fixed in dd46d4a/b67a9a8 and the stub aligned.

24. **24th class — build, found by run 52862959500 (b67a9a8)**: two more SDK drifts in the GlyphReveal code — the modifier is `textRenderer(_:)` (there is no `Text.renderer`) and `Text.Layout` has no `flattenedRunSlices` (that helper belongs to Apple's sample code; the lines and runs are walked through their Collection witnesses, as the original's `Text.LayoutVSlAAMc` / `LineVSlAAMc` / `RunVSlAAMc` show). Fixed in 0fe347f.

25. **25th class — behaviour, found by reading run 52878299287's `rebuilt-sort.log` against the binary**: pictures were a fixed kind in our `Classifier.fixedCategory` ("jpg … → .photo/.screenshot"), so a photograph never reached the reader and the practice photo of a receipt stayed `IMG_2834.jpg` in Images where the original files it as Finance/"Blue Bottle Coffee receipt $9.75 2026-10-18.jpg". The binary's fixedCategory (0x10037d1c4) is type-based and makes only movies, screen captures and four extension arrays fixed; readable formats and everything `ContentReader.canRead` accepts — pictures included — answer nil and are read. Its `namedFromContent` (0x100381300, mask 0xe8400) names screenshots, ebooks, archives, audio and video, not the paper kinds. Second half: `Tidier.build`'s candidate chain left content-read documents at `.other` with no folder (the AWS invoices, the lease, the report, the notes) because a certain reading makes `open` false, `weigh` then answers nil and no lesson/fixed/plain heading/known document applies — the binary carries the chain's nil tag straight on (slice A OPEN-6) yet files them; since b7204f8 the reading's kind stands in. `judge` also lacked the binary's plain-document flag (`callsItselfPlain` 0x10037e1bc over the 21 plain words at 0x10072de00 — "notes", "report", "agenda", … — answering (.document, .certain)), which is how "Team sync notes" and "Quarterly report" come out sure in the original.
26. **26th class — behaviour, found by the same log**: `FileInspector.listing` kept directories, so the app's own new folders arrived as work — "Screenshots" was renamed "Screenshot 2026-12-31" and re-listed. The binary's specialized listing (0x10040c4b4) walks the directory with opendir/readdir and records regular files only; `isFolder` (a stat S_IFDIR test) now guards both listings and the arrival handler.
27. **27th class — runtime, found by reading run 53045861137 (b9e3be0, green)'s `crashes/`**: four reports, all the rebuilt's, all `Unexpectedly found nil while unwrapping an Optional value` in `closure #3 in static Insights.expiring(_:)` via `Insights.found` ← `InsightsView.gather()` (the app died between tour stops 6 and 7 and was relaunched four times). Two inventions behind it: `expiring` carried a `context.of(.contract)` loop with `details!.expires!` that the binary does not have (its one `Context.of` takes [5] = `.idDocument`; the first loop runs over `context.files` with `details.expires` non-nil, sorted by expiry), and `AppModel.insightFiles(withDetails:)` was a stub answering `[]` while `gather()` fed `Insights.found` history entries with `details: nil`. Both rebuilt on the binary (expiring 0x10046fe88, insightFiles 0x1001894d8 + resumes, currentKind 0x10018b51c, the task closure 0x10018e3e4 + resumes, show 0x10018ee68).

Two harness findings of the same sessions: the demo stage had never added its folder for EITHER app (both "demo folder not confirmed", both after-sort trees equal to before-sort) — the Cmd+Shift+G keystrokes never reached the picker; and `addFolder()`'s picker button ("Sort This Folder") settled that function's decode (0x10005d90c: licensed-only, no message, always selects and scans the folder).

## Per-stage UI metrics (GREEN run 52733835039; left = original, right = rebuilt)

| Stage | rms | changed % |
|---|---|---|
| 01 first-window | 29.2 | 10.4% |
| 02 dialogs-cleared | 24.4 | 7.0% |
| 03 key-entered | 27.3 | 8.3% |
| 04 after-unlock | 18.4 | 3.7% |
| 05 page-permissions | **29.7** | **12.0%** |
| 06 page-folders | **12.75** | **0.96%** |
| 07 page-sorting | 16.3 | 3.1% |
| 08–12 main-window / browse-down / history / file-map / tour-start | 14.84 | 3.32% |
| 13–18 tour stops | 20.96–21.51 | 5.35–5.69% |
| 19 tour-stop8 | 22.4 | 13.4% |
| 20 tour-stop9 | **26.8** | **17.1%** |
| 21 tour-stop10 / 23 tour-ended | 23.25 / 22.1 | 5.39% / 6.92% |

The worst three stages are exactly the largest unresolved view gaps. The fresh VLM
pass names the concrete defects: the permissions page's card text column is
narrower in ours (buttons take more right-side space; wrap points differ) plus
the "Not on this Mac" element is pill-button chrome in ours vs plain text in the
original, and two icon glyphs differ; tour-stop9 is missing the TRIPS insight
card and its dashed divider, the "Turn On…" button in the lesson footer, and
shows page dots the original does not; the main window's residual is dominated
by a systematic ~10–20 px vertical offset and slightly larger scale of the whole
right-side content, plus gold-blob placement and a visible scrollbar.

## Method (what every number above rests on)

1. Mach-O `__swift5_fieldmd`/`__swift5_types`/`__constg_swiftt` decoded
   (`scripts/parse_swift5.py`) — symbolic refs (0x01 direct / 0x02 GOT) resolved via a
   self-contained chained-fixups decoder (`scripts/parse_fixups.py`).
2. `swift-demangle` (Swift 6.4.4) over all 50,241 symbols → API reference
   (`analysis/ffmain_demangled.txt`).
3. `LC_DYLD_EXPORTS_TRIE` fully decoded (`scripts/export_trie.py`, 4,341 nodes,
   2,977 exports, every address verified against nlist) → `analysis/EXPORTS.tsv`;
   exports are exactly the `public`/`open` declarations → two-direction API audit.
4. `__swift5_reflstr` link-order → exact type→file map (`FF_FILE_MAP.json`) →
   deterministic file restructure to the original layout.
5. Per-function disassembly with stub/GOT resolution (`ff_fn.py`, `api_decode.py`,
   `resolve_stubs.py`, `enum_switch.py`, `outlined_array.py`, `litdump.py`) → every
   decoded unit cites its addresses in doc comments; `SESSIONS.md` records the decode.
6. Whole-module local gate `scripts/typecheck.sh` (+ `-emit-module` DI pass) on Linux
   with `stubs/` SDK shapes; the real-SDK oracle is the CI loop on macos-26.
7. CI: build (6 targets) → release → `bundle_app.sh`/`bundle_dmg.sh` →
   licence-simulated drive of BOTH apps (patched Ed25519 keypair + local fake-Dodo
   server, deterministic seed) → 23 stage screenshots + metrics → resource audit →
   symbol dumps. Codegen probes (`codegen/*.swift`, workflow `probe.yml`) diff candidate
   decodings' instruction streams against the original function.
8. Byte-parity furniture: `Resources/`, `DmgFurniture/`, `Bundled/` committed
   byte-identical; DMG rebuilt with the original furniture.

## Behavioural parity already locked end-to-end (from disassembly)

Licence flow (FF1- key format `"FF1-" + b64url(payload) + "." + b64url(Ed25519 sig)`,
embedded pubkey, `Licence.read(_:publicKey:)` gate, offline founder-key path via
defaults key `licenceKey`, Info.plist-driven `FFLicenceServer`, Dodo
licenses/activate|validate|deactivate + `hw.model` identification + status mapping);
FinderMarks xattr protocol; SpeechReader confidence reading; PhotoLooks Codable
print; flight-card (Vortex) animation architecture; the koi pond whole (session 39
continued 13, a5d9c43: `PondTile : CALayer` with `place/arrive/leave`, TWO koi
CALayers (64×28, ogon + yamabuki) swimming a closed 97-point sin/cos loop under a
paced `position` keyframe with rotateAuto (30 s / 38 s) plus a discrete 16-frame
`contents` tail-beat, a span-tinted water sheet with a radial-masked shimmer and two
drifting caustic glints, freeze/resume through the WORLD layer's `speed`/`timeOffset`/
`beginTime`, golden-angle fly-in with ≤ 56 staggered quad-curve flights + ripple rings,
looseness zoom `1 + 0.3·looseness`, koi pace 6 / 0.5 (hour < 6) / 1 — the previous
`Timer`-driven `startClock` was an invention and is gone); HistoryDatabase/HistoryStore
sqlite schema and write paths; login item via SMAppService; Focus notice via
INFocusStatusCenter; the Indian-document recognizer (`KnownDocuments.recognized`)
in full; `ContentReader.readPDF` end-to-end; WashiPaper fibre tile to 1e-9 against
an independent emulation; the ten bare-regex literals; occasions(among:) mutation
semantics; Tidier.duplicate/sharpened/waiting/certainKind families; the Section A
batch decoded in sessions 40–41 (Theme.searchName, VideoKind.folderName,
OccasionKind.title, InsightKind.title/symbol, MeaningSearch.clock, Insights.money,
SiteNames table, NameDetails.addressee/logName, DetailReader, KnownDocuments…).

## Known residual gaps

**Access-level audit (new, `scripts/priv_audit.py`)**: every `Tidy.(Name in _DISC)` in the debug map is a `private`/`fileprivate` declaration and `_DISC` names its file. Tidy: 14 private top-level types missing from the sources (list above; 22 more were made private 2026-12-30, Browser's five, Viewer's two, Island's ThumbnailStack and TidyApp's two reconstructed), 167 private members the sources do not declare private (most are the `body` getters of the missing types; ~40 are missing members outright — PondView ×8, Island ×7 …; MacPermissions' four (pretend, faked, look(at:), refreshCalendar) are declared since Permissions.swift was reconstructed whole), 142 source-`private` declarations with no private symbol in the binary (invented or dead-stripped). TidyCore: no missing private top-level types; nested ones still to privatize or declare: MoveJournal.Line, PaperPictures.Held/Guess (undeclared — the unit is a stub), Eyes.Label and SoundReader.Hearing (undeclared), plus in Tidy StoreLicence.CodingKeys (explicit, needs `private`), SettingsView.Parts, SpotlightSearch.Once and the top-level LearnedSection. The 27 `CodingKeys` the audit used to list as missing `private` are false positives and are skipped now: a 6.0.3 probe shows every *synthesized* CodingKeys is mangled `S.(CodingKeys in _DISC)` even for an all-public struct, so the discriminator says nothing about the source unless the unit declares CodingKeys itself. The B section is the work map for Tidy's private surface.

**Settled practice trees after the tour — original (run 52865325893) → rebuilt (run 52906071777, f032d9f), both apps alive end to end:**
Archives/a8f3…zip → same; Installers/Figma-125.2.dmg → same; Travel/"Air India boarding pass 2026-11-12.pdf" → same;
Finance/"Amazon Web Services invoice $43.12 2026-10-02.pdf" + "… 2.pdf" → same, name for name; Finance/"Blue Bottle
Coffee receipt $9.75 2026-10-18.jpg" → same; Documents/"Quarterly report Q3 2026.pdf" → same; Documents/"Residential
Lease Agreement 2026-03-01.pdf" → Documents/"Residential Lease Agreement 2026 2026-03-01.pdf" (TitleBlock.completed
adds the year); Documents/"Team sync notes 2026-10-14.txt" → Documents/"Team sync notes 2026 document 2026-10-14.txt"
(the same year plus NamePatterns' kind word); Screenshots/"Payment failed screenshot 2026-10-21.png" →
Screenshots/"Checkout screenshot 2026-10-21.png" (PictureTitle.forRules keeps the window title where the original
keeps the message). Eight of the ten files land where the original puts them under the original's names; the
practice folder's own "Screenshot 2026-12-31" stray folder is gone. How it got here: the rebuilt's own
`rebuilt-sort.log` (TidyCore/SortLog.swift) showed every content-read file leaving `build` as "other to -";
the binary's classifier settled the causes — pictures are not a fixed kind (fixedCategory 0x10037d1c4), one
settling word settles a kind, a plain-document flag answers (.document, .certain) (judge 0x10037eee4),
NameQuality's word lists (0x100524528-0x1005249fc) make "invoice (4)" and "untitled" unclear names, and
BasicNamer.describe names a bill by sender and kind with the printed date and total (0x1003640ec-0x100364918).
The winter branch's snow ribbon (f0760fa) is in the December stills of 52870043497 onward.

**The demo stage (the 20 web-sampled files)**: the folder is now added for both apps (run 52896950177 onward —
the rebuilt through a HID-tap Go to Folder, the original through the panel row's open action), but a folder's
existing files are not arrivals, so both windows showed "Nothing waiting"; since 01e1b7d the drive drops the
files in after adding the folder. The ORIGINAL then files 14 of the 20 within seconds (run 52907853105:
Archives/Backup old.zip, Audio/Voice Memo (12).wav, Code/config.json, Documents/"Dummy PDF file
2026-12-31.pdf", "Quarterly report 2026-03-12.docx", "Saved page 2026-12-31.html", "Sort the downloads folder
2026-12-31.md", "Hex Description Hex Description 2026-12-31.txt", budget.xlsx, Images/Pets & animals/"Photo of
dinosaur.heic", Screenshots/"Screenshot of illustrations 2026-12-30.png", Video/Nature/"Video of grass
2026-12-30.mp4", and clip_0001.avi left in place beside document.pdf, document (2).pdf, download (3).jpg,
IMG_0001.jpg, DSC04321.jpg and export.csv). The REBUILT's watcher reports the folder's change and its
two-second quiet-period task never reaches the arrival look (the sort log ends on the "changed File Florist
Demo" line in 52912626984 and 52917959733; the arrival guards' access tag was corrected in 4cee7ac, which was
not the cause) — the rebuilt's demo sort is the open item, with the task's start and wake now logged (911d163). The island, the bloom and the landing animation were compared frame by frame in continued
27–29; the stage stills of 52896877475 measure rms 12.8–29.1 / 0.96–12.6 % changed against the original's
(the permissions page the widest), the main window 14.5 / 3.1 %.

See [REMAINING.md](REMAINING.md) — the prioritized, complete work map (CI blockers,
the 62-member Section A list, the per-unit string gaps, the 370 stub-suspect and
391 missing functions, the UI stages, and the named open structural items from
SESSIONS.md).
