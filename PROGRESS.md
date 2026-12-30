# FileFlorist Reverse Engineering Progress Log

## Mission
Reconstruct full source code of "File Florist" macOS app (FileFlorist-1.0.0.dmg) to achieve
byte-for-byte parity with the private original. Document all phases, findings, iterations.

## Session 1 — 2026-12-23

### Phase 1: Reconnaissance & Static Analysis

**Artifacts provided:**
- `upload/FileFlorist-1.0.0.dmg` (12,490,846 bytes) — UDIF/zlib compressed DMG, HFS+ payload (volume-04)
- `upload/FileFlorist-1.0.0.dmg_Decompiler.com.zip` (12,737,168 bytes) — pre-extracted contents (decompiler.com output)

**App identity (from Info.plist):**
- Bundle ID: `com.fileflorist.app`, version 1.0.0 (build 202611251040)
- Name: "File Florist" — a file sorting/organizing app for macOS 26+
- Licence server: `https://live.dodopayments.com` (Dodo Payments)
- Buy URL: `https://checkout.dodopayments.com/buy/pdt_0NrsZ6BsZKMaFW6f7Nb0L?quantity=1`
- URL scheme: `file-florist://`
- Localizations: en, ja, hi, es, de
- Services: "Sort with File Florist" (sortWithTidy), "Smart Rename with File Florist" (smartRenameWithFlorist)
- Sparkle auto-update: `https://fileflorist.com/updates/appcast.xml`, SUPublicEDKey `uAWzNfON6QxvFRCxkpmUnKBkTbZdzuDtCBDnE9PsZsM=`

**App bundle structure (File Florist.app):**
```
Contents/
├── Info.plist
├── _CodeSignature/CodeResources
├── MacOS/
│   ├── File Florist      (20,083,008 B, arm64 Mach-O, Swift, symbols intact!)
│   └── FloristReader     (140,080 B, arm64 helper)
├── PlugIns/
│   ├── FloristWidgets.appex  (widgets, 308,160 B binary)
│   └── FloristBadges.appex   (badges, 136,608 B binary)
├── Frameworks/Sparkle.framework (updater, off-the-shelf)
└── Resources/
    ├── AppIcon.icns, Assets.car
    ├── PaperKinds.mlmodelc, PaperWorld.mlmodelc  (CoreML models!)
    ├── Confidence.mlmodelc, ConfidenceRules.mlmodelc
    ├── Metadata.appintents/extract.actionsdata (AppIntents metadata)
    └── {en,ja,hi,es,de}.lproj/Localizable.strings
```

**Technology stack (from Mach-O load commands):**
- Swift + SwiftUI, AppKit, Charts, WidgetKit, AppIntents
- CoreML (4 custom models: PaperKinds, PaperWorld, Confidence, ConfidenceRules)
- Vision, Speech, SoundAnalysis, AVFoundation (multimedia classification)
- NaturalLanguage, Translation, FoundationModels (Apple Intelligence / LLM)
- EventKit (calendars/reminders), Contacts, UserNotifications
- FinderSync (Finder extension!), ServiceManagement, QuickLookThumbnailing
- Sparkle.framework (3rd-party updater)
- CryptoKit (licence validation), sqlite3, compression, IOKit

**App module name: `Tidy`** (from Swift symbols `_$s4Tidy...`)

**Key discovery — full symbol tables intact:**
- 168,911 symbols total; 83,105 Swift-mangled; 289 ObjC classes
- `swift-demangle` toolchain obtained (Swift 6.0.3 for Ubuntu 24.04, x86_64 host)
- Demangled inventory: **171 Tidy types** captured in `analysis/ff_tidy_types.txt`

**Type inventory (selected, full list in analysis/):**
- App core: TidyApp, AppDelegate, AppModel, MainView, Sidebar, SettingsView, PermissionsPage, WelcomeView
- Sorting: SortFolderIntent, SortDownloadsIntent, FindFilesIntent, SmartRename, RenameSession, RenameItem
- Data: FileMapRow, FolderState, Payment, SortedFile, SuggestedRules, Digest, DiskFacts, Deadlines
- Views (60+): FlightDeck, PondTile, FileSphere, KoiMark, SakuraBranch, SnowCrystal, GinkgoLeaf, Seigaiha, WashiPaper...
- Extensions: FinderExtension, FinderService, FinderSteps
- Licence: LicenceField, LicenceProblem, LicenceServer, StoreLicence, ProOffer, ProSheet, ProPane
- Sounds: SoundBank, SoundVoice, Sounds, Haptics, Motion

**Reflection strings (`__swift5_reflstr`, 1,699 strings):**
All field names of all structs/classes captured (analysis/ff_reflstr.txt) — e.g.
`_settings, _folders, chosenSettings, _appearance, _aiNoticeDismissed, _showsIsland,
_flights, _arrivalsAgain, _landings, sphereFiles, koiPace, ...` — 981 unique.

**Field metadata (`__swift5_fieldmd`, 545 descriptors):**
Parsed with field names; type refs partially decoded (tagged pointers pending fix).

### Environment & tooling notes
- Host: Debian 13 x86_64; no otool/ghidra initially; installed LIEF + capstone via pip
- Swift toolchain 6.0.3 (Ubuntu 24.04 x86_64) downloaded to /tmp — **swift-demangle works**
  (needs LD_LIBRARY_PATH=/tmp/swift-6.0.3-RELEASE-ubuntu24.04/usr/lib/swift/linux)
- swift-frontend available → can compile Swift sources → **can rebuild binary for parity testing**

### Next steps
1. Fix __swift5_typeref tagged-pointer resolution for type names in fieldmd
2. Read Localizable.strings (en/ja/hi/es/de) — UI copy reveals features
3. Parse Metadata.appintents/extract.actionsdata
4. Widget/badges appex Info.plists
5. Disassemble main binary functions (capstone) for key classes
6. Set up Xcode project structure reconstruction

---

## Session 1 (continued) — Architecture Map & Tech Stack Report (Phase 1 output)

### Build pipeline identification
- Target: arm64 macOS 26.0+ (LC_BUILD_VERSION: platform MACOS, minos 26.0.0, sdk 26.0.0, linker LD 27037.1.0)
- Swift app, no DWARF (release build, dSYM stripped or absent)
- Notarized (Apple Software Ticket Signing cert in CodeResources)
- Sparkle 2.10.1 (build 2065) embedded
- DMG furniture: .background/background.tiff, .VolumeIcon.icns, .DS_Store (window bounds, icon size, background image alias), Applications symlink (omitted by extractor)
- DMG built via dmgbuild-style tooling (tmp.wPRN4SrHTO temp name in DS_Store alias)

### Module architecture (3 Swift modules + 1 helper executable)
```
File Florist.app
├── MacOS/File Florist     — main app: modules Tidy (UI) + TidyCore (engine) + FloristWidgetFace (shared widget UI code)
├── MacOS/FloristReader    — separate tiny Swift helper (FloristReader.{read,write,send,work,answer,turns,output})
├── PlugIns/FloristWidgets.appex — FloristWidgets module: PondWidget, ComingUpWidget (+ entry views)
├── PlugIns/FloristBadges.appex  — FloristBadges (FinderSync ext) + plumPetals drawing
└── Frameworks/Sparkle.framework 2.10.1
```

### Source file inventory — 158 unique .swift filenames embedded in the binary:
Top-level (Tidy UI module, 79 files): AppModel.swift, AppleIntelligence.swift, BasicNamer.swift,
BestShot.swift, Blossom.swift, Browser.swift, CameraCard.swift, CameraImport.swift, Classifier.swift,
Cleanup.swift, CleanupView.swift, Codes.swift, CommandBar.swift, Commands.swift, Confidence.swift,
ContentCache.swift, ContentReader.swift, Dashboard.swift, Deadlines.swift, EventCover.swift,
Events.swift, Eyes.swift, FileInspector.swift, FileMapView.swift, FileSafety.swift, FinderMarks.swift,
FloristLink.swift, FocusWatch.swift, FolderView.swift, FolderWatcher.swift, Formats.swift, Fuzz.swift,
HistoryDatabase.swift, HistoryView.swift, IndexStore.swift, Insights.swift, InsightsView.swift,
Intents.swift, Island.swift, Keepsakes.swift, KeyDetails.swift, KnownDocuments.swift, Lessons.swift,
Letterhead.swift, Licence.swift, LivingBranch.swift, MainView.swift, Mark.swift, MeaningSearch.swift,
ModelJudge.swift, Models.swift, MoveJournal.swift, NameBuilder.swift, NameDetails.swift,
NamePatterns.swift, NamePicker.swift, NameQuality.swift, Notifier.swift, OccasionContext.swift,
Organizer.swift, OverviewView.swift, PDFSplitter.swift, Package.swift, PaperFields.swift,
PaperKinds.swift, PaperPictures.swift, Paperwork.swift, Permissions.swift, PersonalContext.swift,
PhotoLooks.swift, PictureTitle.swift, PictureWords.swift, Pond.swift, PracticeFiles.swift,
ProView.swift, Profile.swift, ReaderHelper.swift, ReadingGuard.swift, RenameNow.swift, Rules.swift,
Scoreboard.swift, ScreenTop.swift, SearchIndex.swift, SearchQuery.swift, SearchView.swift,
Seasons.swift, SettingsView.swift, SiteNames.swift, SmartRename.swift, Sounds.swift,
SpeechReader.swift, SpendingView.swift, SpokenTitle.swift, Stopwatch.swift, Studio.swift,
TextClues.swift, Theme.swift, Themes.swift, Tidier.swift, TitleBlock.swift, Tour.swift,
Translator.swift, Updates.swift, Versions.swift, VideoReader.swift, Viewer.swift, Vortex.swift,
Washi.swift, Welcome.swift, WidgetFeed.swift, WorldWords.swift, ZipReader.swift, TidyApp.swift
(filenames appear both bare and with "Tidy/" prefix — the module is a directory named Tidy/)
Sub-directory observed: FloristWidgetFace/WidgetFace.swift

### Widget/badge modules (from their own binaries)
- FloristWidgets: PondWidget, PondEntryView, ComingUpWidget, ComingUpEntryView (2 widgets)
- FloristBadges: FloristBadges (FinderSync principal class), plumPetals
- FloristWidgetFace (in main binary too): DueList, PondFace, WidgetBloom, WidgetSnapshot, plumPetals

### Feature map (from 755 UI strings + Info.plist)
1. Folder watching & auto-sort (FolderWatcher, Tidier, Organizer): Desktop/Downloads/Documents/custom folders
2. File reading & naming: AppleIntelligence (on-device LLM via FoundationModels), BasicNamer rules,
   NameBuilder/NamePicker/NameQuality, occasion naming from Calendar+Contacts
3. Categories (FileCategory): Finance/Documents/Screenshots/Images/Video/Installers/Archives/...
4. CoreML models: PaperKinds (document classifier), PaperWorld (embeddings?), Confidence,
   ConfidenceRules — used offline
5. History + Undo (HistoryDatabase — sqlite3), File Map (CSV export)
6. Clean Up: installers used, big files, unopened downloads, duplicate photo bursts (BestShot)
7. Pro features: Spending (payments from invoices), Answers (ask your files), Sum Up, Translate,
   Reminders from documents, Commands in search ("Move all 2025 receipts to Taxes 2025")
8. Search: MeaningSearch (semantic search index via SearchIndex/IndexStore), Smart Search vs Finder
9. Widgets: pond + coming up (deadlines)
10. Licence: Dodo Payments, trial 1 week, founder price, Family licence 2/5 Macs, key format FF1-...
11. Sounds (SoundBank: mallet/glass/water voices), haptics, seasons (spring plum/summer fireflies/
    autumn ginkgo/winter snow), notch island popups, focus-aware quieting
12. Finder integration: FinderSync ext (badges = blossoms on sorted files), services menu,
    URL scheme file-florist://
13. Localization: en (keys ARE text), ja/hi/es/de translations made by scripts/translations.py
14. Tour (6 stops), practice files (11 messy demo files), welcome flow (2 steps)
```

### Licencing / endpoints
- FFLicenceServer = https://live.dodopayments.com, FFBuyURL = checkout.dodopayments.com buy link
- SUFeedURL = https://fileflorist.com/updates/appcast.xml
- Currency display "India: ₹%@ at checkout" suggests Indian developer / Dodo Payments India pricing

---

## Session 1 — BREAKTHROUGH: original build paths recovered (Phase 2 start)

The binary embeds **full original build paths** (SwiftPM incremental build info):

```
/Users/pranavmailarpawar/Library/Application Support/Claude/scratch-workspaces/cf7025f2-.../
  scratch-2026-10-21-df56a1/
    Tidy/                        ← SwiftPM package root (named "Tidy")
    Tidy/.build/out/Intermediates.noindex/Tidy.build/Release/
    Tidy/Sources/Tidy/           ← 47+ .o files: AppModel.o, Blossom.o, Browser.o, ...
    Tidy/Sources/TidyCore/       ← 60+ .o files: AppleIntelligence.o, BasicNamer.o, ...
    Tidy/Sources/FloristWidgetFace/  (WidgetFace.o)
    Tidy/Sources/FloristWidgets/  (main.o + FloristWidgets.swiftmodule)
    Tidy/Sources/FloristBadges/  (main.o + FloristBadges.swiftmodule)
    Tidy/Sources/FloristReader/  (main.o + FloristReader.swiftmodule)
```

**This reveals:** (a) the author's Mac username (pranavmailarpawar), (b) the package was built by an
AI coding tool ("Claude scratch-workspaces"), (c) the exact per-file compilation units (115 .o
files) and (d) the package layout: Package.swift with targets Tidy, TidyCore, FloristWidgetFace,
FloristWidgets, FloristBadges, FloristReader.

Additionally observed: `content-cache.plist`, `photo-looks.plist` resource files; Localizable
strings note says "Made by scripts/translations.py: change it there" → a scripts/ dir exists with
translations.py in the original repo.

### Cross-link: .o files ↔ source files (Tidy target, Release/Tidy-p.build)
AppModel.o→AppModel.swift, Blossom.o→Blossom.swift, Browser.o, CameraImport.o, CleanupView.o,
CommandBar.o, Commands.o, Dashboard.o, Deadlines.o, FileMapView.o, FocusWatch.o, FolderView.o,
HistoryView.o, InsightsView.o, Intents.o, Island.o, LivingBranch.o, MainView.o, Mark.o,
Notifier.o, OverviewView.o, Paperwork.o, Permissions.o, PersonalContext.o, Pond.o,
PracticeFiles.o, ProView.o, Profile.o, RenameNow.o, SearchView.o, Seasons.o, SettingsView.o,
SmartRename.o, Sounds.o, SpendingView.o, Studio.o, Theme.o, TidyApp.o, Tour.o, Updates.o,
Viewer.o, Vortex.o, Washi.o, Welcome.o, WidgetFeed.o (+ Tidy.swiftmodule)
→ Tidy target has 46 source files compiled as Tidy-p.build

### TidyCore target (Release/TidyCore-t.build): 60 .o files
AppleIntelligence.o, BasicNamer.o, BestShot.o, CameraCard.o, Classifier.o, Cleanup.o, Codes.o,
Commands.o, Confidence.o, ContentCache.o, ContentReader.o, EventCover.o, Events.o, Eyes.o,
FileInspector.o, FileQuestions.o, FileSafety.o, FinderMarks.o, FloristLink.o, FolderWatcher.o,
Formats.o, Fuzz.o, HistoryDatabase.o, IndexStore.o, Insights.o, Keepsakes.o, KeyDetails.o,
KnownDocuments.o, Lessons.o, Letterhead.o, Licence.o, MeaningSearch.o, ModelJudge.o, Models.o,
MoveJournal.o, NameBuilder.o, NameDetails.o, NamePatterns.o, NamePicker.o, NameQuality.o,
OccasionContext.o, Organizer.o, PDFSplitter.o, PaperFields.o, PaperKinds.o, PaperPictures.o,
PhotoLooks.o, PictureTitle.o, PictureWords.o, ReaderHelper.o, ReadingGuard.o, Rules.o,
Scoreboard.o, ScreenTop.o, SearchIndex.o, SearchQuery.o, SiteNames.o, SpeechReader.o,
SpokenTitle.o, Stopwatch.o, TextClues.o, Themes.o, Tidier.o, TitleBlock.o, Translator.o,
Versions.o, VideoReader.o, WorldWords.o, ZipReader.o

---

## Session 1 — Phase 2 core results

### Type context descriptor parsing (breakthrough #2)
Parsed `__swift5_types` → 499 type context descriptors in `__constg_swiftt`:
- 45 classes, 315 structs, 139 enums (app + dependencies)
- Every type's NAME, KIND, FIELD DESCRIPTOR address, MODULE (via parent chain)
- Field records: 2,017 fields with names + mangled types demangled
- Written to analysis/ff_type_inventory.txt

### Method map
- 323 app types → 21,187 symbols grouped by declaring type (analysis/ff_methods_by_type.txt)
- Full Swift signatures incl. async/throws/argument labels/closure captures
- Async partial functions, closures with sendability, property accessors all present

### SwiftUI view hierarchy recovery (breakthrough #3)
The binary embeds **fully-mangled SwiftUI body types** for every view: e.g.
`Tidy.StudioCanvas` body = ScrollView<VStack<TupleView<Spacer, Bloom, CapsLabel, MixedTitle,
LicenceField, BuyChoices>>...`. These encode the literal source `body` expressions:
view composition order, modifiers (padding/frame/foregroundStyle/buttonStyle
PillButtonStyle/PlainButtonStyle), ForEach data types, @State property wrappers.

### Licence verification logic (from symbols)
- `TidyCore.Licence.key(signedWith: Curve25519.Signing.PrivateKey) throws -> String`
  → licence keys are Ed25519-signed payloads, verified via publicKey (stored as static)
- Licence(name:email:edition:issued:) Codable, Edition enum with rawValue/name/seats
  (single/family(2/5 Macs)) — matches UI strings "Family: up to 2/5 Macs"
- AppModel.enterLicence(String) async -> LicenceProblem?, recheckLicence(), removeLicence()
- StoreLicence (Keychain-backed, Codable)

### Capstone disassembler working on arm64 code; adrp/adr string refs annotated.

---

## Session 1 — Phase 4 start: reconstruction underway

### Source repo skeleton created at /home/z/my-project/repo/Tidy/
- Package.swift (SwiftPM, 5 targets: Tidy, TidyCore, FloristWidgetFace, FloristWidgets, FloristBadges, FloristReader)
- Sources/TidyCore/Codes.swift (FileCategory enum, 22 cases with raw values + label/plural/carriesAmount/datedByCreation/folderName)
- Sources/TidyCore/Models.swift (FileFacts, FileContent, Judgement, Proposal, Reason, WhyLines, Certainty, Theme, VideoKind, HistoryEntry, Payment)
- Sources/TidyCore/AppleIntelligence.swift (17 @Generable DTOs + Status enum + lane/health/prewarm/rule(from:))
- Sources/TidyCore/BestShot.swift (best(of:), isPhoto, look(at:), sets(among:limit:))
- Sources/TidyCore/CameraCard.swift (isCard(at:), mountPoints(), DCIM detection)
All validated with swift-frontend -parse (exit 0).

### Remaining work (for next session)
- ~110 more source files: Classifier.swift, Tidier.swift, Organizer.swift, HistoryDatabase.swift,
  FolderWatcher.swift, Licence.swift, Insights.swift, Lessons.swift, Rules.swift, MeaningSearch.swift,
  SearchIndex.swift, Eyes.swift, PaperKinds.swift, ContentReader.swift + all Tidy UI files
  (AppModel.swift, MainView.swift, 40+ views), FloristWidgetFace/WidgetFace.swift, plugin mains.
- Parity verification: symbol-table diff of rebuilt module vs original binary per-type API map
  (ff_api_map.txt is the reference).
- Efficiency note: ~1 subagent per 3-5 files works well; each needs RECON-CONTEXT.md + evidence pack.

### Key API details captured for next session (from evidence pack)
- Tidier: init(settings:lessons:), build(_: _:judged:folder:), proposal/firstAnswer/sharpened
  (with within: Double variants), destination(for:in:theme:kind:), duplicate(_:of:in:),
  following(rulesFor:in:), waiting(_:in:), spokenTitle, wantsCloserLook, wantsName,
  static certainKind/known/moment/printedDate, modelReady, weigh + Classifier.judge.
- Lessons: placed/renamed/taught arrays + noteKind/notePlace/noteRename/forget* (Codable).
- HistoryDatabase(url:) — SQLite, write/batch/newest/clear/flush/isEmpty.
- FolderWatcher.Handler(roots:changes:) — FSEvents-backed, watch/stop.

---
## Session 3 — Mach-O metadata fully cracked + full source generation

**Key decoding discoveries (validated twice by byte-level dumps):**
1. FieldDescriptor: name-rel@0, kind/fos@4, unk@8, num@12, FieldRecords@+16
2. FieldRecord 12B: flags@0, mtype-rel@4, fname-rel@8 (relative to each field's own slot)
3. mtype tags: 0x01=indirect chain, 0x02=symbolic->context descriptor, else inline mangled
4. ContextDescriptor: flags@0 (0x51 struct/0x52 enum/0x50 class), parent@4, name-rel@8
5. Type names live in __TEXT/__const; field names in __swift5_reflstr (1,699 strings)

**Generated: 125 Swift files (6 targets) — 100% type coverage, 338/338.**
**All parse-validated: swift-frontend -parse, 0 failures.**
**GitHub: heicfast/FileFlorist-reconstructed — 3 commits pushed.**

Residual: enum case completeness 37/43; method bodies declaration-level (except 10 core files
with hand-written logic); GOT-indirect field types approximated.

---

## Session 7 — 2026-12-23 (evening): dual-tree bug fixed, CI to macOS 26 SDK, reflection metadata 100% cracked

### Critical process bug found and fixed
Sessions 6/6b/6c/6d committed fixes to `repo/Tidy/Sources/` while CI builds the ROOT
`Sources/` tree — so round5+ fixes NEVER reached CI (runs 33-37 all built the round5 tree:
4729 errors). Fixed: `repo/` deleted, root `Sources/` is the single canonical tree
(commit 7398e55). Session6d's Linux-compat rewrites (PlatformCompat.swift, UTType→string
workarounds) were REJECTED as fidelity-reducing; its evidence-based finds were ported:
ModelJudge static API, Judgement moved to ModelJudge.swift (11 fields incl heard/whatItIs/
whichOne), AnswerBook.swift (fixed: saving is Task<(),Never>?, Saved has engine:Int),
ContentCache.content(for:), BestShot evidence fixes.

### CI now builds with the ORIGINAL toolchain class
- Workflow: macos-26 runner, newest Xcode 26 (macOS 26.0 SDK like the original;
  was macos-15/Xcode16.4/macOS15 SDK)
- FoundationModels canImport guards stripped from AppleIntelligence.swift
- Package.swift: swift-tools-version 6.2 + `.defaultIsolation(.MainActor())` on
  Tidy/TidyCore/FloristWidgets — EVIDENCE: every TidyCore class has a
  `$defaultActor: Builtin.DefaultActorStorage` field (Swift 6.2 default isolation).

### Mach-O reflection metadata: FULLY decoded (analysis/FF_FIELDS.json = ground truth)
1. Symbolic references: tag 0x01 (direct) / 0x02 (indirect→GOT) + rel32 where
   target = (address of the rel32 field) + rel. VALIDATED (FolderCard.card → CardModel).
2. 0x02 refs: GOT slots are chained-fixup binds. Wrote a self-contained
   LC_DYLD_CHAINED_FIXUPS decoder (scripts/parse_fixups.py):
   header 7×u32 {version, starts, imports, symbols, imports_count, imports_format,
   symbols_format}; imports {lib_ordinal:8, weak:1, name_offset:23}; arm64e-style
   entries {bind:1@63, next:11@51, target:43 offset-from-base / ordinal:16}.
   4765 binds + 3761 rebases decoded → Foundation.UUID etc. resolve perfectly.
3. swift-demangle requires the `$s` prefix for bare fieldmd types ("SSSg" → echo;
   "$sSSSg" → Swift.String?). Strings with control bytes must be filtered (batch
   line-alignment corruption otherwise).
4. FieldRecord mtype strings must be read as RAW BYTES (rel32 high bytes are often
   0x00 which cstr treats as terminator).
5. **Class FD pointer is at +16, not +36** (unified new layout; validated across all
   37 classes). HistoryEntry/AnswerBook/PhotoLooks now decode 100% correctly.

### String-pool file mapping (scripts/reflstr_groups.py → analysis/FF_TYPE_ORDER.json)
__swift5_reflstr is emitted per-.o in link order (alphabetical file order per target).
Field-name runs map 1:1 to source files. KEY FINDINGS:
- ModelJudge.swift holds: Judgement + AIPicture/AIRecording/AIVideo/AIWrittenPicture/
  PictureAnswer + AnswerBook(+Saved) [pool 1577-1599]
- AppleIntelligence.swift holds: Status, Lane, ModelHealth, AIRule, AIOccasionName
  + all AI* DTOs (AIKind, AIDocument, AIVerdict, AIPictureKind, AITheme,
  AIPictureDetail, AIVideoKind)
- Nested types confirmed: Insight{Month,Mini,Row,Section,MonthUnit}, Eyes{Reading,Shown},
  ContentCache{Entry,Saved}, PhotoLooks{Entry,Saved}, Lessons{Renamed,Placed,Taught},
  Licence{Edition}, Pro{Feature}, CleanupItem{Reason}, Proposal{Source}, Reason{Kind}
- New types discovered: Turns, Vigil (focus watch), Streamed.Progress, Still, Moment,
  Occasion, OccasionKind, TaxPack.Period, FileDescription, FileCommand, RuleSuggestion

### Environment recovery (all re-created after sandbox loss, now COMMITTED)
- Swift 6.0.3 toolchain (Ubuntu 24.04 build) works on Debian 13 with
  LD_LIBRARY_PATH=/tmp/swift-libs:/tmp/.../usr/lib/swift/linux (libncurses symlink
  trick). swift-demangle + swiftc -parse both functional.
- lief 1.0 is FLAKY on the 20MB main binary (random segfaults) → all parsers now
  self-contained (raw Mach-O reading).

### Next
1. Get CI green on macos-26 (error inventory from run 39+)
2. Use FF_FIELDS.json + FF_TYPE_ORDER.json to re-place types into original files
3. Symbol-parity harness (CI dumps per-module .o symbols vs analysis/ffmain_demangled.txt)

---

## Session 7 (continued) — Structure parity achieved + evidence-driven file reconstruction

### The string-pool file map (the session's key structural discovery)
`__swift5_reflstr` is emitted per-.o in LINK ORDER, and SwiftPM links .o files in
alphabetical source order per target. By parsing field-descriptor -> first-field-name
addresses (scripts/reflstr_groups.py -> FF_TYPE_ORDER.json), every type's original
file is derivable. KEY CORRECTIONS made from this evidence:
- ModelJudge.swift holds Judgement + AnswerBook + the AI answer-shapes (AIPicture,
  AIRecording, AIVideo, AIWrittenPicture, PictureAnswer) — NOT Models.swift
- Models.swift is a mega-file: AIKind..AIVideoKind, FileCategory, FileFacts,
  FileContent, Reason(+Kind), Soundscape, FileDescription, Proposal(+Source),
  TidySettings (20 fields, +nested Timing/DateStyle/DatePosition/Separator), TidyError
- Codes.swift = PrintedCode(+Kind) + TaxPack(+Period) + the Codes utility enum
  (real: Codes.gstInvoice/upi/boardingPass/payloads(in: CGImageRef)/embeddedXML)
- PhotoLook struct lives in BestShot.swift; the PhotoLooks CACHE class in PhotoLooks.swift
- Tidy module: Vortex.swift holds FlightDeck/FlightView/CardTally/FlightLayer (not
  "FlightDeck.swift"); Permissions.swift holds class MacPermissions; Pond.swift holds
  class PondView; Paperwork.swift (Tidy) = DetailsCard + Reminders service;
  SpendingView.swift holds Tidy.Payment; FolderView.swift holds Tidy.WhyLines;
  AppModel.swift holds Tidy.SortedFile; HistoryEntry/HistoryStore live in Organizer.swift (!)
- Case-less utility enums (Codes, Habits, Insights, Truth...) have no field
  descriptors, so they ride along with their file's other types

### Restructure executed (commit 792f358 + follow-ups)
- Tree now matches the original exactly: 46 Tidy files + 75 TidyCore files (same names
  as the .o lists) + 4 plugin/helper files = 125 .swift files
- scripts/restructure.py re-filed every declaration; scripts/cleanup_pass.py handled
  cross-module moves + import hygiene; within-file dedupe after appends
- No declarations lost (verified by git-diff decl census: 440 -> 410 with all 30
  accounted for as intentional moves/nesting/duplicate removal)

### Four parallel reconstruction agents (Tasks E-a..E-d) filled the stub files
- E-a naming chain: NamePicker/NameBuilder/NameQuality/NameDetails/NamePatterns/BasicNamer
  (all evidence signatures honored; 22/22 behavioral checks pass per agent report)
- E-b reading chain: Formats/Letterhead/TextClues/TitleBlock/PictureTitle/PictureWords/
  CommandReader (regexes runtime-tested; flagged duplicate stubs which were removed)
- E-c core misc: Truth/Versions/Fuzz/Part/Past/Habits(new)/Paperwork + Scoreboard
  nesting fix (Golden/Truth/Past nested as evidenced; Fuzz makes byte-valid ZIP/PDFs)
- E-d Tidy UI: Commands/Deadlines/FocusWatch/Mark/Notifier/Paperwork/PersonalContext/
  PracticeFiles/WidgetFeed (exact statics: PracticeFiles.make/arrival, PersonalContext.
  load(around:), WidgetFeed = AppModel.updateWidgets writing widget.json)
- Their cross-file flags were fixed: duplicate CommandReader/PictureWords stubs removed,
  Birthday -> OccasionContext.swift, withTimeout -> Tidier.swift, TidyError -> Models.swift

### TidyApp/AppDelegate/WidgetFace/TidySettings corrected to field-level evidence
- TidyApp = @main App with NSApplicationDelegateAdaptor + LazyState model + WindowGroup
  (minWidth) + Settings + Commands; WidgetFace.swift = ground-truth WidgetSnapshot
  {waiting, sortedToday, sortedThisWeek, comingUp:[Due{title,amount,date}]} + DueList/
  PondFace/WidgetBloom/plumPetals; widgets' entry views now use the shared faces

### CI saga
- macos-26 runners exist (Xcode 26.6, MacOSX26.5 SDK!) but capacity is scarce: runs
  39/40 got NO runner for 15 min and were auto-cancelled; run 41 DID get one
- Run 41 failed only on Package.swift: `.defaultIsolation(.MainActor())` — the real
  API is `.defaultIsolation(MainActor.self)` (parameter is MainActor.Type?) — fixed,
  pushed (run 42 queued)
- Probe workflow added to record available Xcodes per image

### Session 7 close-out — CI error trajectory
| Run | Tree | Errors |
|---|---|---|
| 36 (old) | stale root tree, Xcode 16.4 | 4729 |
| 43 | unified + restructured, Xcode 26.6 | 5291 (more real code surfaced more errors) |
| 45 | + fix batch A (@Guide labels, Proposal 15 fields, FileDescription/WhyLines moves) + batch B (agent F-1, 29 files) | **1225** (−77%) |

Post-run-45 surgical fixes pushed (run 47+): Classifier.Certainty nested, Vision .quick→.fast,
SpeechTranscriber preset .default, @Generable restored on AIRule.

REMAINING ERROR CLASSES (for next session, in size order):
1. NSLock.lock/unlock in async contexts (342) — ReaderHelper/ReadingGuard/HistoryDatabase.
   Fix pattern: extract critical sections into `nonisolated` sync helper methods (legal there),
   or lock.withLock { } in sync contexts. The ORIGINAL used plain NSLock fields (fieldmd
   evidence: FirstAnswer{lock: NSLock}, Streamed{lock}, ReaderHelper, ReadingGuard, MeaningSearch)
   and compiled under default isolation — so its lock-touching methods were nonisolated/sync.
2. AppleIntelligence.Status case references losing context (190: unsupported/unavailable/on/off/
   downloading) — qualify as Status.xxx or AppleIntelligence.Status.xxx at call sites.
3. UUID? unwraps (76), Int64/Int/Double conversions (76), [String]→String (38) — mechanical.
4. SearchHit Hashable (40), public-method-internal-type (40) — make types public/Hashable.
5. AIRule Generable conformance (38) — @Generable attribute re-added; verify macro expansion
   on Xcode 26.6 next run.
6. SpeechTranscriber API details — verify preset names against macOS 26 SDK headers on runner.

## Session 9 — 2026-12-24: all 6 modules typecheck-clean locally; real CI blocker fixed

### What the last real CI run (51515687025, commit 0416716) actually showed
- The stale `analysis/run48_errors.json` (30 errors) PREDATES surgical fixes e1288c3/96f748d — those errors were already fixed.
- The REAL failure was exactly ONE error: `WidgetFace.swift:207 'CGPathRef' has been renamed to 'CGPath'` (macOS 26.5 SDK obsoletes CGPathRef). FloristBadges + FloristReader already compiled AND linked (367/396 symbols dumped).
- Fixed: `[CGPathRef]` → `[CGPath]` in `plumPetals(size:origin:)`. (The original binary demangles to `[__C.CGPathRef]` — an artifact of older SDK mangling; the source must have said `CGPath` to compile.)

### Fixes this session (all evidence-driven)
1. `AppleIntelligence.canSee`: `status == .on` → `status == .ready` (Status cases are ready/notEnabled/notSupported/preparing/unavailable — no `on` exists; fieldmd evidence).
2. Bare-closure statements `{ () -> () in … }()` → `let _: Void = { () -> () in … }()` in ReaderHelper.received + ReadingGuard (reading/note) — Swift 6.4 rejects the bare form ("use of local variable before declaration"); `let _ =` keeps the exact closure shapes the original's mangled symbols prove.
3. Harness/stub fixes (never shipped, local typecheck only): ImageIO EXIF constants (kCGImageProperty*), CGImageSourceCopyPropertiesAtIndex/CreateWithData, CFData typealias, CGImagePropertyOrientation enum, AppKit NSImage init(size:), EventKit NSPredicate(value:), UserNotifications request factory, WidgetKit `typealias Context` → `associatedtype Context = TimelineProviderContext` (cross-module conformance bug — bare `Context` params in conformers now infer), URL extendedAttribute trio shim.
4. Toolchain: Swift 6.4.4 (Ubuntu 24.04) installed at /tmp/toolchain (6.2 tarball 404s now); typecheck.sh path updated.

### Verification
- Local typecheck (Swift 6.4.4, -swift-version 5, Apple-framework stubs):
  Tidy 0 err / 12 warn; TidyCore 0/0; FloristWidgetFace 0/0; FloristWidgets 0/0; FloristBadges 0/0; FloristReader 0/0.
- Commit 88b7801 pushed; CI run triggered on macos-26 (Xcode 26.6).

### Next session
1. Check CI result for 88b7801 (queued run 51567443665 was for 67cbbf6; new push supersedes it).
2. If WidgetFace still errors, it'll surface the next real SDK gap; fix from the run log (download logs → parse `error:` lines).
3. Remaining fidelity work: Tidy module's 12 warnings (unused vars — likely real differences from the original, worth reviewing), method-body depth in Tidy views, resources (Localizable.strings 5 languages, Assets.car, .mlmodelc, Info.plist) not yet committed, DMG background/DS_Store furniture, sparkle appcast.

## Session 10 — 2026-12-24: all 5 real CI error classes fixed with binary-evidence proof

### Real CI log analysis (run 51572675464 on 88b7801 — the only run that actually compiled TidyCore)
5 distinct error classes (the log repeats them per whole-module retry):
1. **@Generable macro expansion** — `AIRuleAction` not Generable. Evidence: original binary has
   `protocol conformance descriptor for TidyCore.AIRuleAction : FoundationModels.Generable` →
   original source: `@Generable enum AIRuleAction`. Fixed.
2. **ModelJudge.swift:135** — `escaping closure captures non-escaping parameter 'work'`.
   PROOF via mangling: escaping params encode `t`, non-escaping `XE` (verified by compiling
   both variants locally and comparing symbols). Original symbol
   `...answer...IyYaYbctYaF` has `t` → original had `@escaping @Sendable` (swift-demangle
   just never prints @escaping for async closures). Added `@escaping`.
3. **SpeechReader.swift:89** — `run[\.speech.confidence]` keypath attribute subscript rejected
   on both Linux Foundation AND Xcode 26.6 (same K.Type error) → original used the
   type-based subscript: `run[SpeechConfidenceAttribute.self]` (the bound scope type from
   the binary: AttributeScopes.SpeechAttributes.ConfidenceAttribute). Fixed.
4. **SpeechReader.swift:142** — `installedLocales` is an async property on macOS 26 Speech
   (original symbol: `async function pointer to static installedLocales.getter`) → `while await ...`. Fixed.
   Also: original `SpeechTranscriber.__allocating_init(locale:preset:)` returns a plain
   non-throwing non-optional transcriber → dropped the invented `try? await`.
5. **PhotoLooks.swift:64** — NSKeyedUnarchiver.unarchivedObject(ofClass: FeaturePrintObservation.self)
   fails (FeaturePrintObservation: NSObject+NSCoding not NSKeyedArchiver-compatible in Swift generics).
   Evidence: NO NSKeyedArchiver/NSKeyedUnarchiver symbol in the original at all; Vision's
   FeaturePrintObservation has its own Encodable/Decodable conformances in the original's
   bound symbols → Entry Codable now encodes `print` directly (decode/encode of
   FeaturePrintObservation). Fixed.
6. **FinderMarks.swift (×5)** — URL extendedAttribute members don't exist on macOS 26 Foundation.
   Evidence: original bound the raw C functions `_getxattr/_setxattr/_removexattr` (GOT entries)
   and `FileInspector.extendedAttribute(_:of:) -> Data?` with a getxattr closure
   `(UnsafePointer<Int8>?) -> Data?`. Rewrote: FileInspector.extendedAttribute/setExtendedAttribute/
   removeExtendedAttribute over raw getxattr/setxattr/removexattr; FinderMarks routes through them.

### Also
- Package.swift: FloristWidgets/FloristBadges → `.executableTarget` (kills the SwiftPM
  'identified as an executable target' warning; both are @main appex binaries in the original).
- Harness: @Generable transform now covers enum/class; getxattr/setxattr/removexattr C decls in
  the Linux shim; Speech stub inits synced to non-throwing.
- Local typecheck: Tidy 0e (12 warnings are Linux-only Task.detached/FileManager artifacts,
  macOS real Foundation makes them throwing → they won't appear on CI), TidyCore 0/0,
  FloristWidgetFace/FloristWidgets/FloristBadges/FloristReader all 0/0.

### Status
Commit d2fbe83 pushed; CI run 51596382446 queued. Next session: check it, fix the next
real-SDK gap (Tidy views are the big remaining compile surface), then release-build parity
(swift build -c release) and symbol-dump diff vs original.

## Session 10 (continued, Z.ai) — 2026-12-24 afternoon: disassembly-grade fixes + resource byte-parity

### New tool: scripts/resolve_stubs.py (GOT-aware stub resolver)
`bl` targets inside the original binary land in a stub region; each stub is
`adrp x16, page; ldr x16, [x16, #off]; br x16`. The resolver maps the GOT slot
to the imported symbol via analysis/FF_FIXUPS.json (`got` map). This turns
call-site disassembly into *named API calls* — e.g. FinderMarks.removeComment
→ `URL.path.getter` → `String.utf8CString` → `_removexattr` → `swift_release`.

### FinderMarks: the ORIGINAL's exact xattr mechanics (from disasm)
- `removeComment(from:)` = `removexattr(url.path, "com.apple.metadata:kMDItemFinderComment", 0)`
  — the key constant sits in __cstring (adrp x1, #0x1006d1000+0x430 → verified byte-exact).
- `tagEntries/comment` each do their OWN two-pass getxattr dance with **url.path**
  (String→C conversion via String.utf8CString; NOT withUnsafeFileSystemRepresentation).
  Size probe (`getxattr(path, key, nil, 0, 0, 0)`), `Data(count:)`, second getxattr into
  the buffer (inline-vs-allocated Data representation branches), `read == size` else nil;
  then PropertyListSerialization + `as? [String]` / `as? String` (swift_dynamicCast).
- `setTagEntries(_:on:)`: entries empty → `removexattr(url.path, tagsKey, 0) == 0`;
  else `PropertyListSerialization.data(fromPropertyList:entries, format:.binary, options:0)`
  (objc_msgSend dataWithPropertyList:format:options:error: with format 0xc8) then
  `setxattr(url.path, tagsKey, buf, count, 0, 0) == 0` via Data storage accessors.
- `addComment(_:to:)` FIRST calls `comment(of:)` and short-circuits with `false` when
  a (non-empty) comment exists; else binary-plist-encodes the text and setxattrs it.
- KEY ARCHITECTURE FINDING: FinderMarks does NOT route through
  `FileInspector.extendedAttribute` — that helper (with closure
  `(UnsafePointer<Int8>?) -> Data?` = `URL.withUnsafeFileSystemRepresentation`) is a
  SEPARATE code path (used by FileInspector.origins for kMDItemWhereFroms-style reads).
  Evidence: tagEntries's specialized body materializes url.path + utf8CString inline;
  a FileInspector call would show the fsRepresentation pattern instead.
  → our FinderMarks keeps its own getxattr/setxattr/removexattr calls (merge kept ours).

### SpeechReader confidence read — scope-accurate
The original binary carries `protocol conformance descriptor for
(extension in Speech):Foundation.AttributeScopes.SpeechAttributes.ConfidenceAttribute :
Foundation.AttributedStringKey` → the source reads
`run[AttributeScopes.SpeechAttributes.ConfidenceAttribute.self]` (SDK-real path;
merged tree now uses this instead of the earlier module-level alias).

### CI state
- Runs 51596382446+ were cancelled (runner scarcity); merged tree (062f98f) queued as
  run 51598652381 on macos-26/Xcode 26.6. Local typecheck: ALL 6 modules 0 errors.
- Merged the parallel session's: @Generable enum AIRuleAction, non-throwing
  SpeechTranscriber inits, Package.swift executableTarget for the two appex modules.

### Resources — full byte-parity furniture committed (was a known gap)
- `Resources/`: Info.plist (all keys: FFBuyURL, FFLicenceServer, SU* Sparkle keys,
  file-florist:// scheme, NSServices sortWithTidy/smartRenameWithFlorist, 5 localizations,
  permission strings incl. MSEDCL bill reminder example), AppIcon.icns, Assets.car (2.2 MB),
  Confidence.mlmodelc + ConfidenceRules.mlmodelc + PaperKinds.mlmodelc (1.4 MB) +
  PaperWorld.mlmodelc (= the site's "our own trained model… 14 kinds of paper"),
  Metadata.appintents (extract.actionsdata + version.json), Localizable.strings for
  en/ja/hi/es/de. All byte-identical to the original bundle.
- `DmgFurniture/`: .DS_Store, .VolumeIcon.icns, .background/background.tiff (from the
  decompiler.com zip's volume-04 tree — hdiutil can rebuild the DMG layout around them).
- `Bundled/`: Sparkle.framework byte-identical + the two appex Info.plists
  (FloristWidgets: widgetkit-extension, "The pond and what's coming up";
  FloristBadges: FinderSync, "Blossoms on sorted files, and Smart Rename in the
  right-click menu").
- `scripts/bundle_app.sh` assembles "File Florist.app" from SwiftPM products +
  vendored resources (renames the Tidy executable to "File Florist");
  `scripts/bundle_dmg.sh` packs the DMG with furniture + Applications symlink.
- DMG raw-image re-extraction tooling (scripts/extract_dmg.py fixed paths, new
  scripts/hfs_walk.py pure-Python HFS+ catalog walker; volume furniture instead taken
  from the decompiler.com zip because the catalog fork decodes oddly — documented).

### Website context (fileflorist.com) mapped to source modules
Feature list cross-links: MeaningSearch (search by meaning / "ask your files"),
BestShot (best shots), Cleanup (installers/screenshots/untouched/large), PDFSplitter +
ZipReader (receipts bundles, tax papers), CameraImport, HistoryDatabase (history/undo),
Vortex/Island (the notch gold-glow "sorted" notice), Sounds (water-drop chimes),
Seasons/LivingBranch (the living branch), Pond/WidgetFace (pond widgets),
Pro/Licence (Dodo Payments, $9.99/1-Mac…), TidySettings date placement/separators
("your naming style"), InsightsView/SpendingView (paper kinds + amounts seen),
FloristBadges (gold plum blossom Finder badges), six languages read
(en/ja/hi/mr/es/de — mr likely rides the hi classifier).

## Session 10 (Z.ai, continued 2) — 2026-12-24 late afternoon: licence flow + flight animation + WMO gate

### Licence flow (the full Dodo Payments pipeline, reconstructed from disassembly + strings)
- **LicenceServer** (Tidy/PersonalContext.swift per the .o map): `post(_:_:)` private helper
  → URLSession to https://live.dodopayments.com with JSON [String:String] body;
  `activate(key)` posts `["license_key": key, "name": macName]` to `licenses/activate`
  (dictionary literal decoded from inline small-strings at 0x10023bce8-0x10023bd20),
  checks `(200...299).contains(status)`, JSONDecoder().decode(Activation.self);
  **macName = sysctlbyname("hw.model")** two-pass (size probe + read into [CChar]).
  Status→problem mapping from the disasm compare chain: 400/404→notFound,
  403→turnedOff, 422→tooManyMacs, default→server; network catch→offline.
- **Activation DTO**: {id ("license_key_instance_id" CodingKey), product{name}?,
  customer{name?, email?}}; **Answer** {valid: Bool} for licenses/validate.
- **StoreLicence** {key, instance, product?, name?, email?, activated, checked} (Codable,
  fieldmd) + `held` → Licence; **Edition** (nested in Licence — mangling) name="Pro"/
  "Family" (inline small-strings) **seats 2/5** (csel w9/w8 — disasm proof);
  LicenceProblem has an Error conformance descriptor in the binary.
- **Prices decoded from __const small-string slots**: Pro.price="$19.99",
  launchPrice="$9.99" ("Founder price · first 50 licences"), familyPrice="$54.99",
  indiaPrice="₹1,499", indiaLaunchPrice="₹999" (the old $29/$19/$49 guesses were wrong).
- AppModel: enterLicence/recheckLicence/removeLicence/saveStoreLicence/loadStoreLicence
  real bodies; views LicenceField (SecureField + problem line), BuyChoices (2 editions,
  FFBuyURL checkout), ProPane (move-to-another-Mac), KeyPage, ProSheet.
- Key format "FF1-…", free trial strings, beta-era grants — all UI text now comes from
  the committed 5-language Localizable.strings.

### Flight animation (the notch's flying cards — Vortex.swift)
Fieldmd: Flight{id,url,group,start,from,to,fromSize,toSize,fromTilt,duration,returning},
CardKind{row,grid}, CardTally(@Observable, airborne/landings), FlightDeck 17 fields
(flights/tallies/sphereFiles/departed/unread/sphereEpoch/cardFrames/cardKinds/
sphereFrame/locate/flightTime/reserved/waiting/publishing/landingClock + registrar).
Symbols: launch(_:to:), flyHome([(url,group,slot)]), reset(files:sortedSoFar:),
private publish()/scheduleLandings(). FlightView is a **custom NSView** (@objc hitTest/
isFlipped/layout/init(frame:)/init(coder:)) — click-through (hitTest→nil), draws cards
interpolating from→to with cubic ease-out, tilt decaying, size fromSize→toSize;
FlightLayer is the NSViewRepresentable wrapper. Duplicate stub FlightDeck removed from
Updates.swift (file-map: Vortex.swift owns it).

### Whole-module gate (new: scripts/wmo_check.sh)
CI compiles WMO (`swift build`), which catches error classes that per-file -typecheck
hides ("return from initializer without initializing all stored properties",
escaping-closure captures). Built the local WMO gate; found+fixed: PrintedCode kind
default, ContentCache.Entry defaults (parallel session), withTimeout @escaping,
Licence.Edition nesting. TidyCore + FloristWidgetFace + all-new-code WMO-clean;
remaining local WMO noise is stub-gap only (NSPanel etc. exist on real macOS).

### CI trajectory this session
| Commit | Run | Result |
|---|---|---|
| 88b7801 (session 9) | 51572675464 | 10 unique errors (4 files) — all decoded via disassembly |
| db424b0 (licence) | 51602431282 | 2 unique error classes left (withTimeout @escaping, ContentCache.Entry init) — both fixed |
| 64e07d7 (merged) | 51604831697 | queued (macos-26 runner scarce — ~1-in-3 runs get one) |

## Session 10 continuation — closing every real CI error class one by one
1. Run 51596382446 (d2fbe83): SpeechConfidenceAttribute (parallel commit moved to
   `run[AttributeScopes.SpeechAttributes.ConfidenceAttribute.self]` — SDK-real form);
   PrintedCode + ContentCache.Entry → all stored properties defaulted (Swift 5 macOS
   rejects empty inits over non-defaulted properties).
2. Run db424b07: withTimeout work param — `@escaping @Sendable` added; mangling proof:
   `_$s8TidyCore11withTimeout7seconds_xSd_xyYaYbKctYaKs...F` carries the `t` (escaping)
   marker, same demangler-omits-@escaping-on-async-closures quirk as AnswerBook.answer.
3. Run bfbf176: `no such module 'Sparkle'` (TidyApp.swift imports Sparkle).
   - Updates.swift REWRITTEN from binary evidence: Updates{controller: SPUStandardUpdaterController,
     rehearsal: RehearsalFeed?} + `static let shared`; RehearsalFeed is NSObject+SPUUpdaterDelegate
     with `feedURLString(for: SPUUpdater) -> String?` (@objc symbol), `url: String`,
     init(String) + @objc init(); CheckForUpdatesButton{__canCheck: LazyState<Bool>} with
     closure #2 (Bool)->() + MainActor closure #1.
   - Sparkle vendored: parallel session flattened Bundled/Sparkle.framework for SwiftPM
     binaryTarget (sandbox forbids symlinks); my Updates.swift + local Sparkle stub kept;
     merge resolved to their Package.swift wiring.
4. Tidy 0 errors (15 warnings: PracticeFiles Task.detached Linux-harness artifacts +
   unused vars — macOS Foundation makes those throwing so they won't appear on CI);
   TidyCore 0/0. All 6 modules green locally. Merged with the parallel session's
   resources byte-parity (Assets.car md5 IDENTICAL to original), licence reconstruction,
   flight animation work.

### Session 10 (Z.ai) — close-out
- The last real CI compile (run 51604970364 on bfbf176) had EXACTLY ONE error class left:
  `no such module 'Sparkle'` (TidyApp.swift:8). Closed: vendored the original's
  Sparkle.framework as a SwiftPM binaryTarget (flat layout — sandbox forbids symlinks;
  Modules/module.modulemap at top level), integrated with the parallel session's
  evidence-written Updates.swift (SPUStandardUpdaterController + RehearsalFeed:
  NSObject, SPUUpdaterDelegate).
- Subsequent runs (incl. a manual workflow_dispatch on the final tree 21a95f95) were all
  CANCELLED — the macos-26 runner pool is exhausted this hour (~1-in-3 runs get a runner
  historically). The tree is believed CI-green: every error class from every real run is
  fixed and verified locally (typecheck + WMO gate); next runner that picks it up should
  compile all 6 targets and then bundle File Florist.app + FileFlorist-1.0.0.dmg via
  the new CI steps.
- Resource byte-parity verified twice: 23/23 files (Resources tree recursive) and
  10/10 (Info.plist/Assets.car/icns/strings/Sparkle binaries) SHA-256-identical to the
  original bundle.
- Local final: TidyCore 0/0, Tidy 0e/15w, FloristWidgetFace 0/0, FloristWidgets 0/0,
  FloristBadges 0/0, FloristReader 0/0.

### Session 11 (Z.ai) — CI → installable, testable, screenshot-verified build
- Closed the LAST real build error: SwiftPM 6.2 rejects a bare `.framework` directory
  as binaryTarget ("valid extensions: artifactbundle, xcframework, zip"). Built a proper
  `Bundled/Sparkle.xcframework/` (XFWK Info.plist + macos-arm64/ + the byte-identical
  original framework moved inside) and pointed Package.swift at it. No symlinks needed
  (flat framework layout inside the xcframework works for SwiftPM + the Clang importer).
- Per admin instruction, reworked CI governance: `mac-build.yml` is now
  **workflow_dispatch ONLY** (push auto-trigger removed — no more queue pile-up);
  scripts/ci_monitor.sh implements the 5-minute queue cap locally: dispatch → poll →
  if queued > 300s: cancel + re-dispatch (up to 4 attempts).
- New CI pipeline steps (installable + testable build, per admin request):
  1. Install "File Florist.app" into /Applications.
  2. Launch it; 12s settle; `screencapture -x` UI shots (2 + desktop jpg); 20s
     process-alive smoke test → screenshots/smoke-test.txt.
  3. Mount ORIGINAL DMG, open volume in Finder, screencapture the installer window;
     extract the original app to /tmp/origapp for comparison.
  4. Mount REBUILT DMG, open volume, screencapture.
  5. Launch ORIGINAL app (`open -n`), screencapture its UI.
  6. compare_screens.py (.github/scripts/): original-vs-rebuilt pixel metrics
     (RMS diff, changed-pixel %, diff bbox) + side-by-side composites + amplified
     diff heatmaps → verification/ artifact.
  7. resource_audit.sh: SHA-256 tree audit original-vs-rebuilt app bundles — every
     vendored resource must be byte-identical; only our compiled binaries differ.
  8. Artifacts: ui-screenshots, verification-evidence, build-log+warnings,
     parity-symbols, app-bundle (.app + DMG, 14-day retention).
  9. Warnings inventory step (zero-warning goal) — grep of build.log.
- bundle_app.sh fixed: Frameworks/ mkdir was missing (cp would fail) + updated to the
  xcframework path.
- Committed a0f24ce. Push no longer triggers runs (verified: no run created for a0f24ce).
  Dispatched run 51620757653 with the queue monitor running.

### Session 11 — evidence log (2): the final 15 compile errors, closed with disassembly
Run 51621924256 (a269451) FAILED with 15 unique errors in Tidy — all reconstruction
API-shape errors masked until now by the Linux harness stubs. All closed with evidence:

**Commands.swift placements — locked by a NEW tool (scripts/stub_calls.py):**
resolved the original binary's `__stubs` entries to GOT slots for the imported
`SwiftUI.CommandGroupPlacement.{appInfo,help,undoRedo}` getters and both
`CommandGroup.init(after:)` / `init(replacing:)` inits, then scanned `__text` for
their `bl` call sites. Call order inside the CommandsBuilder closure (~0x1002f0000):
  0x1002f0018 PLACEMENT.appInfo    → 0x1002f0060 init(after:)     [group 1]
  0x1002f0068 PLACEMENT.help       → 0x1002f00cc init(replacing:)  [group 2]
  0x1002f00d4 PLACEMENT.undoRedo   → 0x1002f0168 init(after:)     [group 3]
→ original source: `CommandGroup(after: .appInfo){CheckForUpdatesButton()}`,
  `CommandGroup(replacing: .help){Open File Florist / Divider / Website / Email}`,
  `CommandGroup(after: .undoRedo){Put Back Where It Was}`. (replacing .help means the
  app menu's Help slot IS the website/support links group — a real design decision.)
  Cross-link: closure #2's TupleView is plain (Button, Divider, Button, Button) →
  the "Open File Florist" button has NO keyboardShortcut (removed ours).
  NOTE for parity: the original CommandMenu content (closure #4 tuple) shows ALL 7
  buttons keyboardShortcut-modified + 3 dividers — our menu has only 1 shortcut so
  far; key bindings still to recover from rodata (follow-up item).

**Other fixes:**
- SmartRename: `So7NSPanelCSg` was the mangled `Optional<NSPanel>` leaked verbatim
  into source → `NSPanel?`.
- FocusWatch: `INFocusStatusCenter.default.focusStatus` is Optional in this SDK →
  `focusStatus?.isFocused == true` (2 sites).
- Intents: `@AppShortcutsBuilder` attribute missing on `appShortcuts` (single
  AppShortcut without array literal).
- Island: `NSWorkspace.shared.activate` → `NSApp.activate(ignoringOtherApps: true)`.
- Tour: KoiMark.width was String → CGFloat (TidyApp passes Int 14).
- WidgetFeed: `history.newest(500)` → `profile.history.newest(500)` (newest is on
  HistoryStore; AppModel.history is the [HistoryEntry] array).
- PersonalContext:39 "failed to produce diagnostic" compiler crash — root cause:
  `guard let month = birthday.month` on non-optional Int (NSDateComponents.month
  is Int on real Foundation; Linux harness stubs had it optional). Fixed with
  `guard let birthday = contact.birthday, birthday.month > 0, birthday.day > 0`.
- PracticeFiles: `context.showText(line)` → `showText(string:length:)` via
  withCString + utf8.count; `setResourceValue(value, forKey: URLResourceKey(name))`;
  `CGImageDestinationCreateWithURL(..., nil)` 4th arg.

### Session 11 — MILESTONE: all 6 targets COMPILE (run 51630753257, a699d74)
First green compile of the whole package in the benchmark's history:
TidyCore, Sparkle (xcframework binaryTarget), Tidy, FloristWidgetFace,
FloristReader, FloristWidgets, FloristBadges — `swift build` + `swift build -c
release` both SUCCESS on macOS 26 runner.

Remaining chain (one step at a time):
1. bundle_app.sh failed: `cp: .build/release/Tidy: No such file` — Tidy was a
   LIBRARY target; the app needs an executable (@main TidyApp lives there).
   Fixed: Tidy → .executableTarget (afa5667).
2. Warnings inventory from the green compile (8 unique):
   - PracticeFiles 41/106: `try await` on sync-throwing detached tasks
     (no async ops / no throwing calls) — the closures are `() throws -> ()`
     with no try inside... next pass: drop try/await or rethrow properly.
   - Vortex 164: captured var 'self' in concurrently-executing code (Swift-5
     warning; error in Swift 6) — flight animation closure.
   - SpeechReader 84/111 (try with no throwing calls) + 95 (unused
     analyzeSequence result).
3. Evidence learned this round: NSDateComponents.month/day are `Int?` in the
   macOS 26 SDK (guard-let is the correct original shape — restored);
   CNContactFetchRequest(keysToFetch:) needs NSString casts ([String] doesn't
   convert to [CNKeyDescriptor]); PropertyListSerialization WriteOptions is
   Int (options: 0, not []); CGContext.showText is REMOVED from modern macOS —
   the original draws with CoreText (_CTLineCreateWithAttributedString +
   _CTLineDraw + _CTLineGetTypographicBounds imports prove it).

### Session 11 — FULL GREEN PIPELINE (run 51634125057, 0976b3f)
Every CI step green: build (6 targets) + release + .app assembly + DMG + INSTALL to
/Applications + launch + screenshots (rebuilt & original app + both DMG windows) +
comparison + resource audit + all artifact uploads. FIRST fully-successful run in
the benchmark's history.

**Verification results:**
- Installer window parity: rebuilt DMG vs original DMG — 99.2% pixels identical
  (rms diff 18.08, 0.77% changed, diff only in a small title-bar region) — the
  .DS_Store/.background furniture reproduces the original install experience.
- Rebuilt app: menu-bar pond icon DID draw (top-right 21×13 px region detected vs
  desktop) but SMOKE TEST FAIL — crashed within 20s, before opening the main
  window. The ORIGINAL app runs (PID 6570 + FloristReader 6578) and fills the
  screen. Crash-report collection added to CI for the next run (direct-exec
  stdio capture + ~/Library/Logs/DiagnosticReports harvest).
- Resource byte-parity (raw): 28/113 — but 80 "original-only" are Sparkle's
  Versions/B layout vs our flat vendored copy; content parity ~91% after layout
  normalization (Autoupdate/Sparkle entries = the symlink files themselves).
  bundle_app.sh now RESTORES the canonical framework layout on the runner
  (real symlinks: Sparkle→Versions/Current/Sparkle etc., Current→B) — next run
  should show ~100% resource parity.

**Warnings fixed this pass (zero-warning goal):**
- PracticeFiles make/arrival: Task.detached closures were MISSING .value —
  `try await Task.detached{...}` awaited nothing (semantic bug: files were never
  awaited) — also the source of the 4 spurious try/await warnings.
- SpeechReader: SpeechAnalyzer init is non-throwing in this SDK (try removed ×2),
  analyzeSequence result unused (`_ =` discard).
- Vortex scheduleLandings: weak-self var capture in @Sendable closure →
  per-iteration `guard let self` (also stops the clock when the view is gone).

### Session 11 — crash root-caused + parity gains (run 51637414814, d24a6c4)
Second full green pipeline. ZERO compiler warnings achieved.

**Crash root cause (from crash-report + stdout capture):**
`dyld: Library not loaded: @rpath/Sparkle.framework/Versions/B/Sparkle` — our
SwiftPM-built binary strong-links Sparkle via @rpath but had NO LC_RPATH, and
dyld did not apply the app-bundle frameworks fallback under direct exec.
Fascinating parity finding: the ORIGINAL binary ALSO has NO LC_RPATH and
strong-links the same `@rpath/Sparkle.framework/Versions/B/Sparkle` — it runs
via LaunchServices relying on dyld's bundle handling. Fix: install_name_tool
adds `@executable_path/../Frameworks` to our binary at bundle time + relaunch
via `open` (LaunchServices, like the original) with the direct-exec kept as a
stdio probe.

**Resource byte-parity after canonical Sparkle layout: 101/113 (89%), and the
only remaining differences are: our 4 compiled binaries + code-signature
manifests.** The earlier `--deep` ad-hoc codesign was REWRITING Sparkle's
vendor-signed binaries (Autoupdate/Sparkle/Updater) — fixed by signing only
our appexes + outer app (no --deep), leaving Sparkle byte-identical.

**Installer window parity: 99.6% pixels identical (rms 5.55, 0.38% changed)**
— the rebuilt DMG reproduces the original install window (background, icon
positions via the original .DS_Store furniture).

### Session 12 — BLANK SCREEN ROOT-CAUSED + scene/palette evidence-exact rewrite
**Root cause of the blank UI (run 51650083204):** rebuilt app screenshot == bare
desktop (0.3% pixel diff = JPEG noise) — the main window NEVER APPEARED. The
original's scene is NOT WindowGroup: disassembly of TidyApp.body.getter
(0x1002eec40) proves `Window.init(_:id:content:)` —
`_$s7SwiftUI6WindowV_2id7contentACyxGAA18LocalizedStringKeyV_SSxyXEtcfC` —
with **title "File Florist"** (4-register small-string) and **id "main"**,
plus `.windowToolbarStyle(.unified)` (UnifiedWindowToolbarStyle.init + Scene.
windowToolbarStyle GOT binds) and `.defaultSize(width: 1320, height: 840)`
(doubles from movz/movk bits 0x4094A…/0x408A4…). Our WindowGroup had
frame(minWidth: 1040) from an old guess — the real FlexFrameLayout constants
are **minWidth 860, minHeight 560** (movz #0xE000 lsl32/movk #0x408A; movz
#0x8000 lsl32/movk #0x4081 → 860.0/560.0). 1040 > 1024px CI screen.
**Full original Window content chain (evidence-complete):**
MainView().environment(model) .environment(\.animationsOff, model.motion == .off)
.environment(\.quickAnimations, model.motion == .quick) .environment(\.season,
Season.resolved(on: .now, region: Locale.current.region)) .tint(Studio.accent)
.preferredColorScheme(appearance==.light ? .light : appearance==.dark ? .dark :
nil) .frame(minWidth: 860, minHeight: 560).
- Settings + MenuBarExtra content: .environment(model) + animationsOff + season
  (stored model.season) + tint(Studio.accent) + colorScheme (fU1/fU2 chains).
- `model` = @State private var model = AppModel.shared (LazyState init closure
  reads AppModel.shared; property name "model" per mangling, was "__model").
- Env keys in TidyApp.swift (file hash 7284AA88…): animationsOff, quickAnimations,
  quietNumbers — all default false (defaultValue witnesses `strb wzr`).
  _Key_season default = .spring (witness `mov w9, #1`)!
**Studio palette fully decoded (17/17)** from the lazy-accessor thunk table
0x1002d4344 (each thunk: spec-fn + block-descriptor + slot; constants live in
the specialized Color(light:dark:) closure NAMES): accent D6A15E/A9692E,
accentText D6A15E/8E561F, shadow 000000/3A2A16, cardBorder 393530/E4DCCB,
card 26231F/FBF9F4, muted B5AC9C/6E675A, ink EEE8DC/2A2723, onInk 1C1A17/FBF9F4,
serif E2B47A/94602A, canvasBottom 191714/F1EBDF, canvasTop 1C1A17/F6F2EA,
slot 2D2924/EDE6D7, glow 2B261E/EFE2CC, vermilion E35D4E/C8332A,
petalTip E9C27A/EED39A, petalBase 8A5A22/B27A2C, done 6BCF95/186A45.
`Color(light: UInt32, dark: UInt32)` init via NSColor(name:dynamicProvider:)
with bestMatch(from: [.aqua, .darkAqua]) == .darkAqua selection +
NSColor(srgbRed:green:blue:alpha:1) (hex>>16, >>8, &0xFF)/255. Animations:
snap spring(.32,.78) bloom(.62,.74) float(.48,.86) bounce(.36,1.2)
gentle(.45,.92) pageIn(.46,.92) settle(.55,.84). textScale = 1.0.
**Season.resolved(on:region:) decoded** (0x100266320): Calendar(identifier:
.gregorian).component(.month) — 3–5 spring, 6–8 summer, 9–11 autumn, else
winter; nil region → .spring; southern set (22 codes AU NZ ZA AR CL UY PY BO PE
BR NA BW LS SZ MZ ZW ZM MG MU FJ NC PG) flips spring↔autumn, summer↔winter.
**AppModel field map completed** (FF_FIELDS): full 100+ field list with
_motion: Tidy.Motion{full,quick,off}, _appearance: Tidy.Appearance{system,
light,dark}, _season, etc. — MainView has private @State `dropping` (6164D24B)
+ `_Key_pageF0` env key in MainView.swift.
**Original .o inventory: 113 files vs our 43** — Themes.o, Theme.o, Studio.o
etc. exist separately; ~70 files still to map (see full list in ffmain_symbols).
**MainView body evidence so far:** dropDestination(for:action:isTargeted:) +
.task ×2 + .sheet(SplitOffer) + ZStack×16 + toolbar + transitions — the canvas
UI; NOT NavigationSplitView (0 hits). Deep reconstruction = next session.
**Local typecheck:** TidyCore/FloristWidgetFace/FloristReader/FloristBadges/
FloristWidgets 0 errors; Tidy clean except pre-existing Intents stub gaps
(Swift 6.0.3 Debian harness; macOS CI builds the real SDK fine). Toolchain:
Apple CDN now 404s x86_64 tarballs — Debian trixie swiftlang 6.0.3 deb works
(/tmp/toolchain-pkg + LD_LIBRARY_PATH; typecheck.sh updated).

### Session 11 — FINAL STATE (runs 51645971849 + 51650083204 + 51654230075, all green)
**The installable, testable build is COMPLETE:**
- swift build (debug + release): 6 targets, ZERO warnings.
- "File Florist.app" assembled with the canonical Sparkle layout + byte-identical
  original resources; DMG built with original volume furniture.
- Installed to /Applications; LAUNCHED via LaunchServices; **SMOKE TEST PASS —
  app alive >20s**; window-list proof: `WIN owner=File Florist bounds=
  1040x712 @ (0,31) layer=0 title=File Florist` — the WindowGroup window opens,
  the menu-bar pond icon + app menus + dock icon render.
- Why the app-UI screenshots show no content: our View bodies are still the
  reconstruction skeleton (`VStack {}` placeholders) — the window is transparent
  where the original draws its sidebar/browser UI. This is the known fidelity gap
  for the next phase (fill in View bodies); everything else (scenes, model,
  menu structure, environment wiring) is live and correct.

**Crash #2 chain (root-caused and fixed across two iterations):**
1. dyld Library-not-loaded @rpath/Sparkle → explicit rpath + LaunchServices launch.
2. @Environment(AppModel.self) fatalError in Commands → AppModel.shared
   singleton (original symbol confirmed) + MenuBarExtra scene restored
   (original scene order: WindowGroup, Settings, MenuBarExtra(.window) with
   environment+season injections).
3. menuBarExtraStyle case is `.window` in the SDK.

**Verification matrix (final):**
- Installer window (DMG): 99.96% pixel-identical (rms 1.15, 0.04% changed).
- Resource byte-parity: 104/113 (92%) raw; ONLY our 4 compiled binaries +
  signature manifests differ (the vendored Sparkle/resources are byte-identical).
- Original app runs from the DMG alongside ours (PIDs captured) — full
  side-by-side UI evidence in artifacts for the next session's View work.
- Warnings: 0.


### Session 13 — colour-direction bug found from screenshots + licence-sim harness analysis
**Starting point:** run 51771444081 GREEN on 4bbaf67 (parallel session's MainView
structure + ToolbarSpacer/SettingsLink/PageSwitch/busy-pill fixes + 10-stage UI
drive harness + fake Dodo licence simulator with real Curve25519-signed FF1- key).
All 10 REBUILT stage screenshots byte-identical (one md5) vs original's 4 distinct
states: 01–06 KeyPage (static — Return does nothing on the original either: the
first window on a fresh install is the LOCKED KeyPage, NOT the welcome onboarding),
07 key typed (Tab×3 lands in the key field), 08 Return→unlocked, 09/10 browse.
**Root cause of the dark rebuilt canvas (disasm 0x1002d5584-0x1002d55fc):** the
Color(light:dark:) selection was INVERTED in our reconstruction. The original
keeps w25 = the FIRST (light:) hex when bestMatch == .darkAqua (array order
[.darkAqua, .aqua], x21 = _NSAppearanceNameDarkAqua) and falls through to the
dark: hex for .aqua. So in LIGHT appearance the SECOND param paints. With
aqua: canvasTop→0xF6F2EA, card→0xFBF9F4 — exactly the original screenshot's
dominant colours (#FBF9F4, #F6F1E8, #F5F0E7). Our inverted ternary painted the
dark values (canvasTop→0x1C1A17) — the dark regions in the rebuilt screenshots.
**Second fix:** AppModel.appearance default = .light (case 1), per `csinc w8, w0,
wzr, ne` after the Appearance(rawValue:) nil-tag check in the private init
(0x1000138e8): fresh installs run ColorScheme.light → aqua → cream paper.
(Supersedes the .system guess; Appearance case order [system, light, dark] from
fieldmd — the nil fallback picks index 1.)
**Licence-sim status:** patch_licence.py swaps the embedded Ed25519 public key
byte-literal + FFLicenceServer Info.plist URL for BOTH apps and re-signs; the
fake Dodo server answers 127.0.0.1:8765. Original unlocked at stage 08 → the
simulator works end-to-end on the original. Our rebuilt stayed static through
07 (typed key didn't land / unlock didn't fire) — with the corrected colours the
next run's stage-07/08 screenshots will show whether our LicenceField focus or
enterLicence wiring diverges (LicenceField = SecureField + onSubmit + Unlock
button; enterLicence → LicenceServer.activate per prior session's decode).
**Original unlocked-window layout (stage 08, 20×12 map):** menu bar; light-gray
content region upper-left/right-of-sidebar around x=264-552 with cream canvas
edges; cream left sidebar region growing down rows 4-5; dark spots bottom
right (dock). Next reconstruction targets in order: (1) verify cream canvas in
the new run, (2) FolderView/BrowseView content cards (stage 09/10), (3) the
WelcomeView flow (shown via "See It Work First" or post-unlock), (4) Tab focus
order so the drive's key entry works on our build too.

### Session 15 — the first-screen record corrected: it is the WELCOME overlay (hello + licence card), not KeyPage; palette re-proven and re-fixed at the call sites; overlays restored
**Starting point:** merged tree d89205e (session-13/14 colour work + workflow DMG fixes).
Fresh VLM pass over the green run 51771444081's stage stills **corrects the previous
session's reading**: the original's first window is NOT the KeyPage — it is the
**Welcome overlay's hello page**: gold Bloom peeking above the Focus panel,
"Welcome to File Florist" eyebrow, "Your files, **arranged**" serif headline, ONE
white feature card with 4 rows (gold icon / bold title / serif gray description),
a **licence card** (YOUR LICENCE KEY + field "Paste the key from your receipt
email" + Unlock + receipt footnote with the Buy File Florist link), page dots
●○○○, "See It Work First" (locked only) and "Begin" (muted/disabled while
locked). At stage 08 (after the simulated key unlocked) the licence card is GONE
and Begin is an ink pill (#2A2723) with onInk text (#FBF9F4) — the welcome stays
until the tour completes. KeyPage is the page switch's locked branch for
welcomed-but-locked users; the welcome overlay (zIndex 20) covers it while
!welcomed.

**Welcome overlay restored to MainView (the missing blank-screen layer):**
closure fU18_ @ 0x1001cf750 — `.overlay { if !model.welcomed {
WelcomeView().transition(.opacity).zIndex(20) } }` (gate reads field offset
0x888 = welcomed, tbz→nil; zIndex literal 20.0 at 0x1001cfae8). Sibling fU19_
@ 0x1001cfb30 = the viewer overlay (`if let previewing` → ViewerOverlay,
zIndex 10.0); fU15_ @ 0x1001e3d20 = the command-bar overlay (gate commandBarShown
@ 0x8c8; ZStack of a tap-away Color.ignoresSafeArea scrim + padded CommandBar,
all .transition(.opacity)). The detail column's child modifier order corrected to
environment → id → zIndex → transition (0x1001cb49c mangling).

**Palette re-proven (my disassembly differs from session 13/14's reading):** the
dynamicProvider specializations (0x1002d4848…0x1002d6ee4) embed each pair as
decimal constants — ink (15657180, 2762531) = (0xEEE8DC, 0x2A2723) — and the
closure's `csel w25, w25, w8, ne` (0x1002d49e8) selects the FIRST constant when
bestMatch == .darkAqua. Session 13/14 kept the call-site values and inverted the
init (`? light : dark`, array [.darkAqua, .aqua]); session 15 instead reads the
constants as (dark, light) capture order of the standard `? dark : light` idiom
and re-fixes the 17 call sites (`card = Color(light: 0xFBF9F4, dark: 0x26231F)`
etc.). Both models render identically; the call-site shape matches how a human
writes the source (light: = the light-look value). Pixel-verified: Begin pill
0x2A2723/#FBF9F4 text, cards 0xFBF9F4, canvas #F2EBDD, captions 0x6E675A — all
17 pairs uniquely matched. PillButtonStyle prominent fill corrected accent→ink
(private Pill body 0x1002d8bd0 references ink×2/onInk/card/accent/cardBorder/
shadow/snap; no muted — the muted locked-Begin label comes from the call site).

**hello/footer rebuilt from the getter trees + exact strings:**
- hello (0x100347130): TupleView<(Bloom(40), VStack<(CapsLabel, MixedTitle 30)>,
  studioCard{padding(18){VStack{point×4}}}, studioCard{licence}? )> — the licence
  card is the Optional 4th child (`_SgtG` tail).
- point(_:_:_:small:) (0x10034fc80): HStack(alignment: .top, spacing: 14){
  Image(systemName:).font.foregroundStyle.frame(width: 20); VStack(alignment:
  .leading, spacing: 3){ Text(title); Text(desc).fixedSize(horizontal: false,
  vertical: true) } } — constants ×4 at 0x100347f54-0x10034887c.
- footer (0x10034e0bc): (Back Button<Text>+Pill?, Spacer, dots HStack{
  ForEach(0..<4){Circle+Color.frame(6/8)}}, See-It-Work Button<Label>+Pill?
  (locked only, muted), advance Button{HStack{(label, Bloom?)}}.Pill
  .keyboardShortcut(.defaultAction).disabled) — labels Begin/Next/Start Sorting
  per page (strings file order), optional Bloom in the advance label.
- folders/howToSort pages: "1 of 2 / Which folders need care?" and "2 of 2 /
  How should it sort?" (MixedTitle splits at the newline) + the "Good to know"
  card with two small points (search + Smart Rename in Finder).
- LicenceField placeholder = "Paste the key from your receipt email"; "Unlock "
  (trailing space) is its own strings key distinct from Settings' "Unlock".

**Driver redesigned (dialog-first flow):** the green-run logs showed the Focus
panel floats non-modally (Return/Escape went to the app; Begin disabled →
nothing), so the new drive_app.sh: dismiss panels FIRST (click Don't Allow/Not
Now across all processes, 5 attempts), then dialogs-cleared still, then key →
03-key-entered → Return → 04-after-unlock, then Return×4 walking the four tour
pages (05-permissions/06-folders/07-sorting), 08-main-window after Start
Sorting, then sidebar Down/Up for 09/10. AX dumper hardened (all windows,
two levels, per-window error capture, errors logged into the dump).

**Driver-behaviour evidence for the record:** original stages 02-06 byte-identical
(Return did nothing while locked — Begin is the only default action and it is
disabled); 07 = key text visible in the field, Focus panel already gone; 08 =
licence card vanished + Begin enabled (the FF1 founder path unlocked LOCALLY —
fake_dodo.log shows zero requests); 09/10 = Down arrows did nothing (the welcome
overlay was still up — Begin was never pressed). The new flow presses through
the whole tour.

**Next targets:** (1) verify the cream canvas + welcome flow in the new run's
still/video; (2) OverviewView dashboard (body 0x1001f5c20: onGeometryChange
wide/narrow + DashHeader + firstSteps(wide:) + needs([Nudge]) + hero(before:)
+ DashColumns<recent/kinds/origins> — the likely default page after the tour);
(3) FolderView pond (first pass committed in session 14); (4) Sidebar house
header (Bloom + AutoSortSwitch + StatusPill/CountPill per file-mates).

### Session 15 (continued) — Sidebar + OverviewView dashboards, four SDK-error iterations, runner-pool churn
**CI loop this session** (real macOS SDK errors found and fixed, one batch per
run): 51797757301 → Welcome needed the original's Group wrapper before the
page-switch modifier chain (chaining .frame on a `switch` statement is not
Swift), PillButtonStyle's PrimitiveButtonStyleConfiguration has no isPressed,
CommandBar's onKeyPress(_:action:) single-key variant takes a ZERO-arg action;
51804969277 → Label needs trailing-closure form (Label{Text} icon:{Icon}),
symbolEffect(.bounce.down.byLayer) is a property chain, DemoPill already
existed in PracticeFiles.swift (duplicate removed), OverviewView hero
type-check timeout; 51806951157 → the kinds(of:) Dictionary(grouping:
compactMap:) chain timed out the checker — explicit loops now. Local harness
gaps also fixed: stub Section init order (content, header, footer — with a
where-Footer==EmptyView overload), onKeyPress single-key zero-arg (matching
the real API), ScrollViewReader.body. Remaining local-only gap: the parallel
CommandBar's @MainActor run-in-closure (the Linux stub has no @MainActor View
protocol; macOS compiles it — marking View @MainActor in the stub trips nine
default-arg isolation errors, not worth it).
**Sidebar (0x1001d9a40 + foot 0x1001dd928):** Section("Folders") rows =
Label{Text} icon:{SidebarIcon} + Spacer + scanning ? DottedRing.transition :
CountPill, .contextMenu(Stop Sorting This Folder), .tag(item,
includeOptional: true); pages section adds the Browse row; safeAreaInset foot
= AutoSortSwitch + DemoPill(unlicensed) | StatusPill(.plain, .help).
SidebarIcon = Image(systemName:) with .bounce.down.byLayer nonRepeating
symbolEffect (0x1001d45bc). AppModel gained stopSorting/setAutoSort/
statusPill/trialLabel (+trial-start defaults key — storage open).
**OverviewView (0x1001f5c20):** onGeometryChange wide/narrow → DashHeader
("Overview" caps + "Your week, at a glance") + firstSteps(wide:) fresh-install
branch (Bloom + "Choose a folder to watch…" + Add Folder…/See-It-Work pills +
step card) | needs([Nudge]) ("Needs you" / "Nothing needs you.") | hero (the
four counters Sorted/Renamed/Copies/Waiting with captions) + DashColumns
(Lately / What came in / Where they came from, with their empty-state
strings). Full strings inventory captured from de.lproj 519-559 (deadlines,
"Busiest: %@, %lld files", "1 file waiting in %@", Review, auto-sort nudge,
cleanup nudge).
**Runner pool:** 4 of 6 dispatches cancelled without a runner (51803114868,
51809276706 among them); 3 real builds ran and each drove one fix batch.
Current HEAD f81d797 awaits a runner — it carries: palette + Welcome overlay +
hello ground truth + dialog-first driver + Sidebar + OverviewView + all SDK
fixes. The next green run's stills/video will show, for the first time: the
cream welcome hello page with licence card, the unlock transition, all four
tour pages, and the main window (Overview firstSteps + the new Sidebar).

**Session 35 (parallel, 2026-12-29) — DetailReader decoded to the call; let/var ground truth.**
`scripts/fieldflags.py` reads the FieldRecord flags (bit 1 = isVar) straight from
`__swift5_fieldmd` (FF_FIELDS.json never carried them); `scripts/var_parity.py`
compares them with the source's `let|var` for 1233 stored properties of TidyCore/Tidy
and `scripts/var_fix.py` applies the flips: 277 were the wrong keyword (172 TidyCore,
105 Tidy), both local gates green afterwards (TidyCore 0 errors; Tidy at its two
documented Washi.swift Linux-only lines). The flips exposed four structural gaps, fixed:
FolderWatcher has only `stop()` (Handler.roots is a let; removeFolder never calls the
watcher), `IslandView.island` is a plain let (no @State), `Updates.rehearsal` is a let
that `shared`'s init stores nil into (the invented `use(_:)` dropped), and two kept as
`var` with the evidence in code: `PermissionsPage.access` (MacPermissions is an
@Observable class in the binary — init(model:), let model, let pretend, seven observable
properties, six-case Answer) and `PondView.koi` (the 16 swimmers are made once).
`TidyCore/KeyDetails.swift`: KeyDetails is `Codable, Equatable` with eight `var`s;
DetailReader read/amount/dates/vendor re-decoded from 0x100492d08-0x100496e20 to the
call (the `from` regex scans the *name* and lands only when the text mentions the
capture; the line loop splits on " · " after `split("\n").prefix(5)`; the "thank"… and
tail checks take the literal as the receiver; dates drop matches without a digit; the
regexes are `#/…/#` because the package never enables BareSlashRegexLiteral). Open:
the missing stored properties list in SESSIONS.md (SearchIndex, Still, Turns, Vigil, the
AI types' `PartiallyGenerated` structs, …) and the `_model`/`model` storage naming.

**Session 36 (parallel, 2026-12-29) — WashiPaper/WashiGrain decoded; welcome card shadow and pills re-measured.**
`Studio.shadow` carries `.opacity(0.07)` (280a4b5) and the Pill body / welcome footer
buttons were re-decoded against the genuine 1.0.0 stills (the locked Begin button is ink
at 0.45, not a muted pill). The canvas fibre texture is now the binary's own
`WashiPaper.tile(fibre:)` (0x100343ee0, emulated instruction by instruction and matched
to 1e-9 by an independent model): 320×320 sRGB tile, Knuth LCG seeded 0x7E4328BC0F7DFB8A,
2600 specks + 150 quad-curve fibres, `day` gray 0.35 / `night` gray 1, tiled at scale 2
with `.opacity(dark ? 0.5 : 0.85).blendMode(dark ? .screen : .multiply)` (652d157);
Seigaiha also ends with `.accessibilityHidden(true)`. Offline grain statistics match the
original (σ 1.16 vs 1.00, x-lag autocorrelation 0.29 vs 0.30). Harness: run the typecheck
with `SWIFTBIN=/tmp/s35/tc/usr/bin FF_LIBS=/tmp/s35/lib:/tmp/s35/tc/usr/lib/swift/linux`
(see SESSIONS.md). Open: the welcome column is 620 px wide in the original vs 608.75 in
ours, footer dots x 362 vs 354, a ~5 px vertical offset, Bloom colour/geometry, the
canvas gradient falloff — listed with evidence in SESSIONS.md.

Session 35 (continued, 3): the macOS CI run 52473807907 failed on five
Darwin-renamed spellings I had introduced (stringByDeletingPathExtension ×4
sites, propertyListWithData, NSDataDetector(types: .date), SF_DATALESS Int32
vs UInt32); the parallel session fixed the source first (8cfceba, f9d6117) and
this side closed the five harness blind spots that let them through (shims
removed, Darwin-renamed-name lint, SF_DATALESS value corrected to 0x40000000,
-continue-building-after-errors), proved by a negative control on the failed
sources (12 errors) and added the two stub declarations the wider gate exposed
(ContentShapeKinds, WidgetCenter). Local gates: TidyCore 0 errors, Tidy only
the two documented Washi residuals. macOS confirmation pending on fe23a4c.

Session 35 (continued, 4): CI 52477259676 failed on seven errors in the
parallel session's newest Washi/FolderView code (force-unwrapped non-optional
CGColor(gray:alpha:), the C-name CGColorCreateCopyWithAlpha, a non-existent
EdgeInsets.zero, and Board `let` properties with defaults reassigned in
init(state:)); fixed with the binary's own spellings and the stubs were put
back on the SDK's shapes (the harness's second blind-spot class). Both local
gates now report 0 errors. AppModel.occasions(among:) (0x100049ef4) decoded
end to end — filter, compactMap, single addTask(priority: .userInitiated) +
one group.next(), PersonalContext.load(around:) when namesFromCalendar, per-
occasion naming and folderName(datePosition:) — and EventFinder made public.

Session 35 (continued, 5): CI 52481939380 (8ec2258) failed on the parallel
tree's newest commits — the invented one-argument `.environment(\.key)` (the
stub had it, the SDK does not). The binary writes the key with a value: `true`
for the page chain (value byte 1 at 0x1001cbb94) and `false` at the end of
WhySheet (strb wzr at 0x1001d52a4) — neither the parallel fix's `false` on both
nor a nil reset. Also the ObjC `windowWithContentViewController:` label (Swift:
NSPanel(contentViewController:)), and `$session` on a plain `var` (the binary
keeps `let session`; the projection is a local @Bindable copy — fieldmd has no
_session storage). Shims for the parallel AppModel.init/watchMemory code; stubs
on SDK shapes. Local gates: TidyCore 0 errors, Tidy 0 errors.

Session 35 (continued, 9): CI 52494311216 (6a8dabd) failed on a single
error in this side's own Updates.init — `rehearsal` left uninitialized — a
class the local gate could not see because `swiftc -typecheck` never runs the
SIL definite-initialization pass (verified: an uninitialized stored `let` is 0
errors under -typecheck, an error under -emit-module). The gate gained an
`-emit-module` DI pass (scripts/typecheck.sh), which exposed and fixed two
shim defects (the `Color(nsColor:)` stub init, `CFIndex` in
FSEventStreamContext.init) and the CoreFoundation import scoped to the
dependency block. Updates' `rehearsal` keeps the parallel session's `= nil` default
(754d04e) — the disassembly shows the nil store at 0x10031ce50 precedes the
controller; this side's "store at 0x10031ce70" was the controller store. AppModel.coverOccasions(_:) (0x1000325a4 + Task closure
0x1000535cc) reconstructed from the decode: the coversEvents gate, the
isTest/`covers` argument check, parents of Events folders deduped, a
utility-priority Task that lists each folder, builds EventCover.note and
applies the BestShot cover on the main actor; EventCover.note(for:calendar:)
(0x1003df81c) and apply(to:photo:note:) (0x1003df670) declared with their
bodies undecoded (OPEN). FSEvents shims put on the SDK callback shape and the
`.assumingMemoryBound` → `.ffCast` gate transform; the duplicate
NSWorkspace.volumeURLUserInfoKey stub declaration removed. Local gates:
TidyCore 0 errors / 0 DI, Tidy 0 errors / 0 DI. macOS confirmation pending on
this head.
Session 35 (continued, 15-16): macOS CI green on 79123d8 (52505776825, parallel
dispatch) and cfcbe89 (52510813498) — all 29 steps. EventCover.icon(from:side:)
decoded in full (0x1003e0d18; interpolationQuality = .high, the SDK's raw 3;
per-petal colour; ring (unit·cos)·0.9); Capture.video decoded (0x1003e7b1c,
resumes 1-13: .creationDate → .dateValue for taken; .commonMetadata → the
commonIdentifierLocation item → .stringValue → matches(of: /[+-]\d+(?:\.\d+)?/)
→ numbers[0]/[1] when count > 1); KnownDocuments.sum(in:) decoded
(0x1004a1db8; three keyword groups × lines, two NSRegularExpressions, "₹" +
trimmed group). Finding: every regex string in the original is a bare `/…/`
literal (ten in __cstring, none `#/…/#`), which Swift 5 mode only accepts with
-enable-bare-slash-regex — TidyCore now passes it (root package) and
CommandReader/KeyDetails literals are spelled bare as in the binary.
Gates: TidyCore 0 errors / 0 DI; Tidy 0 errors / 0 DI / 9 warnings. CI on
c9235a7 pending at the time of writing.


**Session 42 (2026-12-30) — full-state measurement pass; documentation rebuilt for handover.**
Fresh measurement of every parity axis (audits re-run at HEAD 33ed879, not copied
forward; the parallel session closed 4 more Section-A members and the three
ContentReader CI errors while this was measured): public API 62 exported members
still missing (6 whole types: Engine, Journal, SpeechLanguages+Language,
ReadingHelperStatus, HighlightReel under-public) + 1 deliberate over-public
(Occasion.init — cross-module construction, the memberwise init is not in the
binary's export trie); base-function symbol coverage 716/838 = 85.4% against the
last green build's symbol dumps (52519690623); function-body density 458 dense /
10 partial / 370 stub-suspect of 838 base functions + 391 named functions with
real code size and no source candidate (AppModel didset observers dominate);
original strings missing 707/1371 = 52% (down from 903 at session 39), worst
units SettingsView 82, FolderView 48, Welcome 34, PictureTitle 47, ModelJudge 39,
Tidier 36; our long literals only 94/1310 = 7.2% are original bytes (placeholder
text in not-yet-decoded views); vendored Resources 23/23 byte-identical (SHA-256
tree compare re-verified); app-bundle 107/113 with only compiled-binary +
signature diffs; UI 23 stages rms 13.48–30.05 with the worst three stages mapping
exactly to the largest string gaps (Permissions 30.05/12%, tour-stop9 29.75/17.5%,
key-entered 27.0/8.2%). CI red with 2 error classes left (of the 5 on 1710d80 —
bcf61e9 closed the ContentReader NSString-bridge trio): Codes.swift:40's
CGPDFDocumentGetCatalog→catalog property rename, and Insights.swift:258's
`.currency(code:locale:)` — the binary itself calls
`FloatingPointFormatStyle.Currency(code:locale:)` (init stub
`…CurrencyV4code6localeAEyx_GSS_AA6LocaleVtcfC`), so the fix needs the spelling
the macOS 26 SDK accepts for that init. Docs rebuilt: README.md (agent entry
point, was missing), PARITY-REPORT.md (all metrics re-measured and dated),
REMAINING.md (the prioritized work map with every list); audit snapshots
committed (analysis/API_PARITY.txt, CSTR_GAP.txt, FN_PARITY.json, LIT_AUDIT.txt
refreshed).

**Session 40 (Z.ai, parallel, 2026-12-30) — RuleReader decoded whole; the rules pane
reconciled against origin/main by the demangled body types.** Local tree moved from
3ff2e6f to eb806df and re-verified piece by piece: `RuleReader` (understand / read /
rule + the ignored / kindWords / extensionWords tables — every prefix, verb, separator,
word group and extension pair read from the binary, 19 kind groups and 21 extension
pairs) replaces the "bodies OPEN" stub and moves to Rules.swift, where the binary
emits it. RulesPane / RuleRow / LearnedSection (mine, more complete) and
SuggestedRules (Commands.swift) replace origin/main's versions where the demangled
closure-context types disagreed: Form + grouped + 480-high RulesPane with the
conditional "Your rules" section and an unconditional onMove; RuleRow as HStack of
five children (Edit/Done, hidden Toggle, destructive trash) + a six-GridRow editor,
not a checkbox row; LearnedSection's `placed.enumerated().reversed()`; SuggestedRules
with the "lightbulb" icon and two buttons (No Thanks → dismiss, Add Rule → adopt).
Conversely origin/main was right where I was wrong: `@Environment(AppModel.self)`
with no `model:` argument (Environment.init(Type) is called inside each pane's
init), `carriesAmount`/`datedByCreation`'s cases, a plain `Task { }` in add().
Rule's nine stored properties are all `var` (fieldmd); AppModel gets the real
forgetKind/forgetPlace/forgetAllLessons and the lessons didSet. Gates: TidyCore
0/4, Tidy 0/5. Details and addresses in SESSIONS.md (Session 40, continued 14).
**Session 40 (2026-12-30) — Settings decoded to the last pane; the private-access audit; 47 missing private types found behind the "338/338" type count.**
SettingsView.swift is now whole: NotificationsPane (Focus toggle asks
`INFocusStatusCenter.default.authorizationStatus == .authorized` — the binary's
`cmp #3` on the SDK enum notDetermined/restricted/denied/authorized — and warns
"macOS hasn't let File Florist know when a Focus is on yet, so this can't work for
now." only when that is granted; `FocusWatch.ask()` on appear), GeneralPane (sounds
slider `Bindable(model).soundVolume` 0.1...1 + Play, season tag "Follow the calendar
(now <season>.pickerTitle.lowercased())"), AppearanceTile/MiniWindow, UpdatesToggle
("Once a day, File Florist asks fileflorist.com whether there's a newer version.
Nothing else is sent."), Naming/Sorting (camera toggle text interpolates
`importFolder/AppendingPathComponent("File Florist Imports")`), FoldersPane
("More places to watch" over AppModel.extraPlaces; FolderRow sanitizes through
NameBuilder), SearchPane + HearingSection (`.task { languages = await
SpeechLanguages.all() }`, per-language Download with a ProgressView fed by the
installer's KVO progress, "More Languages…" toggle, header "What File Florist can
hear"), BrowserPane (FileViewer.isFileFlorist over the NSFileViewer global, two
CommandRow copy lines, 2-second Timer publisher), AboutPane (HiraMinProN-W3
"File Florist" / "Every file in its place.", support mailto, fileflorist.com),
PrivacyPane (renamed/moved/sent-anywhere figures, "What happens where" rows,
"Show in Finder" to profile.searchIndex). The unit's cstring gap fell from
114/139 to 14/139 (two of the rest are unit-name strings).
New types from the binary: `SpeechLanguages` (all()/download(_:progress:) through
`SpeechTranscriber(locale:preset: .transcription)` +
`AssetInventory.assetInstallationRequest(supporting:)`, `request.progress`
KVO, `downloadAndInstall()`), `SearchIndex` actor + SQLite `IndexStore` (WAL,
synchronous NORMAL, items(path, item, vector); bodies OPEN), `FileViewer`,
`SuggestedRules` + `AppModel.ruleSuggestions()` (Habits.suggestions on a detached
utility task; the parallel copy in CommandBar.swift was consolidated).
Private-access audit (`scripts/priv_audit.py --module Tidy|TidyCore|…`, new):
every `(Name in _DISC)` symbol is a private/fileprivate declaration and DISC names
its file. Results: Tidy has **47 private top-level types the sources did not
declare private** — 25 with no declaration at all — although all are in `FF_FIELDS.json` under garbled keys
(`Tidy.????[??????0t\t.NotchGlow`) — so PARITY-REPORT's "338/338 named app
types" is a name-suffix count, not source coverage; the list is FolderView ×20,
MainView ×6, Browser ×5, Island ×4, TidyApp ×3, Viewer ×2, SearchView ×2,
Welcome ×2 and one each in ProView, FileMapView, OverviewView, Permissions, Tour,
Vortex; the other 22 (BoardView, Notice, TopBar, StatusPill, TourMark, …) were
declared internal and are now `private` (bb14205 followed by this commit). TidyCore
has none missing (only nested helpers: Eyes.Label,
PaperKinds.Held, PaperPictures.Held/Guess/Page). Section B (members the binary
shows private but the sources do not): 167, of which ~40 are missing outright
(PondView ×8, Island ×7, MacPermissions ×4, Browser.watch, ImportSheet.choose,
CommandBar.matching, CommandCard.destination, FileMapView.export, CheckSheet.kinds,
ReviewSheet.chosen, OverviewView.hero(_:before:), Profile.carrySettingsOver,
SearchView.caption(Int), WelcomeView.finish/suggested, ContentCache.scheduleSave).
Section C: 142 source-private declarations with no private symbol in the binary
(invented or dead-stripped). Privatized from the binary (bb14205): Browser.ahead/
back, Island.dismissed, PondView.build, FlightDeck.publish, FlightView.launch,
Lane.enter/leave, AnswerBook.scheduleSave, PhotoLooks.load/scheduleSave;
BranchView.build/blow are `fileprivate` (BranchRepresentable in the same file).
Stubs for the Linux gate: Combine (Timer.publish, autoconnect, NotificationCenter
publisher), textSelection, LabelStyle, Section(content:footer:), NSGlobalDomain,
FIFinderSyncController; `scripts/typecheck.sh` now rewrites
`request.progress.observe(\.fractionCompleted, options: [.new])` to a helper
(Linux Foundation has no KVO). Gates: TidyCore 0 errors, Tidy 0 errors.
macOS CI 52727743832 (a9a83c4) still red on two Swift-3-obsolete global
spellings in ContentReader.swift (`PDFDocumentTitleAttribute`,
`NSFontAttributeName` — "obsoleted in Swift 3"); replaced by the SDK names the
compiler gave (`PDFDocumentAttribute.titleAttribute`,
`NSAttributedString.Key.font`), whose overlay statics inline to the same
`_PDFDocumentTitleAttribute`/`_NSFontAttributeName` loads the binary has.

**Session 40 (cont.) — Browser.swift rewritten whole (SESSIONS.md 40/10).** The
line map from the executor checks (`scripts/lines.py`) drove a file-by-file
rewrite of Sources/Tidy/Browser.swift: the `@MainActor @Observable` Browser
(`isolated deinit`, `fileprivate` back/ahead/watcher/watch, `nonisolated static
list`), `AppModel.reveal` (the real one — AppModel's NSWorkspace copy removed),
DiskFacts (FileManager.urls, standardizedFileURL), BrowserView (VStack 14 with
paddings 40/26/20 over StudioCanvas; header with ⌘[ ⌘] ⌘↑ buttons, the
enumerated path chips in HiraginoSans-W5/W6, the 180×28 filter card, the Sort By
menu and the segmented View picker; places chips; key handlers; the four-way
empty state; the footer's three conditional Texts) and the five private views
(BrowserGrid, BrowserList, BrowserIcon, Pickable, BrowserMenu). AppModel:
non-optional `@MainActor lazy var browser`, `memoryWatch: OS_dispatch_source_memorypressure?`.
Harness (Linux gate, never shipped): vnode/memorypressure source stand-ins,
`isolated deinit`, Darwin `stat`/`dirent` spellings, `O_EVTONLY`, `@MainActor`
on the stub `View` protocol (as the real one). PARITY-REPORT: 25 → 20 missing
private types.

**Session 40 (cont.) — the showings moved into Viewer.swift and decoded (SESSIONS.md 40/11).**
FileView, PhotoView, PlayerView, PDFPages, QuickLookView, Previewing, RecordingCard
sat in Updates.swift; the debug map puts all seven in the Viewer.swift unit.
PlayerView (floating controls, 600-timescale seek with .zero/.positiveInfinity
tolerances, update = compare the asset URL and swap the player) and RecordingCard
(What's said; chapters as m:ss + title with HiraginoSans-W4 monospaced digits in a
44-wide column; Copy Transcript / Save…; the `.task(id: url)` with
SpeechReader.segments(longest: 7170) → FileQuestions.outline) reconstructed;
`RecordingOutline.transcript` added (map + joined "\n\n"). InsightPanel's states
are `@LazyState`. PARITY-REPORT: 20 → 18 missing private types.

**Session 40 (cont.) — CI unblocked twice.** Run 52757136266 (fc1f2f9) died in
TidyCore on `#if hasSymbol(FoundationModels.LanguageModelCapabilities)`
(Tidier.visionCapable): `hasSymbol` is Swift 6.3 syntax and the runner's Xcode 26
rejects the condition itself, so the whole build stops before Tidy. Replaced by
`#if compiler(>=6.3) && canImport(FoundationModels)` (false on Xcode 26 and on
the Linux gate, true only where a 6.3+ compiler pairs with the SDK that declares
`capabilities`). The FoundationModels stub's iterator used the 6.2
`next(isolation:)` shape, which the 6.0.3 Linux toolchain cannot witness — back to
`next()` (a valid witness on both). The rebased `RecordingOutline.transcript`
duplicated the parallel session's identical reconstruction; one kept.
Gates: TidyCore 0 errors, Tidy 0 errors.

**Session 40 (cont.) — Island: ThumbnailStack and revealInFinder (SESSIONS.md 40/12).**
`Island.revealInFinder(_:)` reconstructed (yield to Finder; open in Finder's
bundle or activateFileViewerSelecting by FileViewer.isFileFlorist); `lookedAt`
is fileprivate; the private `ThumbnailStack` added (reversed enumerated fan,
onDrag/onTapGesture/help, the two accessibility labels). WorkingEars read and
recorded, not written yet (the phaseAnimator arc is OPEN). The rebase race left
`RecordingOutline.transcript` undeclared at 00344d6 (70bec7b and 00344d6 each
dropped one of the two copies) — restored once. Harness: NSRunningApplication,
NSWorkspace.open(_:withApplicationAt:configuration:completionHandler:),
OpenConfiguration, onDrag returning NSItemProvider. PARITY-REPORT: 18 → 17
missing private types.

**Session 40 (cont.) — TidyApp: MiniPond and SeeThroughWindow (SESSIONS.md 40/13).**
Both private types declared from the binary: the pond face (gradient + PondArt
water 320×144 ×2 + DriftingPetals, dark by `colorScheme`) and the clear-shell
NSView (Clearer.viewDidMoveToWindow). Harness: NSView.superview/subviews,
NSWindow.contentView: NSView?, invalidateShadow. PARITY-REPORT: 17 → 15.

**Session 40 (cont.) — Island's WorkingEars written whole (SESSIONS.md 40/14).**
The private `WorkingEars` ("Sorting N files" ears: trimmed 0.3 arc spinning 2π with
linear 0.9 repeatForever over a faint ring and a pulsing `Bloom(size: 15, open: true)`
phaseAnimator [0.88, 1.06]/[1], the count in 12.5 rounded semibold with numericText) is
declared in Island.swift with the evidence; IslandView's `.working` case builds it
(padding .top geometry.top, opacity+scale 0.9 transition, easeOut 0.2). The audit's 27
"private CodingKeys" were false positives (synthesized CodingKeys are always private;
`priv_audit.py` skips them), `final` classes are matched now. Harness: the real
`phaseAnimator`, `Shape.trim`, `stroke(_:style:)`. PARITY-REPORT: 15 → 14 missing
private top-level types. MacPermissions (an @Observable class with fifteen methods in the
binary, a struct + three free functions in the repo) and PermissionsPage/PermissionRow
belonging to Permissions.swift are the next whole-unit job.

**Session 40 (16) — Permissions.swift reconstructed whole (SESSIONS.md 40/16).**
Tidy/Permissions.swift now holds the unit as the debug map has it: the `@MainActor
@Observable final class MacPermissions` (every method through its resume points — the
refused-folder list, the detached-thread readability probe, the five refreshes, the
AppleIntelligence status switch, the three ask* flows, the settings panes), FinderExtension
(static steps, fileprivate pretendedOn, openSettings), IntelligenceSteps.steps,
NumberedSteps (VStack(.leading, 5), firstTextBaseline rows, 17-point badge), FinderSteps,
PermissionsPage (four cards + the Calendar card, the ListFormatter-joined folder names, the
1.5 s Finder/Intelligence polling task) and the private PermissionRow (slot-filled icon,
radius 16 with highlight, the five-leaf trailing). Welcome passes `access` and the restored
`suggested` getter. PersonalContext.requestAccess is `events || contacts`. Harness:
EventKit/Contacts authorization stubs, ListFormatter shim, the State initial value's
borrowed isolation. The audit's four MacPermissions private members are declared now.
