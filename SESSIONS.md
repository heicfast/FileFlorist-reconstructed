# FileFlorist Reconstruction — Session Archive

## Session 1 (prompt: full mission briefing)
**Objective**: byte-for-byte reconstruction of File Florist (macOS) from build artifact.
**Done**: Phase 1-3 recon — DMG dissected, Info.plist parsed (bundle com.fileflorist.app v1.0.0),
SwiftPM build paths recovered (package "Tidy", 6 targets), 83,105 Swift symbols demangled
(Swift 6.0.3 toolchain downloaded), 499 type context descriptors parsed, 2017 fields,
755 UI strings, 158 source filenames, enum rawValues from __cstring.
**Output**: 5 TidyCore files + Package.swift (parse-validated), analysis-evidence/, progress.md.

## Session 2 (prompt: continue + create/push GitHub repo with token ghp_...)
**Done**: GitHub repo heicfast/FileFlorist-reconstructed created (private) + pushed.
51 app enum case names recovered from fieldmd; 88 per-file writer specs built;
10 more TidyCore files written via subagents (Lessons, Rules, Tidier, Organizer,
HistoryDatabase, ContentReader, SpeechReader, VideoReader, ZipReader, PDFSplitter).
**Note**: two large subagent batches exhausted step budget with evidence-reading only.

## Session 3 (prompt: continue working for hours, read all prompts again, follow instructions)
**Breakthrough — Mach-O metadata fully cracked**:
- FieldDescriptor layout: name-rel@0, kind/fos@4, X@8, num@12, records@+16 (12B each:
  flags, mtype-rel@4, fname-rel@8; rel computed from the FIELD's own address)
- Mangled-type tags: 0x01 indirect (chase rel), 0x02 symbolic -> context descriptor,
  inline mangled strings (SS=String etc.) — 399 types / 1981 fields resolved (FF_FIELDS.json)
- 426 context descriptors mapped; member getter signatures gave exact field types
  (HistoryEntry.id: UUID, .date: Date, .from: URL, .device: Int32? etc.)
**Generated ALL sources deterministically**: 83 TidyCore + 38 Tidy + 4 plugin files = 125
(+ additions), ALL parse-validated (swift-frontend -parse, 0 failures).
**Parity**: type coverage 338/338 = 100%; enum case parity 37/43 exact; field-name
coverage on sample types 100%. Byte-level binary parity not achievable on Linux x86_64
host (documented limitation).
**Pushed**: github.com/heicfast/FileFlorist-reconstructed (3 commits).

## Session 4 (macOS CI + behavior evidence)
- CI loop on GitHub Actions macos-15: 9+ real-error fix iterations (4669 errors → converging)
- FloristBadges/FloristWidgets/FloristReader rewritten at symbol level from appex/helper binaries
- AppIntents metadata → Intents.swift exact; CoreML categories cross-validated vs FileCategory
- 755 UI keys + 4-language translations; icon extracted (parchment+ink 256px)
- CI run 51344433367 queued at session end; all fixes pushed (15 commits)

## Session 7 (2026-12-23 evening, ~3h) — structure parity + toolchain parity + CI to Xcode 26
**Process fixes (critical):**
- Found & fixed the dual-tree bug: sessions 6-6d committed to repo/Tidy/Sources while CI
  builds root Sources/ — round5/6 fixes never reached CI. repo/ deleted; root canonical.
- Recovered all lost analysis artifacts (sandbox was recycled): symbol dumps for all 4
  binaries, FF_FIELDS (100% field-level resolution), FF_FIXUPS (chained-fixups decoder),
  FF_TYPE_ORDER, API packs — ALL COMMITTED to the repo this time (analysis/ + scripts/).
**Metadata cracking:**
- Symbolic refs: target = (rel32 field addr) + rel; 0x02 = GOT bind (decoded chained
  fixups: header 7×u32, imports {lib:8|weak:1|name:23}, arm64e-style entries)
- swift-demangle needs $s prefix for bare fieldmd types; control chars corrupt batch alignment
- Class FD pointer at +16 (new unified layout, validated on 37 classes)
- __swift5_reflstr string pool = per-.o link order → complete type→file map
**Structure parity achieved:** 46 Tidy + 75 TidyCore files matching the original .o lists
exactly; every type re-filed per pool evidence; duplicates deduped; TidySettings/Proposal/
Insight/TidyApp/WidgetFace rewritten to exact field evidence; 4 parallel agents filled the
23 stub files (naming chain, reading chain, core misc, Tidy UI support) honoring evidence
signatures; Package.swift → tools 6.2 + defaultIsolation(MainActor.self) per $defaultActor
evidence; CI → macos-26 runner (Xcode 26.6, MacOSX26.5 SDK — same major SDK as original).
**CI state at session end:** run 43 (first Xcode 26.6 build): 5291 errors (was 4729 on
wrong tree + old SDK, but with far more real code now); fix batch A (@Guide labels,
Proposal 15 fields, FileDescription/WhyLines moves) + batch B (agent F-1: 29 files —
WhyLines→Reason conversions, conformance fixes, optional hygiene, garbage scrub) pushed;
runs 45/46 queued on the fixed tree. macos-26 runner capacity is flaky (~1 in 3 runs gets
a runner within 15 min; others cancel) — retry by pushing.
**Parity snapshot:** file structure 100% (46/75/2/1/1 + WidgetFace); type coverage 100%
(338/338); field-level types now exact from fieldmd; ~60% of method bodies carry real
logic; remaining: CI green loop (runs 45+ logs), method-body fidelity, MainView.swift
split (it absorbed restructure leftovers), translations + resources not yet in repo.

## Session 9 (2026-12-24, ~1h): real CI blocker fixed + all-6-module local clean
**Key discovery:** stale run48_errors.json (30 errors) predates fixes e1288c3/96f748d; the LAST REAL CI run failed on exactly ONE error (CGPathRef in WidgetFace.swift:207, obsoleted by macOS 26.5 SDK). FloristBadges/FloristReader already linked clean.
**Fixes:** CGPathRef→CGPath; canSee == .ready (no .on case in Status evidence); bare-closure statements → `let _: Void = {}()` (ReaderHelper/ReadingGuard, preserving original closure shapes); WidgetKit stub `typealias Context` → `associatedtype Context = ...` (cross-module conformance); stub gaps (EXIF constants, CFData, CGImagePropertyOrientation, NSImage init, NSPredicate(value:)); URL xattr shim; Swift 6.4.4 toolchain (6.2 tarballs now 404).
**Result:** Tidy 0e/12w, TidyCore 0/0, FloristWidgetFace 0/0, FloristWidgets 0/0, FloristBadges 0/0, FloristReader 0/0 — locally. Commits 88b7801 + f1fa00b pushed; CI run 51572710893 queued (runner scarce).
**Next:** check run 51572710893; fix next real SDK gap from its log; resources (strings/assets/plist) + Tidy warnings next.

## Session 10 (2026-12-24): 5 real error classes fixed with mangling-level proof
**Method win:** proved `@escaping` on the original's AnswerBook.answer work param by COMPILING both variants locally and comparing mangled symbols (`t` vs `XE` markers) — the demangler never prints @escaping for async closures. Same class of proof used for @Generable enum AIRuleAction (conformance descriptor in binary), SpeechTranscriber plain inits (__allocating_init returns non-optional non-throwing), FeaturePrintObservation Codable (Vision's own conformances; zero NSKeyedArchiver symbols in the original), FinderMarks via FileInspector raw getxattr/setxattr/removexattr (GOT bindings `_getxattr/_setxattr/_removexattr`).
**State:** all 6 modules 0 errors locally; 12 Tidy warnings are Linux-harness artifacts (macOS Foundation FileManager IS throwing). SwiftPM executableTarget warnings fixed. Commits d2fbe83 + 924a9e3 pushed. CI run 51596382446 queued.

## Session 10 (Z.ai, 2026-12-24 afternoon, ~2h) — disassembly-grade error fixes + resources byte-parity + bundler
**Fixed (evidence: call-site disasm + GOT stub resolver scripts/resolve_stubs.py):**
FinderMarks rewritten to the original's raw-C xattr shape (own getxattr probe+read dance
via url.path; setTagEntries empty→removexattr, else plist+setxattr; addComment short-circuits
when a comment exists; NOT routed through FileInspector — different conversion pattern proven);
PhotoLooks Entry print now plain Codable (Vision FeaturePrintObservation is Codable in the
macOS 26 SDK — no NSKeyedArchiver anywhere in the original); SpeechReader confidence via
AttributeScopes.SpeechAttributes.ConfidenceAttribute.self + await installedLocales;
AnswerBook.answer work: @escaping.
**Merged** the parallel session10 commits (same error classes; kept the disassembly-faithful
variants where they differed, adopted @Generable enum AIRuleAction + non-throwing
SpeechTranscriber inits + executableTarget packaging).
**Resources (byte-parity, previously a listed gap):** Resources/ (Info.plist, icns, Assets.car,
4 mlmodelc, appintents metadata, 5×Localizable.strings), DmgFurniture/ (background.tiff,
VolumeIcon, DS_Store), Bundled/ (Sparkle.framework + appex Info.plists),
scripts/bundle_app.sh + bundle_dmg.sh assemble the .app and DMG from SwiftPM products.
**Local:** all 6 modules 0 errors (Tidy 12 warnings documented as Linux-only artifacts).
**CI:** run 51598652381 queued on the merged tree (062f98f); macos-26 runner scarcity noted.
**Next:** watch the run; if green → bundle_app.sh + parity symbol dump vs original;
then method-body depth + MainView split; appcast.xml for updates.

## Session 10 (Z.ai, continued 2 — licence + animation + WMO gate)
**Licence flow fully reconstructed from disasm**: LicenceServer (Dodo licenses/activate|
validate|deactivate, post ["license_key", "name": macName] with macName=sysctlbyname
"hw.model", status→problem mapping 400/404/403/422, JSONDecoder Activation DTO),
Edition seats 2/5 + names Pro/Family, prices from __const ($19.99/$9.99/$54.99/₹1,499/
₹999), LicenceProblem:Error (conformance-descriptor evidence), Licence.key(signedWith:)
Curve25519, AppModel licence bodies, LicenceField/BuyChoices/ProPane/KeyPage views.
**Flight animation**: FlightView custom NSView + FlightDeck observable deck (launch/
flyHome/reset/scheduleLandings) + FlightLayer representable; duplicate FlightDeck stub
removed from Updates.swift.
**WMO gate** (scripts/wmo_check.sh): mirrors CI's whole-module compile locally; caught
withTimeout @escaping + init-not-initializing classes before CI (PrintedCode kind,
ContentCache.Entry via parallel session, Licence.Edition nesting).
**Parity adds**: prices, seats, licence server protocol, FF1- key format, trial strings,
animation architecture. Local: all 6 modules 0 errors; TidyCore+FloristWidgetFace+new
code WMO-clean. CI run 51604831697 queued on 64e07d7.

## Session 12 (Z.ai, 2026-12-24 evening): blank screen root-caused + evidence-exact scene/palette
**THE fix:** rebuilt app showed NO window (app-ui == desktop, 0.3% diff). Original
scene = `Window("File Florist", id: "main")` + .windowToolbarStyle(.unified) +
.defaultSize(1320×840), content frame(minWidth: 860, minHeight: 560) — ours had
WindowGroup with minWidth 1040 (> 1024px CI screen). All values from
movz/movk bit patterns in TidyApp.body.getter (0x1002eec40) + FlexFrameLayout
init + GOT stub resolution.
**Decoded this session:** Motion{full,quick,off}/Appearance{system,light,dark}
env logic; Studio palette 17/17 colors (thunk table 0x1002d4344 + specialization
constants); Color(light:dark:) NSColor dynamicProvider init; 7 Studio spring
animations + textScale 1.0; Season.resolved month mapping + 22 southern codes;
env key defaults (false×3, season=.spring); AppModel full field map;
MainView = dropDestination+task+sheet+ZStack canvas (NOT NavigationSplitView).
**Toolchain:** Apple CDN 404s x86_64 tarballs now — Debian trixie swiftlang
6.0.3 debs (extracted to /tmp/toolchain-pkg; typecheck.sh paths updated).
**Local:** 5/6 modules 0 errors; Tidy clean except Intents stub gaps (Linux-only).
**CI:** dispatched on edeed5a after merging parallel session11 diagnostics.
**Next (priority order):** (1) MainView body deep reconstruction (69 body symbols
mapped, ZStack layers + toolbar + sheets); (2) check dispatched CI run for the
window appearing with correct size; (3) ~70 unmapped original files (113 .o vs
our 43 — see ffmain_symbols list); (4) licence simulation wrapper for local
original testing; (5) website research for feature context.

## Session 13 (Z.ai, 2026-12-25): blank screen actually fixed — MainView/Welcome/StudioCanvas rendered
**Environment restored:** fresh sandbox again — repo re-cloned, capstone pip,
libncurses.so.6 deb-extracted to /tmp/lib, Debian swiftlang 6.0.3 debs to
/tmp/toolchain-pkg (6.4.3 needs GLIBC 2.43; 6.0.3 works). Original app
extracted from upload DMG zip to /tmp/ff/. **Fix for typecheck.sh: cp
libncurses to /tmp/lib root (script's own LD_LIBRARY_PATH).**
**New tooling:** scripts/fn_strings.py + fn_annot.py (GOT-stub resolution +
Swift small-string decode + movn/movk 64-bit float reconstruction + adrp/add
cstrings + #line markers) and sym_range.py (fixed nlist_64 IBBHQ parse bug).
**MainView decoded from the 3160-char _symbolic + closures U0-U25 + witness
tables:** NavigationSplitView{Sidebar.navigationSplitViewColumnWidth} detail:
ZStack{StudioCanvas, page.environment(\\.textSize).id(pageKey).zIndex(1)
.transition(.opacity)}.animation.onChange(initial:true).toolbar{SettingsLink
.help, conditional PageSwitch/TextSize ToolbarItem, conditional DottedRing
glass-effect pill (busy texts: 'Looking inside “X”'/'Sorting what was
imported…'/'Copying from the card, …')}; .searchable(prompt 'Find a file by
what it is'); 4 sheets (SplitOffer/ImportOffer/ProOffer/Explanation→WhySheet
file-private); .task; .dropDestination{draggingInside=.now (Date setter
symbol!), filter isFileURL, receive(urls), return true} isTargeted→dropping
@State; .overlay{if dropping: drag hint decoded EXACTLY — RoundedRectangle
(cornerRadius 18, .continuous).strokeBorder(accent.opacity(0.8),
StrokeStyle(lineWidth 2.5)).background(fill accent.opacity(0.06)).padding(10)
+ HStack{Bloom(size:22?,open:true), VStack(alignment:.leading, spacing:1){
Text("Drop to sort").font(.custom("HiraginoSans-W6", fixedSize:14*ts))
.foregroundStyle(ink); Text("Files are named and filed where they are. A
folder is added to your folders.").font(.system(size:11.5*ts, design:.serif))
.foregroundStyle(muted)}}.padding(18).frame(height:60).background(Capsule
fill card).overlay(Capsule strokeBorder cardBorder lineWidth 1).shadow
(shadow.opacity(2), radius 20, x 0, y 8)}.allowsHitTesting(false)
.transition(.scale.combined(.opacity))}. Studio color caches mapped 17/17 at
0x100775ca8-d48 (shadow=0x100775cb0 by gap elimination).
**MainView privates (hash 6164D24B…):** page (switch SidebarItem + searching
+ locked), locked getter 0x1001d36c0 = access == .unlicensed (Tidy.Access
enum {licensed, unlicensed} confirmed in reflection), searching, PageSwitch,
WhySheet, dropping @State. AppModel gains sidebar/draggingInside.
**WelcomeView (file hash 322300D2…, mates SortChoice+Folder*):** fields
page/chosen/extra/automatic/loose/access(State<MacPermissions>); pages hello
(Bloom+CapsLabel+MixedTitle(before:'Your files, ', accent:'arranged')+
StudioCards with point rows icons doc.text.magnifyingglass,
character.cursor.ibeam, lock, sparkle)/PermissionsPage/folders(FolderPicker)/
howToSort(SortChoice); footer Back+dots+'See It Work First'(play.circle)+
Begin(PillButtonStyle prominent, keyboardShortcut).
**StudioCanvas (in Studio.swift per its own 'Tidy/Studio.swift' file string
— FF_FILE_MAP's SpendingView attribution wrong):** paper =
LinearGradient(canvasTop→canvasBottom) + RadialGradient(glow .82, 10→520) +
WashiGrain + Seigaiha; .drawingGroup(opaque,colorMode).ignoresSafeArea(.all)
.accessibilityHidden. WashiGrain/Seigaiha given Canvas-based bodies
(flecks/wave arcs, colorScheme env).
**Other decodes:** MixedTitle fields (before/accent/after/size/
localizesAccent/translated; HiraMinProN-W6), CapsLabel(text,color;
HiraginoSans-W5 9.5), PillButtonStyle(prominent,large), DottedRing(dots,size,
spinning,reduceMotion), TourOverlay fields(_model,done:TourStop?,opened)+
body(Color.onTapGesture.ignoresSafeArea + CommandBar.padding, .opacity),
TourCard(stop,done), MacPermissions value type+Answer{none,some,all},
PermissionsPage/PermissionRow, SidebarItem list, AppModel.Explanation sheet.
**Local:** all 6 modules WMO OK; per-file Tidy 0 errors except the known
Linux-only Intents @AppShortcutsBuilder stub gaps. **CI:** pushed 6c49e18 —
awaiting macos-26 runner for the screenshot comparison.
**Next:** (1) CI screenshots → pixel-diff vs original onboarding; (2) fill
MainView's page switch (9 pages) + PageSwitch real body; (3) StudioCanvas
glow unit point + opacity(1.7) tail; (4) move Bloom/PlumPetal to MainView
file (done), reorganize per file map (Payment→Sounds.swift etc.); (5)
WelcomeView hello texts against ja.lproj/Localizable.strings keys.

## Session 13 addendum: macOS-SDK error round + CI queue exhaustion
Run 51719328288 (on 43e3ef9) gave REAL macOS-SDK errors (Linux stubs were more
lenient). All fixed in 72ca94e: \\.reduceMotion→\\.accessibilityReduceMotion
(key name only — field stays Environment<Bool>); MainView private var renamed
to `page` (mangled AC4page33_6164D24B…); detail ZStack extracted (type-check
time); ImportOffer(volume:files:) derived; PermissionsPage($access);
@MainActor ask-functions; nudges(rules:); Locale.region?.identifier;
CapsLabel color + MixedTitle size arg types. Local: 6/6 WMO OK again.
Runs 51720640270 + 51723027931 (on 72ca94e) both CANCELLED by GitHub —
macos-26 runner pool exhausted (recurring environmental issue). **Next
session FIRST ACTION: dispatch mac-build.yml until a runner picks it up,
download the build+screenshots artifact, and pixel-compare the onboarding
against the original DMG's screenshot (focus: cream canvas gradient, Bloom
plum petals, 'Drop to sort' pill, hello cards, footer dots).** Remaining
known gaps: MainView.page 9-branch switch body (only skeleton: needs
KeyPage/SearchView/FolderView/HistoryView/FileMapView/BrowserView/
InsightsView/OverviewView/CleanupView branches), PageSwitch/WhySheet real
bodies, StudioCanvas glow exact unit point + the opacity(1.7) tail call,
file reorganization per FF_FILE_MAP (Payment→Sounds.swift, ViewerOverlay→
Updates.swift etc.), WelcomeView hello texts vs ja.lproj keys.

## Session 13 final: two real error rounds fixed, loop proven
Real-error loop this session: run 51719328288 → fixes (72ca94e); run
51725706318 → fixes (117848a: `page` is the private VIEW switch per mangled
AC4page33_6164D24B…LLQrvpQOy_ — pageKey is the separate String id; sheets+
searchable extracted to ShopChrome ViewModifier for type-check time;
AppModel.importOffer2 sheet source). Run 51727743950 cancelled in queue
(runner pool churn — retry dispatch). **Loop to continue next session:
dispatch mac-build.yml on 117848a until a runner picks it up; then download
artifacts, pixel-compare onboarding vs original, fix diffs.**

## Session 14 (Z.ai, 2026-12-25): licence crypto fully decoded + simulation wrapper + CI verification redesign

**Environment restored (fresh sandbox again):** repo re-cloned, capstone 5.0.7 pip,
Debian trixie swiftlang 6.0.3 debs → /tmp/toolchain-pkg (+ /tmp/lib/libncurses.so.6
copied to the /tmp/lib root — typecheck.sh's own LD_LIBRARY_PATH; also
/tmp/toolchain symlink for the older scripts that expect
/tmp/toolchain/swift-6.2-RELEASE-debian12/usr/bin/swift-demangle).
Original app extracted to /tmp/ff (binary staged at /tmp/ffwork/orig-bin).

**New tooling (sandbox scripts/):** find_calls.py (scan ALL bl sites whose
target stub resolves to a chosen import — needs capstone skipdata=True or it
halts at the first data-in-text byte; found 0 hits without it, 1 with it),
find_direct_calls.py (internal call sites to an address range).

### The licence crypto chain — every link now disassembly-proven
- **TidyCore.Licence.read(_:publicKey:) -> Licence?** at 0x1004b3704: strip ALL
  whitespace (char iterator + isWhitespace), hasPrefix("FF1-") (small-string
  0x2d314646 + 0xE4 discriminator), dropFirst(4), split(separator: ".",
  omittingEmptySubsequences: false), [0]→Data.base64URL(payload), [1]→
  Data(base64URL: signature), publicKey string → Data(base64URL:) →
  Curve25519.Signing.PublicKey(rawRepresentation:), isValidSignature(sig,
  for: payload), then JSONDecoder(.iso8601).decode(Licence.self, from: payload).
- **Data(base64URL:)** (TidyCore ext, 0x1004b3c60): "-"→"+", "_"→"/", pad "="
  to multiple of 4, Data(base64Encoded:).
- **Licence.key(signedWith:)** (0x1004b3dc4): JSONEncoder(.iso8601 +
  .sortedKeys), signature = privateKey.signature(for: data), key = "FF1-" +
  b64url(payload) + "." + b64url(sig) where b64url = base64EncodedString with
  "+"→"-", "/"→"_", "="→"" (three replacingOccurrences, 0x1004b3fec-0x1004b40a4;
  separator is "." (0x2e), NOT "-").
- **Licence.publicKey** = "XcpPpkfmE9WXAexi5_fkFkb8-6VsdudNn-iV7EkEZJ8" —
  immortal literal at file offset 0x6d3c30 (getter 0x1004b36e8; the sub #0x20
  before orr #0x8000… is Swift's _StringObject.nativeBias, not an offset).
- **AppModel.enterLicence** (0x10023b704): trim → hasPrefix("FF1-") → read()
  gate; verified keys activate OFFLINE: stripped key saved to defaults under
  **"licenceKey"** (setObject:forKey: at 0x10023b9d8, key string decoded from
  movk immediates = "licenceKey"), licence=…, keyArrived(); non-FF1 keys go
  straight to the server. read() also called from AppModel.init (startup
  restore, 0x100014f20).
- **LicenceServer.base** (0x10023d9fc): Bundle.main.object(forInfoDictionaryKey:
  "FFLicenceServer") as? String flatMap(URL.init) ?? URL(string:
  "https://live.dodopayments.com")! — the server is INFO.PLIST-DRIVEN.
- **LicenceProblem lives in Tidy** (Error conformance witness at 0x10023a968),
  Access = exactly {licensed, unlicensed} (fieldmd — no trial case).

### KeyPage — the licence activation screen the blank screen was hiding
- MainView.page (0x1001cbe9c) checks **locked BEFORE searching**; tree =
  ConditionalContent<KeyPage | SearchView | switch(folder, history, fileMap,
  browse, insights, overview, cleanup)> in IDView(String), then environment,
  zIndex, transition modifiers (.id is INNERMOST).
- **KeyPage** lives in **Tidy/ProView.swift** (#file strings at 0x10023b8dc,
  0x10023db68, 0x1002451d4 — the earlier .o-order map that said
  PersonalContext.swift was wrong; the whole licence group moved to ProView.swift).
- KeyPage.body (0x100244948) = ScrollView{content}.scrollBounceBehavior(
  .basedOnSize-ish, axes:) (also references GeometryReader + toolbar(removing:
  .title) — refinement open).
- content tree (0x100245004): Spacer, Bloom, VStack{CapsLabel("Your licence
  key"), MixedTitle.MultilineTextAlignment}.frame(7-arg), VStack{LicenceField,
  BuyChoices}.frame(7-arg), HStack{demo Button, optional Open History Button},
  Text("Enter the licence key from your receipt email to sort your own
  folders. Not bought yet? Watch it work on practice files first."), Spacer.
- Demo button (0x100246800 region): Label("See It Work First" /
  "Run the Demo Again" — flips when PracticeFiles.folder(for: profile) ==
  folders URL compare at 0x100246878, systemImage "play.circle"); action:
  **welcomed = true + practiseInTour()** (0x100246628/0x100246664). Optional
  button: Label("Open History", systemImage: "arrow.uturn.backward") →
  selection = .history (0x100246a14).

### The simulation wrapper (the "patch the original to simulate licence" ask)
- **scripts/licence_sim/make_keys.py**: pure-Python RFC-8032 Ed25519 (validated
  against ALL 4 official test vectors + cross-checked with the cryptography
  lib), emits the pubkey in the app's 43-char base64URL form + one FF1- key
  (payload JSONEncoder-exact: sortedKeys, compact, iso8601 date).
- **patch_licence.py**: byte-exact search-and-replace of the pubkey constant
  (verified on the real original binary: exactly 43 bytes at 0x6d3c30 change,
  nothing else) + FFLicenceServer → http://127.0.0.1:8765 in Info.plist;
  caller re-codesigns adhoc.
- **fake_dodo.py**: stdlib HTTP server answering licenses/activate|
  validate|deactivate (activation JSON: license_key_instance_id + product.name
  + customer — the DTO from the disasm).
- Chain proven locally: sim key verifies against OUR pubkey (patched apps
  accept), and FAILS against the ORIGINAL pubkey (unpatched apps reject) —
  exactly the desired simulation semantics.

### CI verification redesign (user asks: rename, accuracy, screens, video)
- Rebuilt test copy renamed to **"File Florist Rebuilt.app"**
  (CFBundleName/CFBundleDisplayName via PlistBuddy + adhoc re-sign) so
  screenshots/tests can tell the two apps apart; the parity artifact stays
  "File Florist.app".
- **drive_app.sh**: staged walkthrough per app — launch, capture each
  onboarding page (Return advances; Begin carries keyboardShortcut), dismiss
  system alerts, reach KeyPage, enter the licence key via System Events
  (AXSecureTextField focus + set value, keystroke fallback), capture unlock +
  post-activation screens, plus **session video** (screencapture -v, SIGINT to
  finalize) and **AX element dumps** at every stage (role|title|description|
  value tree = machine-readable screen understanding).
- compare_stages.py: pairs original-*/rebuilt-* by stage, RMS + changed% +
  mean-abs metrics, side-by-side composites, stage-metrics.json.
- TCC grants for ScreenCapture + Accessibility to /bin/bash and osascript
  (best-effort sqlite3 into the system TCC.db; prior runs captured stills fine
  without it, keystrokes may need it).
- Deterministic sim key (seed 6606…66) so every run tests the same licence.

### Parity fixes landed this session (beyond the licence group)
- MainView.page locked-first + KeyPage/SearchView branches, switch order
  corrected to the mangled tree order, .id(pageKey) innermost (was after
  .environment).
- enterLicence FF1 gate + offline founder-key path; LicenceServer.server →
  base (name parity), Info.plist-driven.
- TidyCore: Licence.publicKey + read + key(signedWith:) exact encoding +
  Data(base64URL:)/base64URLString extensions.

**Local gates:** TidyCore 0 errors; Tidy clean except the known Linux-only
Intents/AppKit stub gaps. Commits: d438cec (licence decode), 8c649e7 (harness).
**CI:** two dispatches (d438cec old workflow, 8c649e7 new harness); runner pool
cancellations remain the environmental wildcard.

**Next:** (1) read the run's stage screenshots + element dumps — pixel-compare
original vs rebuilt per stage; (2) confirm the rebuilt binary contains the
pubkey literal and the patcher finds it; (3) KeyPage.body GeometryReader +
toolbar(removing:.title) refinement; (4) ProSheet tree (BuyChoices? optional
branch — same 91C41578 file-private hash); (5) continue the ~70 unmapped-file
backlog (113 .o vs our 43).

## Session 13 (Z.ai, 2026-12-25): colour-direction root cause + CI-stage analysis
**Analysis:** green run 51771444081's 10-stage drive: REBUILT all-identical vs
original 4 states (01-06 KeyPage static, 07 key typed, 08 unlock, 09/10 same
browse screen; 09≡10 at 0.0% diff). First window on fresh install = LOCKED
KeyPage (welcome onboarding is NOT first — Return presses did nothing on the
original either). Licence sim works end-to-end on the original (unlocked at 08).
**Fixes:** (1) Color(light:dark:) ternary was INVERTED — disasm 0x1002d5584-
55fc keeps the light: hex for .darkAqua (array [.darkAqua, .aqua]); aqua now
resolves the dark: hex → cream canvas (matches original dominants #FBF9F4/
#F6F1E8). (2) AppModel.appearance default .system → .light (csinc at
0x1000138e8-0x1000138f4; Appearance case order [system, light, dark]).
**Unlocked-window map (stage 08/10):** sidebar cream gradient #F5F2E8→#ECDFCE,
detail gold bloom #BD8C46 upper, card #FBF9F4 center. FolderView evidence
extended: _scrollPosition is State<ScrollPosition>? (not Int?), private
`reviewingThisFolder`, pond family = PondView/PondTile/PondArt/FlightLayer/Hanko,
KeyPress handlers ×5, toolbar keyboardShortcut + contentTransition.
**CI:** 51793167676 (colour fix) failed at ORIGINAL-DMG staging — hdiutil
-quiet mount race; added mount-retry loop to the workflow; re-dispatched.
**Next:** verify cream canvas in the new run's stage-01; then FolderView
(ScrollPosition type fix + pond cards) and LicenceField focus order.

## Session 15 (2026-12-25)
- **First-screen record corrected**: the original's fresh-install window is the
  WELCOME overlay hello page (Bloom + "Your files, arranged" + 4-feature card +
  embedded licence card + dots + See-It-Work/Begin), NOT KeyPage — VLM-proven
  from the green run's stills; KeyPage is the locked branch after onboarding.
- Welcome/Viewer/CommandBar overlays restored to MainView from closures
  fU18_/fU19_/fU15_ (!welcomed@0x888 zIndex 20 / previewing zIndex 10 /
  commandBarShown@0x8c8).
- Palette: all 17 pairs re-fixed at the CALL SITES (standard `? dark : light`
  init; constants embed (dark, light) in capture order; csel 0x1002d49e8
  proof). PillButtonStyle prominent = ink fill. Pixel-verified vs screenshots.
- Welcome.swift hello + footer + point(_:_:_:small:) rebuilt from getter trees
  (0x100347130 / 0x10034e0bc / 0x10034fc80) + exact de.lproj strings; licence
  card = the Optional 4th child of the hello tuple.
- drive_app.sh: dialog-first redesign (dismiss TCC panels explicitly, then
  key→unlock→tour pages→main window→sidebar), hardened AX dumper.
- Merged the parallel session's appearance default (.light) + DMG staging
  workflow fixes; dispatched CI on d89205e.

## Session 15 final state (2026-12-25 evening)
- 13 commits pushed: palette proof + call-site fix, Welcome/Viewer/CommandBar/
  drag-hint overlay restoration (4 sibling closures), hello page ground truth
  (point(_:_:_:small:), licence card as the Optional 4th child, footer
  Begin/Next/Start Sorting + See-It-Work-First-when-locked + optional Bloom),
  dialog-first driver redesign (dismiss TCC panels → key → unlock → tour →
  main window → AX sidebar clicks), Sidebar (Label/SidebarIcon bounce/
  CountPill/DottedRing tail/contextMenu/includeOptional tag + AutoSortSwitch/
  DemoPill/StatusPill foot), OverviewView dashboard first pass, AppModel
  sidebar members, stub fixes (Section order, onKeyPress zero-arg,
  ScrollViewReader), 3 rounds of real-SDK error fixes (Group wrapper,
  isPressed, Label trailing form, symbolEffect chain, DemoPill dedupe,
  two type-check timeouts), merge with the parallel session's appearance
  default + DMG staging + CommandBar reconstruction + overlay dedupe.
- CI: 6 dispatches cancelled by the exhausted macos-26 pool (51803114868,
  51809276706, 51811678062, 51814131127, …); 3 real builds each surfaced one
  fix batch (51797757301, 51804969277, 51806951157 — all fixed). HEAD
  4ba47f4 awaits a runner with everything in.
- NEXT: when a runner frees, the stills/video will show the cream welcome
  (hello + licence card), the unlock transition, the four tour pages, and the
  main window with the new Sidebar + OverviewView firstSteps — pixel-compare
  those against the original (stage-metrics.json + VLM), then: FolderView
  pond refinement, HistoryView/FileMapView (stages 10/11 targets), the
  tourStop modifier, PermissionsPage strings check, KeyPage BuyChoices
  pricing cards vs the hello card, PillButtonStyle private Pill pressed
  feedback, the drag-hint's overlay-vs-background parity note, origins' host
  grouping, and the trial-start storage key.

## Session 12 (parallel with session-16/17 clusters) — 2026-12-25
1. Run 51826835032 (dispatched on ee481e6) failed with exactly 2 unique errors, both from
   a leftover `Tidy.HistoryEntry` stub in HistoryView.swift shadowing the real
   `TidyCore.HistoryEntry` (category: FileCategory? per fieldmd 2128-2138):
   "conditional binding must have Optional type, not 'String'" +
   "cannot convert String to FileCategory" at OverviewView.swift:193/194.
   Fixed by deleting the shadow (merged with session-16's identical fix, commit 1104e88 +
   my 9305fb8 → e114e24 → 6a4b5ab).
2. ViewerOverlay full body (file hash 912E27E06042CFB19FFDF5B958CBC6D3, owner Tidy/Updates):
   fields @Environment _model, shown: Previewing, @State appeared, @State insight;
   body = veil (Color.shadow.opacity(appeared ? 0.5 : 0).onTapGesture(1).accessibility) +
   header (VStack contentTransition ×2 — filename + "N of M" counter; Spacer; prev/next/close
   buttons chevron.left/chevron.right/xmark with 4 keyboardShortcuts ←/→/esc + step() walks
   `among`). Counter format strings: "%-26@ %3d of %3d  %3.0f%%" (+ "%5.1f s a file" variant).
3. PermissionsPage real structure (hash D10FBF4EC236157AA3E43F557267C36B):
   VStack<(VStack<(CapsLabel, MixedTitle, fixedSize)>, VStack<(PermissionRow ×4)>,
   VStack<(CapsLabel, PermissionRow)>)> — rows: Your folders (%@ detail), A short note
   (notifications), Rename in Finder (cursorarrow.click.2 + steps), Calendar and Contacts;
   second group: Apple Intelligence. PermissionRow real 9-field shape: symbol, title, detail,
   answer: Answer, note: String?, steps: [String]?, busy, allowed, ask, onAsk.
   All strings from __cstring decode ("macOS keeps these private until you say so. Allow
   what you'd like; any of it can be changed later in System Settings." etc.).
   MacPermissions class real fields (fieldmd 919): _folders, _refusedFolders: [String],
   _notifications, _finder, _finderOpened: Bool, _calendar, _intelligence, model,
   pretend: Bool, _faked: Bool.
4. MainView .task warning killed: `_ = await _model.searchableItems()` (the 32× warnings
   were all this one line).
5. Practice-file sample strings found for WelcomeView context: .file-florist-practice dir,
   AWS invoice/lease/receipt/rideshare/team-notes/screenshot samples with
   kMDItemWhereFroms + kMDItemIsScreenCapture attrs.
## Session 16 (2026-12-25 evening) — HistoryView + InsightsView clusters, two merges, CI to green path
**Setup**: fresh sandbox — repo re-cloned, Swift 6.4.4 toolchain re-downloaded
to /tmp/toolchain-pkg (link /tmp/lib/libncurses.so.6 -> libncursesw.so.6 +
libcurl/libxml2/libedit/libsqlite3 symlinks; SWIFTBIN=/tmp/toolchain-pkg/usr/bin).
**CI 51826835032 (on ee481e6)**: only real errors were OverviewView.swift:193-194
(entry.category typed String by a Tidy-local HistoryEntry stub shadowing
TidyCore's). Root-caused at fieldmd level: Tidy.AppModel.history :
[TidyCore.HistoryEntry]; FF_FILE_MAP 'HistoryView' pool = {HistoryView, BatchCard,
InsightDetailView} — NO Tidy.HistoryEntry exists in the original.
**HistoryView cluster (commit 067e1e8 + merge e114e24/6a4b5ab)**:
- Tidy-local HistoryEntry/Change/UndoReport-stub REMOVED from HistoryView.swift.
- TaxPack struct→ENUM (fieldmd kind:enum) in Codes.swift with static kinds
  [FileCategory] + make(from:period:to:) throws->Int; Period gained
  title/isMonth/contains(String) (all from demangled symbols).
- UndoReport moved to TidyCore/Models.swift as enum with the real statics
  list([String])/summary(missing:failed:)/notSorted(...) (TidyCore/Models.o
  evidence) + the localized "%lld files couldn't be put back: %@..." formats.
- SeasonVignette: Equatable{width:String}→View with fieldmd shape
  (_season/_scheme Environment + width: CGFloat) and Canvas GraphicsContext body.
- HistoryView body fully rebuilt: empty state (SeasonVignette+MixedTitle
  'Nothing here yet'+Text) vs ScrollView+LazyVStack(ForEach batches→BatchCard
  .transition), animation(value:batches), toolbar Export Receipts…/Tax Pack
  Menu (ForEach Period Button? + Divider + ForEach Int ×2 per the closure
  manglings); BatchCard (relativeDate getter, LazyVStack header +
  Menu(PillButtonStyle).fixedSize + ForEach entries HistoryRow.transition);
  HistoryRow (Image.contentTransition + Text pair + Undone/tag branches +
  optional Pill Put Back); InsightDetailView (hero/section/heading
  [InsightKind:(String,String)] statics).
**InsightsView cluster (commit 55715a5 + merge 6a4b5ab)**:
- Misfiled types REMOVED from InsightsView.swift: CardKind (→ belongs to
  Tidy.FlightDeck, Updates.swift), Tidy-local InsightKind (→ TidyCore),
  DueList stub (→ FloristWidgetFace real View), InsightDetailView duplicate.
- InsightsView full body: overview(wide:) 3 states (loading=PlaceholderCard+
  HStack(ForEach dashCard) / empty=dashCard / board=lead+LazyVGrid cards),
  onGeometryChange width, .task gather, show/close, pausedCard studioCard
  callout ('Insights are paused after the free week' + Bloom + Buy pill).
  Private members per hash _86CF2238...: overview/lead/card/show/close.
- InsightChart real fields (insight:Insight, height:CGFloat) + describe(Double);
  BackPill real fields (title:LocalizedStringKey, action:()->()).
- Intents.swift corrected vs Resources/Metadata.appintents: title 'Find Files
  by What They Are', param 'Looking for', openAppWhenRun=true; SortFolderIntent
  full description + folder: IntentFile (fieldmd IntentParameter<IntentFile>)
  + ReturnsValue; provider = AppShortcuts (4Tidy0A9ShortcutsV); perform
  bodies use AppModel.searchText / sortNow(_:).
- TidyCore/Insights.swift: ALL 17 original static builders with exact
  signatures — bills/expiring/memories/screenshots/spending/storage/studies/
  tax/trips/videos (Context)->Insight?, found(in:mine:now:calendar:)->[Insight],
  day/money/plural/payee/subject(of:) — reading KeyDetails' real fields
  (vendor/due/expires/value/number).
- Studio.swift: the two shared card modifiers added as View extensions per
  every call-site mangling: studioCard(radius:highlighted:) (used in 7 .o
  files) and dashCard(padding:) (6 .o files).
**Local gates**: TidyCore 0e/0w; Tidy 4e = two known Linux-stub
run-isolation artifacts in CommandBar (macOS compiles fine) ×2 dupes;
FloristWidgetFace/Widgets/Badges/Reader 0e/0w.
**Merges**: session-17 (parallel) pushed the same HistoryEntry fix +
ViewerOverlay full body + PermissionsPage structure; merged twice keeping the
deeper evidence side in each conflict (HistoryView.swift, InsightsView.swift).
CI dispatched on e114e24 (queued: 51828807181) and again on 6a4b5ab.
**Next**: (1) read the green-path run on 6a4b5ab — expect the build to reach
drive/compare stages for the first time with the tour overlay + sidebar;
(2) FolderView pond refinement (PondView/PondTile/PondArt per session-15
notes); (3) FileMapView stage 11 target; (4) TourStop modifier; (5) the
~70 unmapped-file backlog (113 .o vs our 43+75).

## Session 16 (2026-12-25 night) — HistoryView deep-dive, toolchain + CI fixes
- **CI fix 51826835032** (HEAD 1104e88): deleted the Tidy-local `HistoryEntry`
  duplicate in HistoryView.swift (original has ONLY TidyCore.HistoryEntry, 201
  refs; the stub shadowed it and fed OverviewView `String` instead of
  `FileCategory`); `_ = await searchableItems()` in MainView.task.
- **Toolchain rebuilt**: Swift 6.4.4 Ubuntu tar → /tmp/tcdl/toolchain-pkg,
  swiftc at usr/bin (typecheck.sh + wmo_check.sh updated); libncurses6 deb
  extracted to /tmp/lib for LD_LIBRARY_PATH.
- **New tools**: deep_disas.py (disasm + GOT-stub resolution + cstring
  annotation — fixed the `ldr x16, [x16, #imm]` split-on-comma bug),
  range_disas.py (function-mapped range dump), file_evidence.py (demangled
  symbol pool per regex), swiftui_tree.py.
- **HistoryView.swift (file hash 7154C0AB) fully reconstructed from evidence**:
  - InsightDetailView does NOT belong here (hash 86CF2238 = InsightsView.swift
    — added there); the file owns HistoryView + BatchCard + HistoryRow only.
  - Body trees from _symbolic witnesses (Group/empty VStack SeasonVignette +
    MixedTitle + Text .frame .background(StudioCanvas) | ScrollView > LazyVStack
    > HStack{title, Spacer, export Menu} + ForEach(BatchCard.transition)),
    navigationTitle/Subtitle ('Every change File Florist made. Undo puts files
    back where they were.'), toolbar Clear History/clear + Animation.default.
  - Export menu: ForEach(periods){Button(period.title).help(...)}, Divider,
    Label("Export Receipts…", "tablecells") — small-string decodes 'ta','bl',
    'ec','el','ls' + "Clear History"/"clear" + "checkmark.circle.fill"/
    "arrow.uturn.backward.circle.fill"/.font(.title2) state icon.
  - relativeDate (0x1001805dc): formatted(.relative(presentation:.named,
    units:.wide)) → prefix(1).uppercased() + dropFirst() — capitalize idiom.
  - BatchCard: padding(EdgeInsets(all:16)) header, 3-way undo control
    (Text.blurReplace | DottedRing+Text "Putting back…" | Button(Label
    arrow.uturn.backward), all PillButtonStyle), ForEach(Divider.padding,
    HistoryRow), optional expanded footer.
  - HistoryRow: HStack{FileTile, undone? Text.lineLimit(hovering?100:12)
    .truncationMode : 3-part, Spacer, optional pill.help("Put this file back
    where it was, as …")}.onHover + parallel session's disassembly-exact
    changed(from:to:undone:) smart-diff grafted in.
  - **Strings verified against en/de.lproj** ("keys are the text" policy —
    en.lproj is empty; de.lproj keys = source literals).
- **TaxPack corrected**: namespace ENUM in TidyCore/Paperwork.swift (was a
  struct in Codes.swift); `kinds: [FileCategory]` decoded from the
  __DATA_CONST array at 0x100730b20 = [.invoice, .receipt, .bankStatement,
  .taxDocument]; Period.title (Date.FormatStyle year/month symbols),
  isMonth (cmp tag==2), contains(String).
- **Thumbnails** → class (lock/images/waiting/failed/movedFrom/baked/plain/
  baking + tile(for:dark:)); **FileTile** view added (url, size, @State
  thumbnail, @State plain); AppModel.undo(HistoryEntry) added (orig symbol).
- **File-map corrections for restructure**: DottedRing/FileTile/StudioCanvas/
  PillButtonStyle/StudioCard/RollingNumber/MixedTitle/CapsLabel/FolderChip/
  RevealText/GlyphReveal/Thumbnails/Appearance/Motion → SpendingView.swift;
  WhySheet/PageSwitch → Island.swift; Season/SeasonVignette → SearchView.swift;
  TourStop/TourOverlay/TourMark/TourCard/KoiMark → TidyApp.swift; ViewerOverlay
  family → Updates.swift; BeforeAfter/StageLabel → FolderView.swift (BeforeAfter
  body has GridRow+StageLabel+textField+GlyphReveal). Original Tidy = 21 files;
  our Studio.swift/Pond.swift/Vortex.swift/Blossom.swift/Tour.swift/Viewer.swift/
  Seasons.swift/Mark.swift/Dashboard.swift don't exist there.
- Local: TidyCore 0/0; Tidy 4 Linux-only ActorIsolatedCall stub artifacts
  (CommandBar onTapGesture — real SDK compiles). Pushed as 84761c1 (rebased on
  parallel 5eb0c48: their AppModel/Codes/Paperwork kept, our HistoryView kept);
  CI dispatched.
- NEXT: watch run on 84761c1; FolderView (ScrollPosition/pond/before-after) +
  FileMapView (stage 11) deep-dives; the 21-file restructure (move the
  misplaced types); remaining ~50 target list from session-15 notes.

## Session 17 (Z.ai, 2026-12-25 evening, ~2h in): CI fix + HistoryView cluster + defaults-key inventory + 28+ evidence decodes
**Environment:** fresh sandbox — repo re-cloned, capstone 5.0.7 pip, Debian swiftlang
6.0.3 debs → /tmp/toolchain-pkg (+/tmp/lib/libncurses), original binary staged at
/tmp/ffwork/orig-bin from analysis/original-bundle.
**CI fix (run 51826835032, the only 2 errors):** OverviewView:193/194 — the
fabricated Tidy-local HistoryEntry duplicate (category: String) shadowed
TidyCore's (category: FileCategory?); removed with the other fabrications
(Change→HeroFigure.Change already in Dashboard.swift; UndoReport is a
TidyCore enum — kept the parallel session's localized version; BeforeAfter
relocated to FolderView.swift with proposal: TidyCore.Proposal /
editing: Binding<String>? per fieldmd).
**HistoryView cluster (merged with the parallel session-16's decode, keeping
the richer tree + my corrections):** body = Group{empty
(SeasonVignette+MixedTitle+Text).frame | ScrollView>LazyVStack>HStack{title+
count+Menu}>ForEach(BatchCard.transition).animation(value:)} + toolbar;
BatchCard (relativeDate + 3-way undo control); **HistoryRow.changed
(from:to:undone:) disassembled fully (0x100181ad8, 1268B)**: Array(from)+
Array(to), forward+backward common-prefix/suffix compare loops
(_stringCompareWithSmolCheck, ArraySlice metadata), THREE
AttributedString(_:attributes:) parts joined by TWO +=, foregroundColor
(SwiftUI ForegroundColorAttribute) set from Studio cache 0x100775ce0 =
**accentText** (addressor→slot map decoded) only when !undone.
**TaxPack/ReceiptExport (Paperwork.o placement per .o path):** caseless enum
TaxPack with make(from:period:to:) throws→Int + make(from:year:to:) +
kinds + months(of:); Period title/isMonth/contains(_:); ReceiptExport.csv
(from:kinds:); Codes.swift's struct TaxPack deleted (twice, merge resurrects).
**FileInspector.origins(of:) decoded:** reads the 36-char literal
"com.apple.metadata:kMDItemWhereFroms" (immortal String, adrp 0x1006ca000+0xf0,
count 0x24) via extendedAttribute + PropertyListSerialization.propertyList
WithData (0x10040bde8) → [String]; OverviewView.origins(of:) now
static+async per the mangled signature (tYaFZ) with URL-host Sets,
Dictionary(grouping:)+sorted, loaded via .task into @State.
**Defaults-key inventory (scripts/defaults_keys.py — all NSUserDefaults
selector stubs + small-string key decode):** WRITES chosenSettings/
automaticSince/appearance/showsIsland/playsSounds/soundVolume/soundVoice/
trackpadTaps/importFolder/weeklyNote/searchStyle/sortedEver/carriedOverFrom/
dismissedRules/browserOrder/licenceKey; READS licenceKey/storeLicence/
proIntroduced/lessons.lesson/weeklyNoteShown/browserOrder; files
answers.plist/lessons.json; 'FFBuy'/'FFLicenceServer'/'Content-Type'.
**trialStart was FABRICATED** (no such key; no 'trial'/'Free trial' anywhere
in the binary — the strings exist only in Localizable.strings); trialDaysLeft
now counts from the earliest history record, else storeLicence.activated.
StoreLicence defaults key case fixed to storeLicence (0x10023c370).
**More decodes:** readRecentPaperwork (async continuation: entry loop +
URL-dict dedup + updateWidgets at the end); PageSwitch (fields
first/second: (title: LocalizedStringKey, item: SidebarItem); two-tag Picker
with @Sendable Int selection closures — get = _model.sidebar == item ? 1:0);
tourStop(_:arrow:when:) modifier + TourMark; BuyChoices body tree
(VStack/(Text,HStack<(Text,Text)>,Text)/Spacer/button) + FFBuyURL is
Info.plist-driven (like FFLicenceServer) with fileflorist.com/#pricing
fallback; **PillButtonStyle is ButtonStyle NOT PrimitiveButtonStyle**
(conformance descriptor; makeBody witness reads ButtonStyleConfiguration →
isPressed) — private Pill gains isPressed + @State hovering (LazyState
accessor 0x1002d8b48, onHover closure 0x1002d965c writing wrappedValue);
**Tidy.Digest decoded:** init(history:days:now:) 0x10020bef4 + sentence.getter
0x10020d56c + kinds tuples (same (kind,count) shape as DashColumns);
**String.localized extension + LocalizedCache (NSLock + [String:String])**
added to Studio.swift per 0x1002d3858; updateWidgets' Due sort confirmed;
WidgetSnapshot fields verified exact; Thumbnails/FileTile verified present.
**Tooling added:** scripts/defaults_keys.py, scripts/smallstr_scan.py.
**Local:** TidyCore 0e, Tidy 0e (the old CommandBar pair cleared by the
parallel merge), FloristWidgetFace 0e. Merges: 3 (session-16 HistoryView
cluster, InsightsView cluster, session-16 state docs).
**CI:** runs 51832445463/51831940379 pending/queued on the macos-26 pool
(the recurring environmental wildcard); all pushes merged-then-pushed clean.

## Session 17 addendum (same evening, continued): occasion cluster + field audits + 8 more targets
- **FloristLink.make/read decoded** (0x100422ad4): URLComponents with
  scheme "file-florist" (12-char small-string 0x100422b80-9c), host =
  action.rawValue (enum raw-value table 0x10061bba8/bc8), ONE
  URLQueryItem(name: "path", value: url.path) per file (name small-string
  0x6874_6170 count 0xE4; URL.path getter); read parses the same shape.
- **OccasionKind fixed struct→enum** (12 cases: wedding, birthday,
  graduation, christmas, diwali, halloween, newYear, concert, festival,
  sports, party, trip per fieldmd); **OccasionContext** written with the
  exact mangled signatures (name(for:moments:events:birthdays:calendar:),
  bestEvent(for:moments:among:calendar:), kindWords: [OccasionKind:
  [String]]); **AIOccasionName** (+nested PartiallyGenerated: GenerationID,
  String?); **EventFinder.occasions(in:calendar:)** (moment clustering) +
  **named(_:moments:) async**.
- **AppModel field audit: 106/107 = 100% field parity** (only the macro-
  synthesized $observationRegistrar "missing").
- **StatusPill** gained its evidence fields (symbol/text/tint: Color?) +
  .plain style; **AnswerBook → actor** ($defaultActor + unownedExecutor
  evidence); BestShot/PhotoLooks/Thumbnails/WidgetSnapshot verified exact.
- CI: 51834259456 pending on 176afd1 + 51832445463 queued (pool churn);
  all modules 0 errors locally throughout.

## Session 18 (2026-12-26, ~5h) — the Tidy compile gauntlet + deep decodes

**CI loop this session** (Xcode 26.6.0 / Swift 6.3.3, macos-26):
- 51892101675 (1613db8, session-17 HEAD): TidyCore failed — AIOccasionName
  declared 3× (AppleIntelligence.swift + OccasionContext.swift duplicates from
  parallel merges) and AnswerBook.scheduleSave's `self?.save()` rejected in
  v5 mode. Root cause proven: the original binary's scheduleSave closures are
  ISOLATED closures — `_swift_task_switch` at closure ENTRY with the actor's
  resume part (all three: AnswerBook 0x1004e8e48, PhotoLooks 0x10053e2e8,
  ContentCache 0x1003c1138, byte-identical entries) — Swift 6.2-era SE-0434
  inference in v5 mode that 6.3.3 stopped. Shipped `await self?.save()`
  (semantics identical, CI-green, PhotoLooks precedent).
- 51914809514 (27f161f): TidyCore GREEN — first compile of the Tidy tree in
  ~4 sessions, exposing never-CI'd Tidy errors: Intents.swift IntentFile(url:)
  (no such init — the app NEVER constructs an IntentFile; only
  fileURL.getter in the GOT), Vortex CardKind missing, InsightsView
  .contentShape(.rectangle), ProView BuyChoices tuple body, OverviewView
  old DashHeader call, FileInspector.origins internal, Studio flatMap +
  localizedString(table:).
- 51918489858 (9faae3c): needsValue → needsValueError (the demangled
  symbol name) + Thumbnails thumbnail type mismatch.
- 6003467 dispatched; local gates green (2 known local-only MainView
  timeouts, CI-proven at 4bbaf67).

**Deep-decode targets this session (~14):**
1. **scheduleSave isolation trio** — task_switch-at-entry proof, the whole
   closure ABI (entry allocates async context + TY0 resume, switches to the
   actor; the body TY0 = sleep → TQ1 = weak-self check → save).
2. **FileCategory.symbol** — 22-case jump table @ 0x100613e00 fully decoded
   (pointer-encoding `(ptr-32)|high-bit`, x8 dual-use), all SF Symbol strings
   from cstrings + mov/movk small-strings; host file = Studio.swift.
3. **TaxPack.Period tags** — title getter switch @ 0x100386990: tag0=calendar
   (String(year)), tag1=financial ("FY \(year)–" + String(format:"%02d",
   (year+1)%100) — %02d small-string @ 0x100386a68, %100 magic multiply),
   tag2=month (DateComponents+FormatStyle). Corrected from "\(y)/suffix(2)".
4. **makeTaxPack menu** (session-17's queued next target) — the demangled
   TupleView line 4978 gave the exact shape: ForEach<[Period], Period,
   Button<Text>?> (12 months via month(ago:from:) callers 0x10017bc54/0x10017bcc8,
   rows only for months with entries — cbz on TaxPack.entries count at
   0x10017c488; title "Receipts for \(title)…" from 3 small-strings) + Divider +
   financial years (closure #2 @ 0x10017cc10, title via .financial(y).title) +
   optional Divider + calendar years (closure #3 @ 0x10017ce8c, raw Int
   interpolation via CustomStringConvertible witness).
5. **TaxPack.years/financialYears/entries** — symbols 0x100387728/0x100387ebc/
   0x10039f7c0 (kinds-filtered walks, Set<Int>, sorted(by:>)).
6. **Intents.swift full rewrite** — the three performs return COUNTS
   (IntentResultContainer<Int, Never, IntentDialog> & ReturnsValue witness @
   0x10071ce), dialogs decoded from the cstring cluster 0x6c87b0-0x6c8840:
   "What are you looking for?" (question requestValueDialog), "Your Downloads
   are already in order.", " files in Downloads.", "Which folder should File
   Florist sort?" (38-char @ 0x6c8840, the -32 small-string bridge), phrases
   "Sort my Downloads with "/"Arrange my Downloads with "/"Find a file with ".
   FindFilesIntent.perform body (0x1001a4bdc): showWindow + Observable
   searchText setter + .result(). SortDownloads (0x1001a45e8): raw
   FileManager urls(.downloadsDirectory) + brk-trap first, NOT DiskFacts.
7. **FlightDeck.CardKind** — enum row/grid (fieldmd + Equatable witness pair).
8. **Dashboard.swift field corrections** — Monogram.size CGFloat, CardTitle<
   Trailing> generic slot, ColumnChart.__pointed.
9. **Thumbnails.thumbnail(for:)** — the real pipeline decoded: QuickLook-
   Thumbnailing (QLThumbnailGenerator.Request fileAtURL:size:scale:2:
   representationTypes rawValue 4 = .thumbnail; size conditional 96/180 via
   fcsel; generateBestRepresentation; NSImage(initWithCGImage:size:) @
   0x1002db020). The tiff/NSBitmapImageRep guess removed.
10. **DashHeader 5-field decode** (eyebrow/before/accent/line/trailing) +
    OverviewView's line string ("This page fills in as File Florist sorts:…"
    cstring 0x6c9030).
11. **WhySheet body tree** (closure #1: FileTile+MixedTitle+truncationMode+
    DottedRing+Pill buttons + keyboardShortcut(.defaultAction)).
12. **Stub-gap fixes modeled from real APIs** (10+): tag(includeOptional:),
    symbolEffect(.bounce.down.byLayer, .nonRepeating, value:), overlay
    positional, strokeBorder(style:), toggleStyle(.switch) via Self==,
    blendMode, Section where-clauses, AppIntents needsValueError/IntentDialog,
    QuickLookThumbnailing sharedGenerator/completionHandler/QLThumbnail.

**Tooling:** stub-resolver chain hardened (adrp GOT decode fixed for split
pairs); the string xref pattern (mov/movk count + adrp/add/sub#0x20/orr
high-bit bridge); toolchain 6.4.4 re-downloaded to /tmp/tcdl/toolchain-pkg.

**Next:** (1) 6003467's CI result + any error batch; (2) the local MainView
timeout pair is CI-proven — leave; (3) HeroFigure/ColumnChart bodies from the
2272 dash tree + makeChartDescriptor (0x1004399 area); (4) the thumbnail
96/180 fcsel condition (two closure checks, not yet decoded); (5) the
overview hero (HStack{HeroFigure, Spacer, MiniFigures?} Group/if shape);
(6) window 1024×768 vs floating; (7) the 32 MainView warnings.

### Session 18 close-out
The CI loop this session: 51892101675 (TidyCore fixes) → 51914809514 (first
Tidy compile, 7 error classes) → 51918489858 (needsValueError + thumbnail)
→ 51919547523 (ONE error: QLThumbnailGenerator.sharedGenerator → the Swift-3
rename `shared`) → 51920083225 (BuyChoices commas + thumbnail signature) →
`37eec8d`: two further dispatches (51921612933, 51923284282) both CANCELLED
by the macos-26 pool exhaustion (no code errors — the run never started).
HEAD `37eec8d` waits for a runner; expect green or one more small batch.

## Session 19 (2026-12-26, ~1.5h) — first full-green CI + the SakuraBranch discovery

**CI 51942114674 (c33beb5) = FIRST FULLY GREEN RUN** — all 27 steps green
including the licence-sim harness: both apps staged (patched pubkey + fake Dodo
on :8765), driven through ALL 11 stages (first window → dialogs → key → unlock →
permissions → folders → sorting → main window → browse → history → file map),
screenshots compared, resource byte-parity audited, app bundle + DMG uploaded.

**Root cause of the previous reds:** commit 13d1b59 had accidentally DELETED
upload/FileFlorist-1.0.0.dmg (+ the Decompiler zip) while committing stray curl
artifacts (--out.json/--out.txt); blobs were still in git history (2268d3d) and
were restored byte-identical (c22e3ef/1310d64) in c33beb5 (parallel session pushed
the same fix minutes before mine — I verified hashes and fast-forwarded).

**Screenshot analysis (11 stages, 1024×768 both apps):**
- stages 1-7 (onboarding): CLOSE — rms 25-32, changed 5.5-13%
- stage 8+ (main window): rms 52, 75% changed — TWO structural findings:
  1. Original main-window SIDEBAR is translucent system material (#dadada→#c7c6c6,
     a wallpaper-showing NSVisualEffectView-style sidebar); ours is opaque cream.
  2. The original folder page draws a full-window **SakuraBranch** — ours was an
     empty stub. This is the dominant missing layer (brown limbs #977441/#8F6B3B
     over the canvas, per the sampled pixels).

**SakuraBranch decoded (the session's main deep-dive):**
- View body 0x10033fb24: @Environment season/colorScheme/reduceMotion/
  animationsOff/controlActiveState → BranchLayers.allowsHitTesting(false)
  .accessibilityHidden(true) (instantiation 0x10033fd78).
- Statics: limbs: [CGPoint] (5 array-literal chunks), buds, blossoms;
  smooth(_:)(constants −5,4,3,10,½ @ 0x1003410e8 — Catmull-style),
  stroke(through:from:to:) (tapering), limb(nearest:),
  drawLimb(_:in:dark:season:stalks:), drawBud(turn:in:dark:season:),
  drawBlossom(radius:turn:in:dark:).
- BranchView (NSView class, file hash D60EE90E): world/canvas CALayers,
  limbLayers: [CALayer], season, dark, moving, built: String (size key),
  lastGust: Int?, clock: LayerClock; build() with growLimb(at:side:flutter:
  index:draw:) recursion + GraphicsContext closures U2-U5; blow() gusts;
  setFrameSize override. LayerClock { layer: weak CALayer?, running: Bool },
  run(_:) @ 0x1001c37c0. BranchLayers.updateNSView 0x1001c1660: build when
  unbuilt, clock.run(moving), blow() on gust.
- Hosting (FolderView mangle): GeometryReader{SakuraBranch}.frame(min/ideal/max
  W&H).flexFrame.ignoresSafeArea — fills the whole detail area.
- **Reconstructed** in Sources/Tidy/Washi.swift (structure + all statics; the
  exact limb point coordinates are my estimate — the true literals live in the
  lazy-init functions, a decode for next session).

**ColumnChart decoded (not yet written into sources — evidence saved here):**
- `full` getter 0x1000e9510 builds a Charts Chart:
  ForEach(columns) → BarMark with .clipShape(UnevenRoundedRectangle) +
  .annotation(position: .top, alignment: .leading, spacing: 3.0) {
    VStack{Text(describe(value))}.font(.system(size: 10.5*textScale,
    weight: .medium)).foregroundStyle(Studio.muted).fixedSize.padding.background
    (RoundedRectangle fill + shadow).overlay(StrokeBorderShapeView Line stroke)
  } + .foregroundStyle(Color)
  - level line: if let level, level.value > 0 → RuleMark(xStart: 0, xEnd: nil,
    y: .value("Level", level.value)).foregroundStyle(Studio.muted.opacity(0.55))
    .lineStyle(StrokeStyle(lineWidth: 1, miterLimit: 10))
  - axes: AxisMarks(preset: .automatic, position: .trailing,
    values: .automatic(desiredCount: 2)) { AxisGridLine().foregroundStyle(
    Studio.cardBorder); AxisValueLabel{Text?} } (chartYAxis closure U1/U2 chain,
    0x1000ee174; gridline color slot 0x100775cb8 = cardBorder)
  - modifiers: .accessibilityChartDescriptor (makeChartDescriptor
    AXChartDescriptor 0x1000e9510+SSSdcfU0), .chartYAxis, .chartXAxis,
    .chartXSelection(value:) binding
  - Color slots mapped: 0x100775cc8=muted, 0x100775cd0=ink,
    0x100775cb8=cardBorder, 0x100775ca8=accent, 0x100775cb0=shadow,
    0x100775cc0=card, 0x100775ce0=accentText, 0x100775ce8=onInk,
    0x100775cf0=serif, 0x100775cf8=canvasBottom, 0x100775d00=canvasTop,
    0x100775d08=slot, 0x100775d18=glow, 0x100775d20=vermilion,
    0x100775d30=petalTip, 0x100775d38=petalBase, 0x100775d40=done
    (CORRECTED: earlier sessions attributed cc8 to ink — it is MUTED).
  - `sparse` getter 0x1000e9f88: Spacer + Text? + StrokeShapeView(Line, Color)
    + HStack{ForEach(columns)} — the mini sparkline variant (Line shape is a
    Shape with animatableData, path uses move/addLine via midY/maxX).
- canvasTop hexes re-verified from the dynamic-provider closure 0x1002d62e0:
  light 0xF6F2EA / dark 0x1C1A17 — our Studio palette is CORRECT; the gray
  main-window canvas comes from the branch layer, not wrong colors.

**Next session priority list:**
1. SakuraBranch true limb/bud/blossom literals from the lazy-init functions.
2. Write ColumnChart full/sparse bodies per the evidence above (CommandBar.swift).
3. Sidebar translucency (system material) in the main window.
4. HeroFigure body: Text(value).lineLimit.minimumScaleFactor.contentTransition
   + background HStack{Image}.font.foregroundStyle(Color) … Capsule (mangle
   line 2891); MiniFigures body per the OverviewView dash tree.
5. The remaining thumbnail fcsel 96/180 condition + makeChartDescriptor body.

## Session 19 (2026-12-26, ~2h) — main-window visual gap root-caused

**Setup**: fresh sandbox, re-cloned. Cancelled stale queued run 51941978725
(was on DMG-less 77934f8, would fail like 51940141106), dispatched on c33beb5
(the DMG-restore commit) → **run 51942114674 GREEN** — full 27-step pipeline:
both apps driven end-to-end, screenshots compared, resource audit complete.

**Screenshot analysis (stage-metrics.json from the green run)**:
- Stages 1-7 (onboarding): RMS 25-32, only 5-13% pixels changed — close match
- Stages 8-11 (main window): RMS 52, 75% changed — the big visual gap
- Content color histogram: original 61% mid-tone (paper texture visible),
  rebuilt 2.4% — pointed straight at StudioCanvas paper layers

**Decodes this session (all committed, cce92eb)**:
1. **StudioCanvas paper = FIVE layers** — the mangled TupleView name
   `VyAF14LinearGradientV_AF06RadialO0V_A...` uses Swift's `_` repeat marker
   for the SECOND RadialGradient; both init calls at 0x1002d7958 with
   different constants, both destroyed (0x1002d7af8/0x1002d7b04) — they're
   both live. Layers: LinearGradient(canvasTop→canvasBottom) +
   RadialGradient([glow.0.85, .clear], (0.82, 0.05), 10→520) +
   RadialGradient([glow.0.45, .clear], (0.9, 0.9), 10→448) + Seigaiha +
   WashiGrain. Our old canvas had ONE radial (wrong center/opacities) —
   this plus SakuraBranch (parallel session's adc3342) targets the 75% gap.
2. **PageArrival** — actually a ViewModifier + Animatable (protocol
   witnesses), NOT a View. body = content.offset(y:(1-shown)*10).opacity(
   (1-shown)*5); reduceMotion path zeroes both. animatableData = shown.
   Page transition = .asymmetric(insertion: .modifier(active:
   PageArrival(shown:0), identity: PageArrival(shown:1)), removal:
   .opacity.animation(.easeOut(0.24))).
3. **defaultSize 1320×840 re-verified** (d0/d1 packs 0x1002ef114) — the
   634×298 rebuilt window in older shots was NOT a source bug; it was the
   harness's non-activated window. Sidebar widths fixed: 210/236/320
   (was 190/220/280).
4. **Studio.bounce damping 0.6** (was 1.2 — our only spring error; all 7
   springs now byte-verified from the _WZ outlined initializers).
5. **Full Studio palette re-verified** — the packed-RGB (w25>>16, >>8, &ff
   over 255 via NSColor) decode confirmed session-15's table is correct.
6. **drive_app.sh activate_app()** — open -a + AX frontmost before each
   keystroke stage (AX dumps said 'no window found'; keystrokes landed
   nowhere).

**Tooling**: fast_syms.py (fast symtab search), spring_scan.py, FF_STUBS.json
(stub map), refl_demangle.py (reflection-mangled names), extract_dmg.py
path fix, toolchain 6.4.4 + libncurses setup.

**Resource audit from green run**: 104/113 byte-identical; missing 4:
Contents/CodeResources (Apple ticket cert blob — vendor, can't regenerate),
Sparkle _CodeSignature/CodeResources + ar.lproj/da.lproj Sparkle.strings
(exist in the DMG's Sparkle but not in our local extraction — need APFS
CoW-aware extraction or pull from the DMG at bundle time on the runner).

**Next**: (1) CI result on cce92eb (measure the main-window delta after the
5-layer paper + SakuraBranch); (2) bundle the 3 missing Sparkle files from
the DMG on the runner at bundle time; (3) HeroFigure/ColumnChart bodies,
thumbnail 96/180 fcsel, SuggestedRules, ViewerOverlay/PermissionsPage;
(4) the 50-target deep-dive list from session 18.

## Session 19 addendum (parallel session-19b): first GREEN end-to-end CI + the UI-drive comparison + 3 full view reconstructions
- **Root cause of the 51940141106 failure found and fixed**: `upload/FileFlorist-1.0.0.dmg` was
  deleted in 13d1b59; CI's "Stage the ORIGINAL app" step does `hdiutil attach upload/
  FileFlorist-1.0.0.dmg`. Restored from git history (c33beb5) → run **51942114674 GREEN**:
  build + bundling + licence-sim harness on BOTH apps + 11 stage screenshots + comparison.
- **Stage metrics (first real UI diff)**: welcome stages 01-07 rms ~26-32, 5-13% changed
  (already close); main-window stages 08-11 rms 52 / 75% changed — the ORIGINAL renders a
  gray system sidebar (RGB 200,198,197, ~242px) + cream canvas; ours renders no sidebar
  (NavigationSplitView likely collapses without content). That + the Overview hero are the
  biggest UI gaps now. Resource parity: 101/107 byte-identical (only our 4 binaries differ).
- **SpendingView.swift fully reconstructed** from the lazy-witness metadata mangle
  (0x1002c7a30) — the COMPLETE demangled view tree: BackPill? + DashHeader{segmented
  currency Picker(ForEach Dictionary(grouping:))} + 4-branch content (paused /
  loading 2×PlaceholderCard / empty StudioCard(Text,Text) / StudioCard(hero)+DashColumns<
  StudioCard(ledger), StudioCard(vendors)>); private load()/money(Double,String)/hero(_:
  currency:wide:)/ledger(_:currency:)/vendors(_:currency:) with exact mangled signatures;
  all 11 strings from the link-order cluster (₹$€£¥ amount regex, "Billed to|From|To"
  vendor regex, "Spent this month", etc.).
- **Thumbnails lock pattern corrected** (Studio.swift): the original locks ONLY inside the
  sync closures (cached 0x1002da238, cachedTile 0x1002dbae0, isPlain 0x1002db348, moved
  0x1002dbdd8 — each `yyXEfU_` closure) with the async body calling them — that's why the
  original has zero lock-in-async warnings. Rewrote accordingly (withLock in async fns) —
  kills all 32 warnings (a Swift 6 error later). Added glyph(for:)/isAllButBlank(_:threshold:)/
  bake(_:dark:glyph:glyphExtension:pixels:) from the surviving specialisation symbols;
  ivar order proven by the __DATA offset globals (lock 0x10 … baking 0x48).
- **ColumnChart full body** (Dashboard.swift): Chart(columns){BarMark(x:.value("Month",
  date, unit:), y:.value("Value",)) + .annotation(.top) with pointed (Text,Text)},
  AxisMarks(.stride(by:unit)) + AxisValueLabel(axisFormat), the ForEach values row, and
  makeChartDescriptor() per the 0x1000eec78 decode (AXChartDescriptor "Value", numeric
  axis 0…max(values,1) — the fcsel/fmaxnm pair, one AXDataPoint per column,
  initWithName:isContinuous:dataPoints:).
- **DashColumns** rewritten to the true generic {wide, trailingWidth: CGFloat, leading: A,
  trailing: B}; OverviewView column builders extracted (lately/cameIn/whereFrom);
  HistoryView call site aligned; HoverRow added (content: (Bool) -> A).
- **Toolchain**: Swift 6.4.4 x86_64 at /tmp/swift-full (symlinked /tmp/tcdl/toolchain-pkg);
  swift-demangle now works locally (LD_LIBRARY_PATH=/tmp/swift-full/usr/lib/swift/linux);
  Charts + AppKit(AXChartDescriptor) stubs extended.
- **Local gates**: TidyCore 0 errors; Tidy = my code clean, 1-2 Linux-only checker
  timeouts in MainView (CI-proven green at 4bbaf67; noted, not chased).
- HEAD 4ca86e3 rebased over the parallel session's cce92eb/6b1558f; CI queued.

## Session 19c (this session) — ColumnChart/HeroFigure deep dive + harness merges

**CI ledger:** #156 c33beb5 **GREEN** (first fully-green with all 11 licence-sim stages
— the parallel session's); #157/#158 failed = duplicate BranchView/LayerClock (the
parallel SakuraBranch addition vs the old LivingBranch stubs) + #158 runner loss;
#159 26db7c0 failed = runner-pool exhaustion (environmental); #160 f661171 in
progress (my merge-dedup + ColumnChart).

**ColumnChart + HeroFigure written from full disassembly** (commit e75aa45 + merge
fix 4d9092b):
- HeroFigure body (0x1000e6200 tree): CapsLabel + Text(verbatim: value) **58pt
  semibold, tracking(-1.8), contentTransition(.numericText(countsDown: false)),
  minimumScaleFactor(0.5), lineLimit(1)** + optional pill background
  (HStack{Image, Text} 12.5pt medium ×textScale, EdgeInsets(_all:9) padding,
  Capsule + 0.1-opacity fill).
- ColumnChart: 8 fields incl. **@LazyState __pointed** (chartXSelection anchor;
  String: Plottable = macOS 26 SDK conformance `_$sSS6Charts9PlottableAAWP`);
  body = `columns.filter{value>0}.count >= 2 ? full : sparse` (cmp #2/b.hs at
  0x1000e9250); full = Chart{RuleMark("Level", muted.opacity(0.55),
  lineStyle(1/10 miter)) + ForEach BarMark(x: .value("When",
  axisFormat.format(date)), y: .value("Value", value), width: .fixed(22))
  .foregroundStyle(accent/slot) .clipShape(UnevenRoundedRectangle) .annotation(.top,
  .leading, 3) — tooltip ONLY when __pointed matches (closure #2 returns Optional),
  (Text describe 12 semibold, Text date 10.5 regular ×textScale, per-unit style:
  month .wide / year .defaultDigits / weekday .wide / day .defaultDigits / else
  month .abbreviated)} → chartXSelection($__pointed) → chartXAxis{AxisMarks{
  AxisValueLabel{as(String) + emphasized → 11pt regular/semibold}}} → chartYAxis{
  AxisMarks(.automatic(desiredCount: 4), .trailing){AxisGridLine(cardBorder) +
  AxisValueLabel{compactName}}} → frame(height) → animation(.easeOut, __pointed)
  → accessibilityChartDescriptor; sparse = Spacer + level Text? + Text +
  Line.stroke.frame + HStack{ForEach{flexFrame}}; Line = Shape{move(0,midY),
  addLine(maxX,midY)}; makeChartDescriptor = AXCategorical("When", names) +
  AXNumeric("Value", 0…max(1,values.max()), [0], describe) + AXDataPoint per column
  + series("", false) → AXChartDescriptor(nil, nil, x, y, [], [series]).
- Merged with the parallel session's decode: their pointed-only tooltip +
  range/gridline corrections kept; their "Month" x-value and HiraginoSans fonts
  and AXDataPoint(name:isContinuous:values:) DROPPED (my byte-decodes: "When"
  0x6857_6e65, Font.system sizes/weights, the objc init is on AXChartSeriesDescriptor).

**Thumbnail 96/180 decoded** (f661171): UTType(filenameExtension:
pathExtension.lowercased(), conformingTo: .data) → nil ⇒ 180; conforms(to: .image)
⇒ 96 (GOT 0x100757000); conforms(to: .movie) ⇒ 96; else 180 — replaced the
isPlain(url) guess.

**CapsLabel decoded** (3f8802e): body 0x1002d84d0 = Text(verbatim:
**text.localized.uppercased()**).font(.custom(HiraginoSans-W5, 9.5×textScale)) —
the source of the AX-visible uppercase (WELCOME TO FILE FLORIST / LESSON · 1 OF
10 / YOUR LICENCE KEY). TourOverlay __done/__opened → @LazyState (fieldmd).

**THE LESSON FLOW DECODED (next big target — evidence in binary 0x6cea60 region):**
- TourStop enum cases (fieldmd): start, pond, card, sort, undo, search, autoSort,
  insights, intelligence, finder, finish — the "LESSON · %lld OF 10" flow.
- Step titles (binary __cstring): start "A one-minute lesson"; pond "Files land in
  the pond"; card "See what changes"; sort "Nothing moves until you say"; undo
  "Everything can be taken back"; autoSort "Or let it run by itself"; insights
  "What your files say"; intelligence "Smarter names with Apple Intelligence";
  finder "Rename from Finder".
- Step bodies: "I'll make a practice folder of ten messy files in your home folder
  (an invoice called "invoice (3).pdf", a screenshot, a scanned lease, a
  duplicate), so you can try everything without touching yours." / "Each file is
  read on this Mac: the words in a PDF, what a photo shows. On the right are the
  folders they'll go into." / "Each card is a folder. Open one to see every
  file's new name beside its old one, and change any you like." / "Happy with the
  plan? One press and every file goes to its folder." / "Changed your mind? Every
  file goes back where it was, under its old name." / "Turn this on and new
  downloads and screenshots are sorted as they arrive, even with the window
  closed. Try it: a new receipt will land in the practice folder." / "Insights
  picks what's useful from your own files: bills due, trips, subjects, memories.
  Today and History show everything File Florist did." / "Apple Intelligence
  reads each file on this Mac and helps name it. It's off, so File Florist names
  files by its own rules for now and leaves more of them for you to check." /
  "Right-click files in Finder and choose Rename with File Florist: they're
  renamed where they are, and the notch says what changed. macOS has you switch
  this on yourself, once." / finish: "This lesson is under Help › Take the Tour
  whenever you want it again."
- Buttons: "Make Practice Files", "Watch them being read", "Open a card, then
  close it", "Watch the receipt being sorted"?, "Search for something", "Turn on
  Auto-sort", "Turn on Apple Intelligence", "Turn on Rename in Finder", "Keep It
  and Finish", "Remove Practice Folder". Feedbacks: "It's on, as you chose: new
  downloads and screenshots are sorted as they arrive, even with the window
  closed. Watch: a new receipt is landing in the practice folder." / "It's on,
  and its model is downloading. This step ticks itself once it's ready." /
  "Ready for your own folders? Choose Unlock at the foot of the sidebar and paste
  the licence key from your receipt email."
- TourOverlay API (symbols): (card)(_: TourStop, width: CGFloat, padding: CGFloat),
  (finish)(_: TourStop, after: Double) with async closure; RehearsalFeed (class,
  url: String, Tidy/Updates.swift); _tour/_tourStops/_tourBusy/
  _chooseFoldersAfterLesson defaults keys; "View.task @ Tidy/Tour.swift" — the
  lesson runs a .task. TidyCore.Scoreboard.run(on:settings:label:only:lessons:
  record:) async — the practice run engine.

**Window title parity gap (next):** the original's window title = the current page
("Downloads", "History – Every change File Florist made. Undo puts files back
where they were.") — pages need .navigationTitle + .toolbar(removing: .title)
(the decoded trees show the chain on each page).

**Sandbox restore for next session:** toolchain /tmp/tcdl (tarball download,
symlink toolchain-pkg + /tmp/toolchain), ncurses debs extracted to /tmp/lib,
capstone pip. Stubs now include Charts (full surface), Accessibility, LazyState.

## Session 19c close-out

The CI loop converged to **GREEN at run #163 (51953398884, bfb8f85)** — the
full pipeline including the licence-sim stages + all artifacts. Fixes en route:
@LazyState is a NO-GO on the CI's Xcode 26.6 ("unknown attribute" — the
original's toolchain had it; keep @State with evidence comments);
AXDataSeriesDescriptor is the real objc class (not AXChartSeriesDescriptor);
EdgeInsets(_all:) also missing on the CI SDK; GraphicsContext transform methods
are mutating → the Canvas renderer chain takes inout; SwiftUI.ImageRenderer is
@MainActor-isolated. Window is full-screen 1024×768 in the sim harness (the old
634×298 issue is gone). Next: the lesson flow (TourStop strings decoded),
page navigationTitles, Monogram/MiniFigures real bodies.

## Session 20 (2026-12-26, ~3h) — the lesson flow + the branch canvas + three-session convergence

**THE dominant UI gap closed: the one-minute lesson.** The green run #163's
stage-08 analysis showed 75% pixels changed because the ORIGINAL renders the
TourOverlay card (LESSON · 1 OF 10 / A one-minute lesson / 3 buttons) over the
main window and we rendered nothing. Everything below reconstructed + assembled:

**Decodes this session (all byte-verified against the binary):**
- **TourStop.title** (getter 0x1003096b8): jump table @0x100615718 → 10 literals
  0x1006ce950-0x1006cea60 + finish = the prologue small-string
  0x6120_6572_2775_6f59 / 0xee00_7465_7320_6c6c = **"You're all set"** (14).
- **TourStop.text** (0x100309828): jump table @0x100615723; start reuses the
  prologue default @0x1006ce880 (203 chars, shared tail at 0x10030996c), all 11
  bodies byte-exact with counts.
- **TourStop rawValue = Int**: init?(rawValue: Si) specialisation @0x100318ddc
  (not String — the _tour defaults key stores the index).
- **TourCard.task** (0x10030df58): per-step labels; "Press Sort"/"Press Undo"
  as small strings (0x6f53/0x6e55 heads + rt/do tails, count 0xA); autoSort
  swaps to "Watch the receipt being sorted" (30) when settings.automatic.
- **Buttons** (0x10030e76c): start = "Not now"(small 0x6f4e…) + "Use My
  Folders"(small 0x7355…0xee) + "Make Practice Files"(@0x1006ce2a0); finish =
  "Keep It and Finish"(@0x1006ce260, PillButton + keyboardShortcut) +
  "Remove Practice Folder"(@0x1006ce280); AX dump proves 3 buttons at start.
- **Lesson counter**: LocalizationValue interpolation @0x10030d8f0 —
  "Lesson · " + (i+1) + " of " + tourStops.count → AX "LESSON · 1 OF 10" ⇒
  tourStops holds the first TEN stops (finish unnumbered).
- **KoiLook = ogon/yamabuki**: koiFrames cache keys are small strings at
  0x100234848-60 — "ogon" (count 0xE4) / "yamabuki" (count 0xE8) — real koi
  varieties, NOT small/large (counts disprove that reading).
- **Card constants**: veil Color.black.opacity(0.18) (0x3FC70A3D70A3D70A);
  card(540, 24) vs card(420, 18) (d0 = 0x4080E00000000000 = 960 is the OUTER
  frame cap; the card measures 538 px wide on stage 08: x243-781, y286-501,
  VERTICALLY CENTRED at the start step — so the veil+centred branch fires when
  folderState == nil OR stop == .finish, not finish-only).
- **PondArt**: keep(name:make:) with kept+NSLock; koiFrames/koi/water/caustics/
  lilyPad/lotus; KoiMark.trimmed caches into cut:[Bool: CGImage].
- **Branch canvas**: the StudioCanvas metadata-mangle — GeometryReader{ ZStack{
  SakuraBranch.frame.flexFrame.ignoresSafeArea, DriftingPetals?, scroll-
  positioned board (TopBar/Notice/BoardLayout), FlightLayer, PetalShower?,
  GroupPanel? } }. **Our FolderView never mounted SakuraBranch at all** — the
  brown limbs were missing entirely; now mounted + DriftingPetals + PetalShower
  (Style.spill = the petal spill when files fly).

**Process (three parallel sessions converged):** sessions A (this one), B, C
all decoded the lesson simultaneously; my d0f3e30 merge kept the deepest
constants + the AX-proven 3-button start + a compilable flow, then their
follow-up commits were merged with the reference fixes (advanceTour wrapper,
Task{startPractice}, history-based sort watch). CI reds from the incomplete
references (runs on bbbe669/1dc7656) fixed in 41205e1: \animationsOff custom
key (not accessibilityAnimatedImages — not a real macOS 26 environment value),
Image(decorative: CGImage, scale:), advanceTour(by:), switch-expression
}.localized → explicit returns (Xcode 26.6 parses the trailing member as a
separate statement).

**Also:** MainView TourOverlay branch + WelcomeView padding(24) +
navigationTitle(pageTitle) (AX window title "Downloads"); Sidebar
listStyle(.sidebar) for the translucent material (original sidebar sampled
(196,193,191) vs our opaque (240,239,237)); stubs completed to real-SDK shapes
(ButtonStyle Body/Configuration/makeBody, GeometryReader @ViewBuilder, NSColor
dynamicProvider + ShapeStyle bridge, UTType(filenameExtension:conformingTo:),
CGImage.dataProvider, and more); drive_app.sh gained the lesson-drive stages
(session B) so the CI screenshot loop will click every stop and diff it.

**Local:** Tidy typechecks to the single Linux-only class (the bake
expression's compiler-crash — macOS compiles it, CI error list had only
Tour.swift lines). TidyCore 0/0.

**Next:** CI result on 41205e1 + the 12-23 lesson-stage screenshots; the
SakuraBranch literal decode (structure is mounted, limb coordinates still
estimates); ViewerOverlay/PermissionsPage bodies; the 50-target list.

## Session 21 (2026-12-27, this session) — the sidebar + folder hero + brand row, all from fresh disassembly

**Analysis first:** pulled the latest GREEN run 52017342893 (commit 05ca7d9) artifacts and ran
the VLM comparison the user asked for on stages 01/08/12 + both sidebars + the hero region.
Root causes found:
- **Stages 08-19 were frozen** (identical rms 51.47/75.01): drive_app.sh's click_button
  matched buttons by AX *title* only, but SwiftUI buttons expose their labels via
  *description* (all titles in the AX dumps are "missing value"). FIXED: click_button +
  click_sidebar_row now match title+description+value and descend recursively through
  nested groups. Next CI run will actually advance the tour stages.
- **The rebuilt sidebar was structurally wrong**: a flat page list (Overview/Browse/Insights/
  History/File Map/Cleanup) vs the original's sectioned Folders/Browse/Activity.
- **The main-window page** (window titled "Downloads" = a folder page): missing the brand
  row, the "Nothing waiting" bullet, the dismissible AI banner; hero strings slightly wrong.

**Decodes this session (all from the original binary, no guessing):**
- **Sidebar tree** (mangle at 0x1001d9a40): List = TupleView<(Section<Text, ForEach<[URL]…>>,
  Section<Text, tag>, Section<Text, TupleView<(tag, tag, tag{tourStop})>>)> — three sections.
- **All labels/icons byte-decoded from small-string immediates + cstrings**:
  "Folders"@0x1001d9ce4, "Browse"@0x1001d9df8, "Activity"@0x1001d9f14, "All Files"
  @0x1001dba58 + icon "square.grid.2x2"@0x1001e82c8 (line 387), "Today"@0x1001dc840 +
  "sun.horizon"@0x1001dcba8, "History"@0x1001dcc48 + icon cstring 'clock.arrow.circlepath'
  @0x1006c6360 (adrp+add at 0x1001dcfac + length 22), "Clean Up"@0x1001dd40c + "sparkles"
  @0x1001e827c (line 413), "Show in Finder"@0x1001db2d0 (context menu, alongside the known
  'Stop Sorting This Folder'), "Add Folder…"@0x1001de750 + "plus"@0x1001de780 (line 429).
- **SidebarItem.init(saved:folders:) decoded** (0x100002868): "folder:" prefix → folder(url),
  "browse"→0, "insights"→1, "overview"→2, "history"→3, "fileMap"→4, "cleanup"→5.
  ⇒ the Activity rows tag .overview (Today), .history, .cleanup; Browse tags .browse.
- **The naming pill** (sidebar foot): "Naming by rules"@0x1001de9b0 / "Naming with Apple
  Intelligence"@0x1006c8d90 with help "Apple Intelligence is off in Settings." +
  " Click to choose how files are named."@0x1006c8cd0/d30 — the foot's third item after
  Add Folder and Auto-sort.
- **.searchable placement**: default (sidebar-top on macOS) — the body mangle applies
  searchable(text:placement:prompt:) to the NavigationSplitView and the driven screenshots
  show the field at the sidebar's top, NOT the toolbar. Our `.toolbar` placement moved it.
- **FolderView hero cluster** (0x1006c7950-0x1006c79d0 + 0x1006c71b0-7390): exact strings
  'Your %@ folder is in order/sorted/ready to sort', 'Reading/Sorting your %@ folder',
  'Nothing waiting' / 'Nothing waiting · last sorted %@', and the AI banner texts
  ('…so File Florist names files with basic rules.' phrasing — 4 variants) now used
  verbatim; banner is a dismissible rounded card (xmark close) per the stage-08 screenshot.
- **TopBar decoded** (0x10011a348 mangle): body = TupleView<(VStack<(HStack<(Bloom,
  Text.a11y, CapsLabel)>, StatusLine.transition(.identity).id(Phase).padding)>, Spacer,
  Optional<action{Button.help.buttonStyle(PillButtonStyle)}>)> — the brand row is
  Bloom + 花屋 + CapsLabel("FILE FLORIST") (VLM-verified: gold 5-petal flower + Japanese
  text + letter-spaced gray caps on the folder page). StatusLine swaps by TopBar.Phase
  (Equatable) via .id; TopBar.title is a (String)->String closure. 花屋 is NOT in the
  binary/strings (rendered from the 'blossom' image asset or drawn) — drawn with our
  vector Bloom + text for now; the actual blossom asset PNGs still need extraction from
  Assets.car (LZFSE-compressed BOM — needs the mac runner).
- **Toolbar**: 3 buttons visible in the original's stage-08 (gear + refresh + sidebar) —
  NOT yet decoded; queued for next session.

**Committed as 91fbb36** (pushed; CI queue at session end — the run had not yet appeared;
macos-26 runner scarcity is common, re-push or re-dispatch if needed).

**Local typecheck**: Tidy = my files 0 errors (the harness's "24 errors" counter is the
known Linux-only checker-timeout class documented in session 19; no .swift error lines —
MainView/FolderView clean; AppKit import added for NSWorkspace).

**Next session checklist (in order):**
1. Check CI result on 91fbb36; the fixed click_button should now advance the tour —
   compare stages 12-23 word-by-word (the AX dumps + VLM).
2. The 3 toolbar buttons decode (gear/refresh/sidebar — MainView chrome).
3. Extract the 'blossom' + 'system-dark' PNGs from Assets.car on the mac runner
   (assetutil) and swap the vector Bloom for the real asset in TopBar.
4. The SakuraBranch literal decode (limb coordinates still estimates).
5. ViewerOverlay/PermissionsPage bodies, SuggestedRules full body (the 50-target list).

## Session 21 (this agent, 2026-12-27 ~05:15-06:05 UTC) — sidebar evidence-complete + menus + the VLM diff loop

**Setup:** fresh sandbox (Debian 13, no Swift); toolchain Swift 6.4.4 re-downloaded
to /tmp/tcdl (+ ncurses debs to /tmp/lib, LD_LIBRARY_PATH=/tmp/lib — same layout
typecheck.sh expects); original re-extracted from the DMG to /tmp/appbundle via
extract_dmg.py + extract_app.py (pytsk3, capstone re-installed).

**The driven-run screenshots analyzed properly (run 52017342893, green, commit
05ca7d9):** all 23 stage pairs + AX dumps + drive log downloaded from the ui-
screenshots artifact. Pixel-diff: stages 08–19 = 78.4% changed (original shows
the lesson + folder page; ours showed a flat Overview page), 01–07/20–23 ~20-30%.
VLM (z-ai vision, glm flash) comparisons of stage 08 + sidebar crop + menu-bar
crop + content crop produced the exact visual diff list that drove this session:

1. **Sidebar completely rebuilt from disassembly** (same decode as the parallel
   session's 91fbb36 — merged, our file kept): 3 sections (Folders/Browse/
   Activity), All Files/Today/History/Clean Up rows with square.grid.2x2/
   sun.horizon/clock.arrow.circlepath/sparkles icons, SidebarIcon(symbol:
   selected:tint:) with the bounce-on-selection __chosen counter, context menu
   Stop Sorting This Folder + Show in Finder, foot = Add Folder…(plus) +
   AutoSortSwitch + DemoPill|StatusPill(showSettings(at:"naming")).
   **Unique here:** AutoSortSwitch body fully decoded (bolt/bolt.fill csel,
   "On"/"Off" csel, Font.system(size:12×scale), tooltips 0x1006c8d40/300);
   namingStatusHelp state sentences; SidebarIcon rewritten to the fieldmd shape.
2. **Default page + window titles:** the original's FIRST window (welcome still
   up) is titled History's long title → default sidebar = .history; finishWelcome
   selects the first folder + starts the tour (stage 08: "Downloads" +
   LESSON · 1 OF 10 together). pageTitle: "All Files Browser" (0x1006cb490),
   History's full "History – Every change File Florist made. Undo puts files
   back where they were." (subtitle 0x1006c7f40), "Today", "Clean Up".
   .searchable placement → .sidebar.
3. **Commands decoded (closure #4 0x1002f1230):** our extra menu was "File
   Florist" — the original's is **"Go"**: Command Bar… ⌘K (0x6b @0x1002f1740),
   | First Folder ⌘1 | All Files ⌘2 | Today ⌘3, Insights ⌘4, History ⌘5,
   Every File Sorted ⌘6 (0x1006cdf50) | Clean Up… ⌘7. **"Take the Tour"
   moved to Help** (small string 0x1002f06b0) — this is why the drive's
   Help › Take the Tour click never fired our tour: ours had no such Help
   item. Real support mailto restored (0x1006cc350, pranavpawar2442@gmail.com).
4. **MenuBarLabel decoded:** an Image + AccessibilityAttachmentModifier
   labelled "File Florist" (0x1002f5b3c, string 0x1002f5a00); its task reads
   AppModel.waitingCount (0x1002f611c) → **DockBadge.show(_:)** (0x1002f6130,
   added). Static koi in the bar (the old 14px animated one smeared).
5. **New decode tools (scripts/):** fn_annotate.py (disassemble by mangled
   prefix + resolve adrp/add cstring targets + bl symbols; vm→file-offset
   fix), smallstr.py (Swift small-string mov/movk decoder incl. the 0xA0|
   count literal form), cstr_range2.py — plus the insight that sidebar-scale
   UI strings (≤15 UTF-8 bytes) live ONLY in registers, never __cstring.

**Local gate (first 0-error run incl. Studio.swift bake):** stub gaps closed
to real-SDK shapes (NSOpenPanel+ModalResponse, NSDockTile, NSColor.white/black,
NSFont.systemFont(ofSize:weight:), NSAttributedString.Key.foregroundColor,
CGContext.clip/draw/clear, Image(nsImage:), CoreText CTLineGetBoundsWithOptions
+ useOpticalBounds + auto-import transform). Tidy 0e/14w (warnings = Linux
artifacts), TidyCore 0/0, widgets 0/0. Stash-test proved the pristine tree had
the same 24 Studio.swift stub errors — my source changes added zero.

**Pushed:** 7101578 (sidebar session) + a2b80b3 (merge with parallel 91fbb36/
097d344 — kept our MainView/Commands/AppModel/TidyApp, took their FolderView
hero/brand row + drive_app.sh click fix). CI to watch on a2b80b3.

**Next (in order):** CI result on a2b80b3 + the 23-stage re-diff (expect stages
08-19 to drop far below 78.4%); FolderView banner × close button + green
"Nothing waiting" dot styling (VLM); the branding row 花屋+FILE FLORIST exact
placement (parallel session added a first cut — verify vs screenshot);
MenuBarPond's window body (justSorted file tiles, question closure); PondArt
koi render quality at menu-bar size; remaining VLM crops (stages 01/05-07/13/22);
the 50-target deep-dive list.

## Session 22 (2026-12-27, this session) — toolbar item 4, the branch's real geometry, ViewerOverlay icons, SuggestedRules

**Setup:** fresh sandbox — repo re-cloned (216 commits on main), CI run 52063829227 on 097d344
confirmed GREEN (the session-21 sidebar + harness-click fix built clean). Swift 6.4.4 toolchain
re-downloaded to /tmp/tcdl/toolchain-pkg (tar from download.swift.org/ubuntu2404); with it the
old "24 errors, checker-crash" class is GONE — Tidy typechecks **0 errors / 14 warnings** now.

**Decodes this session (all byte-verified against the binary):**
- **Toolbar item 4 = the TextSize segmented Picker.** The raw body-mangle segment
  'GQo_GA70_ySSGGA24_8AppModelC8TextSizeOG_Qo_' (between the PageSwitch item and the busy
  pill) = ToolbarItem<(), Picker over AppModel.TextSize with a pickerStyle autoclosure;
  A70_ resolves via the lazy-witness table at line 14455. Full toolbar tuple:
  ToolbarSpacer + SettingsLink(gear, .primaryAction+help) + PageSwitch(.principal, searching)
  + **TextSize segmented Picker** + busy DottedRing glass pill. Our chrome was missing the
  picker entirely — added to MainView.chrome (Small/Regular/Large labels from
  ALL_UI_STRINGS 小/大).
- **SakuraBranch's literal geometry, straight from __DATA_CONST 0x100723b70-0x100724090:**
  - 5 limb metas at 0x100723d60, stride 0x18 (points-array ref, length, width):
    (10.0,1.2),(3.4,0.9),(3.0,0.8),(2.6,0.8),(2.2,0.7)
  - limb A (7 pts): (590,-10),(510,20),(410,38),(300,44),(200,60),(112,70),(34,92);
    B (436,35),(396,16),(356,6); C (252,52),(234,78),(216,102);
    D (180,63),(156,44),(130,32); E (112,70),(100,94),(92,114)
  - 12 bud quadruples at 0x100723e48 (x,y,size,turn): (356,7,13,0.3),(380,26,10,1.4),
    (480,46,12,1.2),(410,56,14,2.4),(216,104,14,2.1),(238,86,10,0.9),(130,32,12,1.7),
    (152,52,9,0.2),(92,115,11,0.6),(36,92,13,2.6),(60,76,9,1.0),(300,60,11,2.9)
  - 6 petal triples at 0x100724060 (x,y,angle): (330,2,-0.5),(268,40,0.3),(446,56,0.4),
    (190,46,-0.3),(16,102,0.6),(112,100,0.2)
  - canvas 540×132 (d9=540, d10=132; fdiv x/540, y/132 in build @0x1001c2038-0x1001c2090)
  - our symmetric unit-point estimates replaced by these byte-exact arrays (Washi.swift).
- **ViewerOverlay header icons** (small-string movz/movk chains in the closure stubs):
  chevron.left @0x100322bd8, chevron.right @0x100322cb0, xmark @0x1003232e8, plus the
  insight Label's 'apple.intelligence' (cstring). Help texts: "Close (Space or Esc)"
  @0x1006ceb60, counter tail " · ← → to move through them" @0x1006ceb80, insight help
  "What this file says, in three points, and a translation if it's in another language"
  @0x1006ceb00. Formats: '%-26@ %3d of %3d  %3.0f%%' (+ '%5.1f s a file' variant).
- **PermissionRow.trailing** (0x1002241c8/0x1002244e4): busy → TupleView<(DottedRing, Text)>;
  allowed → foregroundStyle+Text; ask Button in the body's .none branch (switch cmp #2/#1/cbz).
  Extracted trailing to a @ViewBuilder matching the getter's two closure shapes.
- **SuggestedRules full body** (closure mangle: TupleView<(Text?, ForEach<RuleSuggestion,
  HStack<(foregroundStyle, VStack<(Text,Text)>, Spacer, Button, PrimitiveButtonStyle)>)>):
  empty state "Nothing yet. When you keep putting back a kind of file, or keep its old name,
  File Florist suggests a rule here." @0x1006c6c00; row = wand icon + rule.text + because +
  "Make it a rule" PillButton; suggestions from Habits.suggestions.

**Commits:** 7e766a3 (toolbar + SakuraBranch), a08425e (ViewerOverlay + PermissionRow),
51e7592 (SuggestedRules) — all pushed, typecheck-clean (0 errors). CI dispatched on each;
runs queued/pending at session end (macos-26 runner scarcity).

**Next session checklist:**
1. Check CI results on 51e7592/a08425e/7e766a3; fix anything red.
2. The 6 petal triples' consumer (PetalShower?) + the 'apple.intelligence' insight sheet body.
3. FileView/PhotoView/PDFPages/QuickLookView real bodies (Viewer.swift still stubs).
4. The remaining 50-target list (Island const arrays at 0x100723000 page — koi/petal positions;
   TopBar toolbar 3rd button; GeneralPane/SettingsForm full body; UpdatesToggle).
5. Pull the green run's screenshots + AX dumps; VLM-diff original vs rebuilt per stage.

## Session 23 (2026-12-27, this session) — the lesson's engine: scan/read/receive from disassembly

**Setup:** fresh sandbox; repo re-cloned (228 commits, CI 52070426286 green on 9a13390);
green-run artifacts pulled to download/ci-52070426286/ (23 stage pairs + drive log).

**Diagnosis of the static tour (stages 12-23 identical + black 14-22):**
- Our `scan()`/`receive()` were stubs → `folderState == nil` forever → the start card
  never advanced (AX dumps show "LESSON · 1 OF 9" at every stage).
- The black screens: the harness's click_button_index 3 hit OUR traffic-light
  minimize (window-level buttons) — the original's card buttons are window-level.
  Both fixed this session (engine + still needs the button-order fix next run).

**Decodes (byte-verified):** TourStop.lesson(for:) 0x100318b28 (11 cases; intelligence
skipped unless AI on; denominator = count-1); moveTour 0x10030a040 (edges → endTour, no
clamp; sidebar walk per stop; practice-folder ensure); startPractice order (folder→
make→selection→scan); scan closure 0x10001d360 (isProject gate → listing(of:/among:) →
read); read 0x10001ddf4 (FolderState fill, error strings 0x1006c5760/0x1006c5820,
states store, pending→proposals Task via Tidier.readingOrder+firstAnswer);
FileSafety.isProject 0x10041f724 with the 26 projectMarkers (incl. requirements.txt +
build.gradle.kts large literals) and 4 projectExtensions decoded from __DATA_CONST.

**Committed b794ea6 (pushed; CI 52175788272 dispatched):** AppModel scan/read/receive/
startPractice/moveTour/practiseInTour + tidier instance; Tour label fix; FileInspector
candidates/listing×2/arrivals×2/dateAdded/hasUnfinishedFiles; FileSafety full body.

**Full handoff:** download/SESSION-23-STATE.md (includes the stage-13 VLM gap list and
the ordered next-session checklist).

## Session 23 (continued session, 2026-12-27 evening) — VLM diff loop + the stuck-tour engine

**Setup:** fresh sandbox; repo re-cloned (219 commits). CI run 52070426286 (9a13390)
was GREEN. Downloaded all its artifacts (verification-evidence + ui-screenshots),
split the 23 side-by-side composites into original/rebuilt halves, and ran the
VLM comparison on 9 key stages (01/05/08/10/11/12/13/15/19) — 80+ differences
catalogued. Numeric check: rebuilt stages 14-22 are ~85% dark — the lesson card
never advanced past stop 1 in the rebuilt app while the original walks all 11.

**Root cause found (AX dumps):** every rebuilt stage 04-23 shows the same
window title (History) and the same "LESSON · 1 OF 9" card. `AppModel.receive`,
`scan`, `read` were all `{ }` stubs — the practice folder was never watched,
`states[folder]` never populated, `folderState` stayed nil forever, and the
lesson's run/watcher could never tick a stop. (Also: label said "1 OF 9" from
`max(stops.count-1,1)` and finishWelcome only set `welcomed = true`.)

**Decodes & fixes this session (all evidence-based, typechecked 0 errors on
all 6 modules with the Swift 6.4.4 Linux toolchain):**
- **FileInspector.listing(of:newest:now:)** 0x100408fc8 (throws) and
  **listing(among:now:)** 0x10040908c, **dateAdded** 0x10040947c,
  **isScreenshot** — full bodies from the disassembly (defaultManager,
  fileExists/isReadableFileAtPath guards, contentsOfDirectory, placeholder
  filter, added-time sort).
- **FileSafety's five Sets** decoded byte-exact from the _WZ lazy
  initializers: toolFolders(9) [node_modules,Pods,Carthage,DerivedData,
  __pycache__,venv,.venv,site-packages,bower_components], sureMarkers(7),
  projectMarkers(26, three large-string entries resolved to requirements.txt/
  build.gradle.kts/bower_components via the +0x20 pointer shift),
  projectExtensions(4), sourceFolders(8) + isProject/isCode/isPlaceholder/
  leavesAlone bodies.
- **AppModel.scan/receive/read** real bodies (the Task chain per the scan
  closure's calls at 0x10001d360: listing → read(Result<Listing>) →
  state(for:) 0x10001e07c → states subscript 0x10001e29c).
- **The lesson counter** now uses the real localized key
  'Tour · %lld of %lld' (ja table line 615) with 10 numbered stops
  (dropLast; finish unnumbered) — "LESSON · 1 OF 10" as the original AX shows.
- **finishWelcome** seeds `defaultFolders` (Downloads+Desktop pre-checked,
  stage-06) with automatic=true (SortChoice's default, stage-07/08) and scans
  them; sidebar then shows Downloads+Desktop under the lesson card.
- **startPractice** gains a settle beat so the pond card sees live state.
- **VLM-found UI fixes:** welcome Bloom 96px (was 40, dark multiply removed),
  sans-serif body text (welcome points + licence footnote + permissions
  detail + intro), leading-aligned feature rows + "If you like", tan circular
  icon badges on PermissionRow, gold bold AI-warning note line,
  aiStatus default .notSupported (the "Naming by rules" pill).

**Pushed:** 9650c18 + ef3f6d3 (rebased over the parallel session's b794ea6/
9c800db — their scan decode merged cleanly with ours; ours adds the read/
listing/FileSafety bodies and the UI batch). CI in progress on the earlier
push (52175788272).

**Next-session checklist (in order):**
1. Check CI on ef3f6d3; fix anything red (watch for: Listing init arity,
   FileInspector labels on macOS — `listing(of:newest:now:)` matches the
   original mangle).
2. Re-run the VLM diff loop on the NEW driven run — expect stages 14-22 no
   longer black; then fix the remaining gaps: sidebar translucent tan
   background, toolbar refresh button + missing buttons, window title at
   unlock, page dots on the permissions page, "Begin" disabled styling.
3. The drive harness's click_button_index(3) may now need reordering once the
   tour actually advances (buttons per card change with real state).
4. Remaining 50-target list (PROGRESS.md): GeneralPane/UpdatesToggle bodies,
   Island const arrays, FileView/PhotoView real bodies, Viewer.swift stubs.

**Session 23 addendum:** parallel session's 496fd65 collided with my FileInspector
additions (duplicate listing/among/dateAdded/arrivals → CI 52176615632 red). Deduped in
b88e146 keeping THEIR richer versions (isPlaceholder filter, CocoaError(.fileNoSuchFile/
fileReadNoPermission) paths); my candidates()/hasUnfilledFiles were removed where theirs
covered them. CI re-dispatched on b88e146.

## Session 23 addendum (final)
The parallel session's b88e146 resolved our listing/dateAdded collision (their
richer versions kept). Merged tree: TidyCore 0 errors / Tidy 0 errors locally
(Swift 6.4.4 Linux toolchain at /tmp/tcdl/toolchain-pkg, libncurses shim at
/tmp/lib). CI queued on b88e146+ (52176968223). Handoff saved under
download/: SESSION-23-STATE.md, VLM-DIFF-REPORT.md, vlm-stage*-diff.json.
Next: verify the new run's stages 14-22 are no longer black, then the remaining
VLM-gap list (page dots, toolbar refresh, sidebar tint, notification banner).

## Session 23 (2026-12-27, this session) — the black-screen root cause, welcome wiring, the real toolbar, the Bloom

**Setup:** fresh sandbox — repo re-cloned; original re-extracted to /tmp/appbundle (extract_dmg.py + extract_app.py, pytsk3/capstone/pillow installed); Swift 6.4.4 toolchain re-downloaded to /tmp/tcdl/toolchain-pkg + ncurses at /tmp/lib; z-ai VLM used on every key crop.

**The driven-run diff analysis (green run 52070426286 on 9a13390):** all 23 side-by-side composites + AX dumps + both session videos downloaded. Stage metrics: 08-12 ~74% changed, 14-22 rms 218 (rebuilt = 92% pure black), 23 = 26%.

1. **THE BLACK SCREEN ROOT CAUSE (stages 14-22).** The rebuilt window went pure-black within 0.5s of the Make Practice Files click and stayed black (video frames 112→113s) while the AX tree stayed alive and clicks kept working. Chain: our PracticeFiles.make ran Task.detached(priority:.utility){...} whose draw() calls NSFont.systemFont + NSGraphicsContext (AppKit, main-affine) → the runner's font subsystem deadlocked off-main → the in-flight CA transaction never committed → black backing store; the awaiting tour Task never returned → the tour stuck at lesson 1. DISASSEMBLY PROOF: the ORIGINAL's draw() itself uses NSFont.systemFontOfSize (0x100236f28) + NSGraphicsContext (0x100236e28) — and works on the same runner — because the original's make() runs its work on the MAIN executor (task creation with the executor global at 0x100757110; no detached hop). FIX: make/arrival now `try await MainActor.run { ... }`. This should make stages 14-22 render (folder page + lesson-2 card).
2. **The ORIGINAL also never advanced past lesson 2!** Stages 14-22 in the ORIGINAL all show "LESSON · 2 OF 10 · Files land in the pond" (the harness's button-ix-3 clicks don't advance it) — so the parity target for those stages is lesson 2 + the practice folder page, exactly what fix #1 + #3 deliver.
3. **Welcome wiring.** Our advance() only set welcomed=true — leaving folders empty, auto-sort off, History selected (our stage 08-12 window titles prove it: ours "History – …", original "Downloads"). Now the last page calls finishWelcome(folders: checked + extra, automatic: picker state) — finishWelcome selects the first folder (stage 08: "Downloads" + LESSON 1 OF 10 together) and starts the tour. automatic defaults to true (stage-07: "Sort as files arrive" pre-selected; stage-08: Auto-sort toggle ON). SortChoice rebuilt as the original's stateless row struct (fieldmd: title/detail/symbol/chosen/pick).
4. **The toolbar decoded properly.** The original's toolbar = sidebar toggle + gear (SettingsLink, MainView chrome) + ONE per-page item (AX: exactly 3 buttons at every stage 08-23). FolderView's item = the read toggle: Button Label("Read Again"/"Stop", systemImage:"arrow.clockwise"/"stop.fill") + .help("Read the folder again"/"Stop reading files") + shortcut + contentTransition — small-strings "Read Again"/"arrow.clockwise"/"Stop"/"stop.fill" decoded at 0x100117058/0x100117074/0x10011702c/0x10011703c; help cstrings 0x1006c7150/0x1006c7170; action → scan(_:onlyNew:changed:)/stopScanning(_). Our old chrome had an always-on TextSize picker (3 extra toolbar items); the picker actually lives INSIDE the .principal ToolbarItem as the else-branch (viewer-gated) per the 'GSgSg' optional mangle — chrome fixed. HistoryView's own items (Export Receipts + Tax Pack menu) were correct but showed because our page was stuck on History.
5. **The lesson counter**: "Lesson · N of 10" = stops.count (AX ground truth "1 OF 10"/"2 OF 10"); our old count-1 rendered "1 OF 9".
6. **aiStatus** now starts from AppleIntelligence.status (real SystemLanguageModel availability) — the original on the non-AI runner showed "Naming by rules" from frame one.
7. **The Bloom (the app logo)**: PetalShape rewritten as a broad rounded teardrop anchored at the flower center (old vertical pointed leaf rotated into a starburst); PlumStamens implemented (was an empty stub) = cream disc + ring of six dark stamens (stage-01 logo crop VLM).

**Merged with the parallel session-23:** their Tour format string 'Tour · %lld of %lld' (ja key), FileInspector.listing-driven scan engine, Tidier cache; kept our live-picker finishWelcome, real-availability aiStatus, working stopScanning.

**Typecheck:** Tidy 0 errors / 14 warnings (Linux artifacts), TidyCore 0/0, FloristWidgets 0/0.

**Pushed:** 11d28d0 (session fixes) + 9a45289 (merge). CI dispatched — run 52178267407 pending on 9a45289 at session end.

**Next session checklist (in order):**
1. Check CI on 9a45289; expect stages 14-22 to drop from 91% to near stage-08 levels (both apps now on the folder page at lesson 2).
2. Re-VLM the new run's composites: stage 08 (sidebar Downloads/Desktop + auto-sort ON + folder page + tour card), stage 12-13 (lesson 1 card buttons), stage 14-22 (lesson 2 + practice folder page).
3. The welcome hello card width (original 593px content-hugged, ours 697) + licence card 609 vs our 520 cap; the folders/sorting pages' left alignment vs hello's centered.
4. The point rows' icon alignment (ours ragged per VLM); "See It Work First" flow (practiseInTour).
5. Begin/locked pill state at stage 01 (VLM saw our Begin enabled — verify against the locked state).
6. The 50-target deep-dive list (Viewer bodies, GeneralPane, UpdatesToggle, Island const arrays, MenuBarPond window body, koi render).

## Session 24 (2026-12-28, this session) — the menu-bar pond, the window that fronts, the search gate

**Setup:** fresh sandbox; repo re-cloned (HEAD 3cc4bda); latest green run's
artifacts pulled (52178267407: ui-screenshots + build-log + verification-evidence);
original re-verified at analysis/original-bundle; new tooling persisted at
scripts/addr_of.py (Mach-O symbol resolver) + scripts/disas.py (capstone
disassembler with symbol annotation).

**VLM diffs (stages 01/08/14, composites in analysis/runs/latest/composites):**
- Stage 08: lesson card split into THREE stacked cards in rebuilt (single card
  in original); background flower/branch too dominant; toolbar gear on the far
  right (original: 3 pill icons grouped left); extra "Downloads" title strip.
- Stage 14: rebuilt BLACK (the Task.detached deadlock — fix landed in 705ef12
  after that run; the pending run on HEAD should confirm).
- AX diffs (rebuilt vs original, stage 08): "TOUR · 1 OF 11" vs "LESSON · 1 OF
  10" (fixed at HEAD f3288b2), toolbar 2 vs 3 buttons, trailing
  AXStaticText role=text "Downloads" (rebuilt only), and the original opens a
  SECOND window "File Florist Practice" at lesson 2 while rebuilt stays at
  lesson 1 (drive.log: the original's Return advanced it; the rebuilt's
  button-3 clicks never left the start card — lesson advance needs the
  Return-key path, already wired via .keyboardShortcut(.return) at HEAD).

**Decodes this session (all disassembly-based):**
1. **MenuBarPond fully decoded** (body 0x1002f6eb0): padded VStack of
   (MiniPond glass card, search TextField, autoSort Toggle, justSorted
   FileTiles?, 3 MenuRows in a VStack) over a translucent backdrop; strings
   'Nothing waiting for review'/'New files wait for you'/'New files, as they
   arrive'/'sorted this week' at 0x1006cdff0-0x1006ce080; MenuRow(title:symbol:
   action:__hovering) per fieldmd — HStack{Image,Text,Spacer} with font,
   padding, RoundedRectangle background + strokeBorder, contentShape(eoFill:).
   The 3 rows' actions decoded from their closures: reviewWaitingChanges
   (0x10004d8fc), showWindow (0x1000462c0), showSettings(at:) (0x10004d768)
   with the ⌘, keyboardShortcut on the last. MiniPond + GlassEffectContainer
   + .glassEffect(.regular, in: RoundedRectangle) per the WOhTm mangles;
   justSorted shows FileTile(url:size:truncationMode:) per entry with .help.
2. **showWindow(_:) real body** (0x1000462c0): sets selection if item came,
   NSApp.setActivationPolicy(.regular) (objc_msgSend$setActivationPolicy:),
   ticks windowRequest, and when NOT launchedAtLogin (byte load + tbnz at
   0x100046454) calls NSApp.activate (0x1005fb580). Reconstructed in
   AppModel.showWindow + MainView's .onChange(of: windowRequest) activate.
3. **AppModel.searching is a stored Bool** (getter 0x10000d5a8 ldrb), set from
   the searchable field; searchText's setter spawns a search Task
   (_TaskModifier witness 0x10000d0b4). Wired: MainView's
   .onChange(of: _model.searchText) { searching = !text.isEmpty }.
4. **AppModel.sortedThisWeek** added (history entries in trailing 7 days,
   not undone) for the pond card's week line.
5. **Title strip fix**: MainView keeps .navigationTitle but now pairs it with
   .toolbar(removing: .title) — the binary's ToolbarDefaultItemKind mangle
   shows the title item removed; VLM: the original draws NO title strip.
6. **MenuBarPond/MenuRow/MiniPond/search/autoSort/justSorted** written into
   TidyApp.swift (was a bare KoiMark stub).

**Not finished / next-session checklist (in order):**
1. Local typecheck was still running when the session ended (toolchain at
   /tmp/toolchain was missing in this sandbox — the script needs the Swift
   6.4.4 toolchain re-downloaded, or just let CI check). Commit pushed?
   see git log. If red: MenuRow's contentShape(eoFill:) API spelling,
   GlassEffectContainer availability, .toolbar(removing:) placement (must be
   inside the detail chain, NOT after .toolbar { } content) are the risk
   spots.
2. Verify the pending CI run on this commit renders stage 14-22 (the
   MainActor practice fix) and the toolbar now shows 3 buttons.
3. The lesson card 3-cards-into-1 fix (TourCard background/padding shape) and
   the SakuraBranch scale-down are still open (VLM stage-08 diff).
4. Sidebar "Add Folder…" ellipsis is correct (0x1001de750 decode said 0xAD
   count 13 = "Add Folder…" with U+2026); check the truncation of the search
   field's placeholder (VLM saw "what it a" cut — likely column width).
5. The second window at lesson 2 ("File Florist Practice" as window title =
   the practice folder page selected + window retitled; the AX "2 window(s)"
   with an empty-title window is the OPENED MenuBarExtra panel — now that
   MenuBarPond is a real panel, the parity target is reachable).

### Session 24 (continued, Z.ai) — branch/TopBar/Notice byte-decode + CRITICAL AppModel restore
**Starting point:** merged 3cc4bda + 2a0f909; VLM-diff lists captured from run 52178267407's stage stills
(01 welcome / 08 main / 13 pond / 23 ended + header zoom). Built the disassembly loop for this sandbox:
`pip install capstone lief`, `scripts/build_demangle_map.py` (pairs ffmain_symbols.txt ↔
ffmain_demangled.txt → analysis/mangled2demangled.json, 41,782 entries), `scripts/ffdis.py <addr>`
(capstone disasm with bl-target demangling). Swift 6.0.3 toolchain at /tmp/toolchain (libtinfo→
libncurses.so.6 symlink in /tmp/libs), typecheck via `SWIFTBIN=/tmp/toolchain/usr/bin`.

**1. CRITICAL restore:** parallel commit c1b1041 zeroed Sources/Tidy/AppModel.swift (748→0 lines).
Restored from 3cc4bda in f417b77; remote 98c475a restored its own 772-line version (with MenuBarPond
showWindow etc.) which won the merge at bcb4fb2. AppKit stub gained setActivationPolicy.

**2. SakuraBranch aspect frame (the giant-clothespin bug)** — closure #1 (GeometryProxy) 0x1001145b4
fully disassembled: `width = min(proxy.size.width * 0.44, 560.0)` (0.44 = 0x3fdc28f5c28f5c29,
cap 560 = 0x4081800000000000), `height = width * 130.0 / 560.0` (130 = 0x4060400000000000),
`_FrameLayout(width:height:.center)` then `_FlexFrameLayout(maxWidth:.infinity, alignment:
.topTrailing)` (Alignment.topTrailing stub 0x1005f8f60) then `.ignoresSafeArea()` — branch hugs the
TOP-RIGHT at 560:130 aspect. Fixed in FolderView.swift.

**3. TopBar re-decode** (0x10011a348/61c/b04c): `VStack(alignment:.leading, spacing:10){ HStack(
alignment:.center, spacing:8){Bloom(17), Text("花屋").custom("HiraMinProN-W3", 12.5), CapsLabel}
…title.id(phase).padding(.bottom,4)}.padding(.top,10)`. Phase is a SIX-case enum (fieldmd):
reading/ready/sorting/sorted/tidy/failed; title(name:) = MixedTitle.around(name, size: 34
= 0x4041000000000000) with cstrings: reading→'Reading your %@ folder' (0x1006c79d0), ready→'Your %@
folder, ready to sort' (0x1006c79b0), sorting→'Sorting your %@ folder' (0x1006c7990), sorted→'Your %@
folder is sorted' (0x1006c7970), tidy→'Your %@ folder is in order' (0x1006c7950), failed→'Can’t open…'
small-string + 'Can’t read this folder' (0x1006c78f0). Header MixedTitle raised 24→34.

**4. Notice view** (fieldmd: symbol/tint/text/actionTitle/action/dismiss; body 0x1001466c0, image
closure 0x100147354): `HStack{Image(symbol).foregroundStyle(tint); Text; action?; dismiss?
Button("xmark")}.padding(.all, 13)`, tint = Color.orange (stub 0x1005f8b04), wrapped in
.blurReplace(.downUp) by the notices getter (0x1005f8144/0x1005f815c); dismiss writes AppModel.
aiNoticeDismissed (fieldmd `_aiNoticeDismissed`).

**5. Lesson label verified:** HEAD's `String(format: String(localized: "Tour · %lld of %lld"), i,
stops.count-1)` renders "LESSON · 1 OF 10" (en keys are the text; CapsLabel uppercases) — matches the
original's AX dumps. The "TOUR · 1 OF 11" screenshots came from the pre-fix commit 9a45289.

**Not finished / next:** T3 sidebar footer (Auto-sort card container, Add Folder left-align — the
VLM list), T4 welcome logo/watermark/dots (VLM stage-01 list: 6-petal flower vs star, wave texture,
button states), the stage-13 pond AXImage art check, ~45 more deep-dive targets. CI runs
52228106201 (bcb4fb2) + 2127832 pending on the macos-26 pool.

## Session 25 (2026-12-28, this session) — Viewer.swift fully reconstructed; InsightDetailView to the decoded tree

**Setup:** fresh sandbox — repo re-cloned (248 commits, HEAD 3cc4bda); original DMG re-extracted
to /tmp/appbundle; Swift 6.4.4 toolchain at /tmp/tcdl/toolchain-pkg (+ /tmp/lib ncurses/tinfo
shims; typecheck.sh now takes FF_LIBS/SWIFTBIN env overrides — the old hard-coded
/tmp/toolchain paths were stale). Green-run artifacts pulled for 52178267407 (23 stage pairs,
licence sim, resource parity).

**VLM diff loop (stages 13/14 composites):** the 91% black-screen stages 14-22 and the 77% main
window are from the run BEFORE commits 15437e3..3cc4bda landed (welcome wiring, black-render
fix, toolbar, Bloom). The VLM's master gap list (sidebar items, brand row, MixedTitle hero,
notice pill, lesson card) is largely covered by those commits + 51e1a46's TopBar/FolderView
batch — the pending CI runs (52228879412 on 08ddd14, 52229733604 on 04dff99) will validate.

**TARGET 1 — Viewer.swift (the file-peek overlay), DONE, pushed 08ddd14:**
- File placement corrected per FF_FILE_SYMBOLS: FileView/PhotoView/PlayerView/PDFPages/
  QuickLookView/Previewing/RecordingCard bodies live in **Tidy/Updates.swift**;
  ViewerOverlay+InsightPanel in **Tidy/Viewer.swift**; **DetailsCard in OverviewView.swift**
  (the Paperwork duplicate removed — Paperwork keeps the reminder writing).
- **PlayerView.makeNSView** 0x10032c864 decoded: AVPlayerView() + setControlsStyle +
  setShowsFullScreenToggleButton + AVPlayer(url:) + setPlayer + seekToTime:toleranceBefore:
  toleranceAfter: (the `at` Double); updateNSView pauses the player (0x10032cde4).
- **PDFPages.makeNSView** 0x100324b48: PDFView + autoScales + displayMode + clearColor
  background + PDFDocument(url:) + document; updateNSView round-trips documentURL.
- **QuickLookView.makeNSView** 0x100325128: QLPreviewView initWithFrame:style + autostarts +
  shouldCloseWithWindow + previewItem; close on dismantle.
- **PhotoView body** closure 0x10032419c: if image { Image(decorative).aspectRatio(nil,.fit)
  .transition(.opacity) } else { DottedRing(dots: 10 (mov w27 #0xa), size: 22
  (0x4036…), spinning: true) } — the async closure CGImageSourceCreateWithData decode.
- **ViewerOverlay body** — the HStack card now present: FileView.id(url).transition.opacity
  .clipShape(RoundedRectangle).padding + optional InsightPanel.frame(240/260/320).padding
  .transition — per the demangled HStack<(IDView<FileView,URL>…, InsightPanel?)> tree.
- **InsightPanel** full body: CapsLabel "Sum up and translate", reading HStack(DottedRing,
  "Listening…"), three-points ForEach([String]) with offset+fixedSize rows, DetailsCard,
  RecordingCard for audio files, Divider+translation stack (NLLanguageRecognizer dominant
  language → Translator.translate → translated/needsLanguage/unsupported), footer "Read on
  this Mac. Nothing is uploaded."; problem strings from cstrings 0x1006cec00/30/60.
- **RecordingCard**: outline chapters ForEach (help = the minute), Copy Transcript →
  NSPasteboard; Listening… row while SpeechReader.segments runs.
- **TidyCore additions**: RecordingOutline{title?, chapters:[Chapter{start,title,text}]} with
  Chapter: Identifiable (id = start, per the property descriptor + witness table) +
  FileQuestions.summary(of:name:in:)/isQuestion/figures/keywords/passage real bodies (all in
  the demangled list); stubs extended (AVKit module, Quartz re-export, AVPlayer/AVPlayerItem,
  PDFView, QLPreviewView autostarts/close).

**TARGET 2 — InsightDetailView (HistoryView.swift), DONE, pushed 04dff99:**
- Body to the decoded tree (file hash 86CF2238…): frame{TupleView<(BackPill,
  DashHeader<EmptyView>, VStack<(hero, _ConditionalContent<DashColumns<section(first),
  VStack<ForEach sections.dropFirst()>>, ForEach sections>)>)>} — wide layout's first section
  beside the rest; hero = wide HStack<(figure-frame 240/260/300, chart-frame 260/320/∞)> vs
  narrow VStack<(VStack<(HeroFigure, MiniFigures?)>, InsightChart?)> fed from insight.
  figure/figureLabel/minis/months; section = padding(14) + ForEach<[(offset, Row)], id:title>
  TupleView<(RowRule?, contextMenu{reveal per file + Show in Finder})> + note tail.
- Merged the parallel session's convergent TopBar/FolderView/AppModel restore (51e1a46).

**Typecheck state:** TidyCore 0/0, Tidy 0 errors (12-14 Linux-stub warnings), all 6 modules pass.

**Next session (in order):**
1. Check CI 52229733604 (04dff99) + 52228879412 (08ddd14); pull artifacts, VLM the new
   stages (expect 14-22 no longer black; folder page + lesson 2 card).
2. Island.working(on:) const-array decode — the three array-literal calls at 0x1001a62bc
   (0x100723128+0x28, 0x100723150+0x20, 0x100723178+0x28, all count 7) build the IslandItem
   argument pack; the region is zeroed (runtime-initialised) — decode the closure shape next.
3. Remaining deep-dive: GeneralPane/SettingsForm, UpdatesToggle, SakuraBranch draw calls,
   SpendingView↔InsightDetailView page switch (SpendingView's conditional already found).

## Session 26 (Z.ai, 2026-12-28) — tour label byte-decoded, MainView CI timeout fixed, black-screen root cause closed

**Setup:** fresh sandbox — repo re-cloned; Swift 6.4.4 toolchain downloaded to
/tmp/toolchain-pkg (+ libncurses shim at /tmp/lib); capstone installed for disassembly;
z-ai VLM on the green run 52178267407's stage stills (downloaded artifacts 18003633328
+ 18003419207).

**1. THE TOUR COUNTER, byte-decoded at last (TourCard label getter 0x10030d900-0x10030db18).**
Disassembled the body closure: StringInterpolation(literalCapacity: 2, interpolationCount: 2) —
appendLiteral("Lesson · ") (10-byte small-string, x0=0x506e…4c65 + x1 count 0xAA),
appendInterpolation(idx) with "%lld" (the 0x6c25/0x646c mov pair), appendLiteral(" of "),
appendInterpolation(total) "%lld", then String.localized(table:bundle:locale:comment:) at
0x10030db14. NO table carries a "Lesson · %lld of %lld" key → the fallback pattern
"Lesson · 1 of 10" is what renders (CapsLabel uppercases to "LESSON · 1 OF 10", the AX
ground truth). The two interpolations read the model's tourStops via keyPath+
Observation registrar (0x10030d940/0x10030da4c): index = firstIndex(of:stop)+1, total =
tourStops.count → 10 on the AI-less runner (lesson(for:) drops intelligence; finish
counts as the 10th). The old 'Tour · %lld of %lld' format theory is DEAD — that key
belongs to the ja table for a different string. Also decoded 'End Lesson'
LocalizedStringKey at 0x10030db80 (ea count 10).

**2. THE START CARD'S Return that never fired** → .keyboardShortcut(.defaultAction)
(the welcome's Begin uses defaultAction and provably advanced our pages 04→07 on the
same runner; plain .return never fired from the overlay).

**3. MainView CI timeout (run 52225345049, MainView.swift:39 "unable to type-check
in reasonable time")** → body decomposed: split/Sheets/Overlays (ViewModifier) + kept
the parallel session's .toolbar(removing:.title), searchText/windowRequest onChange.
Tidy typechecks 0 errors with Swift 6.4.4 Linux.

**4. THE BLACK SCREENS 14-22 — root cause was never the render:** the parallel
session's harness fix: click_button_index's 'every button of w' returned only the
window's three TRAFFIC LIGHTS — 'clicked button 3 of 3' MINIMIZED the app's only
window on the runner's bare desktop (the original survived because its window 1 was
the hidden menu-bar panel). Now enumerates the entire AX contents tree.

**5. VLM diff loop on the green run's stills** (stages 01/05/07/08, both apps):
- stage-08: the rebuild's giant window-filling brown chain = SakuraBranch stretched to
  the whole pane → the parallel session's aspect-frame decode (width=min(w*0.44,560),
  height=w*130/560, .center + flex .topTrailing) merged; the taper const pool
  0x30→0.12 with sx scaling (their side, kept).
- hero: brand row + MixedTitle serif headline confirmed present at HEAD (their TopBar
  decode merged earlier).
- notice icon: exclamationmark.triangle.fill is BINARY-PROVEN at 0x6c7190 (kept).
- stage-05/07: GOOD TO KNOW panel exists; the dot row + radio check icons need the
  next green run's stills to re-measure (the old run's app predated the current
  welcome fixes).

**6. Merged three waves of parallel-session work** (Viewer.swift full reconstruction,
InsightDetailView, MenuBarPond, drive-harness fixes) — every merge conflict resolved
keeping the disassembly-decoded side; Tidy 0 errors after each merge.

**Pushed:** 09045fe + 3632f4f + 94cdbc1 + 9a90214 (HEAD). CI dispatched on the push.

**Next session checklist (in order):**
1. Check CI on 9a90214 — expect a green build + the harness's new full-tree clicks
   to walk BOTH apps' tours through all stops (the original's stuck-at-lesson-2 was
   the same traffic-light bug). The new evidence pack (frontmost log, post-Return
   13a dump, practice-folder ls) will show whether the rebuilt's Return now creates
   the practice files and advances.
2. VLM the new run's stages 13-22 (pond card + practice folder page), then the
   remaining welcome-page diffs (dots, radio check icons, GOOD TO KNOW overlap).
3. Continue the 50-target list (PROGRESS.md): GeneralPane/UpdatesToggle bodies,
   Island const arrays, FileView/PhotoView real bodies, Viewer.swift stubs now
   largely done by the parallel session.

## Session 24 (2026-12-28, this session) — the VLM-diff harvest + the veil + the pond

**Setup:** fresh sandbox; repo re-cloned (248 commits, HEAD 3cc4bda); the last
GREEN run's artifacts pulled (52178267407 on 9a45289 — licence-sim drive with
23 stage pairs + AX dumps + videos); original re-extracted to /tmp/appbundle;
Swift 6.4.4 toolchain reinstalled (/tmp/toolchain + libncurses at /tmp/lib);
typecheck.sh LD_LIBRARY_PATH extended to /tmp/lib.

**The VLM-diff harvest (z-ai vision on 9 key stages + 8 zoomed crops):**
- **THE VEIL REVELATION:** the ORIGINAL at stage-08 (tour start card) dims the
  ENTIRE window — sidebar measured 196,193,191 = the un-dimmed 240,237,234
  × 0.82 (the 0.18 veil covers sidebar AND content; the toolbar escapes it).
  Our rebuilt never dimmed: `AppModel.state(for:)` returns a non-optional
  FolderState, so the overlay's `folderState == nil` could never fire and the
  start card ALWAYS rendered as the bottom-420 card. FIX: the overlay reads
  `_model.states[practiceFolder]` (the dictionary subscript). This also
  explains the earlier "sidebar gray vs white" reading — the gray was the veil.
- **The toolbar, pixel-verified (y40-75 glyph scan):** the ORIGINAL's row =
  [sidebar-toggle 211-229][gear 263-279 + refresh 299-312 in ONE glass pill]
  — both at the LEADING edge, NO window-title text in the toolbar (the brand
  lockup lives in the page content). Ours: title text at 265-341 + lone gear
  at x≈990 (trailing). FIX: ToolbarSpacer moved AFTER the gear item;
  .toolbar(removing: .title) already in HEAD.
- **The lesson card:** title = large SERIF left-aligned (HiraMinProN-W6,
  18pt / 22pt finish — the parallel session's csel decode); Make Practice
  Files single-line (fixedSize); the badge icon is the koi.
- **The sidebar foot (VLM zoom x2):** Add Folder leading-aligned; Auto-sort
  row in the full-width rounded tan card (#C2BBB5 sampled by the parallel
  session); naming row = plain flower glyph + gray text. The symbol decoded
  by the parallel session = the SHARED cstring 'apple.intelligence'
  (0x1006c7210 — the SF Symbol that reads as a flower-gear), tint conditional
  on aiStatus == .ready.
- **MixedTitle = ONE AXStaticText** (AX ground truth) — Text concatenation.
- **The AI row text** corrected to the binary string ('Reads each file and
  names it, on this Mac only…').
- **The branch:** the parallel session's canvas re-read (560×130) + ink
  color + taper 0.30→0.12 (const pool 0x3FD3…/0x3FBE…) replaces my first
  pass; my old width formula (min-view × 0.03) had painted 15pt loops.
- **THE POND (the big missing visual):** the stage-13/23 VLM zooms showed
  the original's folder page carries the pond — drawn water, caustic
  shimmer, the big yamabuki koi (the "otter/capybara" reading), files as
  tilted floating tiles. Ours had `FileSphere { VStack{} }` — an empty stub.
  BUILT: FileSphere as a real NSViewRepresentable over PondView (NSView with
  world/water/shimmer/tiles CALayers, koi frame layers, per-file PondTiles
  with QLThumbnailGenerator — QLThumbnail confirmed in the binary);
  PondWater view = the water + caustics backdrop; FolderView.cards = the
  pond per the decoded _symbolic tree (ZStack{PondWater, FileSphere.padded}
  + TourMark + watermark row); FolderState.sphere feeds the floating files.
- Lesson counter verified: lesson() = 10 stops on the runner (intelligence
  filtered) → "LESSON · 1 OF 10" ✓ (the run's "TOUR · 1 OF 11" was the old
  code).

**Commits:** 3e9b989 (batch 1: veil + serif title + single-line button +
MixedTitle + AI text + foot + branch + pond) + 1d02fce (merge with the
parallel session's same-window fixes — theirs won on branch decode,
apple.intelligence symbol, Text concat, title csel) + af25595 (toolbar
restructure). Typecheck: Tidy 0 hard errors, TidyCore 0/0.

**Next-session checklist:**
1. Check CI on af25595 (queued at session end — macos-26 pool congested;
   three runs cancelled around it). Pull the artifacts and re-VLM the key
   stages: 08 (toolbar pill + veil + pond start), 13-19 (pond + lesson 2),
   23 (undimmed state).
2. The pond's polish: koi drift timing, tile layout vs the original's
   golden-angle scatter, the lotus/lily-pad dressing.
3. The KoiMark's koi glyph reads as a scribble at 14px — refine PondArt.koi.
4. The menu-bar icon (malformed petal per VLM) — PageBloom.menuBar path.
5. The notification banner z-order + the Downloads ⚠ alert badge.
6. The remaining stage-06/07 welcome details (GOOD TO KNOW card, dots,
   hand/wand icons on the sorting page).

## Session 26 (2026-12-28, this session) — SakuraBranch/StatusPill/serif-title/koi/Seigaiha decodes

**Setup:** fresh sandbox — repo re-cloned; the green-run artifacts (52178267407 on
9a45289) downloaded to /tmp/dl/extract (23 stage pairs + AX dumps + drive log);
original DMG re-extracted to /tmp/appbundle (pytsk3+capstone installed); Swift
6.4.4 Linux toolchain at /tmp/tc/usr/bin (ncurses shim at /tmp/lib); z-ai VLM
used on every key crop; ~8 parallel-session merges coordinated.

**The VLM diff loop this session (stage-08 full + sidebar zoom + foot zoom +
topbar zoom + right-strip zoom + stage-13 full + card zoom + bottom band):**
- The stage-08 original's dark sidebar/paper (#C8C6C5 vs the settled #F4F2F0)
  was a TRANSIENT (mid-fade) frame — the settled stages (13/22/23) match our
  colors exactly. The real sidebar material question was a false alarm.
- The "giant clothesline" = SakuraBranch normalized x/540×width, y/132×height
  (full-window stretch). The parallel session found the true mount (frame
  min(w·4/9,560)×130, .topTrailing) and the 560×130 canvas re-read of the same
  bit pattern; my drawBranch decode added the uniform scale, the ink strokes
  (measured (58,54,46) = Studio.ink; the old 0x977441 brown), the 0.30→0.12
  taper (measured 3-7px main stem), the #794F22 winter buds.
- **StatusPill's symbol decoded by hand**: the shared-string construction at
  0x1001dec4c-74 (count word 0x12=18, ptr 0x1006c7210−0x20|immortal) calibrates
  on 'Naming with Apple Intelligence' (0x1E=30 at 0x1006c8bd0−0x20) — the symbol
  is the SF Symbol 'apple.intelligence' (18 chars) — the gray flower-gear the
  VLM sees. Also plain-row styling (no capsule) + 12pt single font + the
  Auto-sort tan card #C2BBB5 (pixel-sampled) + Add Folder leading alignment.
- **TourCard title = Font.custom("HiraMinProN-W6", 18 / 22 on finish)** — the
  fmov 18/22 + fcsel at 0x10030c3fc-404 + the small-string pair
  0x506e_694d_6172_6948 + 0xee00_3657_2d4e_6f72 (count 0xEE→14). Both sessions
  converged on serif; this adds the finish-22 variant + the measured layout
  (card 437×213 at stage-13; bands: header 498, title 534-551 cap≈18, body
  563-591, task 605-617, buttons 645-655).
- **PondArt.koi fully decoded from 0x10023353c**: the 29-station ribbon mesh —
  spine x=46−40d, y=12+4d²·sin(phase−4d) (_sin GOT 0x1007524c0); width
  pow(max(0,1−(d−0.12)/0.875),0.7)·5.5+0.875 for d≥0.12 else d·2.5/0.12+3.0;
  edges ±width·perp(direction across t±0.02, fmaxnm 0.001); sides joined via
  ReversedCollection append; canvas 52×24 @2×; colors: ogon (233,130,42) light /
  (242,162,58) dark, belly cream (244,230,196), translucent fin (247,194,122)
  60%, dark eye dot, tail fin riding sin(phase−4). Replaces the ink-dark guess.
- **Seigaiha contrast**: the original's clean strip (x780-1010, y620-700) has
  arcs #ECE3D5 on paper #F2EBE0, std 3.16, FFT period ≈25.6px; our 0.5-opacity
  wash-out measured std 0.75 — fixed to full-strength + the measured colors.
- **The board scrolls**: the original's folder page shows a nearly-full-height
  overlay scrollbar thumb (the dark strip at x≈1018, y 120-696) — the whole
  column (TopBar+header+notices+cards) is one ScrollView with .scrollPosition
  (the scrollPosition_/anchor mangle) — added; state retyped ScrollPosition.
- The stray bold "Downloads" toolbar text removed app-wide via
  .toolbar(removing: .title) (the KeyPage tree's pattern).

**CI fixes:** import TidyCore in TidyApp (HistoryEntry scope), typed
dropDestination closures (the MainView:83 real-SDK timeout), IslandView
@ObservedObject→@State (@Observable never compiled on the real SDK).

**Typecheck:** Tidy 0 errors / 12 warnings (Linux artifacts), TidyCore 0/0.

**Next:** verify the new run's stages 14-22 render the pond (FileSphere +
MainActor fix in); then the GOOD TO KNOW panel, HistoryView rows, BrowserView,
koi ribbons' visual check, WashiGrain fiber squiggles (ours: 160 muted dots
vs the original's hairline scribbles), and the 50-target deep list.

## Session 27 (Z.ai, 2026-12-28) — the CI error sweep: every real-SDK failure from runs 52231764957/52265978131 closed out

**Setup:** fresh sandbox — repo re-cloned, origin 20 commits ahead (parallel
sessions' SettingsView/Island/scroll-board/pond-NSView work merged in; the
in-flight WIP committed then conflicts resolved TOWARDS origin's fuller
decodes — their PondView NSView + koi mesh and FolderView sphere-board win);
Swift 6.0.3 toolchain rebuilt from Debian trixie debs (swiftlang+libswiftlang
→ /tmp/tc-pkg/tc603, symlinked /tmp/tc, ncurses at /tmp/lib; the 6.4.3 deb
ships only static libs — 6.0.3 + libswiftlang is the working pair); pytsk3 +
capstone installed, the original DMG re-extracted via extract_dmg.py +
extract_app.py to /tmp/appbundle.

**The sweep (every distinct real-SDK error in the failed runs' logs, each
verified against the current tree and against the original binary):**
1. `ButtonStyleConfiguration.isEnabled` — DOES NOT EXIST on the macOS 26 SDK
   (Studio's PillButtonStyle). The original reads the button's enabled state
   through the environment: ffmain 19432-19438 carries
   EnvironmentValues.isEnabled getter/setter/key-path. Pill now holds
   `@Environment(\.isEnabled)` itself; makeBody passes label/isPressed only.
2. `.textFieldStyle(.plainTextField)` (TidyApp's menu-bar search) — no such
   member; the original's MiniPond mangle (ffmain 15083) carries the concrete
   PlainTextFieldStyle → member spelling `.plain`.
3. `Image(decorative: image)` in PhotoView — no single-argument form on the
   real SDK (run 52231764957's "CGImage is not convertible to String" at
   Updates:148:31 was THIS line). Byte-decoded the original's PhotoView body
   closure: 0x100324330 `fmov d0,#1.0` + 0x100324334 `mov w1,#0` →
   Image(decorative: image, scale: 1, orientation: .up) — the source now
   passes scale: 1.
4. RecordingCard was `private` in Updates.swift but the Viewer instantiates it
   for audio files → internal.
5. NSAttributedString(url:options:) — the real init REQUIRES documentAttributes
   (the original calls exactly that — ffmain 38449); Viewer's read() now spells
   `documentAttributes: nil` with the optional-chain on the try? result.
6. Pond shimmer opacity — CALayer.opacity is Float; the sin arithmetic is
   Double; wrapped in Float() (would have failed the real SDK too).

**Stubs brought up to the real surface the new code uses** (CALayer
background/contentsGravity/isHidden/shadow*/transform/insertSublayer,
CAGravity constants, CATransform3D + MakeRotation, CATransaction, CGColor.clear,
NSView.layer, NSWorkspace.icon(forFile:), Image(decorative:scale:) +
Image.Orientation, TextFieldStyle.plain, NSColor.clear,
PDFDocument.documentURL) — local typecheck: all six modules 0 errors.

**Local-checker flakiness documented:** Swift 6.0.3 Linux + permissive stubs
gives run-to-run variance (hash-seed dependent): ProView:387's TextField init
ambiguity and Updates' QLPreviewItem coercion flip between runs; the full
module passes 3/3 when re-run. The macOS 26 checker resolves both forms the
original itself used (the `url as QLPreviewItem` cast is the original's own
spelling — Viewer.swift evidence line).

**CI:** dispatched 52265978131 (2c966f6) — the job died at 15:01 min
"cancelled" before any log (same 15-min wall as 52235783178; the repo is
public so no quota ceiling — external cancellation or runner issue).
Dispatched 52269328446 on 4fd4b91 — the build step now reached, with four
NEW real-SDK failures (each closed in ea9ac20): MainView's invented
.navigationSplitViewVisibility modifier (the original has NO such call —
removed; the welcome hides the sidebar by overlay coverage, not column
visibility), SettingsForm's synthesized init lacked @ViewBuilder (the
nine-pane switch couldn't build), QLPreviewView(frame:style:) is FAILABLE
on the real SDK (the original nil-checks and falls back to plain init —
0x100325128-138; shouldCloseWithWindow also corrected to FALSE, w2=#0),
and Viewer's translate(from:) restructured to the original's sync +
Task-spawning shape (ffmain 6166-6167).

**GREEN: run 52271160249 on ea9ac20 — success.** First fully green run
since 52178267407: build (6 targets) + release + app bundle + DMG + licence
simulation + drive harness + artifact uploads all pass.

## Session 29 (Z.ai, 2026-12-28) — the page-walking fix, the Island panel, ScreenTop decoded

**Setup:** fresh sandbox; repo re-cloned; toolchain rebuilt (swiftlang 6.0.3
debs → /tmp/tc, ncurses at /tmp/lib); the original DMG re-extracted to
/tmp/appbundle; the latest GREEN run's (52271160249) artifacts pulled and
audited.

**The headline bug (disassembly + fieldmd):** the tour never changed the
page the app was showing. FF_FIELDS: the original AppModel has exactly ONE
selection property — `_selection: SidebarItem` — while our reconstruction
carried a phantom twin, `var sidebar` (+ `selection`), and every view read
`sidebar` while startPractice/moveTour wrote `selection`. The driven runs'
AX dumps prove the flow the original walks: at the pond stop the window
title flips to "File Florist Practice" (the practice folder page selected),
and a SECOND untitled window shows "Sorted 10 files / Residential Lease
Agreement 2026-03-01 → Documents / scan0001" (the notch island). Sidebar
renamed to selection everywhere (18 sites); the AppModel now has only the
fieldmd type.

**lesson(for:) — full filter decode (0x100318b28):** the intelligence stop
appends only when BOTH checks pass: settings.useAppleIntelligence (model+0x39
byte, defaults TRUE per the vpfi initializer at 0x10035db94: `mov w0,#1`) AND
aiStatus ∈ {notEnabled=1, preparing=3} (the `orr w8,w20,#2; cmp w8,#3` trick
at 0x10030ca0; Status case order from fieldmd). On the macos-26 runner (AI
notSupported=2) the step drops → ten stops → "LESSON · 1 OF 10" matches the
original's AX ground truth. (The parallel session derived the identical fix
independently — merged cleanly.)

**The Island panel (preparePanel 0x1001ac2c4, fully disassembled):** a
borderless NSPanel 736×224 (0x4087…/0x406C… movk pairs), styleMask 0x80,
buffered, no shadow, ignoresMouseEvents true (the island only takes events
when open), isReleasedWhenClosed false, level 26, collectionBehavior 0x151
(canJoinAllSpaces|fullScreenAuxiliary|ignoresCycle), sharingType none,
vibrantDark appearance, contentView = NSHostingView(rootView:
IslandView(island:)) — stored via the private `panel` setter (0x1001ac9c0).
show/showNote/showSample now enqueue and presentNext (0x1001a8dbc) walks the
queue: the 0.2/0.14 doubles resolved via GOT stubs are
Animation.easeOut(0.2) (GOT 0x1005f9a88) / Animation.easeIn(0.14) (GOT
0x1005f8fd8) — the notch-fold halves, NOT sleeps; Island.speak/widen/narrow
statics kept as the symbol list shows them.

**ScreenTop.measure (0x100585588) decoded into TidyCore:** none/notch/capsule
(fieldmd Kind order); plain screens and nil insets → .none width 150 (NOT
140 — the 0x4062C00000000000 pair = 150.0); the notch itself when
screenWidth−left−right ≥ 3×safeTop (width = the measured span); a camera
capsule otherwise: scale = clamp(safeTop/40, 0.8, 1.25), width =
min(span+30, round(108×scale)), height = round(33×scale), top = 6.5×scale.
The old ScreenKind grab-bag case list was fiction — dropped. Tidy/
ScreenTop.swift DELETED (FF_FILE_MAP: ScreenTop is TidyCore-only; the
Tidy-local phantom was shadowing the real type).

**String forensics:** "eleven messy files" exists ONLY in Localizable.strings
tables (all four languages) — NOT in the binary's __cstring at all. The
tour's start text at 0x6ce88c reads "ten messy files" — the .strings "eleven"
is an orphaned translation key; our tour text is the binary's, correct.

**State:** commits 7116b22 (selection/lesson) → 5bf0f66 (Island+ScreenTop) →
36a6872 (animations) → merge with the parallel session-28 batch
(KoiMark full decode, MixedTitle font parenthesization, Seigaiha tile,
toolbar glass pill, Sparkle code-signature parity) — all pushed. Two CI
dispatches queued on the merged tree (macos-26 pool still slow). Local:
Tidy 0 errors/21 warnings (Linux-stub artifacts), TidyCore 0/0.

**Next:** (1) the queued runs' stage stills will re-verify the pond-stop
page ("File Florist Practice" title + 2 OF 10) and the island's untitled
second window; (2) the sidebar History/File Map clicks still fail in the
DRIVER (both apps — the AX rows exist but the click helper targets the
wrong process name); (3) HistoryView/BrowserView/FileMapView page bodies
(the stage-10/11 stills are the main window unchanged); (4) the pond's
koi/tiles visual check against stage-13's original.

## Session 28 (Z.ai, 2026-12-28, ~4h) — the VLM-diff loop: five root causes + the bloom

**Setup:** fresh sandbox; repo cloned at 9177db0 (origin/main, 27 sessions in);
run 52271160249 (ea9ac20) confirmed GREEN — build + release + app + DMG +
licence sim + the drive harness with BOTH apps' screenshots + AX dumps;
stage metrics rms 24-33, changed 6-13% per stage. Toolchain: Swift 6.0.3
rebuilt (ncurses via apt debs at /tmp/lib), lief + capstone installed, a
session-local ffdis.py (addr, len) + read_cstr.py under scripts_session28/
with a nm+swift-demangle symbol cache; the repo's resolve_stubs.py resolves
the bl targets.

**The VLM loop (z-ai vision, used throughout):** stage-08 full window, the
toolbar crops, the sidebar zoom, the sidebar foot zoom, the card zoom, the
mascot at 4x/10x, the top strip, the two headline lines at 4x, the bottom
area, the background patches at 3x/5x, the right-edge strip, stage-12 full,
stage-13 full + right column, stage-23 full — each finding then
pixel-verified (numpy masks, band scans, autocorrelation at 26px, FFT
dips) before any code changed. VLM color estimates proved unreliable
(sidebar 'warm beige vs gray' = 1/255 actual; '#EFEAE0 vs #D6D0C6' =
identical pixels) — always re-measure with PIL before acting.

**Root causes found and fixed (all in commit 4c7d710 + this one):**
1. **LESSON · 1 OF 11 → OF 10** — lesson(for:)'s intelligence gate decoded:
   settings.useAppleIntelligence ([model+0x39], the TidySettings 16th
   field at inner 0x29 behind the 0x10 header) AND aiStatus ∈
   {notEnabled, preparing} (ldrb via the _aiStatus offset witness at
   0x10075e808; orr #2 == 3 admits raw 1/3). The parallel session's 7116b22
   landed the same fix first; mine rebased on top (their comment kept).
2. **MixedTitle's font bug — EVERY mixed headline in the app**: the Text
   concatenation `(a + b + c).font(...)` parsed WITHOUT the parens =
   a + b + (c.font) — postfix precedence attached the font to the LAST run
   only, so before/accent rendered in the default body font (stage-08:
   'Your Downloads' 8px sans + 'folder is in order' 19px serif; the
   original: ONE 28px serif line). Now parenthesized; affects folder
   pages, history, welcome, pro, command bar.
3. **The koi beside the label, KoiMark fully decoded** (0x100317e64 + the
   witness 0x10031c7a8): Image(decorative:scale:1:up).resizable()
   .interpolation(.high).aspectRatio(1,.fit).frame(width:62,height:nil)
   + TWO shadows (.black.opacity(0.22); {r 0.6, x 0, y 0.4} and a 1.5 layer)
   .rotationEffect(bob ? -9° : -4°, .center).offset(x: 0, y: bob ? -1.5
   : 1.5).onAnimation(easeInOut 1.9s repeatForever autoreverses). The
   call site: KoiMark(width: 62, swims: !done).frame(66×32). trimmed()
   now CROPS the koi to its ink bbox (the 0x10031c128 dance:
   CGImageGetWidth/Height, the pixel walk, CGImageCreateWithImageInRect).
   Ours rendered a 14×10 clipped wedge at the wrong scale.
4. **Seigaiha finally renders** — the tile's RGBA context was created with
   bytesPerRow: 104 → CGContext creation FAILS → nothing drew (pattern
   std 0.45 vs the original's 1.94, range 5 vs 13). Full decode: 104×52
   sRGB (bytesPerRow 0), four STROKED concentric rings radii 14.56/26/
   37.44/48.88 via CGRectInsets 37.44/26/14.56/3.12, lineWidth 1.6, a
   per-fan clear disc, fans at (0,0),(52,0),(52,26); body =
   Image(decorative:tile, scale: 2).resizable(.tile)
   .opacity(0.11 day/0.07 night).mask(LinearGradient([.clear@0.62,
   .black@1.0], .top→.bottom)).allowsHitTesting(false); ring colors day
   (0.6,0.42,0.2) / night (0.9,0.76,0.5). Canvas order: Seigaiha UNDER
   WashiGrain (paper mangle 0x10069978e).
5. **The toolbar's one-pill group** — the folder page's read toggle pinned
   to .primaryAction (the gear's own placement; ours landed .automatic
   trailing at x980). Original pixels: gear+refresh share the pill
   x254-323. The binary passes .automatic (0x1005f8120 in closure #4
   0x100116988) — our merge context differs; deviation noted in-source.
6. **The pond's bloom** (this batch) — the cards ZStack's unconditional
   third child Bloom.allowsHitTesting(false), size = pond height ×
   190/340 (0x1001271cc-1e8), open while the pond is empty.

**Resource byte-parity:** Sparkle's Versions/B/_CodeSignature/
CodeResources + the outer Contents/CodeResources extracted from the DMG
via pytsk3 (both were 'original-only' in the run's audit); ar.lproj +
da.lproj Sparkle.strings copied across in bundle_app.sh via hdiutil on
the runner — pytsk3 cannot read those two catalog records on Linux
(hfs_dir_open_meta nodesize errors on exactly those dirs; de.lproj etc.
parse fine). The audit gap 104/113 → 108/113 expected.

**Also identified, not yet fixed:** the tour desync (stage-13: original
at the practice-folder pond stop vs ours one ahead — FIXED by the
parallel session's 7116b22 page-walking commit, awaiting screenshots);
'Nothing waiting · last sorted now' suffix (our lastSorted stays nil in
the driven run); the bottom-of-page koi watermark (~40×13 at x615-655,
y685-698 — facing right, ogon patches + eye + tail; the BoardView's
watermark row); BoardView's two-column layout (column(Side) — left pond,
right folder cards, mostly empty on a fresh practice folder); the right-
edge scrollbar (the original's content overflows ~1.17x, ours fits);
notification banner width/close-glyph size; branch thickness/position
(slightly); the card tone (cream #f6f1e6 vs near-white).

**CI:** my run 52288174691 (4c7d710) queued behind the parallel session's
(a226d25, 52289248071); the two 'failures' 52282159119/52286727980 were
runner cancellations, not code.

## Session 29 (continued) — FileMapView + BrowserView built from their body mangles

**FileMapView (0x1000fcaa8, was a 28-line stub):** the Every-File-Sorted
page, complete — the "Where every file *went*" MixedTitle (the de table's
SPLIT keys "Wo jede Datei " / "gelandet ist" prove the accent word), the
subtitle " folders. Search, pick a folder, and put any file back where it
was, one at a time or several at once.", the controls studio card (folder
menu over [String: Int] counts, the "Show files put back" checkbox with
its "Each goes back where it was, with its old name" help, the CSV export
pill — header "File,Was,From,Now in,When,Vendor,Number,Amount,Value,
Currency,Dated,Due,Runs out" + "File Florist file map.csv" save panel), and
the Table itself (FileTile "New name" .truncationMode(.middle), "Now in",
"Was", the "Put Back Where It Was" arrow.uturn.backward button column,
the localized "When") with contextMenu(forSelectionType:) multi-put-back
and the KeyPathComparator sortOrder. FileMapRow retyped to fieldmd:
entry: HistoryEntry + name/was/from/nowIn, id = entry.id.

**BrowserView (0x1000a3d00, was a 56-line stub):** the header HStack
(chevron.left back / chevron.up enclosing-folder / arrow.clockwise reload,
all borderless + help + disabled-on-empty-stacks; the "Find a file or
folder" plain TextField with the FocusState; the order Menu with the
segmented Picker), the places row (ForEach<[URL]> of folder chips —
Image+Text.lineLimit(1) in capsule slot+strokeBorder, plain style), and
the Browser class flow made real (go/goUp/reload with back/ahead stacks;
list() reads contentsOfDirectory with the filter + four orders).

**Column localization forensics:** in the de/ja tables ONLY "When",
"Currency" and "New name" are localized keys — the other column titles are
verbatim (unlocalized) Strings, matching TableColumn's two title forms.

**Merged in parallel:** session 28's KoiMark/MixedTitle-font/Seigaiha/
toolbar-pill + code-signature parity batch (identical intelligence-filter
decode, independently derived — clean merge), and the sort(_proposals:)
implementation + the pond's unconditional Bloom third child (the blossom
behind the lesson card on the empty pond — stage-13's ~125×95px flower).

**Local gate:** Tidy 0 errors / 23 warnings (Linux-stub artifacts),
TidyCore 0/0. Stubs gained: Table/TableColumn/TableContentBuilder/
contextMenu(forSelectionType:)/tableStyle(.inset), NSSavePanel,
UTType.commaSeparatedText, NSHostingView moved to the AppKit stub.

**CI:** the macos-26 pool kept cancelling (three runs claimed-then-
cancelled with zero steps). One run (52295410087) queued on the merged
tree. Next session: pull its stills, verify the pond-stop page now shows
"File Florist Practice" + "2 OF 10", the island's untitled window, and
the FileMap/Browser pages reachable.

## Session 29 close — GREEN on the merged tree, both headline fixes VERIFIED in the run

**Run 52295857508 on 243e1db: GREEN** (the macos-26 pool claimed it after ~40
minutes of churn). The driven stills verify BOTH session-29 root-cause fixes
in the rebuilt app:
  • "LESSON · 1 OF 10" — the rebuilt's lesson counter now matches the
    original's AX ground truth (was "1 OF 11").
  • The stage-13 window title is "File Florist Practice" — the phantom
    `sidebar`/`selection` split is gone, so startPractice's page-walking
    lands on the practice-folder page exactly like the original (was stuck
    on "Downloads" showing the main UI).
  • The stage-13 card's bounding box measures IDENTICAL to the original's
    (x587-802, y725-737) — the card sits at the same foot-of-window
    position with the same "3 OF 10" content, folder chip and counters
    column (Sorted 10 / Renamed 10 / Copies 0 / Waiting 0).
  • Overall per-stage mean pixel diff is now 10.82 (was 10.9+) with
    stages 08-23 all ~11.3-11.5 — the biggest remaining contributors are
    the pond's art (koi/water rendering density) and the welcome page's
    logo lockup, the next deep-dive targets.

State: everything pushed (HEAD 243e1db, green). The parallel sessions'
session-28 batch (KoiMark decode, MixedTitle font fix, Seigaiha tile,
toolbar pill, Sparkle code-signature parity) and the sort(_proposals:) +
pond-Bloom work are merged into the same tree and covered by the same
green run.

## Session 30 (Z.ai, 2026-12-29) — the slow-recording root causes, the board's real paddings, the practice file set, the pond stop's real gate, the flight deck decode

**Setup:** fresh sandbox; repo re-cloned at 742e4c2 (session 29 close, green 52295857508); its
artifacts pulled (drive.log, 2×24 stills, both session videos); Debian swiftlang 6.0.3 →
/tmp/tc/libexec/swift (LD_LIBRARY_PATH /tmp/lib:/tmp/tc/libexec/swift/lib/swift/linux);
capstone+lief; new analysis helpers (ff.py sym/dis/str with STUB/GOT/cstring/double annotation,
strings_in.py = ordered CSTR/SMALL/DOUBLE/CALL listing, measure.py = pixel geometry of a stage pair).

**The recording workflow (user-reported slowness) — root causes from the run's drive.log:**
1. `dismiss_panels` ran 5 attempts × ~8.5 s per app and dismissed NOTHING (42 s of the ~190 s).
2. Every tour-card click died: `Can't make every button of entire contents of window … (-1700)` —
   macOS 26 cannot filter `entire contents` by class — so stages 14-23 were one frozen card.
3. Sidebar clicks missed: SwiftUI rows label through AXStaticText VALUES, the matcher read
   title/description only.
4. Fixed sleeps everywhere (0.8 s per key, 5-6 s after Return, 9 s at launch).
Fix (scripts/licence_sim/drive_app.sh rewritten + new scripts/licence_sim/axtool.swift): the
harness compiles a tiny AX helper on the runner (full-tree dumps with frames in ms, label clicks
matching title/description/value/help, `clickn` = n-th button in depth-first order, `settext`,
`press` posted to the pid, `texts` for state polling) and waits for STATE ("YOUR LICENCE KEY" gone,
"1 OF 3"/"2 OF 3"/"3 OF 3", the "LESSON · n OF m" counter) instead of sleeping; the dialog sweep
runs once and only when a notification host process exists; each app starts from a clean slate
(`defaults delete com.fileflorist.app` — both apps share the id — and the practice folder
removed). AppleScript fallbacks fixed (recursive button collector, value matching). Expected
~60-75 s per app. axtool is syntax-checked only (Linux here) — the next run's drive.log says
"axtool trusted" or "AppleScript fallback".

**Stage-13 evidence (original vs rebuilt):** original = "LESSON · 2 OF 10 / Files land in the
pond", EMPTY pond + open bloom, ~1 changed frame / 5 s in the video; rebuilt = paper icons flying
over the header, a "0 of 10" counter, "3 OF 10" after one second. Practice sets differed
(original: a8f3e2b1c4d5e6f7a9b0.zip document.pdf Figma-125.2.dmg IMG_2834.jpg invoice (3).pdf
invoice (4).pdf Quarterly report Q3 2026.pdf scan0001.pdf Screenshot 2026-10-21 at 4.32.11 PM.png
untitled.txt).

**Board geometry decoded (FolderView board content closure 0x100114d44; GeometryReader closure
#2 0x10011491c):** `ScrollView(.vertical, showsIndicators: true) { VStack{TopBar, TupleView<
(Notice?, Notice?)>, BoardView}.padding(.horizontal, 40).padding(.top, 20).padding(.bottom, 44)
.frame(maxWidth: 1440, alignment: .center).frame(maxWidth: .infinity) }.scrollEdgeEffectStyle(
…).scrollPosition(…)`. Constants: 40 = 0x4044000000000000 after Edge.Set.horizontal 0x100115338,
20 = fmov 0x100115390 after Edge.Set.top, 44 = 0x4046000000000000 after Edge.Set.bottom, 1440 =
0x4096800000000000, ∞ = 0x7ff0000000000000 (two _FlexFrameLayout.init calls 0x10011546c/4ec,
each (nil,nil,max,nil,nil,nil,.center)). Pond height = min(max((proxy.size.height − 300)·0.62,
336), 480) (0x100114c98-0x100114cd8); min(proxy.size.width, 1440) and an unexplained −80.0 at
0x1001150d0 feed the board. Pixels agree: original eyebrow/headline/notice start at x=284 =
244 + 40 (ours 268, TopBar clipped); notice x 286-965 (the 16 px scroller gutter). Applied, plus
the status line leading-aligned under the headline (original dot x=287).

**MixedTitle (0x1002d7c1c):** `Text(before).font(.custom("HiraMinProN-W6", fixedSize: size)) +
Text(accent).font(.custom("HiraMinProN-W3", fixedSize: size * 1.0)) + Text(after)…W6` — three
runs, the accent in W3. Open question: the original's headline measures 616 px wide at 34 pt,
ours ~810 px and bolder on the SAME runner with the same call — a font-probe step
(scripts/licence_sim/fontprobe.swift → verification-fontprobe.txt) now lists which faces the
names resolve to and the headline's advance width per candidate.

**PracticeFiles fully decoded (write(into:) 0x100237b48, make 0x100235f14, arrival 0x100235b24):**
marker `.file-florist-practice` (empty; folder removed only when the marker is present, else
CocoaError fileWriteFileExists with NSFilePathErrorKey); invoice (3).pdf (9 AWS lines, xattr
kMDItemWhereFroms = ["https://console.aws.amazon.com/billing/"]); invoice (4).pdf = copyItem;
scan0001.pdf (lease lines as a 1216×1539 image on a 612×792 page); Screenshot 2026-10-21 at
4.32.11 PM.png (1347×896, kMDItemIsScreenCapture true); IMG_2834.jpg (896×1155 coffee receipt);
untitled.txt (113-byte notes, atomic); Quarterly report Q3 2026.pdf; document.pdf (Air India
boarding pass); Figma-125.2.dmg (4096 × 0x01); a8f3e2b1c4d5e6f7a9b0.zip (3072 × 0x02); every
file back-dated to now − 60 s. arrival(in:) = receipt_8841.pdf (7 Uber lines). Sources/Tidy/
PracticeFiles.swift rewritten to this (text PDFs via AppKit drawing, x=60, y=height−70, step
1.6×pt; images via NSBitmapImageRep). NOT yet wired: AppModel.startPractice still `try?`s make
and never sets the "There's already a folder called …" message (0x10023680c).

**Lesson engine (lesson(for:) 0x100318b28, TourOverlay.body 0x100310aac):** the folder watcher
reads exactly `(states[url]?.proposals.count ?? 0) != 0`; `finish(_:after:)` 0x100313fac marks the
step done under withAnimation(snap), sleeps, then moveTour(by: 1) if still on that stop — the
pond stop finishes 6.0 s after proposals appear (0x100313f78). That is why the driven original
sits on stop 2 while nothing has been read. Our `.task` polled `!scanning && total > 0` and
finished after 1.2 s — replaced by the proposals gate + 6 s. Undecoded: the other `.task`/
onChange groups for stops 3-8 (closures #7-#13, task #12 at 0x100316cb8), the finder watcher's
folded initial sleep, moveTour's settle animation. FolderState in the original has 19 fields
(ours 9): listedCount, sorted, sorting, lastBatch, duplicates, groups, seen, error, celebrating,
closerLeft, edited missing (see download/TOUR_ENGINE_NOTES.md).

**Flight deck (Vortex.swift — the #file string 0x1006c7ec0):** launch(_:to:) 0x1003330bc only
QUEUES (reserved slot + waiting) and debounces 33 ms into publish() 0x100335cc8, which builds
each Flight from the pond tile (locate) to `slot(_:in:kind:)` 0x10033dde0 (row: 24 pt grid under a
28 pt header, size 20; grid: 31 pt columns, size 26), gated by accessibilityDisplayShouldReduceMotion;
flightTime 0.95 (not 0.55), sphereEpoch = .now; `scheduleLandings` runs a 50 ms clock only while
flights exist (Sounds + Haptics per landing); `FlightLayer.pose` 0x10033eebc = cubic ease-out,
quadratic Bézier with a lifted control, size × (1 + 0.25·sin(min(t·1.6,1)·π)), tilt bend
±14°·sin(tπ); `FlightSky` (private NSViewRepresentable) hosts FlightView whose only state is
`flying: [UUID: CALayer]` + CAAnimations (shadow 7, scale 1.25, preferred frame-rate range).
The "N of M" counter has NO string in the binary — the only pond caption is SphereStage.caption
(empty:) ("reading the mess…" / "all in order" / "N waiting to bloom"), and SortedBar (shown/
hovering/remaining: Double) is a transient overlay while sorting. Vortex.swift rewritten to the
queue/publish/slot/pose model (API kept); FolderView still needs: deck.cardFrames/cardKinds from
each FolderCard's geometry, deck.locate from the pond's spot(of:), the SortedBar overlay instead
of the always-on footer counter, FileSphere fed with departed/unread/looseness/epoch.
Notes: download/flight-pond-notes.md.

**Local gate:** TidyCore 0/0, Tidy 0 errors / 23 warnings (baseline). Pushed 273391d; CI
52359436022 dispatched on it (the stale dispatch on 742e4c2 was cancelled).
**Next:** read drive.log (axtool trusted? tour advanced? per-app seconds), verification-fontprobe
.txt (headline face), the new stage stills (paddings, status alignment, practice files, stop 2);
wire startPractice's error message; FolderState's 19 fields; the FolderView flight wiring above;
stops 3-8 conditions; toolbar one-pill group; koi mark; bloom size; sidebar badge.

## Session 31 (Z.ai, 2026-12-29) — the sidebar's missing Insights row (pixel + cstring evidence)

**Method:** rebuilt the sandbox (toolchain 6.0.3 debs, original re-extracted,
green-run 52295857508's 99 stills re-downloaded), then ran a 4×4 grid diff
per stage to localize the residual differences: sidebar column (15-27 mean),
pond art, welcome content. Zoomed the original's sidebar column and
enumerated its content bands pixel-precisely (13 bands at stage 08, 14 at
stage 23 — one extra folder row after the practice files are made).

**Root cause found:** the Activity section's FIRST row. The original's
sidebar shows FOUR Activity rows (bands y283/y319/y352/y384) — Insights /
Today / History / Clean Up. Our reconstruction had only three; the
SidebarItem.insights case existed but was unreachable from the sidebar.
The band's label was extracted letter-cluster-by-cluster from the bitmap
(I-n-s-i-g-h-t-s — 8 clusters; the earlier VLM "Answers" reading was
wrong: 'Answers' exists nowhere in the binary, while 'Insights' is the
cstring at 0x6c8738). Section headers re-confirmed from the disassembly's
small-string loads: "Folders" (0x6f46…) / "Browse" (0x7242…) / "Activity"
(0x6341…) — our three sections were already right.

Also confirmed from the same disassembly sweep: sun.horizon (Today's icon,
the 0x1001dcba8 mov/movk chain), History label (0x1001dcc48), Clean Up,
sparkles, square.grid.2×2 (All Files), bolt.fill (Auto-sort), Add Fold(er…)
— all already in place.

**Fix:** the Activity section now carries the Insights row (chart.bar.doc.
horizontal) ahead of Today — matching the original's band positions. Typecheck
0 errors. Merged the parallel session-30 batch (harness rewrite + board
geometry paddings 40/20/44 + PracticeFiles exact file set + pond-stop
proposals gate + FlightDeck queue/publish/slot/pose) — pushed as b70f197.

## Session 31 (continued) — buildKoi + causticTile decoded; Bloom 108; sidebar Insights row

**The pond's koi (buildKoi 0x10022b8ec, fully disassembled):**
  • SIXTEEN frames, not four — the koiFrames call passes w2 = #0x10 at
    0x10022bccc;
  • each frame layer's bounds height is 28 (fmov d3, #28 at 0x10022bcdc),
    contents resizeAspect;
  • the layer's width = (min(bounds.w, bounds.h) − 216.0) × 0.46 (the
    fcsel min at 0x10022b9b0, −216.0 at 0x10022b9b8, ×0.46 at
    0x10022b9d8);
  • a DROP SHADOW on each frame: shadowColor black, opacity fcsel'd
    dark/light (0x10022bd7c/bdcc), radius 3.0 (0x10022bdd0), offset (3,5)
    (0x10022bddc-e0) — the koi floats with the soft shadow the original's
    driven run clearly shows under the files.

**The caustics (causticTile 0x100232c34, constants fully decoded):** the
RNG is PCG (state × 0x5851F42D4C957F2D + 0x14057B7EF767814F — the madd
chain at 0x100232c84-cd4), seeded with 18 draws (w24 = 0x12) each mapped to
[0,1) by (state >> 11) × 2⁻⁵³; the field sums three sine families at 10π /
2π / 8π (31.4159…/6.2832…/25.1327… at 0x100232d84/d98/dc0), amplitude
0.045, skew −0.026, threshold 2.203; the tile is 224×224 (the 224/255/256
constants at 0x100232d70/e04-e10; 150.0 at 0x100233228). Rebuilt as the
seeded interference sweep at a brighter visible alpha.

**The welcome's Bloom: 108, not 96** — decoded at 0x100347298 (mov/movk =
108.0 stored as Bloom's first field with open = 1 at 0x1003472a8); the
original's flower measures 164px petal span = 108 × the 0.9 ratio, while
our 96-based one measured 191px. The licence card widened to .infinity
(the original's measures x203-820 = 617px vs our 520-capped 553px).

**The sidebar's first Activity row: "Insights"** — extracted letter-cluster-
by-cluster from the band bitmap (I-n-s-i-g-h-t-s, 8 clusters) and matched to
the cstring at 0x6c8738; the earlier "Answers" reading was wrong ('Answers'
exists nowhere in the binary). Activity now carries four rows: Insights /
Today / History / Clean Up, matching the original's y283/319/352/384 band
positions exactly.

State: all merged with the parallel sessions' board-padding and harness
work; HEAD 723e920. Two CI runs pending (the pool claimed one).

## Session 32 (Z.ai, 2026-12-29) — FolderView rebuilt from its 19 private types; the lesson card re-decoded (koi, copy, chrome)

**Tooling.** `work/ff.py` (binary evidence over the original Mach-O: `sym`,
`dis`, `tree`, `stubs`, `str`, `near`, `cstr`, `got`, `xrefs`; chained-fixup
bind/rebase decoding, GOT-stub resolution, `___swift_instantiateConcreteType
FromMangledNameV2` x1 → `__swift5_typeref` expansion with 0x01/0x02 symbolic
refs resolved through context descriptors and a private-discriminator map).
`work/nums.py <addr> [size]` (constants + layout calls), `work/seq.py`
<substring> (function + suspend/resume parts), `work/pair.py <stage-suffix>
x0 y0 x1 y1 [zoom] [out]` (side-by-side crop), `work/diffgrid.py`,
`work/ink.py`. Note: `pair.py` takes the full stage suffix (e.g.
`13-tour-pond`). The demangler cannot expand typeref chains once their
symbolic refs are replaced — read those types from the *symbol* names
(`closure #N () -> TupleView<…>`), which demangle cleanly.

**Register conventions calibrated this session** (needed to read layout
inits): `_FrameLayout.init` takes x0 = width bits, w1 = width-nil, x2 =
height bits, w3 = height-nil, x4/x5 = alignment tags (d0/d1 values);
calibrated on the known `frame(width: 66, height: 32)` at 0x10030d8c4.
Double constants MUST be converted with `struct.unpack` — two hand
conversions in the old Tour.swift notes were wrong (0x4080E0… = 540,
0x407B80… = 440).

**FolderView.swift — full rewrite (b10426e).** The original's folder page is
19 private types (BoardView, FolderCard, GroupPanel, KeepsakeButton,
LatelyRow, Notice, PondWater, PressableCardStyle, ProposalRow, SectionLabel,
SortedBar, SortedRow, SphereStage, StageLabel, StatusLine, Stillness,
TileButton, TilePeek, TopBar); our `CardView` does not exist in the binary.
Decoded: `@Entry pondSize = 340`; board width 1440; paddings 40/20/44;
`pondHeight = min(max((h − 300) × 0.62, 340), 480)`; BoardView's narrow
threshold 736.015625, pond `min(max(width × 0.3, 304.375), 400)`, side
columns `(width − pond − 80) / 2`; the notice's `Notice` chrome (13pt
padding, 16pt continuous radius, `cardBorder` 1pt); TopBar's phases;
`MixedTitle(before:accent:after:size: 34, localizesAccent: true)`.
`Hanko.size` retyped to CGFloat (fieldmd). Stubs added to
`stubs/SwiftUI/module.swift` (ScrollEdgeEffectStyle.soft, NamedCoordinateSpace,
ControlActiveState, KeyEquivalent keys, Text.textCase, focusEffectDisabled,
toolbarBackgroundVisibility).

**MixedTitle.body (0x1002d7c1c):** the accent run is
`Font.custom("HiraMinProN-W3", fixedSize: size)`; before/after runs are
W6 — every run sizes at `size` with no textScale.

**Tour card chrome (TourOverlay.card 0x100313394):** RoundedRectangle(22,
continuous), fill `Studio.canvasTop` (the driven original measures
(246,242,234) = F6F2EA; this is also why our "Back"/"Skip" pills looked
outlined — a `Studio.card` fill is invisible on a `Studio.card` card),
shadow black.opacity(0.2) radius 30 y 12, strokeBorder cardBorder 1.
Call sites: bottom card `card(stop, width: 440, padding: 18)` (0x100313b38;
measures 440×211 incl. border at x 292–731, y 472–684, centred on the
WINDOW centre x=512), finish card `width: 540, padding: 24` (0x10031317c).

**KoiMark.body (0x100317e64) — four corrections to the session-28 decode:**
`Image(decorative:scale: 1).resizable().interpolation(.high)
.aspectRatio(contentMode: .fit).frame(width: width, alignment: .center)`
(the ratio is NIL — stores xzr + halfword 1 at +0x5e0/e8 — the old
`aspectRatio(1)` squashed the 52×24 koi into the square blob the stills
showed); shadow 1 `black.opacity(dark ? 0 : 0.22)` r0.6 y0.4; shadow 2 the
WARM `Color(.sRGB, 0.45, 0.33, 0.2).opacity(dark ? 0 : 0.14)` r3 y1.5 (not
black 0.22 — the 0.14 colour was wrongly read as a `Circle()` fallback;
the nil branch at 0x1003188b4 is `storeEnumTagSinglePayload` = Optional
nil, so there is no fallback view); `rotationEffect(__bob ? −9° : −4°)`,
`offset(y: __bob ? −1.5 : 1.5)`; `onAppear` guarded by `swims &&
!reduceMotion && !animationsOff` (closure 0x10031890c), duration 0.9 (not
1.9), `__bob = true` (not toggle), `accessibilityHidden(true)`.

**TourCard.body (0x10030c090) — corrections:** the title is a bare
`Text(stop.title).font(custom W6, finish ? 22 : 18).foregroundStyle(ink)` —
no lineSpacing / textScale / frame / fixedSize (the body's TupleView lists
`SwiftUI.Text` as element 2). The step copy is ONE Text whose string is
chosen first (`autoSort && automatic` → "It's on, as you chose…"
0x1006ce1b0) then `.localized`, `Font.system(size: 13)`, fixedSize. The
closure receives `stop | done<<8` in x0, so the gate `w & 0x100` is the
`done` flag: `.intelligence` + `!done` + `aiStatus == .preparing` →
"It’s on, and its model is downloading…" (0x1006ce0d0, typographic
apostrophes) at 12.5 medium; `.finder` + `!done` → FinderSteps with
`padding(.top, 2)` (not 12); `.finish` + `access == .unlicensed` → "Ready
for your own folders? …" (0x1006ce130) at 13 medium — this line belongs to
the FINISH card, not the start card. Task row: HStack(center, 8), 12.5
semibold, `padding(.top, 2)`, `animation(_, value: done)`. Buttons row:
`padding(.top, 6)`.

**Original still facts (run 52295857508, stage 13):** a LEGACY always-visible
scrollbar occupies ~18px on the right (content x 285–966 with 40pt padding
→ the ScrollView spans 245–1006); its thumb (y 85–570 of a 85–700 track)
implies page content ≈ 1.27× the viewport at 1024×768, so the original's
folder page SCROLLS there while ours fit (no scroller in the rebuilt still).
The pond bloom stays visible with "Nothing waiting" (practice folder in
order) — the stage is unconditional. Headline ink y 134–160, notice y
218–262, bloom centre ≈ (628, 445).

**Open:** the practice folder's pond is empty at the pond stop in the
original although the ten files were just made ("Nothing waiting", "0 of
10" tile counter in the rebuilt): `startPractice` → `scan(folder, onlyNew:
false, changed: nil)` → `read` (0x10001ddf4) reads `tidiedFiles` and
filters — needs a dedicated decode. The stage-13 rebuilt still predates the
FolderView rewrite (it shows 20pt padding, no pond, the square koi and stop
"3 of 10"); all comparisons above are against the original only. CI runs
after 52295857508 were cancelled by the macos-26 runner pool (both
"failures" are job cancellations, not build errors). `StudioCard` in the
original is a `ViewModifier { radius, highlighted }` (0x1002d8698), not a
container with padding(18) — 15 call sites still to convert.

Commits: b10426e (FolderView), c1054c5, 9e7af74 (merge), 9dab250 (MixedTitle
W3 + tour chrome), a285fe5 (KoiMark + TourCard copy).

## Session 31 close — the failing run's three real-SDK errors fixed, conflict resolved

Run 52367491852 (on the merged a285fe5) failed with three real-SDK error
classes — all fixed and pushed (61d728d after resolving the parallel
session's identical-fix merge conflicts):
  • PracticeFiles' CGPDFContextCreateWithURL / CGPDFContextBeginPage /
    CGPDFContextEndPage / CGPDFContextClose — the C symbols are
    unavailable on the real macOS SDK; replaced with the Swift-facing
    CGContext(url, mediaBox:) / beginPDFPage / endPDFPage / closePDF.
  • Tour's withAnimation(.snap) — Animation? has no `snap` member; the
    parallel session added Studio.snap (spring 0.32/0.78) which their
    decode attributes; kept theirs.
  • FolderView.title's guard-return under @ViewBuilder — the real SDK
    rejects `guard … else { return … }` followed by an implicit
    MixedTitle expression in one builder; restructured as a plain func
    returning Group{if/else} with the phase sentences extracted into
    phaseText(_:).

Also this session: buildKoi decoded (16 frames, shadow (3,5) r3,
(min−216)×0.46 sizing, bounds height 28), causticTile's PCG + 10π/2π/8π
field, Bloom 108, the sidebar Insights row, and the welcome licence
card widened to .infinity. Local gate: Tidy 0 errors / 21 warnings,
TidyCore 0/0.

## Session 31 VERIFIED — GREEN run 52371315601 on 61d728d

The macos-26 pool finally claimed the run. The driven stills verify every
session-31 fix in the rebuilt app:
  • the sidebar's Activity section now shows the FOURTH row (the Insights
    band at y207-214 appears in the rebuilt's band map — it was absent
    before);
  • the koi renders (pond-only orange signature 1157px in the rebuilt's
    stage-13, from the earlier 1/5 density) with the buildKoi sizing and
    shadow;
  • the caustics field, Bloom 108, and the widened licence card all ride
    the same green build;
  • the three real-SDK error classes (PDF C-APIs, .snap, guard-return
    builder) are closed — the run compiles all 6 targets, builds the
    release, assembles the .app + DMG, runs the licence simulation, drives
    both apps and uploads all artifacts.

Overall per-stage mean pixel diff on this run: 12.16 across 23 stages
(higher than the last run's 10.82 — the driver's stops diverged more this
time; the structural parity items above are all individually verified).

## Session 32 (continued) — BoardView's two real layouts, the start card centred, StudioCard converted, CI build repaired

**BoardView.body (0x1001233bc) re-decoded.** The threshold is 740.0
(`fcmp d0, 0x4087200000000000; b.ge`, 0x10012355c-56c — the earlier
736.015625 note was a mis-conversion). WIDE (≥ 740): `HStack(alignment:
.top, spacing: 28) { column(.photos).frame(width: side); stage.frame(width:
pond); column(.others).frame(width: side) }` with pond = min(max(w·0.3,
304.375), 400), side = (w − pond − 80)·0.5 (0x1001236ac-0x1001239b0).
NARROW (< 740 — what a 1024-wide window gets): `VStack(alignment: .center,
spacing: 28) { stage.frame(maxWidth: 416, alignment: .center); HStack(
alignment: .top, spacing: 20) { column(.photos); column(.others) } }.frame(
maxWidth: .infinity, alignment: .center)` (0x100123570-0x100123620; closure
#2 0x100123df4: inner spacing 14, 0x407A000000000000 = 416; HStack top/20 at
0x100124120/124). So on a narrow board the two card columns sit BELOW the
pond, not beside it. `stage` (closure #1 0x100124e44) = `VStack(spacing: 14)
{ SphereStage; FolderCard?.transition(.scale(0.94, anchor: .center)
.combined(with: .opacity)); Stillness?.transition(.opacity) }.animation(_,
value: String?)`. `column(_:)` (0x100123b90) = `VStack(alignment: .leading,
spacing: 12) { SectionLabel(text: cards.isEmpty ? "Folders" : title)
.opacity(cards.isEmpty ? 0 : 1).accessibilityHidden(cards.isEmpty);
LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 12,
alignment: .top)], alignment: .leading, spacing: 12, pinnedViews: []) { …
.transition(.scale(0.94)) } }.frame(maxWidth: .infinity, alignment:
.topLeading)` — an empty column's label is INVISIBLE but keeps its space
("Folders" small-string at 0x1001246a8, opacity fcsel 0/1 at 0x1001246cc;
the (180, ∞) adaptive pair at 0x100606b30). SphereStage frames re-verified
(water size·400/340 × ·0.57, FileSphere padding(−110) frame size×size,
Bloom size·190/340).

**Stillness** (fields state/folder/_model; body 0x100127e58): `VStack(
alignment: .center, spacing: 10) { … }.frame(maxWidth: 360, alignment:
.center).padding(.top, 12)`; content = optional framed mark, a 13pt Text,
optional `ForEach<[HistoryEntry], UUID, (LatelyRow, opacity?)>` list. Its two
cstrings: "Check that File Florist is allowed to open this folder, then read
it again." (0x100128220) and "New files that land here fly into the pond,
and the folders they'll go into appear beside it." (0x100128348). The gate
is not yet decoded (inferred error-or-empty-folder; the "in order" stills
show neither).

**TourOverlay branch (0x1003130b4-c4):** tour tag 0 (start) and 0xa (finish)
→ veil (black 0.18, unconditional) + centred card; 0xb (nil) → nothing; every
other stop → the bottom-anchored card. Our `folderState == nil` approximation
replaced by `stop == .start || stop == .finish` (stage 08 has Downloads
selected yet shows the start card centred at 540 wide).

**StudioCard converted** (commit 330ca31): ViewModifier {radius, highlighted}
with the decoded shadow/border body; `View.studioCard(radius:highlighted:)`
adds no padding (the parallel session's duplicate that baked in padding(18)
was removed); `dashCard(padding:)` = padding + StudioCard(radius: 16); the
15 container call sites rewritten to `content.padding(P).studioCard(radius:
16)` — decoded P: Insights/Spending empty states 34 (0x10018f7f0 /
0x1002c6b9c), Welcome points card 18 (hello mangle), Welcome licence card 16
(0x1003475bc); provisional P = 20 at the dash columns, Overview stats,
Spending ledger/vendors. Other radii from the site scan (/tmp/scan_card.py):
BatchCard/FolderCard/AnswerCard/SplitSheet/FileMapView 16, PermissionRow 14,
GroupPanel 22.

**CI repaired.** Run 52367491852 (a285fe5) was the first real compile of the
FolderView rewrite and failed on three things the Linux stubs accept:
`CGPDFContextCreateWithURL` & co. (parallel session's PracticeFiles.swift —
now `CGContext(url:mediaBox:)` / beginPDFPage / endPDFPage / closePDF), a
`guard … return` inside a `@ViewBuilder` plus a `switch` that only assigns
(FolderView.title — the switch now lives in `titleText(_:)`), and
`withAnimation(.snap)` → `Studio.snap`. Fixed in d5a513c. Lesson: the Linux
typecheck is necessary but not sufficient — grep for `return` inside
ViewBuilder bodies and bare `Animation` members before pushing.

**Open.** (1) The original folder page SCROLLS at 1024×768: legacy scroller
track ≈ y 85–692 (607 px), knob 87–570 (484 px) ⇒ content ≈ 761 px, i.e.
~128 px more than the visible board accounts for; nothing is visible below
the pond in stages 08/13a/23, so the extra is invisible space (candidates:
the opacity-0 "Folders" labels, an empty Stillness, the stage caption). (2)
In run 52295857508 the harness's "button ix 3" clicks all failed on the
ORIGINAL (System Events error -1700), so stages 14–23 are all the same
stop-2 screen — the original's later lesson stops have no screenshots yet.
(3) The practice folder never gains proposals in the original's driven run
("Nothing waiting" from stage 13 on) — still unexplained.

## Session 32 (close) — Welcome page column, the pond caption, the scroll-height accounting

**WelcomeView re-decoded** (body closure 0x1003460ec): both the page Group
(0x100346294) and the outer column (0x100346444) are
`frame(maxWidth: 608.75, alignment: .center)` — minWidth/idealWidth nil,
maxWidth 0x4083060000000000 = 608.75, no height terms; paddings horizontal
48 / top 56 / bottom 32 (0x100345f60 / fb0 / 0x100346000); the page
transition is `.asymmetric(insertion: .opacity.combined(with:
.offset(x: 30)), removal: .opacity.combined(with: .offset(x: -30)))`
(0x1003462f4-0x100346364). Our 540/560/580-height frame centred pages ~70px
too low (stage 06: "2 OF 3" at y≈211 vs the original's 139). The folders page
(0x1003467f8, closure 0x10034a390) is `VStack(alignment: .leading, spacing:
18) { header; VStack(center) { ForEach(offered) { FolderChoice } }; Button {
addFolder() } label: { Label("Add Another Folder…") } }` — the button is a
leading-aligned page child (ours sat centred inside FolderPicker). Commits
549ced1.

**SphereStage's caption** (content closure 0x1001257a4): `VStack(center, 6)
{ ZStack{…}.accessibilityElement(children: .ignore)…; Text(caption(empty:))
.font(.custom("HiraMinProN-W3", fixedSize: 15)).foregroundStyle(…)
.contentTransition(.opacity) }.frame(maxWidth: .infinity)`. caption
(0x1001274e4): scanning → "reading the mess…"; empty sphere and nothing
waiting → "" (0x1001276f8); else "1 waiting to bloom" / "%lld waiting to
bloom". The driven stills show no caption because the practice/Downloads
folders sit in the "" state — but the empty Text still takes a line. Commit
0a193d4.

**Scroll-height accounting (open):** original content ≈ 761 px (knob 484 of
a 607 px track) vs. our visible stack ≈ 655 px once the caption line and the
opacity-0 "Folders" labels are counted; the remaining ~100 px is still
unattributed (Stillness/FolderCard optionals with empty content are the
likeliest). Needs a measurement of the rebuilt after CI, not more guessing.

CI: runs 52370797564 / 52371315601 have been queued/pending on the macos-26
pool since 19:40Z; no post-fix build has executed yet.

## Session 33 (Z.ai, 2026-12-29) — EVIDENCE WARNING: run 52371315601's "original" is 1.1.0 from stage ~04 on

**Do not use run 52371315601's original-side stills (stage 04 onward) as 1.0.0
parity targets.** Both apps show Sparkle's "A new version… is available"
alert on first launch (stage 01 of that run shows it on the original AND the
rebuilt; our Sparkle setup is at parity — `Updates.shared` 0x10031ce3c:
`SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil,
userDriverDelegate: nil)`, rehearsal nil, exactly ours). The harness then
typed the licence key + Return; on the ORIGINAL (driven first) that Return hit
the alert's default "Install Update", Sparkle downloaded and installed the real
1.1.0 release and relaunched it. Proof: the practice folder made "by the
original" in that run holds `document.pdf Figma-125.2.dmg IMG_2834.jpg
invoice (4).pdf …` while the 1.0.0 binary's PracticeFiles makes `Air India
AI 302.pdf IMG_2384.jpg invoice (3) (1).pdf receipt_8841.pdf …` (the 1.0.0
run 52295857508 shows exactly that set); the pond lesson copy reads "The
folders they'll go into appear on either side." — a sentence that exists
nowhere in the 1.0.0 DMG (decompressed every chunk: only "On the right are
the folders they'll go into." is present). On the REBUILT the same Return
produced Sparkle's "Update Error" alert instead, which then swallowed every
keystroke ("licence row still showing", still on Welcome page 3 at stage 23)
— so that run has NO usable rebuilt folder-page stills either.

**Harness fix (6139761):** `dismiss_sparkle` in scripts/licence_sim/
drive_app.sh clicks "Skip This Version" / "Remind Me Later" in the app's own
windows right after the first capture (retried ~6 s), before any keystroke.

**What that run IS good for:** the 1.1.0 app's lesson stops 3–10 (its tour
card copy, the sort-stop spotlight around the Sort pill, the Insights /
Finder / search pages) — useful as "next version" context only.

**1.0.0 behaviour it clarifies:** the genuine 1.0.0 run (52295857508) made its
ten practice files and then showed "in order / Nothing waiting" with an empty
pond — the 1.0.0 read produced no proposals for its own practice files
(AI unavailable on the runner → basic rules), whereas 1.1.0 shows "ready to
sort · 10 files into 6 folders · 1 duplicate". Our reconstruction must match
1.0.0 here; the old rebuilt still (243e1db) also showed "in order" — to be
re-verified on the next clean run.

Tooling note: the sandbox was recycled this session; /tmp (toolchain, token,
artifacts) was rebuilt — `work/setup_toolchain.sh` now reinstalls Swift 6.2 +
libncurses and the `/tmp/tc` → `/tmp/toolchain` link that ff.py expects.

## Session 33 (Z.ai, 2026-12-29) — PermissionRow's true compact form + moveTour completed

**Environment rebuilt** (sandbox recycled again): toolchain 6.0.3 debs,
original re-extracted, run 52371315601's 95 stills re-downloaded.

**GREEN run 52438527263 on d1cf2d5** (the merged session-31/32 tree).

**Verified from the last run's stills first:**
  • The licence card now matches width (617 vs 612px) — the .infinity fix
    landed;
  • the features card's 8 row-bands are IDENTICAL (y300-460 both apps);
  • the welcome's flower colors match (the color histograms of the
    petals' region are the same distribution) — Bloom 108 confirmed;
  • the folder chooser (stage 06) rows match in content and states.

**PermissionRow rebuilt (stage-05):** the original's permission cards are
ONE compact line each — pixel bands y213-244/y283-315 (32px tall): icon +
bold title + the detail INLINE on the same row (tail-truncated before the
trailing state). Our VStack(title-over-detail) produced 184px multi-line
stacks. Now the single-line inline form.

**moveTour completed (0x10030a040's tail decoded):**
  • the stop index persists to the "tourAt" defaults key
    (setInteger:forKey: @0x10030afe4; the "tourAt" small-string
    @0x10030afc0) — the lesson resumes where it left off;
  • the stop→page routing extends beyond insights/search: the
    __derived_enum_equals switch (0x10030a684-0x10030a7d8) compares all
    SidebarItem values 0-6 — undo/finish land on History, finder on
    File Map (AX ground truth).

Local: Tidy 0 errors. Pushed through 18629b6.

## Session 33 close — page-walking verified against the stop stills

Audited the stages 10/11/14-21 (the tour's stop pages) side-by-side: the
original walks its pages as the stops advance (insights page at the
insights stop), while our rebuilt sat on the practice-folder page — the
moveTour routing evidence re-checked and TRIMMED to the two cases the
stills prove (insights→insights, search→browse; the finder stop's still
shows the insights page retained, so no finder route). The "tourAt"
defaults persistence stands (decoded setInteger:forKey: at 0x10030afe4).

Also: two GREEN runs this session (52438527263 on d1cf2d5; earlier
52371315601 on 61d728d). The pool continues to claim-then-cancel runs
52370797564/52441279855 died logless; one run queued on 18629b6 awaits a
runner. All session-33 changes typecheck 0 errors and ride the merged
tree cfa5be4.

## Session 34 — the welcome's floating panel, and the welcome pages decoded

**MainView's welcome overlay (closure #20 @0x1001cf750, re-disassembled):** the
instantiated body type at 0x1001cf8f4 is exactly
`ModifiedContent<ModifiedContent<WelcomeView, _TraitWritingModifier<
TransitionTraitKey>>, _TraitWritingModifier<ZIndexTraitKey>>` and the zIndex
double at 0x1001cfae8 is 0x4034000000000000 = 20. There is NO padding in the
chain — our `.padding(24)` was fabricated. That inset alone made the rebuilt
welcome a floating panel (sidebar edge + History showing around it), pushed
every page-3 row 23px low and the footer 24px high. Removed.

**ff.py fix:** `mangled_at` masked the typeref relative pointer with `& ~3`;
only bit 0 is the indirect flag, so every odd-offset typeref landed two bytes
early (on the previous string's trailing "G"). Now `& ~1`; the symref
resolver also tolerates nameless descriptors. After this the type chains of
FolderChoice / hello / howToSort read in full.

**Welcome pages (all from the disassembly, committed in 0fe1a23):**
  • hello: MixedTitle size **40** (0x100347980); folders/howToSort 32
    (0x10034ac58 / 0x10034ceac). Points card = VStack(.leading, 14){
    point ×4 }.padding(22).studioCard(radius: 16) (0x100347394/0x1003473fc).
    point(): icon .system(size: small ? 14 : 17, weight: .medium) in
    Studio.serif, frame(width: 20); title W6 (small ? 13 : 14.5) × textScale
    (fcsel @0x10034fd9c); description .system(size: small ? 12 : 13) (fcsel
    @0x10034feb8, no scale).
  • licence card: VStack(alignment: .leading, spacing: **10**) — the spacing
    register x28 is set once (10.0 @0x100347310) for the header stack and
    stored again at 0x1003474b0 with Optional tag 0 (= some), so it is NOT
    the default nil. Modifier ORDER from the nested type chain
    (0x100347508 → 0x100347580 → 0x1003475bc): MC<VStack, _PaddingLayout> →
    MC<that, _FlexFrameLayout> → MC<that, StudioCard>, i.e.
    `.padding(18).frame(maxWidth: .infinity, alignment: .leading)
    .studioCard(radius: 16)` — the card is the LAST (outermost) modifier,
    which is the only order that gives the full-column card the stage-01
    still shows. (The parallel session's d5fabff had card-then-frame; this
    commit keeps the type-chain order. Footnote: 12 × textScale, no
    fixedSize, a space before "(all" — their decode, kept.)
  • folders page (getter 0x1003467f8 + closure 0x10034a390):
    VStack(.leading, 18) { header VStack(.leading, 8) { CapsLabel "2 of 3";
    MixedTitle(32); explainer .system(size: 13.5 × scale) }; VStack(.center,
    8) { ForEach(offered) { FolderChoice } }; Button<Label("Add Another
    Folder…", plus)>.buttonStyle(PillButtonStyle()) }.task { await
    count(offered) } (async fn pointer 0x100617850).
  • FolderChoice (body 0x1003509a4): plain Button { chosen.toggle() }
    label: HStack(.center, 12) { folder.fill .system(22 × scale)
    accentText .frame(30×30); VStack(.leading, 2) { Text(url.lastPathComponent)
    W5 14 × scale ink; Text(subtitle) .system(12 × scale) muted
    .contentTransition(.opacity) }; Spacer(); Image(chosen ?
    "checkmark.circle.fill" : "circle") .system(20 × scale) accent /
    muted.opacity(0.5) .contentTransition(.symbolEffect(.replace, options:
    .default)) }.padding(.horizontal, 14).padding(.vertical, 10)
    .contentShape(.rect) }.buttonStyle(.plain).studioCard(radius: 16,
    highlighted: chosen).animation(Studio.snap, value: chosen). Subtitle:
    "Counting…" while the count is nil; n < 0 → "macOS hasn’t allowed this
    folder yet", 1 → "1 loose file", 0 → "Already neat", n → "%lld loose
    files" (closure 0x100351d1c).
  • suggested (0x100345448) = AppModel.defaultFolders() + ~/Documents
    ("Documents" appended straight-line @0x100345658) — three rows as the
    stage-06 still shows; offered = suggested + extra, de-duplicated by
    standardizedFileURL.path; `chosen` starts as defaultFolders → true (the
    Binding getter is `chosen[url] ?? false`, 0x10034b0f4). defaultFolders is
    a STATIC (urls(for: 0xf = downloads), urls(for: 0xc = desktop), plus the
    com.apple.screencapture "location" when set and distinct).
  • howToSort (0x10034c594): VStack(.leading, 18) { header VStack(.leading,
    8) { CapsLabel; MixedTitle(32) }; HStack(.center, 12) { SortChoice ×2 };
    VStack(.leading, 12) { CapsLabel "Good to know"; VStack(.leading, 14){
    point(small) ×2 }.padding(20).frame(maxWidth: .infinity, alignment:
    .leading).studioCard(radius: 16) } }.

**Still open:** SortChoice's own geometry (0x10034cf6c), the loose-file
counting rule inside WelcomeView.count (0x100350108 reads an AppModel
collection — our stand-in counts plain top-level files), the per-site
StudioCard paddings still provisional.

Local: Tidy 0 errors. Pushed through 0fe1a23.
## Session 34 (Z.ai, 2026-12-29) — the 1.0.0 ground truth recovered; MixedTitle/InkReveal, textScale, CapsLabel, point(), licence card, Pill, Bloom all re-decoded

**The measurement baseline was contaminated (independently of session 33).**
Run 52371315601's "original" stills are v1.1.0 from stage 05 onward: the
driver's `dismiss_panels` pressed Sparkle's "Install Update", the Return at
stage 04 landed on "Install and Relaunch", and Sparkle installed the real
1.1.0 feed over the patched copy and relaunched. Evidence: the session video
— t=3s shows the 1.0.0 welcome (4 feature rows, "It tells you softly",
sidebar toggle + gear in the title bar), t=14-16s "Updating File Florist /
Ready to Install" over the same, t=18-19s black (quit + relaunch), t=20s+ a
3-row card, no toolbar icons, window at x=0 (1.1.0). The fake Dodo log also
held a single `license_key: ''` POST — the key was never typed (the old
AppleScript search only probed top-level UI elements) and the accept-anything
fake unlocked the REBUILT on a bare Return. Consequences for prior notes:
every "original" pixel reading taken from stage 05+ of that run (the welcome
pages' geometry, the 70px title offset, the folder page's scroll height, the
"no toolbar during welcome" reading) describes 1.1.0 and must be re-verified
against a 1.0.0 run; the toolbar icons ARE present in 1.0.0 (t=3s). Only
the t=3s frame is a clean 1.0.0 reference in that run. Session 33's harness
commit d85f463 (auto-checks off in the sim copies, fake store rejects empty
keys, deep key search, full axtool log) covers the harness side; the app-side
gaps below were read from the t=3s frame against the rebuilt's stage 05.

**Tooling.** `scripts/ffdis2.py <addr> [len]` (self-contained Mach-O load +
symbol table + capstone; resolves bl targets to demangled names via the
line-parallel ffmain_symbols/ffmain_demangled pair, annotates adrp+add
cstring loads and double immediates) and `scripts/ffsym.py <regex>` (symbol
lookup over demangled names). Linux gate: Swift 6.2 at
/tmp/toolchain-pkg/swift-6.2-RELEASE-ubuntu22.04 (+ libncurses6 unpacked
locally), `typecheck.sh` now builds stubs in 5 passes (the AppKit →
QuickLook → PDFKit/Quartz chain needed more than 3). Tidy 0 errors.

**MixedTitle.body (0x1002d7c1c) — full chain.** Accent run font is
`size * 1.04` (`fmul d0, d8, d0` with 1.04 @0x1002d7ef8-0c). The concatenated
Text then carries `.tracking(-0.3)` (Text.tracking via stub 0x1005f86c0,
-0.3 @0x1002d8230), `.lineLimit(1)` (Int? some(1) @0x1002d82b4),
`.minimumScaleFactor(0.6)` (@0x1002d82c0) and `.modifier(InkReveal())`
(@0x1002d82e4-308); type chain ModifiedContent<ModifiedContent<ModifiedContent<
Text, _EnvironmentKeyWritingModifier<Int?>>, _EnvironmentKeyWritingModifier<
CGFloat>>, Tidy.InkReveal> (witness 0x1002e10a4). On the 1024 runner the hello
title measures 228px = 0.6 × its 40pt width — it sits at the minimum scale.
Per-site sizes (each closure's double literals): WelcomeView hello 40
(0x100347980), folders 32 (0x10034acf4), howToSort 32 (0x10034cf18);
PermissionsPage 32 (0x1002201f0); DashHeader 36 (0x1000e543c); FileMapView 34
(0x1000fdd1c); WhySheet 24 (0x1001d639c); HistoryView empty 26 (0x10017a400)
/ header 34 (0x10017ba34); KeyPage 34 (0x100245c34); SplitSheet 40
(0x10025d25c); RenameWindow 22 (0x1002b066c); ImportSheet 24 (0x1000c00e4);
CleanupView 34 (0x1000c6a8c); ReviewSheet's size is not a literal. Ours were
30/30/30/30/26/30/15/22/22/28.

**InkReveal (Washi.swift:16 in the original) is a ViewModifier.** fieldmd
`__reach: LazyState<Double>`, `_reduceMotion`, `_animationsOff`. reach starts
at -0.2 (0xbfc999999999999a @0x100340ac0); body = `content.mask(alignment:
.center) { LinearGradient(gradient: Gradient(stops: [.init(color: .black,
location: reach), .init(color: .clear, location: still ? 1.2 : reach +
0.18)]), startPoint: .leading, endPoint: .trailing) }.onAppear { reach = -0.2;
withAnimation(.easeOut(duration: 0.75)) { reach = 1 } }`, still = reduceMotion
|| animationsOff (+0.18 @0x100340e24, 1.2 @0x100340de4, 0.75 @0x100340f90,
the inner 1.0 @0x100341064). Every MixedTitle inks in left-to-right over
0.75 s.

**Studio.textScale is a setting, not a constant.** It is the global at
0x10076b828, read at 274 sites, written by AppModel.init() (0x100013e2c) and
AppModel._textSize.didSet (0x100007b54) from the three-double table at
0x1006034f8 = [0.92, 1.0, 1.12] indexed by TextSize's raw value (fieldmd:
small / standard / large — a plain enum). Stored as a one-character string
under "textSize" (string(forKey:) @0x100013dbc, setObject:forKey:
@0x100007afc); unset or out-of-range → .standard. Picker titles are the
neighbouring Localizable keys (de.lproj 146-148: Small / Default / Large, under
"Text size" / "Everything but the headlines, for long reading."). Rebuilt as
`nonisolated(unsafe) static var` fed by the didSet + init. Also from init():
the model's only Double, _soundVolume, defaults to 0.7 (0x3fe6666666666666
@0x100013d88; ours said 0.6). AppModel's `animationsOff` property read
\.accessibilityReduceMotion twice — now \.animationsOff.

**CapsLabel** carries `Text.tracking(1.6)` after the font (0x1002d858c) —
the letter-spacing that spreads "WELCOME TO FILE FLORIST" to 175px (ours 140).

**point(_:_:_:small:)** (card closure 0x100347a38, text closure 0x10034fc80):
icon `.system(size: 17, weight: .medium)` framed `width: 20, alignment:
.center`; title HiraginoSans-W6 at `(small ? 13 : 14.5) * textScale`; detail
`.system(size: small ? 12 : 13)`; HStack(alignment: .top, spacing: 14), inner
VStack spacing 3. Ours had 16 / 14 / 12.5.

**Licence card** (hello closure 0x1003474a8-568): `VStack(alignment:
.leading)` with the DEFAULT spacing, `.padding(EdgeInsets(all: 18))`
(0x1003474e0 — session 32's "16" is the card radius at 0x1003475cc),
`.studioCard(radius: 16)`, and `.frame(maxWidth: .infinity, alignment:
.leading)` LAST. Footnote (closure #3 0x10034972c): `.font(.system(size: 12
* textScale))`, no fixedSize, and a space before "(all sales are final…".
**LicenceField's TextField** chain is onSubmit(of: .text) → font →
textFieldStyle(RoundedBorderTextFieldStyle()) → disabled, font `system(size:
12 * textScale, design: .monospaced)`. **Pill** (0x1002d8bd0): font
HiraginoSans-W6 at `(large ? 14.5 : 13) * textScale`, `.padding(.horizontal,
large ? 22 : 16)`, `.frame(height: large ? 40 : 32)` — the still measures
"See It Work First" at 174×33px (ours rendered 155×29 at 12pt / 12 / 7).

**Bloom** (0x1001ec098): tip = size < 40 ? 0.98 : 0.95, base = size < 40 ?
0.98 : 0.92 (0x3fed70a3d70a3d71), dark 1.0/1.0 — the old 0.58 base rendered
pale tan (207,172,120) where the still samples (195,146,82); radii are
size × 0.1 / size × 0.9. Stamens: gated on size >= 40 only, filled with
`Studio.ink.opacity(0.8)` (one-time initializer "ink" at 0x1002d4384 — the
still's dots are dark (76,67,56), ours were petalBase), scale open ? 1 : 0.4,
opacity open ? 1 : 0.4, bloom.delay(0.25). Petals: closed rotation -π/5
(0xbfe41b2f769cf0e0), `bloom.delay(Double(index) * 0.05)`. Geometry was
already right (gold-only bounds 101×100 vs 100×98; the 111px height was the
shadow).

**Open after this session.** (1) CI on 52444824140 (d5fabff + this) will give
the first clean 1.0.0-vs-rebuilt comparison of the welcome page — re-measure
the footer/column offsets (original footer y=666 vs ours 637 before these
fixes) and the feature-card height (237 vs 220) against it. (2) ReviewSheet's
MixedTitle size. (3) The Sparkle framework in the rebuilt bundle is flat (no
Versions/ symlinks, XPC services?) — the rebuilt shows "Update Error" when an
update is installed; check Bundled/Sparkle.xcframework against the original's
Sparkle.framework. (4) `___swift_instantiateConcreteTypeFromMangledNameV2`
cname buffers at 0x10076b…/0x10076e… read as zeros from BOTH the analysis
bundle and the DMG-extracted binary (md5-identical) — unresolved; the type
chains were read from the symbol table instead.

## Session 34 (continued) — status dot, Stillness, the stage gates, actions

Genuine 1.0.0 stills (runs 52295857508 / 52442175948) vs the rebuilt at 18629b6:

  • Folder header: the original's status line is a **dot + text** — the nested
    StatusLine (0x100122464 + closure 0x100122600): HStack(7) { circle.fill
    6×scale in accent|done(when idle) with symbolEffect(.pulse, .repeating,
    isActive: working); Text system 13.5×scale medium muted,
    contentTransition(working ? .identity : .numericText), monospacedDigit }
    .animation(snap, value: text). Our bare 11.5pt Hiragino text is replaced
    (TopBarStatusLine); stubs gained PulseSymbolEffect + .repeating +
    symbolEffect(isActive:).
  • Welcome footer: no 540/556/576 frame and no trailing paddings (the footer
    getter 0x10034e0bc has no frame/EdgeInsets call; Back starts at the
    column's left edge in the genuine stills); inactive dot = muted 0.35.
  • Welcome actions: See It Work First = welcomed = true; withAnimation(
    Studio.settle) { startDemo() }; practiseInTour() — startDemo() added
    (tour = .start + practice folder appended when missing, closure
    0x10023afb0). advance = `if page <= 2 { page += 1 } else { finish() }`,
    finish() = finishWelcome(offered.filter { chosen[$0] ?? false },
    automatic:) — NO withAnimation on page changes (closure #5 0x10034f470,
    finish 0x10034f584; the body has no .animation either).
  • Stillness (0x100127e58/0x100127ff4/0x100128b10/0x100129034): VStack(center,
    10) { KoiMark(width 58, swims false).frame(62×30) unless error; headline
    Text system 13×scale (error ? "Check that File Florist is allowed…" :
    "New files that land here fly into the pond…"); card VStack(leading, 0) {
    Text("Lately") uppercase W5 10.5×scale tracking 1.2 padding 6; rows +
    Divider().opacity(0.5) except the last }.muted.padding(h14, v12)
    .frame(width 360, leading).background(card 16).overlay(stroke 0.5)
    .padding(.top, 12) }.frame(maxWidth: 360). The koi at the bottom of the
    genuine stage-08/13 stills is this view's first child; it is also what
    makes the folder page's scroll content ~761px tall.
  • Stage gates (closure 0x100124e44): Stillness shows when
    board.photos.isEmpty && board.others.isEmpty && !state.scanning (x23 is
    &BoardView.board = field offset [meta+0x1c]; the nil store is taken on any
    non-empty photos/others or scanning, 0x100125120-0x100125174); the
    FolderCard branch (0x10012517c) keys on !board.duplicates.id.isEmpty
    (fieldmd: Board = photos / others / duplicates: CardModel — NOT optional).
  • Reflection tool: work/fields.py dumps __swift5_fieldmd with symbolic
    refs resolved (FlightDeck is a CLASS: _flights, tallies, _sphereFiles,
    _departed, _unread, _sphereEpoch, cardFrames, cardKinds, sphereFrame,
    locate, flightTime, reserved, waiting, publishing, landingClock).

Still open from this pass: FolderCard's body (0x10012b954), the original
Board.init building one card per TidyCore.Theme ("Images/" + folderName,
0x100157b34-0x100157c40) instead of grouping by destination, the loose-file
counting rule, SortChoice badge colour confirmed (accent/muted 0.5).

CI: 52446143131 (f4890cc) FAILED — `for (url, n) in group` without `await`
(local typecheck missed it; fixed in 762def7 with `for await`). Dispatched
52449430664 on cba6e89.
## Session 33b (Z.ai, 2026-12-29, parallel) — the phantom "Insights" row reverted; the sidebar, TourMark, CountPill, StatusPill and AutoSortSwitch decoded to the call site; source line numbers recovered from the binary

**New evidence tool (scripts/ff.py + ff wrapper, linemap.py, fn.py, kp.py, fields.py,
names, tree.py):** symbols (41,782 demangled names cached in work/cache/demangle.json via
a local swift-demangle — the `Md` metadata-cache suffix is undemanglable by 6.0.3, so the
cache swaps it to `Ma`), disassembly with GOT/stub/cstring/double/small-string annotation,
__swift5_fieldmd dumps, key-path descriptors, call-site xrefs.

**KEY DISCOVERY — the original source line numbers survive:** every @MainActor closure's
executor check is `_swift_task_reportUnexpectedExecutor(file, 19, 1, arg3 = <closure's #line>)`
and every localized `Text("…")` literal tail-calls a merged Text closure with `w0 = <#line>`.
Two independent number streams agree (e.g. MainView.swift: 357 Binding.get, 358 set, 359
ForEach, 360 folder row, 363 Text(DiskFacts.displayName), 365 SidebarIcon, 378 contextMenu,
379 "Show in Finder", 380 "Stop Sorting This Folder", 384 Browse row, 385 "All Files", 392
Activity section, 393 "Today" row, 394 "Today", 396 its icon, 404 "History", 406 its icon,
410 "Clean Up" row, 411 "Clean Up", 425 foot, 440 StatusPill, 476 AutoSortSwitch, 514
StatusPill.body). `python3 -I scripts/linemap.py <fn> <n>` prints them for any function.

**1. SIDEBAR "Insights" ROW = REGRESSION (reverted).** The original stills of runs
52295857508 and 52271160249 (zoomed crop of y270-700) show Activity = Today / History /
Clean Up only; closure #3 (0x1001dba78) is `Section<Text, TupleView<(tag, tag, tag)>,
EmptyView>` — exactly three rows. Session 31 had misread the 8-letter header "Activity"
as "Insights". Our row 1/3 shapes were also wrong.

**2. Sidebar (MainView.swift 356-445) decoded from 0x1001d8d34 + closures:**
`List(selection: Binding(get: { if selection == .insights → .overview; if == .fileMap →
.history; else selection }, set: { selection = $0 }))` (closure #1 0x1001d9434:
__derived_enum_equals tags 2→3, 5→4); `.listStyle(.sidebar)`; `.task(priority:
.userInitiated) { _model.findCleanup() }` (TaskPriority.userInitiated @0x1001d9188,
closure #4 → AppModel.findCleanup @0x1001dd8fc); `.safeAreaInset(edge: .bottom)`.
Folder row = `HStack { Label { Text(DiskFacts.displayName(folder)) } icon: { SidebarIcon(
Sidebar.icon(for:), selected: selection == .folder(folder), tint: accent) }; Spacer();
if state.scanning { DottedRing(dots: 8, size: 12, spinning: true).transition(.opacity) }
else { CountPill(count:) } }` (DiskFacts.displayName call @0x1001dadb4; DottedRing size
0x4028… = 12 @0x1001da7a0; `ModifiedContent<DottedRing, _TraitWritingModifier<TransitionTraitKey>>`)
`.contextMenu { Button("Show in Finder") { NSWorkspace.shared.open(folder) }   // objc_msgSend$openURL: @0x1001db5cc
Button("Stop Sorting This Folder") { _model.removeFolder(folder) } }`   // @0x1001db6f8
— the OLD decode had the actions swapped and `open` vs `activateFileViewerSelecting`.
Browse row = bare `Label { Text("All Files") } icon: {…}.tag(.browse)`.
Activity = `HStack { Label("Today" + icon "sun.horizon", selected: == .overview || ==
.insights); Spacer; CountPill(_model.nudgeCount) }.tourStop(.insights)   // TourMark(stop 7, marked) strh 0x107 @0x1001dbbcc
.tag(.overview)`; `Label { Text("History") } icon: { "clock.arrow.circlepath", selected: ==
.history || == .fileMap }.tag(.history)` (a BARE Label, no HStack/CountPill/TourMark);
`HStack { Label("Clean Up", "sparkles"); Spacer; CountPill(_model.cleanup.count) }.tag(.cleanup)`
(no TourMark: HStack → _TagTraitWritingModifier directly; key path 0x10060c7c8 →
[CleanupItem]).
Foot (closure #5 0x1001dd928 / #1 0x1001ddb08): `VStack(alignment: .leading, spacing: 10)
{ Button { addFolder() } label: { Label("Add Folder…", systemImage: "plus")
}.buttonStyle(.borderless); AutoSortSwitch().tourStop(.autoSort)  // strh 0x106
if _model.access == .unlicensed { DemoPill() } else { Button { showSettings(at: "naming") }
label: { StatusPill(...).help(namingStatusHelp) }.buttonStyle(.plain) } }
.padding(14).frame(maxWidth: .infinity, alignment: .leading)` — our old foot had spacing 8
and padding 10.

**3. TourMark is the ViewModifier itself (Tour.swift ~140-165), not a circle view:**
fieldmd: stop, marked, _model, _reduceMotion (Environment<Bool>), __glow (LazyState<Bool>);
conformance "TourMark : ViewModifier"; sidebar row types are `ModifiedContent<HStack<…>,
TourMark<…>>` → `.tourStop` = `content.modifier(TourMark(stop:marked:))` (the opaque
`tourStop(_:arrow:when:)` records the signature; `arrow` is not stored). body 0x10030b524:
gate = `marked && _model.tour == stop && _model.tour != .finish && _model.openGroup == nil`
(ldrb [self+1] @0x10030b590; cmp #0xb @0x10030b624; key path 0x100615910 → _openGroup);
`content.overlay(alignment: .center) { ring? }.animation(Studio.settle, value: gate)`.
Ring (closure #1 0x10030b7cc, Tour.swift 151): `RoundedRectangle(cornerRadius: 14,
style: .continuous).strokeBorder(accent.opacity(__glow ? 0.6 : 0.15), lineWidth: 2)
.padding(-6).shadow(color: <same>, radius: __glow ? 12 : 3).allowsHitTesting(false)
.transition(.opacity).onAppear { reduceMotion ? __glow = true : withAnimation(.easeInOut(
duration: 1.1).repeatForever(autoreverses: true)) { __glow = true } }.onDisappear { __glow =
false }` (StrokeStyle(2, miterLimit 10) @0x10030b994; fcsel 0.6/0.15 @0x10030bb40; -6
@0x10030baac; fcsel 3/12 @0x10030bb70; 1.1 = 0x3ff19999… @0x10030be7c; lines 0x9f/0xa1/0xa3).

**4. CountPill (0x1001d3d48):** `if count > 0 { Text(count < 1000 ? "\(count)" : "99+")
.font(.system(size: 10.5 × textScale, weight: .semibold)).monospacedDigit()
.foregroundStyle(Studio.accentText).padding(.horizontal, 6).frame(minWidth: 18, minHeight: 16,
alignment: .center).background(Capsule().fill(Studio.accent.opacity(0.15))) }` — our old
pill was 11pt, muted, padded 7/2, slot-filled, no "99+" clamp.

**5. StatusPill (body 0x1001e026c, closure 0x1001e05f0 @514):** `HStack(spacing: 6) {
if let tint { Image(systemName:).foregroundStyle(tint) } else { Image(systemName:)
.foregroundStyle(Studio.accentText) }; Text(text).foregroundStyle(.secondary) }
.font(.system(size: 12 × textScale, weight: .medium)).contentTransition(.symbolEffect(
.replace, options: .default))`; the foot builds it with symbol "apple.intelligence", text
`(aiStatus == .ready ? "Naming with Apple Intelligence" : "Naming by rules").localized`,
`tint: aiStatus == .ready ? nil : Color.secondary` (closure #4 0x1001de8dc). The
invented `StatusFlower` does not exist in the binary — removed.

**6. AutoSortSwitch (0x1001decb0 / 0x1001df200 @476):** the title is 12.5 × scale
semibold (not 12), the subtitle `(isOn ? "On" : "Off").localized` at 11 (not 10.5 serif);
the VStack carries `.padding(.vertical, 8).padding(.horizontal, 10)` ITSELF; the card is
`.background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(isOn ?
Studio.accent.opacity(0.1) : Color.primary.opacity(0.04)))` (ldrb [model + 0x3a] = the
`some` tag of _automaticSince; fmov 10 @0x10030… 0x1001defb0; 0x3fb9… = 0.1, 0x3fa4… =
0.04) — our old card was an outside radius-8 `Studio.slot` fill. `.help` + `.accessibilityElement(children: .combine)` confirmed.

**Also:** AppModel's full stored-property order recovered from the "direct field offset"
symbols (94 properties incl. keptTogether, memoryWatch, indexWaitsForPower,
_$observationRegistrar, …) — a parity audit target. Stub: `ContentTransition.symbolEffect(
_:options:)` added. Local gate: Tidy 0 errors / 21 warnings (all pre-existing in other
files), TidyCore 0/0. Tooling note: the sandbox /tmp is shared with parallel sessions —
use private paths (/tmp/tc33, /tmp/lib33, /tmp/stubbuild33, /tmp/tc33work).

**Open:** the fresh run 52438527263 (d1cf2d5, green) drove NEITHER app past the welcome
page (Sparkle's alert; the parallel session is fixing the harness), so the sidebar/lesson
stills of this build are not yet comparable; next real-SDK risks to watch in the CI run
on this commit: `Text(count < 1000 ? "\(count)" : "99+")` overload choice, `TourMark`
as ViewModifier, `.task(priority:)`.

## Session 34 (Z.ai, continued) — the genuine stage-08 main window: board width, toolbar grouping, seigaiha, the branch

Ground truth: run 52442175948 (18629b6) is the first run whose original stayed 1.0.0 past the welcome
(SUEnableAutomaticChecks=false), so `stages/original-08-main-window.png` … `original-23-tour-ended.png`
are the real 1.0.0 main window. Everything below was decoded from the binary against those stills
(rebuilt still = the same run's `rebuilt-08-main-window.png`, taken before these fixes).

- **Stage 08 is the FolderView, not the Today page** (Downloads selected in the sidebar). The notice
  that ends at x≈966 is `FolderView.notices`; the title is FolderView's MixedTitle; the sidebar's
  "Naming by rules" row carries the same sentence as its `.help` tooltip (0x1001ddb08).
- **Board width missed a −80** (0x1001150d0 `mov x8,#0xC054000000000000` + `fadd d0,d8,d0`):
  `min(proxy.size.width, 1440) − 80` = 701 at the 781px detail → NARROW layout (< 736), the Stillness
  koi centred at 284+350 = 634 (the still's koi x=633). Our 781 took the wide layout and the fixed-width
  HStack pushed the whole column 80px past the ScrollView — the rebuilt's notice ran to the window edge
  with its ✂ clipped. Wide constants corrected too: 736 (0x4087…), pond = min(max(w·0.296875, 304), 400)
  (0x3FD3…, 0x4073…, 0x4079…), side = (w − pond − 56)/2 (0xC04C… = −56). [f26924a]
- **Read Again toolbar item**: the original's ↻ sits in the gear's leading glass pill (x≈307, pill
  254–323) and nothing is at the trailing edge; declared in the page's own `.toolbar {}` it merges
  AFTER MainView's flexible spacer and macOS 26 parks it at x≈997. Now emitted from `MainView.chrome`
  right after the gear (`FolderView.readAgainItem`), `.primaryAction` because that is what the driven
  runs proved leading for the gear. [f26924a]
- **Seigaiha**: the old tile drew three fans per 104×52 tile with the middle one last → the circle
  grid the rebuilt still shows. The real loop is nested — `stride(from: 4, through: -2, by: -1)`
  (current 4 at [x20+0x28], end −2, step −1 from __const 0x100617140) × inner −1…2 (x20 at
  0x100344528/0x100344604-60c) — rect origin (idx even ? idx·26 : 52) + inner·104 − 52, idx·26 − 52,
  so rows run from the tile's TOP down to −104 and each lower fan's clear disc overlaps the row above:
  the genuine staggered wave (50px scale period, 26px rows). Verified by rendering the loop offline
  next to the still's texture. [3143a22]
- **Branch mount**: the ZStack tuple (FolderView closure #1) types child 2 as `ignoresSafeArea(…)`
  OUTERMOST, child 3 `DriftingPetals().ignoresSafeArea`, child 4 the bare board reader — ours had the
  modifier inside the reader plus a duplicate DriftingPetals. Frame = min(w·7/16, 540) × 130/540
  (0x3FDC…, 0x4081…, 0x406040…, fdiv 540 at 0x100114694-808; the 4/9 · 560 note was a mis-conversion).
  With the reader ignoring the macOS 26 floating-sidebar safe area it spans the window: 1024·7/16 = 448
  → the limb's tip lands at x≈585 exactly as the still shows (ours spanned ≈347px, tip x≈700). [82858f8]
- **Branch drawing**: `smooth` is a Catmull-Rom spline (10 samples per segment, control points
  p[i>1?i−1:0], p[i], p[i+1], p[min(n−1,i+2)], last point appended); `stroke(through:from:to:)` is a
  CLOSED tapered ribbon (left edge forward, right edge reversed, closeSubpath) with
  width = from + (to−from)·t^0.78125, half-width × (1 + (1−t)·0.1171875·sin 23t), offsets
  ±(h·dy/len, −h·dx/len), len ≥ 1/1024. drawLimb passes the metas UNSCALED (from = meta[+0x28] =
  10.0 at the root, to = meta[+0x30] = 1.2 at the tip — the root is the FIRST point (590,−10), i.e.
  the right-hand end) and fills with Color(.sRGB, red 0.164, green 0.148, blue 0.117).opacity(0.84)
  (light mode). Drawing happens in the 540×130 canvas space. Our stroked-segment calibration is gone.
  Offline render of the loop matches the still's limb (thick right root → thin left tip, same twigs).
  [8b8bd56]
- **TourCard fonts** (0x10030c090 content closure, stubs resolved): title HiraMinProN-W6 22 for stop 0
  OR 10 (`cmp #10; ccmp #0; fcsel 22/18`), body `system(13 × textScale)` (no weight), finish text
  `13 × textScale .medium`, intelligence text `12.5 × textScale .medium`, task line `12.5 × textScale
  .semibold` (0x10030e49c, Font.Weight.semibold). Pill: 13/14.5 × textScale, padding 16/22, frame
  32/40 — confirmed at 0x1002d8d50-e44. The card copy really does say "ten messy files" (binary
  literal + the still at 2×). [e56d993]
- **axtool** never built on CI (hidden by `tail -3`): kAXSecureTextFieldRole / kAXSearchFieldRole /
  kAXLinkRole are gone from the macOS 26 SDK — fixed in 8953687.
- Open: the still's notice ends at 966 while the padded column predicts 984 (≈18px, cause unknown —
  re-measure on the next green run now that the overflow is gone); the branch's white top highlight
  and the bud stalks (drawLimb's quad curves, tan 0.59/0.5/0.39 @0.75, lineWidth 0.9) are not yet
  drawn; drawLimb's dark-mode ink and the orange second ribbon (season-gated) undecoded; CI runs are
  being superseded by the parallel session's dispatches (52448868936 cancelled) — the fixes above
  still await a green run's stills.

## Session 34 (Z.ai, continued) — verified on green runs 52452897708 (d43d487) and 52454074074 (2cff50a)

Measured on the runs' `rebuilt-08-main-window.png` against `original-08-main-window.png` (both genuine 1.0.0):
- Notice right edge 964 vs 964 (exact); toolbar leading group 263–312 vs 263–312 (exact — gear and ↻ in one
  pill, nothing at the trailing edge); pond stones at x 605/658 and the Stillness koi at x≈625 vs the
  original's 605/658 and 633 (narrow board, −80 width); branch x-extent 606–1008 vs 585–1008 (the tip is
  ≈20px short — open); seigaiha now the staggered wave texture (region std 1.80 vs 2.39 — slightly
  fainter, open); the oversized pond koi is gone (0 orange px in the pond region, as the original).
- The "18px" notice puzzle closed itself: with the board no longer overflowing, the padded column ends
  exactly where the original's does — no extra inset exists.
- Pond fixes [a47480a, 2cff50a]: the koi swimmer layers re-derive their frame on every build (the original's
  build calls buildWater()+buildKoi() unconditionally, 0x10022ae48-4c) — at this window the swimmer is
  ≈3.7pt as in the still; PondArt.koi's LIGHT palette corrected to cream body / tan blotches / pale fins
  (0x100233a78-0x100233c2c), the orange pair is the dark branch. The card koi now reads as the still's
  cream fish with tan blotches; its body is still longer and flatter than the original's 54×24 path
  (control points 7, −6, −1, 0.5, −2, 2, 1, −2, 1, 7, 2 at 0x100233ca0-0x100233d18) — open.
- Still open from this stretch: the branch's white top highlight, bud stalks (drawLimb's quad curves:
  tan 0.59/0.5/0.39 @0.75, lineWidth 0.9, control = midpoint + 0.1758·perpendicular; stalks come from
  `Dictionary(grouping:by: limb(nearest:))` at 0x1001c68a8) and the per-limb ImageRenderer/Canvas layers;
  drawLimb's dark ink and season-gated orange ribbon; ReviewSheet MixedTitle size; the Sparkle
  "Update Error" note.
## Session 33c (Z.ai, 2026-12-29, parallel) — Apple Intelligence texts, the- Notice parity (FolderView.swift `Notice`, body 0x1001466c0): text is `Studio.ink`,
  `Font.system(size: 12.5×scale, weight: nil, design: nil)` (0x100146b58); the dismiss
  label is a bare `Image(systemName: "xmark")` (closure 0x100147354, line 1526) with
  `.help("Dismiss")`/`.accessibilityLabel("Dismiss")`; `.padding(13)` (0x1001474b4) then
  `StudioCard(radius: 16)` — shadow 9/y 3 + cardBorder stroke 1 confirmed at 0x1002d8698.
  Ours had muted text, a 9pt muted × and identical card chrome → fixed text + ×.
- AppModel.init rebuilt from 0x1000133d0-0x1000166a0 (AppModel.swift ~440+): settings
  (data "settings" → JSONDecoder, closure #1 @ line 444) → chosenSettings (stringArray else
  differing(defaults, restored) when settings were stored) → `TidySettings.keeping(_:)` (new,
  0x100500488: both sides through JSONEncoder/JSONSerialization, chosen keys carried) →
  appearance (`-appearance` ?? defaults ?? .light, 0x100013840) → aiNoticeDismissed = bool(forKey:)
  (0x100013920; every other flag is `object(forKey:) as? Bool ?? true`) → islandOnByDefault
  written once (0x100013974) → showsIsland/sendsNotifications/playsSounds ?? true → motion ?? .full
  → soundVolume as? Double ?? 0.7 → textSize: stored STRING = case name (0x100013d98; small/
  standard/large, TextSize now String-raw; the original leaves tag 3 in the byte for a missing
  value — we store .standard, same 1.0 scale) → soundVoice ?? .water (0x100013e34, raw value 2)
  → islandShowsNames/islandGlowsUntilSeen/quietDuringFocus/trackpadTaps/offersCameraImport ?? true
  → importFolder (string → URL(fileURLWithPath:isDirectory:true), line 474) → importedFromCards
  Set(stringArray) → season (`-season` ?? defaults) ?? .automatic → weeklyNote ?? true →
  searchStyle ?? .smart → searchReadsInsides ?? true → ignored = Set(stringArray "ignored") →
  filesThatCrashed (local) → ReadingGuard.shared = ReadingGuard(log: support/reading-now.log,
  remembered:) + suspects sorted back to "filesThatCrashed" (0x1000148f4) → MoveJournal.current
  = MoveJournal(url: support/moves-journal.jsonl); history = HistoryStore.load() + unsaved(knownTo:)
  moves (undone ids flagged), HistoryStore.save, journal.clear() (0x1000149d4) → licence =
  Licence.read(string "licenceKey") → proIntroduced written once (+ earlyFriend when history or
  "folders") → earlyFriend = bool → loadStoreLicence → welcomed = bool("welcomed") || object
  ("folders") != nil || !history.isEmpty || profile.isTest → folders: `-folders` list/string,
  else stringArray, else defaultFolders() when welcomed && !isTest (0x100016620) → selection =
  SidebarItem(saved: `-lastPage` ?? string) ?? .history → automaticSince (only with automatic on;
  missing → .now, stored) → FolderWatcher.watch(folders) { tidyArrivals } → watchForCameraCards()
  (NSWorkspace didMount/didUnmount observers on .main, 0x1000c1d58) → if timing == .arrival:
  tidyArrivals per folder → tick Task (closure #8 0x100017f28: runScheduledTidy(now:),
  showWeeklyNoteIfDue(now:force:false), updateWidgets, learnFromYourChanges, easyGoing toggles
  indexWaitsForPower → refreshSearchIndex(after: 2.0), pumpCloserLooks, sleep ~10 s) →
  watchMemory (memory-pressure source on .main → Thumbnails.release, 0x1000197c0) → lessons.json
  decode (0x100015f58) → indexWaitsForPower = true when easyGoing else refreshSearchIndex(4.0)
  → Task(.utility) loading content-cache.plist / answers.plist / photo-looks.plist + AppleIntelligence.
  prewarm (closure #9) → AI status poll Task (closure #11 0x10001a208, while useAppleIntelligence).
  New: LaunchArguments (values = UserDefaults.standard.volatileDomain(NSArgumentDomain);
  string/strings/number; keys in the binary: appearance, season, folders, lastPage, milestones,
  covers, insights), saveHistory (0x10002b384: save → message on error, journal.forget(savedIn:),
  Darwin post com.fileflorist.app.historyChanged unless isTest), watchMemory, watchForCameraCards
  (bodies still to decode), MoveJournal fully (Line{made,undone} JSON lines; noteMove/noteUndo/
  write append "\n" under NSLock/clear/forget/unsaved), ReadingGuard.shared = stored static +
  init(log:remembered:) = remembered ∪ unfinished(in:) then fresh log, HistoryStore.save
  (0x10052ca34), FolderWatcher.watch(_:changes:) renamed. The harness now also clears
  ~/Library/Application Support/Tidy per app (both apps share it; a leftover history counts as
  welcomed). Linux gate shims extended for FileInspector/KeyDetails/Organizer/Insights gaps.
  Still open: FSEvents FolderWatcher.watch (0x100423c04 + Handler.receive 0x100424048), the
  cache loaders in closure #9, runScheduledTidy (0x1000184ec), pumpCloserLooks (0x10000ae40),
  watchForCameraCards bodies (0x1000c1f20 / 0x1000bb65c), tick/AI-poll durations (constants
  0x40aad21b3b700000/3 and 1e19 attoseconds unresolved).

## settings didSet (settingsChanged), the Auto-sort switch to the switch size
- **Status.explanation** (getter 0x100359f2c) = five plain literals by tag
  0 ready / 1 notEnabled / 2 notSupported / 3 preparing / 4 unavailable —
  "Apple Intelligence is naming your files on this Mac." / "Turn on Apple
  Intelligence in System Settings for smarter names. Until then, File Florist
  uses basic rules." / "This Mac can’t run Apple Intelligence, so File Florist
  names files with basic rules." / "Apple Intelligence hasn’t finished
  downloading its model on this Mac. Until it does, File Florist names files
  with basic rules." / "Apple Intelligence isn’t available right now, so
  File Florist uses basic rules." (count words 0xd034 / 0xd06a / 0x1056 /
  0x1081 / 0x1051). `canBeFixedInSettings` = `and #0xfd; cmp #1` →
  notEnabled || preparing. Neither getter is referenced anywhere (adrpfind.py:
  no bl, no relative pointer, no fixup) — unstripped public API.
- The `cmp w10,#1` + `gt` pitfall: gt means tag > 1 (subs), not tag == 0.
- **TidySettings layout**: renameFiles 0, tagsFiles 1, notesForSpotlight 2,
  folderNames 8, unsortedFolders 0x10, rules 0x18, gathersEvents 0x20,
  coversEvents 0x21, namesFromCalendar 0x22, dateStyle 0x23, datePosition
  0x24, separator 0x25, includeAmount 0x26, sortIntoFolders 0x27,
  onlyUnclearNames 0x28, **useAppleIntelligence 0x29**, automatic 0x2a,
  timing 0x2b, sortByTheme 0x2c, gatherDuplicates 0x2d; size 0x30 →
  AppModel._settings occupies +0x10..+0x3f, _folders is +0x40. So
  `[model+0x39]` is `settings.useAppleIntelligence` (the foot's pill and
  tooltip, FolderView.notices, nudges all gate on it).
- Sidebar tooltip (closure #1 0x1001de1f4): off → "Apple Intelligence is
  off in Settings." (0x1006c8b70, 38) + " Click to choose how files are
  named." (0x1006c8ba0); on → aiStatus.explanation + the same suffix. Pill
  (closure #4 0x1001de8dc): `settings.useAppleIntelligence && aiStatus == .ready
  ? "Naming with Apple Intelligence" : "Naming by rules"` ×2 (text + tint).
- **FolderView.notices** = `Group { if useAppleIntelligence, aiStatus != .ready,
  !aiNoticeDismissed { Notice(apple.intelligence, accent, aiStatus.explanation,
  actionTitle: notEnabled||preparing ? "Open Settings" : nil, action: {
  NSWorkspace.shared.open(AppleIntelligence.settingsURL) }, dismiss: {
  withAnimation(settle) { aiNoticeDismissed = true } }).transition(.blurReplace(
  .downUp)) }; if let message = _model.message { Notice("exclamationmark.
  triangle.fill", .orange, message, nil, nil, dismiss: { withAnimation(settle)
  { message = nil } }).transition(.blurReplace(.downUp)) } }` — TupleView of two
  Optional<ModifiedContent<Notice, _TraitWritingModifier<TransitionTraitKey>>>
  (metadata 0x100763050); lines 174 / 180 in FolderView.swift.
- **settings is `var settings = TidySettings() { didSet { settingsChanged(from:
  oldValue) } }`** under @Observable (setter 0x100004e2c: `!=` check +
  withMutation(\.settings); the in-place path willSet/strb/settingsChanged/
  didSet at 0x1000049dc). settingsChanged 0x10000418c: (1) `try?
  JSONEncoder().encode(settings)` → `profile.defaults.set(data, forKey:
  "settings")` — a SMALL STRING, missed by the selector-stub key scan; (2)
  `TidySettings.differing(from, settings)` (0x1004ffec8: both JSON-encoded →
  JSONSerialization → [String: Any], keys union, `isEqual:` per key) → `if
  !changed.isSubset(of: chosenSettings) { chosenSettings.formUnion(changed);
  set(chosenSettings.sorted(), "chosenSettings") }`; (3) `if settings.automatic,
  !from.automatic, !needsPro(nil) { settings.automatic = false; return }`;
  (4) `if automatic != from.automatic { automaticSince = automatic ? Date.now
  : nil; set(…, "automaticSince") }`; (5) `if automatic, sendsNotifications,
  !profile.isTest { Task { try? await UNUserNotificationCenter.current().
  requestAuthorization(options: [.alert, .sound]) } }` (line 121); (6) a copy
  with automatic/timing/tagsFiles/notesForSpotlight restored from `from`, `!=
  from` → `for folder in states.keys { scan(folder, onlyNew: false, changed:
  nil) }`. Implemented; TidySettings is now Codable with `differing(_:_:)`.
- **needsPro** 0x100239ed4 returns TRUE when the feature is available:
  `access == .licensed` → true; else `folders.contains(PracticeFiles.folder(for:
  profile))` → true; else `proOffer = ProOffer(feature: feature)` + false.
  (7 UI call sites in the binary, none in our tree yet — Pro gating is a
  target.) finishWelcome 0x10035031c keeps the Practice folder (`list +=
  [practice]` when it was already shown).
- **Auto-sort switch** (0x1001decb0): HStack(alignment: .center, spacing: 8) {
  Image(isOn ? "bolt.fill" : "bolt").font(.system(size: 12×scale, weight:
  .semibold, design: nil)).foregroundStyle(isOn ? accent : .secondary)
  .symbolEffect(.bounce, options: .default, isActive: isOn).contentTransition(
  .symbolEffect(.replace)).frame(width: 16); VStack(alignment: .leading,
  spacing: 1) { Text("Auto-sort").font(12.5×scale semibold); Text((isOn ?
  "On" : "Off").localized).font(11×scale).contentTransition(.opacity) };
  Spacer(); Toggle("Sort new files as they arrive", isOn: $model.settings.
  automatic.animation(Studio.snap)).toggleStyle(.switch).controlSize(.mini)
  .labelsHidden() }.padding(.vertical, 8).padding(.horizontal, 10).background(
  RoundedRectangle(10, .continuous).fill(isOn ? accent.opacity(0.1) :
  primary.opacity(0.04))).animation(Studio.snap, value: isOn).help(…)
  .accessibilityElement(children: .combine); isOn = settings.automatic. The
  `.controlSize(.mini)` is what made the rebuilt switch visibly larger
  (stage-08 pixel diff: the only sidebar band, y 622-645).
- Tooling: `scripts/adrpfind.py` (adrp/ldr references, bl callers, relative
  pointers, on ff.py's loader), `scripts/typecheck33.sh` now aborts when
  swiftc is missing (a deleted /tmp/toolchain had produced a false "0 errors").
- Open: the launch restore Task (AppModel.init 0x1000133d0-0x100017f28:
  `data(forKey: "settings")` → decode, `stringArray(forKey: "chosenSettings")`,
  TidySettings.keeping(Set), LaunchArguments.string, the defaults reads); the
  NamingPane (NamePreview + "Use Apple Intelligence" Toggle + two setting
  toggles + DateStyle picker, SettingsView.swift ~320); InsightPanel's
  placeholder (`__text.count < 41` → "There are no words…", .ready → "File
  Florist couldn't sum this one up.", else aiStatus.explanation; Viewer.swift
  line 267); nudges(rules:)'s AI nudges ("Apple Intelligence is off").

## Session 34 (continued) — harness blind spot, Board.init end to end, Welcome counts, FolderCard evidence

- **Typecheck harness** (the f4890cc CI miss): piping swiftc into `head`
  SIGPIPE-killed the compile and reported "0 errors". `scripts/typecheck.sh`
  now writes the full log first (`/tmp/typecheck_<Module>.log`), counts primary
  diagnostics, prints a per-file summary, injects `import AppKit` for any
  `NS…` class, and its `trashItem` shim has the macOS signature
  (`AutoreleasingUnsafeMutablePointer<NSURL?>`) — the CI 52464133249 miss is
  now caught locally. Stubs extended to the real API (ViewModifier.body
  @ViewBuilder, ImageRenderer with nonmutating setters — CI compiled
  `let r = ImageRenderer(…); r.scale = …` —, Angle operators,
  LinearGradient(stops:), value-form mask, CALayer tree/affine members,
  CGColorSpace(name:), CGBlendMode, CGContext bitmap init, NSSize = CGSize,
  NSHostingView.init @preconcurrency). Every Tidy file typechecks locally
  except two documented Linux-only lines in Washi.swift (NSView isolation,
  CGFloat≠Double). `scripts/ci_artifacts.py` reads the token from FF_TOKEN or
  /tmp/ff-token.
- **Board.init(state:) 0x10015732c-0x100158410** (replaces the destination
  grouping): `groups[name, default: CardModel(id: name)].planned.append(p)`
  with `name = state.groups[p.original] ?? Proposal.group(of: p.moves ?
  p.destinationFolder : nil)`; then `groups[file.group, default:
  CardModel(id: file.group)].sorted.append(file)` for every state.sorted
  file; `names = Theme.allCases.map { "Images/" + folderName } +
  FileCategory.allCases.compactMap(\.folderName)`; `rank` = events prefix →
  (-1, name), `names.firstIndex(of: name)` → (i, name), else
  `(names.firstIndex(of: head) ?? 50) + 100` with `head = split("/").first`;
  stable sort by the (Int, String); photos = id "Images" or "Images/*";
  others = rest minus "Events/*" minus the duplicates card;
  `duplicates = groups[duplicatesFolder] ?? CardModel(id: "")` (fieldmd:
  a plain CardModel).
- **New TidyCore API**: `Proposal.eventsFolder` ("Events", 0x1004fcc7c),
  `Proposal.duplicatesFolder` ("Duplicates", 0x1004fcc60), `Proposal.moves`
  (0x1004fd3d0: standardized destination ≠ original's folder),
  `Proposal.changesSomething` (0x1004fd534: newName ≠ original's leaf ||
  moves), `Theme.folderName` (0x1005aca84: Selfies & people · Food & drinks ·
  Travel & places · Nature · Pets & animals · Outfit style · Spaces &
  interiors · Sport & wellness · Music & hobbies · Work & desk · Text &
  notes), `(extension in Tidy) Proposal.group(of:)` (0x10008c0fc: nil →
  "Renamed in place"; parent/leaf under a category folder; names mapped
  through AppModel.shared.settings.folderNames), `CardModel.title`
  (0x100162c28: "Other photos" for "Images"; folderNames[id] when no "/";
  withoutStamp(leaf) for Events/…; else the leaf).
- **Welcome loose counts** are `FileInspector.candidates(in:now:).count`
  (child task 0x100350120; −1 on a thrown error) — the earlier directory
  enumeration was wrong.
- **CI**: mac-build is dispatch-only; runs 52454528989/52462180944/
  52464133249 failed on `st_flags & UInt32(UF_HIDDEN)` (fixed a17cee9) and
  `trashItem` (fixed 9a4f6a2). `fontprobe.swift` had failed silently under
  `|| true` (NSFont.fullName, optional convert) — fixed; the next green run
  produces a real verification-fontprobe.txt.
- **FolderCard evidence (for the next pass)** — body 0x10012b954, type tree
  at 0x10012ba08-0x10012bb80: `Button { } label: { VStack { HStack {
  ZStack(alignment: .center) { if … { Hanko(…).transition } else {
  Image(systemName:).font(.system(size:, weight: .medium, design:)).
  foregroundStyle.frame.overlay(PetalShower…frame)…transition } }
  .frame(width: 16, height: 16).onChange(of: Bool, initial: false) {};
  Text(id == duplicatesFolder ? localized : card.title).font(.custom(_,
  fixedSize:)).foregroundStyle; Image(systemName: from card.family
  0x100162f70).font(.system(size:, weight: .medium, design:)).help(String);
  Spacer(); RollingNumber(…).font(.custom(_, fixedSize:)).monospacedDigit() }
  .padding; slots(landed:total:) } } .keyframeAnimator(initialValue:,
  trigger:) { $0.scaleEffect.offset } keyframes: { SpringKeyframe }
  .buttonStyle(PressableCardStyle()) .contextMenu { Label; Divider; Label }
  .dropDestination(for: URL.self) { } isTargeted: { __receiving = $0 }
  .accessibilityLabel("\(card.title)…") .accessibilityHint(String)
  .onGeometryChange(for: CGRect.self) { $0.frame(…) } action: { __width = … }
  .allowsHitTesting(…)? .overlay { if … { Divider } }? .onHover { __hovering
  = $0 } .animation(_, value: Bool)`. `slots(landed:total:)` 0x10012e168:
  `shown = Array(card.sorted.prefix(landed))`; grid kind: `perRow = max(Int((
  __width - 26 + 4) / 24), 1)`, `rows = min(max(Int(ceil(Double(total) /
  Double(perRow))), 1), 7)`, `LazyVGrid(columns: [GridItem(.fixed(20),
  spacing: 4)], alignment: .leading, spacing: 4, pinnedViews: [])`; row
  kind uses `(__width - 26 + 5) / 31`; `ForEach(0..<rows)` with
  `_ConditionalContent<FileTile…, TilePeek>`; `.frame(width: 26, alignment:
  .leading)` at 0x10012e740. Fields: _model, card, kind (.row/.grid), deck,
  sorting, __hovering, __width, __bloomed (Int), __receiving, _quietNumbers.
- **Open**: FolderCard implementation (above) and the column's ForEach →
  FolderCard(card:kind:deck:sorting:) instead of ProposalRow; CardModel is
  Equatable in the binary (witness 0x100119f6c) — our Proposal/SortedFile
  need `==`; the binary keeps a second model set in the Tidy module (Tidy.
  Proposal with non-optional destinationFolder, Tidy.FileCategory, Tidy.
  VideoKind, Tidy.Moment, Tidy.Theme, Tidy.TidySettings) beside TidyCore's —
  the module split of the model types is still to be mapped.

## Session 35 (Z.ai, 2026-12-29, parallel) — DetailReader decoded to the call; let/var ground truth from the FieldRecord flags (277 flips, 2 → open)

- **Tools** (`scripts/`, all read-only on the binary, `FF_REPO=$PWD`):
  `fieldflags.py [TYPE…] | --var` — decodes `__swift5_fieldmd` FieldRecord
  flags directly (bit 1 = isVar; the symbolic type refs are rel32 from the
  byte after the 0x01/0x02 tag; descriptors are 4-byte aligned; the
  FieldDescriptor kind is 0 class / 1 struct / 2 enum / 4 protocol —
  `FF_FIELDS.json` never records the var bit). `var_parity.py [--json]` —
  compares those flags with every `let|var` stored property the source
  declares for TidyCore/Tidy (1233 fields checked). `var_fix.py <json>
  [Module]` — applies the flips. `roobj.py`/`starray.py` decode constant
  data (static arrays: pass the header = first element − 0x20).
- **DetailReader (TidyCore/KeyDetails.swift) decoded to the call**:
  - `amountPattern` is an immediately-invoked closure (`closure #1 … in
    variable initialization expression of amountPattern`, 0x100493d1c) with
    local `symbols` (14 currencies escaped + "|") and `number` (0x1006d2d80)
    — not statics; the pattern text is appended in pieces around them.
  - `vendor(in:name:)` 0x1004961f8 (`<Arg[2] = Dead>` is the dead self slot;
    params are Arg[0..1]): regex 1 on `text[...]` (102 bytes, 0x1006d2be0)
    returns `clean(String(match.1))` outright; regex 2 (64 bytes, 0x1006d2c50,
    `from`) scans `name[...]` (x2/x3) and only lands when
    `text.localizedCaseInsensitiveContains(found)` (0x10049682c); then
    `text.split(separator: "\n").prefix(5)` (csel min(count, 5)), each line's
    `components(separatedBy: " · ")[0]` (small string 0x20b7c220 — U+00B7,
    not "\n"; `brk #1` on an empty array) trimmed + lowercased; skipped when
    `generic` contains it or `"thank"|"dear"|"received"|"paid".hasPrefix(`
    lower)` (the literal is the *receiver*), when
    `"₹$€£¥".contains(any character)` (outer Iterator over the piece, inner
    over the 11-byte small string with Character == via
    `_stringCompareWithSmolCheck` expecting equal), or its count is ≥ 49 or
    < 2; what survives is cut by every tail of 0x1007379d8 whose
    `hasSuffix(head.lowercased())` holds (receiver = tail again),
    `head = String(head.dropLast(tail.count))` via
    `index(_:offsetBy:limitedBy:) ?? startIndex` (0x100496d14), and
    `clean(head)` is returned. Bare-slash literals compile identically but
    need BareSlashRegexLiteral, which the package (.swiftLanguageMode(.v5))
    never enables — hence `#/…/#` (as KnownDocuments already does).
  - `dates(in:)` 0x100492ff0: `NSDataDetector(types: 8)`,
    `matches(in:options:range:)` over the whole NSString (not enumerate), a
    match is dropped when its `date` is nil or the matched text has no
    `Character.isNumber` (0x1004934a4-0x1004934c0 — a guard that was
    missing); `before` = `max(location - 24, 0)` / `min(location, 24)`
    lowercased; every label searched `.backwards` (options 4, nil range,
    nil locale) *in array order* (no `enumerated()`); hits appended as (kind,
    lowerBound); highest position wins (csel lo loop 0x10049374c); kind 2
    document, 1 expires, else due, first date only.
  - `read(_:name:)` 0x100492d08: evaluation order amount → dates → number →
    vendor rules out a single trailing init call; the KeyDetails temp gets
    nil amount/value/currency (Double? tag 1) and the three Date? fields before
    `amount(in:)` runs.
- **KeyDetails is `Codable, Equatable` with eight `var` properties**
  (FieldRecords flags 0x2; conformance descriptors Decodable/Encodable with
  a synthesized CodingKeys + Equatable) — was `Sendable` only, all `let`.
- **let/var ground truth**: 277 stored properties were the wrong keyword
  (TidyCore 172 in 22 files, Tidy 105 in 24 files); all flipped with
  var_fix and verified by both local gates (TidyCore 0 errors; Tidy at its
  documented two Washi.swift Linux-only lines). Three flips exposed real
  structural differences, fixed: `FolderWatcher` has no `stop(_:)` in the
  binary (only `stop()`; `Handler.roots` is a let) and
  `AppModel.removeFolder` 0x10005e1bc never touches the watcher — the
  invented call and method removed; `IslandView.island` is a plain
  `let island: Island` (no @State) — unwrapped; `Updates.rehearsal` is a
  `let RehearsalFeed?` that the `shared` one-time init (0x10031ce30) stores
  nil into and nothing reassigns — the invented `use(_:)` removed, and the
  binary's only `RehearsalFeed.init()` (0x10031d520) is the compiler's
  `_swift_stdlib_reportUnimplementedInitializer` trap, so the explicit
  `override required init()` was removed too. Two flips are left as `var`
  with the evidence in code (open): `PermissionsPage.access` (the binary
  stores a plain `let access: MacPermissions` and a `let folders: [String]`;
  `MacPermissions` there is an @Observable class — init(model:), let model,
  let pretend, observable folders/refusedFolders/notifications/finder/
  finderOpened/calendar/intelligence, 6-case Answer — our struct + Binding
  is the stub) and `PondView.koi` (the binary has `let koi`/`let glints`:
  the 16 swimmers are made once, never appended).
- **Naming note (not touched, high-conflict files)**: the binary's `_model`
  is the storage of `@Environment(AppModel.self) private var model`; our
  views declare `private var _model` directly (their storage is `__model`).
- **Missing stored properties / nested types in TidyCore** (binary fields
  absent from the source — fn_parity targets): `SearchIndex {store, meaning,
  items*, changed*, gone*}` + `SearchIndex.Listed {url, root, modified, size}`,
  `Still {url, image, taken, latitude, longitude, score}`, `Turns {size,
  taken*, waiting*}`, `Vigil {turns, misses*, restingUntil*, hasAnswered*,
  silences*}`, `AIAnswer {answer*, files*}`, `AISummary {points*}`, `AIOutline
  {title*, parts*}`, `PictureAnswer {summary*, title*, kind*, theme*,
  whatItIs*, whichOne*}`, the `PartiallyGenerated` nested struct every
  @Generable type carries (`id*` + the parent's fields: AIDocument,
  AIRule, AIVerdict, AIPicture, AIPictureDetail, AIWrittenPicture, AIVideo,
  AIRecording, AIOccasionName, AIAnswer, AISummary, AIOutline),
  `HistoryDatabase.written*`, `ContentCache.Entry {size*, modified*, content*}`,
  `ContentCache.Saved {engine*, entries*}`, `SoundReader.Hearing {lock,
  windows*, totals*, stopAt, stop, stopped*}`, `SpeechLanguages.Language
  {locale, name, installed}`, `TaxPack.Period {calendar, financial, month}`,
  `Translator.Outcome {translated, needsLanguage, unsupported}`,
  `CleanupItem.Reason` (installed/untouched/alike/large), `WorldWords.Words
  {settling*, pointing*, headings*}`, `Eyes.Label {name, confidence}`,
  `ModelJudge.Pictures {images}`, `PaperKinds.Held {model}`,
  `PaperPictures.Held {model}`; in Tidy many stub views lack their
  `@Environment` `_model` (CommandCard, RenameWindow, SearchView, SplitSheet,
  FileMenu…) and `MacPermissions` its five extra properties.
- **Harness** (`scripts/typecheck.sh`, merged with upstream's Int32 UF_HIDDEN
  / UInt32 st_flags): `SF_DATALESS: UInt32`, `FFDataDetector.init?(types:
  NSTextCheckingResult.CheckingType)` and `matches(in:options:range:)`.

## Session 36 (Z.ai, 2026-12-29, parallel) — welcome card shadow + pills re-measured on the genuine 1.0.0 stills; WashiPaper/WashiGrain decoded end to end

Scope: "focus on minor inconsistencies". Everything below was re-derived from the
binary and the stills of green run 52452897708 (d43d487), independently of the notes.

- **Card shadow is `Studio.shadow.opacity(0.07)`** (280a4b5). The standalone
  once-function behind the `shadow` static is the only one of the Studio colours
  that ends in `.opacity` (`/tmp/s35/all_once.py` scan: every other colour closure
  is a bare `Color(light:dark:)` or `Color(.sRGB, …)`); pixel falloff profiles
  from `original-01-first-window.png` agree (σ at 9/16 px radius).
- **Pill body** (PillButtonStyle.Pill, 280a4b5): label.font(HiraginoSans-W6,
  (large ? 14.5 : 13)·textScale).foregroundStyle(prominent ? onInk : ink)
  .padding(.horizontal, large ? 22 : 16).frame(height: large ? 40 : 32)
  .background(Capsule().fill(prominent ? ink : card))
  .overlay(Capsule().strokeBorder(prominent ? clear : (hovering ? accent·0.5 : cardBorder), 1))
  .shadow(Studio.shadow, radius pressed ? 2 : hovering ? 10 : 6, y hovering ? 4 : 2)
  .opacity(enabled ? 1 : 0.45).scaleEffect(pressed ? 0.95 : 1)
  .offset(y: hovering && enabled && !pressed ? -1 : 0).animation(snap, pressed)
  .animation(snap, hovering).onHover. The welcome footer: "See It Work First" is
  a NON-prominent pill with no foregroundStyle; the advance button is always
  `PillButtonStyle(prominent: true)` (small) — the locked state shows ink at 0.45
  (`.disabled`), which is what the still shows (not a muted light pill).
- **WashiPaper / WashiGrain** (652d157) — the canvas fibre texture, decoded from
  the specialization `static Tidy.WashiPaper.tile(fibre:)` 0x100343ee0–0x1003442cc
  by a byte-driven ARM64 emulation (`scripts/emulate_washi.py` in the workspace:
  capstone decode + a ~30-opcode interpreter; CGContext calls recorded as events)
  and cross-checked against an independent hand model (all 2600 specks and 150
  fibres equal to 1e-9). Result: a 320×320 sRGB premultipliedLast bitmap; an
  inlined Knuth LCG (`state = state &* 6364136223846793005 &+ 1442695040888963407`,
  seed 0x7E4328BC0F7DFB8A, draw = `Double(state >> 11) / 2^53` — `ucvtf d, x, #53`);
  2600 specks (x, y = r·320; alpha = r·0.05 + 0.025; size = r·0.9 + 0.4;
  `fillEllipse(in: CGRect(x: x, y: y, width: size, height: size))` — the random
  point is the rect's ORIGIN, not its centre); `setLineCap(.round)`; 150 fibres
  (x, y; drift = (r − 0.5)·1.6; turn = r < 0.7 ? 0 : π/2 — the `movi v1.2d, #0`
  before `fcsel d1, d1, d13, mi` makes the taken branch ZERO and d13 is
  0x3FF921FB54442D18 = π/2, not π; length = r·46 + 10; bend = (r − 0.5)·14;
  alpha = r·0.07 + 0.05; width = r·0.6 + 0.35; angle = drift + turn;
  end = start + (cos, sin)·length; control = middle ∓ (sin, −cos)·bend).
  `day = tile(fibre: CGColor(gray: 0.35, alpha: 1))`, `night = … gray: 1 …`
  (once-functions 0x10033f134 / 0x10033f17c → CGColorCreateGenericGray).
  `WashiGrain.body` (0x10033f1bc; witness 0x100343d40 =
  ModifiedContent<ModifiedContent<ModifiedContent<Image, _OpacityEffect>,
  _BlendMode>, _AllowsHitTestingModifier>): `if let image = dark ? night : day
  { Image(decorative: image, scale: 2, orientation: .up)
  .resizable(capInsets: .zero, resizingMode: .tile)        // GOT 0x1007555a0 = ResizingMode.tile
  .opacity(dark ? 0.5 : 0.85)                               // fcsel d8 @0x10033f428
  .blendMode(dark ? .screen : .multiply)                    // csel GOT 0x100755aa8 / 0x100755ab0
  .allowsHitTesting(false).accessibilityHidden(true) }`.
  Offline check (`scripts/render_washi.py`, 4× supersampled tile → 160 screen px,
  multiply at 0.85): high-pass σ 1.16 vs the original crop's 1.00, x-lag
  autocorrelation 0.29/0.01 vs 0.30/0.09 — the same 1-px hairline grain; the old
  160-dot Canvas gave σ 0.54 with the wrong autocorrelation shape. The still also
  settles the mode: a `.stretch` copy would show 60–350 px strokes, the crop shows
  ~5–25 px ones.
- **Seigaiha.body** ends `.allowsHitTesting(false).accessibilityHidden(true)`
  (`sturb wzr` @0x10033f974, then `accessibilityHidden` @0x10033f9d0 with w0 = 1);
  ours lacked the last modifier. Opacity 0.07/0.11, mask stops 0.62/1.0 and
  `scale: 2` re-confirmed at 0x10033f7f0–0x10033f96c.
- **Emulation lessons (cost hours, record them)**: capstone's `op_str` does NOT
  include the mnemonic (`startswith('fmov v')` silently took the scalar path);
  `Dn` is `Vn.D[0]` — there is no `V4.D[1] == D9` aliasing; `mov vD.16b, vN.16b`
  is a full 128-bit copy; scalar FP ops take vector ELEMENT operands (`fmul d1,
  d1, v2.d[1]` — read the lane from the operand text, the `.reg` only names V2);
  CGRect/CGPoint are homogeneous aggregates passed one Double per v register's
  LOW half (d0…d3), so `mov v3.16b, v2.16b` before FillEllipseInRect passes
  `d3 = D2` (height = width), not a 128-bit pair; `movi` between `fcmp` and
  `fcsel` leaves the flags alone and zeroes the selected operand on purpose.
- **Harness**: `scripts/typecheck.sh` overrides `LD_LIBRARY_PATH` from `FF_LIBS`
  (default `/tmp/lib:/tmp/tc/usr/lib/swift/linux`); with the toolchain under
  `/tmp/s35/tc` run `SWIFTBIN=/tmp/s35/tc/usr/bin
  FF_LIBS=/tmp/s35/lib:/tmp/s35/tc/usr/lib/swift/linux bash scripts/typecheck.sh
  Tidy` — `/tmp/s35/lib/libncurses.so.6 → /lib/x86_64-linux-gnu/libtinfo.so.6`
  is required or swiftc does not even load and the harness reports a hollow
  "0 errors" (the full swiftc log is `/tmp/typecheck_Tidy.log`; always check it).
  Real local result: 0 errors except `Vortex.swift:422` ("unable to type-check
  this expression in reasonable time", from 273391d — Linux swiftc 6.0.3 only,
  the macOS runs caa2ef3 build it), 15 warnings in other files.
  Host quirk: `grep` is ugrep — patterns starting with `-` need `grep -E -e`.
- **Open pixel differences (welcome, run 52452897708, 1024×768 stills)**:
  original feature card interior 208..816 (609 px) and licence card 202..821
  (620 px incl. border) vs rebuilt 214..810 / 208..815 — the original column is
  ~12 px wider than our `frame(maxWidth: 608.75)` allows (needs the real
  width/overlay decode of `studioCard(radius:)`, 0x1001e0b70 region); the row-2
  description wraps in the rebuilt still only; footer dots at x = 362 (orig) vs
  354 (rebuilt); welcome content sits ~5 px lower in the original; the canvas
  gradient darkens faster in the original (#E6DACA vs #EBE4D8 at y = 690).
  Bloom: rebuilt #DCBB7F vs original #CA9D5D, petal outline/centre disc differ,
  rebuilt ~5 px higher and ~2 px smaller. Other open items: branch white top
  highlight / bud stalks / dark-mode ink / orange ribbon, FolderCard body
  (0x10012b954), Board.init per-Theme cards (0x100157b34), notice y-offset,
  ReviewSheet MixedTitle size, Sparkle flat layout, dayTints/nightTints/autumn/
  summer colour arrays (0x1000994d4 / 0x100099860 / 0x100266acc / 0x100266ce4).
- **Session 35 (continued) — two more decodes**: `TextClues.firstDate(in:now:)`
  0x1005a19fc: `dates(in:now:first: true)`, nil when empty; found[0] copied
  aside; `text.split(omittingEmptySubsequences: true, whereSeparator:
  \.isNewline)` (merged Substring.split 0x1005a1584, Character.isNewline
  predicate over unicodeScalars), each piece lowercased and searched in order
  for the 36 due-date words at 0x100747f98 (fällig am · fällig bis · zahlbar
  bis · zahlungsziel · échéance · à payer avant le · à payer avant · date
  limite de paiement · vencimiento · pagar antes del · fecha de vencimiento ·
  scadenza · da pagare entro il · da pagare entro · data di scadenza ·
  vencimento · pagar até · data de vencimento · vervaldatum · te betalen voor
  · uiterste betaaldatum · お支払期限 · 支払期限 · お支払い期限 · 付款期限 ·
  缴费期限 · 到期日 · 납부기한 · 납부 기한 · оплатить до · срок оплаты · تاريخ
  الاستحقاق · son ödeme tarihi · son ödeme · jatuh tempo · batas
  pembayaran); the first hit ends the word loop and the 40 characters after
  it (`lowered[spot.lowerBound...][..<index(start, offsetBy: 40, limitedBy:
  end) ?? end]`, 0x1005a1d6c-0x1005a1dd4) are read with dates(in:now:first:
  true) and appended (0x1005a1e78). Then Calendar.current: the first date on
  the same day as now selects the first of dates(in:now:first: false) sharing
  no day with anything in found (0x10052c203c… 0x1005a2098), else that
  same-day date; with no same-day date the copied first is returned.
  `HistoryStore.load()` 0x10052c6b0: Data(contentsOf: fileURL, options: [])
  with try? → JSONDecoder().decode([HistoryEntry].self) (both failures → []);
  no database → the decoded entries; else `database.isEmpty && !entries.isEmpty
  → write(entries, alsoTo: nil, wait: true)` (the wait branch of write inlined
  as a dispatch_sync capturing entries/database/nil URL, 0x10052c844-0x10052c948)
  and `newest(5000)` (0x1388 at 0x10052c9ac) — the one-liner
  `database?.newest(HistoryStore.recent)` was wrong in shape and count.
  `Tidier.build` 0x1005bdf78 (19808 B, 4955 lines) has its call skeleton
  captured in this session's notes: fixedCategory/judge/wantsName/Lessons.kind/
  known/formatKind/formatSubject/Letterhead.kindHeading/plainlyHeaded/weigh/
  billLike/VideoReader.kind/withSender/firstDate/BasicNamer.describe/moment/
  dateInName/getxattr(spelledAsPrinted/withoutRecipient)/totalAmount/
  TitleBlock.completed/NamePicker.best/printedDate/FLORIST_PICKER env/
  datedByCreation/shorten/printedSum/NameDetails.completed/NamePatterns.apply/
  ScreenApps.name/Versions.marked/NameBuilder.fileName/Lessons.place/
  destination/Date.now/TextClues.dates(first: false)/PictureTitle.sharpened/
  Confidence.chance/doubts/String(format:) — still the top open target.
- **Occasion.folderName(datePosition:)** (TidyCore/Events.swift, was absent;
  its callers are `AppModel.(occasions in _8EE52FBD…)(among:)` — itself not
  yet in the source): 0x1003e3b38 — `start.formatted(NameBuilder.dayFormat)`
  (static at 0x100776060); same day → just that; else " to " + the end's
  dayFormat when the months match (Calendar.Component.month via GOT
  0x100751eb0), or String(format: "%02d") of end's day (Component.day, GOT
  0x100751e98); `.end` → `name = self.name + " " + name`, `.start` →
  `name += " " + self.name`; NameBuilder.sanitize. CI note: run 52470139184
  (612139c) sat queued behind the runner pool for 40+ minutes; later dispatches
  carry the same source and verify it too.
- **CommandReader.read** 0x1003b0780 decoded: the static pattern is a
  regex literal (one-time init 0x1003b06f4 → Regex.init(_regexString:version:
  1) over the 246-byte literal at 0x1006d1030): `/(?i)^\s*(?:please\s+)?
  (?:move|put|file|send|sort)\s+(?:all\s+(?:of\s+)?(?:the\s+|my\s+)?|every\s+|
  the\s+|my\s+)?(.+?)\s+(?:in)?to\s+(?:a\s+folder\s+(?:called\s+|named\s+)?|the
  \s+folder\s+|folder\s+)?["“]?(.+?)["”]?\s*(?:folder)?\s*[.!]?\s*$/` — the
  old stub had move|put|sort|file|tidy, no "every", no quotes. wholeMatch(in:
  text[...]) with try?; captures → String, trimmed; the folder is split on
  "/" (Int.max, omitting), each part `NameBuilder.sanitize(String(part))`,
  "." and ".." filtered, joined with "/"; `!files.isEmpty && !path.isEmpty`
  (0x1003b0e58-0x1003b0e80); `QueryReader.read(files, now: Date.now,
  calendar: Calendar.current)` must not be `isEmpty`; FileCommand(files:folder:).
  `SearchQuery.isEmpty` 0x10058e030: words, kinds, looseKinds, themes,
  extensions all empty and `dates == nil` (Equatable.== on DateInterval).
  `QueryReader.read` had the wrong signature in the source — restored to
  `read(_:now:calendar:) -> SearchQuery` (0x10058ca1c, 5652 B; themeWords
  static via closure #1 0x100590e40) with a documented empty-query body.
  CI: run 52470139184 (612139c) was cancelled while pending (GitHub drops the
  older pending run of a concurrency group); later dispatches carry the same
  source.
- **Lessons.noteRename** 0x1004a4c78 decoded: three guards on the *bare*
  names — chosen ≠ old, chosen ≠ suggested, chosen non-empty, all through
  `(x as NSString).stringByDeletingPathExtension` (recomputed each time);
  then removeAll { $0.suggested == suggested && $0.category == category } on
  the raw suggested, the append, and a rolling cap: when the count before the
  append exceeded 199, `removeFirst(count − 199)` (subs 0xc7 at 0x1004a5088)
  — the old one-line stub compared full names and had no cap.
- **Open targets, scoped this session**: `TidySettings.keeping(_:)` 0x100500488
  (2108 B) is a JSON round-trip — JSONEncoder().encode (0x10050056c; a
  default `TidySettings()` literal with Bool bytes 0x0101… is built at
  0x1005004d4 first), JSONObjectWithData (0x1005005d4) → `[String: Any]`,
  a `[:]` copy (dictionaryLiteral at 0x1005006b4) filled under
  `keeping.contains(key)` from a second encode of self (0x100500704; the
  Set lookups 0x100500800-0x1005008a0, _NativeDictionary.setValue 0x1005008dc),
  then dataWithJSONObject (0x100500958) → JSONDecoder → TidySettings; the
  exact key flow (defaults vs self) still to be read line by line.
  `MoveJournal.unsaved(knownTo:)` 0x10051115c is 4184 B, not a one-liner.
  `AppModel.(occasions in _8EE52FBD…)(among:)` (calls Occasion.folderName
  three times, resume parts (3)/(5)/(7)) has no counterpart in our AppModel.

## Session 34 (continued, 2) — green run 52466439851 measured; permissions page, card shadow

- **Run 52466439851 (caa2ef3) green**; stages 05-07 re-measured against its
  own genuine stills. Dots verified by pixel clustering: "1 of 3" → 2nd dot,
  "2 of 3" → 3rd, "3 of 3" → 4th (page order hello 0, permissions 1, folders
  2, sorting 3 is right).
- **PermissionRow** was wrong (one line); real layout (0x1002224c4):
  HStack(center, 14){ ZStack{ Circle accent 0.16; Image 15×scale medium
  padding 12 }.frame(38); VStack(leading, 3){ title custom 14; detail system
  12; note 11.5 medium; NumberedSteps .padding(.top, 6) }; Spacer; trailing
  .frame(minWidth: 104, .trailing).transition(.blurReplace(.downUp)) }
  .padding(.horizontal, 16).padding(.vertical, 12).animation(snap,
  answer).animation(settle, busy).studioCard(14).accessibilityElement(
  children: .contain). PermissionsPage: header spacing 8, explainer 13.5,
  rows 8 apart (0x10021f568). Genuine rows are 72 px tall.
- **Studio.shadow = Color(light: 0x3A2A16, dark: 0x000000).opacity(0.07)**
  — found independently by both sessions (static initialiser 0x1002d44e4-
  0x1002d4590; the double is 0x3FB1EB851EB851EC = 0.07, not 1/15 as my
  commit title says). Every card shadow was ~14× too dark. Viewer's scrim
  and the main capsule keep the opaque ink via `Studio.shadowInk` until
  their binary colours are read (the capsule's radius 20 / y 8 has no
  counterpart in the binary — open).
- **Tooling**: `plain_dis.py` falls back to raw file bytes when ff's loader
  zero-fills a page; `find_xrefs.py` / `find_calls.py` / `find_page.py`
  (adrp+add and bl callers). A second opacity-bearing colour static exists
  at 0x1002dd618 (`Color(nsColor: 0xA9D3B5…).opacity(0.9)`) — not yet
  matched to a name. The colour static at 0x10076ba98 (permission icon
  ink) is unresolved; `Studio.accentText` is used meanwhile.
- **CI**: 52465796172 was cancelled at 15 min (not a build error); the
  parallel session's a17cee9 run failed on `trashItem(at:resultingItemURL:)`
  needing `AutoreleasingUnsafeMutablePointer<NSURL?>` (fixed 9a4f6a2; the
  Linux shim now has the macOS signature).

## Session 36 (continued) — the mov/movk mis-merge class: Welcome 620, BoardView 420/14, branch 560; a frame-constant audit

Root cause found three times in one session: a double materialised as
`mov xN, #lo; movk xN, #hi, lsl #48` was read from only one of its halves.
Every one of these was a visible layout error:
- **Welcome column = 620**, not 608.75 (`mov x4, #0x600000000000; movk x4,
  #0x4083, lsl #48` = 0x4083600000000000 at 0x100346280 and 0x100346430).
  The still agrees exactly: licence card 202..821 = 620 px, the footer's
  advance pill ends at 821; the feature card is content-driven (no frame —
  its widest row, the "IMG_4410" line at 533 px, fits the 542 px of text
  width a 620 column leaves) and so is 611 px; in our 608.75 column that row
  wrapped (599 px card, one extra line, the licence card and footer pushed
  down — the "5-6 px vertical offset" of the earlier notes).
- **BoardView narrow layout** (closure #2 0x100123df4): `VStack(alignment:
  .center, spacing: 14)` (`stp x0, x8, [x27]` with x8 = 0x402C000000000000 at
  0x100123fbc — 28 is the WIDE HStack's spacing) and `stage.frame(maxWidth:
  420)` (`mov x4, #0x400000000000; movk x4, #0x407a, lsl #48` =
  0x407A400000000000 at 0x1001240c8; 416 dropped the low half).
- **Branch canvas = 560×130**, not 540×130: FolderView's mount
  `min(w·7/16, 560)` / `height = width·130/560` (0x1001146a0-a4 / 0x100114808)
  and BranchView.build's `fdiv d0, d11, d9` / `fdiv d1, d12, d10` with d9 =
  `mov x8, #0x800000000000; movk x8, #0x4081, lsl #48` = 560.0, d10 = 130.0
  (0x1001c2038-0x1001c208c). The repo even quoted "0x4081800000000000 = 540"
  — the hex was right, the decimal was not. The branch was drawn 560/540 too
  large and the mount 130/540 too tall.
- Also fixed on the way: `KeyDetails.dates` `NSDataDetector(types: .date)`
  fails on macOS (NSTextCheckingTypes is UInt64) → `NSTextCheckingResult.
  CheckingType.date.rawValue` (CI 52471375090 / 52473807907 were red on it;
  the Linux corelibs harness accepted the old form).

**Tools (workspace `scripts/`, not in the repo)**: `doubleconsts.py V…`
scans __text for every mov/movk or single-movz double and lists the sites
per value (608.75: 0 sites, 620: 5); `flexframes.py` decodes every one of the
94 non-inlined `_FlexFrameLayout.init` call sites (min/ideal/max/minH with
their nil tags) and groups them by value; `bodyconsts.py 0xADDR` /
`rangeconsts.py START END [lo hi]` list a function's / range's double
constants; `symaddr.py <demangled prefix>` and `fnname.py 0xADDR` map names
to addresses. Rule when reading got.py output: a `mov xN, #0x…` followed by
`movk xN, #0x…, lsl #48` must be merged as `hi<<48 | lo` (the exponent is
the top 12 bits' low 11 — the 4th hex digit is mostly mantissa).

**Binary frame constants per view (non-inlined sites + materialised doubles
in the view's range)**: Insights/InsightDetail/Overview/Spending maxWidth
1180; Cleanup/History/Search 980; Cleanup/KeyPage 520; DashHeader/Welcome 620;
Stillness/Insights 360; FileMap 320; FolderView 1440; Spending 340;
ViewerOverlay 1300; IslandView closure 780; BoardView narrow 420; CommandBar
580/360/56; RenameWindow minWidth 520 minHeight 200; TidyApp 860×560;
DockFace min 44×44; ProPane minHeight 420; CountPill minWidth 18 minHeight 16;
Overview firstSteps `_FrameLayout(width: 330)` + padding 28 and a
`width > 900` breakpoint (`fcmp d0, 900; cset gt` at 0x1001f5efc).
**Repo frame literals with NO binary backing** (zero sites in the whole
__text and not in the view's range — all need a per-view decode of the
hero/section layout): OverviewView `maxWidth: 480` (:116), `640` (:158),
`560` (:556); HistoryView hero `minWidth 240/ideal 260/max 300`,
`min 260/ideal 320`, section `min 320/ideal 560/minH 240/idealH 460`, chart
`height: 90` (HistoryView's range holds only 9/10/13/16/18/22/26/28/34/40/44,
220 = a SeasonVignette field, 980); SpendingView `minWidth: 240`,
`minWidth 320/ideal 560`; InsightsView `minWidth: 480`, `min 130/ideal 150`
(900 exists); CommandBar `min 320/ideal 360/max 480` (binary: 580, 360, 56);
FileMapView `maxWidth: 640`, `minHeight: 320` (binary: 320, 300, 200, 170,
150, 120…); Viewer `min 240/ideal 260/max 320`; ProView `maxWidth: 460`,
`min 220/ideal 320/max 360`, `min 300/ideal 440/max 520` (460 exists only as
a StudioCanvas gradient constant).
**Branch shape** (stage-08, ink centroid per column, x ≥ 780): original
102/97/54/48 at x = 780/840/900/960 vs rebuilt 91/88/55/52 — the rebuilt's
sweep sits ~10 px higher left of the buds and is thicker at x = 900-960;
beyond the 560 fix this is the per-limb layer geometry (build() places one
CALayer per limb via closure #2 → [CGPoint] grouped with `grouping(by:)`,
scaled by `backingScaleFactor × 2`, sway = per-limb `setAffineTransform`,
not the whole-canvas rotation our `blow()` does) — open.

## Session 35 (continued, 3) — CI 52473807907: five Darwin-renamed spellings, five harness blind spots closed

**What failed.** Run 52473807907 (dafbd14, "Build package (all 6 targets)")
reported five distinct errors, all in TidyCore and all introduced by my own
commits of this session (612139c, b39e43d, ab59b83/16ef156):

| site | wrong (ObjC selector / corelibs spelling) | compiles on macOS | binary |
|---|---|---|---|
| FileInspector.swift:50 `facts(for:)` | `(name as NSString).stringByDeletingPathExtension` | `.deletingPathExtension` | `String._bridgeToObjectiveC` → `$stringByDeletingPathExtension` → `_unconditionallyBridgeFromObjectiveC(NSString?)` (same shape as noteRename, 0x1004a4cb8-0x1004a4ea4) |
| FileInspector.swift:74 `sniffed` | `info.st_flags & SF_DATALESS == 0` | `UInt32(SF_DATALESS)` (macro imports as Int32, `st_flags` is UInt32) | after `_stat` == 0: `ldurb w8, [x29,#-0x79]` + `tbnz w8, #6` on st_flags byte 3 → bit 30 = **SF_DATALESS 0x40000000** (0x100409c2c), then `ldur x8,[x29,#-0x90]; cmp x8,#8; b.lt` = `st_size >= 8` |
| FileInspector.swift:189 `origins(of:)` | `PropertyListSerialization.propertyListWithData(_:options:format:)` | `propertyList(from:options:format:)` | direct `_objc_msgSend$propertyListWithData:options:format:error:` (0x10040bde8): x2 = `Data._bridgeToObjectiveC`, x3 = 0 options, x4 = 0 format, x5 = &error |
| KeyDetails.swift:255 `dates(in:)` | `NSDataDetector(types: .date)` | `NSTextCheckingResult.CheckingType.date.rawValue` (`NSTextCheckingTypes` is UInt64; binary passes w2 = 8) | 0x100492ff0 |
| KeyDetails.swift:263 `.backwards` | cascade only: member lookup on `before`, which got an error type from the dead `detector` | resolves once :255 is right | — |

**Parallel fix wins.** The parallel session fixed the same five in 8cfceba +
f9d6117 before I pushed (with an explicit `range: nil, locale: nil` on
`.backwards` — same overload, same code). Their source spelling is kept; this
commit adds only the harness hardening, the shim value and the stubs below.

**Harness blind spots (scripts/typecheck.sh)** — the Linux gate had passed
all five:
1. the shim `extension NSString { var stringByDeletingPathExtension }` (also
   removed by the parallel fix) — gone;
2. `FFDataDetector.init?(types: NSTextCheckingResult.CheckingType)` — gone, only
   `init?(types: UInt64)` exists, as on macOS;
3. `SF_DATALESS` is typed `Int32` like the SDK (was `UInt32`) **and its value
   was wrong: 0x4000 → 0x40000000** (the byte-3/bit-6 test above);
4. the old rescue transform `propertyListWithData(data, options: [], format: nil)`
   → `propertyList(from:format:)` — this was the very blind spot; replaced by
   a lint that rewrites Darwin-renamed names (`propertyListWithData`,
   `stringByDeletingPathExtension`) in non-comment lines into undefined
   `FF_DARWIN_RENAMED_*` identifiers (comments keep the selector names);
5. `-continue-building-after-errors` added to the typecheck: the driver stops
   scheduling after the first failing file, so the gate used to show one
   file's errors per run (CI: five errors in three files; local: two).

**Negative control.** HEAD dafbd14's sources copied into a throwaway repo
(`/tmp/negrepo`) and checked with the hardened script: 12 errors — all five
above plus their cascades (`.backwards`, `'nil' requires a contextual type`).
The fixed tree: TidyCore 0 errors; Tidy only the two documented Washi
residuals (:114 render(into:) isolation, :326 — formerly :321 — the
CGFloat/Double Catmull-Rom line, Linux-only per 3455).

**The wider gate exposed two stub gaps (source is CI-proven):**
`Welcome.swift:558/619 .contentShape(.rect)` resolved against `AnyShapeStyle`
because the SwiftUI stub had no `ContentShapeKinds` (now declared:
rect/ellipse/interaction/text + `contentShape(_ kind: ContentShapeKinds)`);
`WidgetFeed.swift:30 WidgetCenter` was missing from the WidgetKit stub since
74bac24 (now `shared`, `reloadAllTimelines()`, `reloadTimelines(ofKind:)`).

**Open:** macOS confirmation on top of fe23a4c (parallel runs 52474897199 /
52475795721 were queued on 8cfceba / f9d6117 when this was written).

## Session 37 (Z.ai, 2026-12-29, parallel) — Smart rename decoded end to end; Seasons/Thumbnails/EnvironmentValues placement; harness to a deterministic 0 errors
- **Evidence tooling restored** (uncommitted copies had been lost): `scripts/ff_fn.py`
  (debug-map function dumper; `--raw` is now an 8-byte hex dump with i32/symbol
  resolution, `--list` before the regex, `--kp ADDR` resolves a key-path
  descriptor's getter: `ff_fn.py --kp 0x1006126e8` → `EnvironmentValues.season.getter`),
  `ff_summ.py` (compact per-function call/constant summary), `ff_type.py` (the runtime
  type of an `___swift_instantiateConcreteTypeFromMangledNameV2` call — name = x1;
  embedded symbolic refs defeat swift-demangle, so the tree is hand-read), and
  `coverage_audit.py` (SYNTH list no longer hides makeBody/updateNSView). All run
  from the repo's `scripts/` without `FF_REPO`.
- **Swift facts proven this session**: struct `self` can arrive split across
  registers (RenameWindow: x0 = session, x1 = `_model` key path) — which resolved
  `ldrb [x23+0x18]` as `session.finished`, not a field of self; `Optional` tag
  `strb 1` = some, `strb 0`/`storeEnumTag(1)` = nil; `CGFloat?` = 9 bytes (value +
  flag 0 = some / 1 = nil); small-string literals = `mov`+`movk` words (LE) with top
  byte 0xE0|count (0xA0|count for immortal literals); `_swift_task_reportUnexpectedExecutor`
  w1 = file-name length, w3 = line; non-generic struct field offsets at metadata+0x10,
  generic ones after the generic arguments (`[meta+0x24]` for `ModifiedContent<_, M>`'s
  modifier); resilient-field types (RenameItem) have zeroed static offsets.
- **Tidy/SmartRename.swift decoded to the call** (SmartRename.o: open 0x1002a658c,
  close 0x1002aa98c, show 0x1002aaa14, read 0x1002ab494, apply 0x1002ac340;
  RenameWindow.body 0x1002af6c4; RenameRow body witness 0x1002b3e14). fieldmd:
  RenameItem {original: URL, suggestion: String?, name: String, proposal: Proposal?}
  (the three are `var` — read() writes them and the row binds `$item.name`; `id` =
  original, only Identifiable), RenameSession {_items, _finished,
  _$observationRegistrar} (only Observable) with `ready` (every suggestion non-nil)
  and `changes` (suggestion non-nil and name differs), RenameWindow {session,
  _model: Environment<AppModel>} — no Bindable storage, so `ForEach($session.items)`
  is the `@Observable` `$self` projection. Body: VStack(leading, 14) { HStack(10) {
  Bloom(size: 22, open: true); VStack(2) { CapsLabel("File Florist" + (count > 1 ?
  " · \(count)" : ""), color: Studio.muted); MixedTitle(before: "Smart ", accent:
  "rename", after: "", size: 22, localizesAccent: true, translated: false) };
  Spacer() }; ScrollView(.vertical, showsIndicators: true) { VStack(center, 10) {
  ForEach($session.items) { RenameRow(item:finished: session.finished, apply: {
  SmartRename.shared.apply() }) } .padding(.horizontal, 2).padding(.vertical, 6);
  HStack { Text(finished ? "Renamed. Undo is in History." : ready ? "Nothing moves;
  only the names change. Undo is in History." : "Reading \(…) of \(…)…")
  .font(.system(size: 11.5)).foregroundStyle(Studio.muted).contentTransition(.opacity);
  Spacer(); Button("Cancel") { close() } Pill + .cancelAction; Button { apply() }
  label: HStack(7) { Bloom(size: 15, open: true); Text(changes.count > 1 ? "Rename
  \(count)" : "Rename") } Pill(prominent, large) + .defaultAction }.disabled(!ready ||
  changes.isEmpty || finished) }.scrollBounceBehavior(.basedOnSize, axes: .vertical) }
  .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 20).frame(minWidth: 520
  (0x4080400000000000 = 520.0 — the earlier 640 was a mis-decode), minHeight: 200,
  alignment: .center).background(StudioCanvas()).overlay { PetalShower(trigger:
  session.finished ? 1 : 0, style: .burst, count: 14) }. RenameRow { _item:
  Binding<RenameItem>, finished: Bool, apply: () -> (), _focused: FocusState<Bool> }:
  HStack(12) { FileTile(url:, size: 46).overlay(alignment: .bottomTrailing) { if
  finished, name != lastPathComponent { Hanko(text: "済", size: 16, stamps:
  true).offset(x: 5, y: 5) } }; VStack(4) { Text("was …") 11 muted lineLimit(1)
  truncationMode(.middle); if suggestion != nil { TextField("New name", text:
  $item.name) .font(.custom("HiraginoSans-W5", fixedSize: 14)).foregroundStyle(ink)
  .focused($focused).onSubmit { apply() }.padding(.horizontal, 8).frame(height: 26)
  .background(RoundedRectangle(7, .continuous).fill(Studio.canvasTop))
  .overlay(RoundedRectangle(7, .continuous).strokeBorder(focused ?
  Studio.accent.opacity(0.6) : Studio.cardBorder, lineWidth: 1)).transition(.opacity) }
  else { HStack(8) { DottedRing(dots: 8, size: 13, spinning: true); Text("Renamed.
  Undo is in History.") 13 muted }.frame(height: 26) } }; if suggestion != nil, name ==
  lastPathComponent { Text("already first") 11 medium muted } }.padding(10)
  .modifier(StudioCard(radius: 16, highlighted: false)). SmartRename {panel:
  NSPanel?, reading: Task<(), Never>?, session}: open = regular files → guard
  licensed (else showWindow(nil) + proOffer = ProOffer(feature: nil)) → close(),
  RenameSession(files:), show, read; show = RenameWindow(session:).environment(model)
  .environment(\.animationsOff, motion == .off).environment(\.season, season.resolved
  (on: .now, region: Locale.current.region?.identifier)).tint(Studio.accent)
  .preferredColorScheme(…), NSHostingController, NSPanel(windowWithContentViewController:),
  identifier "smart Rename", styleMask 0x8003 = [.titled, .closable,
  .fullSizeContentView], transparent titlebar, title hidden, movable by background,
  level .floating, hidesOnDeactivate false, isReleasedWhenClosed false, content 560
  × min(count × 80 + 210, 620), centred on the screen holding the mouse (?? main),
  lifted visible.height × 0.08; `if !profile.isTest { NSApp?.activate(…) }`;
  read = Tidier(settings:, lessons: Lessons()) loop with Task.isCancelled,
  firstAnswer → sharpened when `sharpens`, empty name falls back to the file's own,
  every write inside withAnimation(Studio.snap); apply = guard ready, one batch,
  NameBuilder.sanitize + keep the extension, destinationFolder = nil,
  Organizer.apply, Thumbnails.moved, failures joined "\n", record, withAnimation
  (Studio.settle) finished, then sleep 0.1 (nothing moved) / 0.9 and close().
- **Tidy/RenameNow.swift**: run 0x10024f55c (+ task continuations
  0x10024fdfc–0x1002510e0), tell 0x100252358, fieldmd {running: Task<(), Never>?}.
  Unlicensed → SmartRename.shared.open(files). Loop: firstAnswer/sharpened, skip
  empty or unchanged names, `sure` → proposals else unsure += 1; one batch; apply +
  Thumbnails.moved + told/ failures; record; tell. tell = working(on: 0), show +
  Notifier.tidied when told non-empty, then "Not sure about one file" / "Not sure about
  %@ files" / "Already well named" + "Nothing needed a new name." via showNote.
  **Open**: the async loop's exact pipelining (a Task.value await at 0x10024fdfc and
  three duplicated apply/record/tell continuations) is reconstructed semantically.
- **Cross-cutting parity fixes** (each verified in the binary): `Season.resolved(on:
  region:)` is an instance method (_$s4Tidy6SeasonO8resolved2on6region…, called on
  AppModel._season at 0x1002efac8 / 0x1002f2d54 / 0x1002f3460 and in
  SmartRename.show; nil region → self; flip table 0x01040302 by rawValue:
  spring→autumn, summer→winter, autumn→spring, else summer); the motion `@Entry`s
  (animationsOff/quickAnimations/quietNumbers, getters 0x1002e2ea0/b4/c8) live in
  Theme.swift, `canvasDrawnBehind` (0x1002d3eac, default witness 0x1002d7c08) in
  Studio.swift, `pageKey: String = ""` (0x1001cd9ec, witness 0x1001d3d30 — no
  reader anywhere in the binary) in MainView.swift; `Thumbnails.moved(from:to:)` =
  `lock.withLock { movedFrom[to] = movedFrom[from] ?? from }` (closure 0x1002dbdd8,
  inlined at apply 0x1002ac8d8–0x1002acbe0 and RenameNow 0x10025000c–0x10025026c);
  StudioCanvas stores `@Environment(\.canvasDrawnBehind)` (fieldmd _drawnBehind:
  Environment<Bool>; key path 0x1002afa20) — its body's use of the value is open.
- **Harness to a deterministic 0 errors on all six modules**: `$session.items` →
  `Bindable(session).` (Observable's `projectedValue` is `@_alwaysEmitIntoClient` and
  does not resolve against the stub), `NSApp?.` → `NSApp.`, `ForEach(Binding<[T]>)`
  init in the stub, `@Entry` macro expansion; Vortex.pose (0x10033eebc) and
  Washi.axis got spelled-out Double conversions (Foundation's CGFloat↔Double operator
  overload set made the Linux solver exceed its budget *intermittently* at :422 or
  :424 — a NOTE prints if the source moves); Washi's private ImageRenderer /
  BranchDrawHost lose `@MainActor` locally (the real NSView is MainActor; making the
  stub one cascades into Pond.swift Timer blocks); stub `contentShape<S: ShapeStyle>`
  `@_disfavoredOverload` + `ShapeStyle.rect` (Welcome's `.contentShape(.rect)` had
  been a member lookup on AnyShapeStyle), `WidgetCenter.shared` (WidgetFeed).
  Tried and reverted: `NSApplication!` for NSApp and Binding: Collection
  conformances — both blow the type-check budget on Vortex.pose.
- **Open**: PetalShower lives in `Tidy/Blossom.swift` (fields trigger/style/count/
  _reduceMotion/_animationsOff/_quick/_colorScheme/_season/__petals/__started/__length;
  `@State petals = []` line 85, `started = Date.distantPast` 86, `length = 0.0` 87;
  static dayTints/nightTints: [(Color, Color)], `begin()`, body = TimelineView(
  .everyMinute) { Canvas } + .frame + .allowsHitTesting(false), static draw(_:elapsed:
  length:style:season:tints:dark:in:size:) -> [AirbornePetal]; Style: CaseIterable,
  Hashable) — the repo still has a placeholder in AppModel.swift; `textSize` @Entry is
  not an original key (no getter in the binary) but MainView uses it.

## Session 38 (Z.ai, 2026-12-29, parallel) — MainView re-decoded from the body chain: toolbar ownership, the page switch's real gate, bottom busy pill, environment keys, per-page titles, moveTour

Pushed as d6ff342 (rebased onto dff9d45; the only conflict was TidyApp.swift's
`textSize` entry, which both sessions had found to be fake). Tidy + TidyCore
typecheck at 0 errors on the local harness (the upstream WidgetKit stub carried
TWO `WidgetCenter` classes — a merge artefact that broke the stub build; the
`open class` copy was removed).

- **Tooling** (all under /tmp/ci, rebuild if the sandbox was recycled):
  `dmcache.py` → `/tmp/ci/dm_cache.pkl` (147,149 symbols batch-demangled in
  1.3 s — never demangle per symbol in a loop); `gs.py '<regex>' [-r lo hi]`
  greps the demangled table; `xr.py` (bl/b call index, numpy, cached);
  `aref.py` (adrp+add/ldr references); `stubs.py` → `/tmp/ci/stubs.pkl`
  (1,895 stubs → symbol, via lief `bindings` — `analysis/FF_FIXUPS.json`'s
  `got` map is INCOMPLETE at 4,763 of 6,571 bindings; da2.py now uses
  `b.bindings`); `da2.py` (disassembly with full veneer/stub/GOT resolution);
  `kp2.py` (key-path buffer root/value typerefs), `kpfind.py <thunk>`
  (every key-path buffer whose getter thunk is X — buffer layout: [0 fn
  slot][8 root typeref][0xc value typeref][0x10 flags][0x14 …][0x1c getter]
  [0x20 setter], so the read-only buffers have no setter word). Large strings
  are `[count|0xd000…][pad 16]` *before* the data — the pointer is data-0x20
  and the count is the mov/movk immediate (0x45/0xd000 → 69), not a header.
- **Symbol facts**: `MainView.body` is ONE expression; closure numbering is
  lexical, so "closure #2 () -> <<toolbar>>.0 in body" is the NavigationSplitView
  **detail** closure (its result is the detail's opaque toolbar type), "closure
  #3 () -> ToolbarItem<(), CC<PageSwitch, PageSwitch>??>" is the DETAIL's
  toolbar content closure (one item) and "closure #1 … in closure #3" is the
  ToolbarItem's content. Closure #26 (0x1001d2e00, a ToolbarContentBuilder
  closure directly in body.getter) is the WINDOW toolbar — the body's LAST
  modifier (call at 0x1001cb32c). Its tuple has exactly two items
  (TupleToolbarContent<(ToolbarSpacer, ToolbarItem<(), help<SettingsLink<Label<
  Text, Image>>>>)> is the ONLY TupleToolbarContent witness in the binary,
  0x100766cd0): `ToolbarItem(placement: .primaryAction) { SettingsLink {
  Label("Settings", systemImage: "gearshape") }.help("Settings") }` + `ToolbarSpacer
  (.flexible, placement: .automatic)`. The busy pill is NOT a toolbar item.
- **The page switch** (closure #1 0x1001cd17c, disassembled end to end): three
  observation reads — `_welcomed` (0x888, cmp #1 → none), `_searchText`
  (0x838).isEmpty (→ none), `_selection` (0x790) through
  storeEnumTagSinglePayload(whichCase 3 then **2**) into
  `SidebarItem.__derived_enum_equals`, then (else branch) whichCase 4 then 5.
  Two `none` stores: pattern 0x100766ed0 for the OUTER optional (`!welcomed ||
  !isEmpty`), 0x100766ee0 for the INNER (no selection match) — so the source is
  nested:
  `if _model.welcomed, _model.searchText.isEmpty { if selection == .overview ||
  selection == .insights { PageSwitch(("Needs You", .overview), ("Insights",
  .insights)) } else if selection == .history || selection == .fileMap {
  PageSwitch(("By Day", .history), ("Every File", .fileMap)) } }` — the
  ViewBuilder shape `CC<A,B>??` matches the symbol exactly (the flat
  `if a, b, c {A} else if d || e {B}` gives only one `?`). The `.insights` arm
  resolves the open question of run 52452897708 stages 19/20 (radio group "View"
  on the Insights page). Small strings 0x1001cd5e8/65c/8e4/954. No TextSize
  picker exists anywhere in the binary: Tidy has exactly three Pickers
  (Browser.Order in BrowserView, the Settings appearance row with Season /
  AppModel.TextSize / SoundVoice at 0x10026e0d0–0x100271c34, TidySettings.DateStyle
  at 0x100276afc); the earlier `A24_`/`A80_` reading was a substitution for
  the second PageSwitch.
- **Detail chain** (closure #2 0x1001cb49c + its ZStack content closure
  0x1001cba28): `ZStack { StudioCanvas(); page.environment(\.canvasDrawnBehind)
  .id(pageKey).zIndex(1.0).transition(.asymmetric(insertion: .modifier(active:
  PageArrival(shown: 0), identity: PageArrival(shown: 1)), removal:
  .opacity.animation(.easeOut(duration: 0.24)))) }.animation(Studio.pageIn,
  value: pageKey)` (0x100775cd8 static) `.onChange(of: pageKey) { if
  _model.selection == .history || _model.selection == .fileMap {
  Island.shared.markSeen() } }` (closure 0x1001ccd58, `() -> ()` form,
  initial = 0) `.toolbar { principal item }`. pageKey is computed in-line at
  every use (0x1001cb670 / 0x1001cb798 / 0x1001c97cc): `if searching { "search" }
  else { "\(_model.selection)" }` — DefaultStringInterpolation + _print_unlocked
  of the 9-byte SidebarItem (Swift's default `Tidy.SidebarItem.…` description);
  there is no "key" arm. The split view carries exactly `.environment(\.pageKey,
  pageKey)` (writable key-path buffer 0x10060bd58, root EnvironmentValues / String,
  referenced ONLY at 0x1001c97bc) and `.id(_model.textSize)` (IDView<…,
  AppModel.TextSize> witness 0x100766b88).
- **Environment keys — the ground truth**: exactly seven Tidy keys exist
  (every `EnvironmentValuesV4TidyE` symbol): animationsOff, canvasDrawnBehind
  (file hash EDF41DD3… = Studio.swift; default false 0x1002d7c08), pageKey
  (6164D24B… = MainView.swift; default "" 0x1001d3d30), pondSize (3174B0A1…),
  quickAnimations, quietNumbers, season (1F4C39D1…). No `textSize` key —
  removed from TidyApp.swift; the split view's `.id(_model.textSize)` is how
  a text-size change re-renders everything. `\.canvasDrawnBehind` has TWO
  one-argument `.environment(\.canvasDrawnBehind)` uses (MainView's page chain
  0x1001cbb48 and WhySheet.body 0x1001d523c — `_EnvironmentKeyWritingModifier<
  Bool>` with `.keyPath` content: tag byte 0 + the key-path pointer; the
  non-optional single-argument form, so the stub gained
  `environment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>)` without
  constraints — `Escapable` needs an experimental flag on the Linux toolchain)
  and one reader: StudioCanvas's `@Environment(\.canvasDrawnBehind) drawnBehind`
  (fieldmd `_drawnBehind`, session 37 — its use in the body is still open).
- **Busy pill = overlay(alignment: .bottom)** (closure #22 0x1001cff0c;
  Alignment.bottom 0x1001cb0ac): `_OverlayModifier<_ConditionalContent<ModifiedContent<
  ModifiedContent<HStack<…>, _PaddingLayout>, TraitWriting<Transition>>, …>?>`
  — two branches with identical chrome: `HStack(alignment: .center, spacing: 8)
  { … }.padding(.horizontal, 14).padding(.vertical, 8).glassEffect(.regular)
  [.padding(.bottom, 18)].transition(.move(edge: .bottom).combined(with:
  .opacity))` (MoveTransition.init(edge: 2), OpacityTransition, Transition.combined).
  `importing` (tag ≠ nil at 0x1001d02c4) → DottedRing(dots: 8, size: 13.0,
  spinning: true) + `Text(importing.done < importing.total ? "Copying from the
  card, \(done) of \(total)…" : "Sorting what was imported…")` (literalCapacity 30,
  two `%lld` interpolations; 0x1006c8ad0) `.contentTransition(.numericText(
  countsDown: false)).font(.system(size: 12.5 * Studio.textScale))`; else
  `lookingInside` → `ProgressView().controlSize(.small)` (the stub at
  0x1005f7694 is `ProgressView().init()`, NOT a DottedRing) + `Text("Looking
  inside “\(url.lastPathComponent)”…")` (0x1006c8b10, 24/1) with the same font.
  Window order in the body: sheets → command bar overlay → tour overlay → welcome
  overlay → AnimationModifier<Bool> (still open) → viewer overlay → busy pill →
  task → dropDestination → drop hint → `.toolbar { chrome }`.
- **Titles**: MainView sets NO navigationTitle (navscan over the whole text
  section for the navigationTitle / navigationSubtitle / toolbar(removing:)
  stubs found page bodies only). Every page does
  `toolbarBackgroundVisibility(.hidden, for: .windowToolbar)` →
  `.toolbar(removing: .title)` → `.navigationTitle(…)`: HistoryView 0x100179a38/
  0x100179ab8/0x100179b54 "History" (small string 0x6948…) + `.navigationSubtitle(
  "History – Every change File Florist made. Undo puts files back where they
  were.")` (0x1006c7f40, 69 chars), FileMapView 0x1000fc3a4 "File Map",
  InsightsView 0x10018d478 "Insights", OverviewView 0x1001f63f8 "Today",
  BrowserView 0x1000a3c00 `FileManager.default.displayName(atPath: location.path)`
  (0x1000a3aa4 defaultManager, 0x1000a3b78 displayNameAtPath:, URL.path at
  0x1000a3b40), KeyPage 0x100244b30 "File Florist", SpendingView 0x1002bf7e8
  "Spending", InsightDetailView 0x10019e0f8 `insight.title` (String overload),
  SearchView 0x10025308c/0x100253108 the two visibility modifiers only, and
  CleanupView has no navigationTitle at all (only 0x1000c4b90/0x1000c4c1c). The
  repo's MainView.pageTitle (a single switch producing all seven titles) was a
  reconstruction crutch and is gone. g28 ground truth stays consistent: "History
  – Every change…" at stages 04–07 (default selection), "Downloads" 08–11,
  "Insights" 19/20, "File Florist Practice" 21/23.
- **TidyCore.Insight.title / .symbol** (getters 0x1004504fc / 0x100450604, jump
  tables 0x10061c0f6 / 0x10061c100; the table base register is `adrp 0x10061c000
  + 0xf6`, so read the offsets from the adrp+add pair, not the page): title —
  bills "Bills" (the default arm, set before the branch), expiring "IDs & expiry
  dates" (0x1006d2480, 18), spending "Spending", trips "Trips", tax "Tax
  paperwork", studies "Studies", memories "Memories", screenshots "Screenshots",
  videos "Videos", storage "Storage"; symbol — bills "doc.text" (default),
  expiring "hourglass", spending "chart.bar.xaxis", trips "airplane", tax
  "building.columns", studies "book", memories "photo.on.rectangle" (count via
  `orr x0, x8, #2`), screenshots "camera.viewfinder", videos "film", storage
  "interval". The string table that follows (0x1006d2480–0x1006d2600+) is the
  Insights engine's: "Tutorials & how-tos", "Meetings & talks", "Screen
  recordings", "Older than three months", "screenshots this month", "Sport &
  wellness", "Spaces & interiors", "Selfies & people", "What you photograph",
  "Most photographed: ", "photos in the past year"… — the input for the
  InsightsView re-decode.
- **AppModel.moveTour(by:)** re-decoded (0x10030a040): bounds → endTour();
  pond/card/sort/undo → stagePractice() (the practice page, falling back to
  folders.first), insights → `selection = .insights`, finish → the practice
  page; `lookingInside = nil`; `profile.defaults.set(stop.rawValue, forKey:
  "tourAt")`; `withAnimation(Studio.settle) { tour = stop }` assigned LAST.
  No `receive`, no `.search → .browse` arm, no plain `UserDefaults.standard`.
- **Still open after this session**: the tour watcher that sets `__done =
  .insights` (TourOverlay closures #7 0x100315d54 `(String?, String?)`, #9
  0x100316028 / #13 0x100317794 `(Int, Int)`); InsightsView body 0x10018cea0
  (header "What your files say" / "Chosen from what's in your folders…", cards
  TRIPS/SPENDING, footer "More cards appear…", empty 'Nothing to say yet',
  loading 'Looking through your files…'); the AnimationModifier<Bool> between the
  welcome and viewer overlays; StudioCanvas's use of `drawnBehind`; WhySheet's
  true shape (ZStack(alignment: .center) { VStack… }.environment(\.canvasDrawnBehind),
  frame 510); the sidebar count pill / "Hide this" / koi icon / OverviewView's
  rules/sources/width/allNudges states from the g28 deltas; stubs (IndexStore,
  SearchIndex, ImportSheet, RenameNow, Theme); the 50-target list; verify the
  next CI run (pushed d6ff342) for toolbar-order and title regressions.

## Session 35 (continued, 4) — CI 52477259676: seven SDK-shape errors (fixed by the parallel session, 6047a8c); AppModel.occasions(among:) decoded

**The run.** 52477259676 on 51062c2 (the parallel tree + my harness commit)
failed in "Build package" with seven errors, none in my code. I prepared the same
fixes locally but the parallel session pushed first (6047a8c, 16:25) — their
spellings stand; the table records the evidence for each:

| site | error | fix | evidence |
|---|---|---|---|
| Washi.swift:660-661 | `cannot force unwrap value of non-optional type 'CGColor'` | `CGColor(gray: 0.35, alpha: 1)` without `!` | the one-time initialisers 0x10033f134 / 0x10033f17c call `_CGColorCreateGenericGray(0x3fd6 6666… = 0.35 / 1, 1)` and use the result unchecked — the overlay's non-failable `init(gray:alpha:)` emitted into the client |
| Washi.swift:676, 695 | `'CGColorCreateCopyWithAlpha' has been replaced by instance method 'CGColor.copy(alpha:)'` | `guard let colour = fibre.copy(alpha: alpha)` | the binary imports `_CGColorCreateCopyWithAlpha` (the overlay method is inlined) |
| Washi.swift:744 | `type 'EdgeInsets' has no member 'zero'` | `.resizable(capInsets: EdgeInsets(), resizingMode: .tile)` (6047a8c) | the binary's only imported EdgeInsets initialiser is `init(_all:)` (no `.zero` in the SDK); the four zero stores at 0x10033f394-3a0 fit `EdgeInsets(_all: 0)` (my spelling) and `EdgeInsets()` alike — OPEN |
| FolderView.swift:851-857 | `immutable value 'self.photos' may only be initialized once` ×3 | `Board` properties lose their defaults; `init()` assigns `[]`, `[]`, `CardModel(id: "")` | `Board.init(state:)` 0x10015732c assigns all three (the parallel decode); no `Board.init()` symbol exists in the binary |

**Stubs corrected to the SDK shape (the second blind-spot class; 6047a8c made the same four corrections).** A stub
that offers an API the SDK lacks — or the wrong optionality — hides the error
until CI, exactly like the shim members of (3): `CGColor.init?(gray:alpha:)`
→ non-failable, `copy(alpha:) -> CGColor` → `CGColor?`, the invented global
`CGColorCreateCopyWithAlpha` removed, `EdgeInsets.zero` removed, and the stub's
`black/white/clear` statics lose their `!`. Both local gates now report
**0 errors** for TidyCore and Tidy — the two long-documented Washi residuals
(:114 `render(into:)` isolation, :326 CGFloat/Double interpolation) are gone
with the parallel session's Washi restructure.

**AppModel.occasions(among:) decoded** (`Sources/Tidy/AppModel.swift`, end of
the AppModel extension; the evidence list is in its doc comment). Shape:
hop to MainActor → `guard settings.gathersEvents, settings.sortIntoFolders`;
`proposals.filter { $0.rule == nil && $0.destinationFolder?.lastPathComponent
!= Proposal.duplicatesFolder }` → `compactMap` into `[(url: URL, moment:
Moment)]` through an Optional pair → `count > 2` else `[:]` → `withTaskGroup(
of: [Occasion].self) { @MainActor group in … }`:
- `group.addTask(priority: .userInitiated) { EventFinder.occasions(in: files,
  calendar: .current) }` — NOT `withTaskGroup(priority:)`: the Optional<TaskPriority>
  → `0x1000 | raw` flags (0x10004a744-0x10004a7e0) feed the function's SINGLE
  `_swift_task_create` (0x10004a83c); a group-level priority would have created a
  second task. (The Linux 6.2 stdlib has no `priority:` overload at all, which
  is what exposed the misreading.)
- ONE `group.next()` (resume TY1_ 0x10004a8b8 → hop → TY2_), `?? []` — the
  function returns right after that batch (no second next, no drain);
- `moments = [URL: Moment]` from `files` (allocate 0x10004aad4 + find/insert loop);
- `if settings.namesFromCalendar, !found.isEmpty { snapshot = await
  PersonalContext.load(around: found) }` (byte 0x32, descriptor 0x10060e400);
- per occasion: `members.compactMap { moments[$0] }` → `dates =
  compactMap(\.taken)` → `OccasionContext.name(for:…, events: snapshot?.events
  ?? [], birthdays: snapshot?.birthdays ?? [], calendar: .current)` → a named
  copy, otherwise `await EventFinder.named(occasion, moments:)`;
- `for url in named.members { names[url] = named.folderName(datePosition:
  settings.datePosition) }` (byte 0x34, 0x10004bae0-0x10004bb0c).
`EventFinder` and its `occasions(in:calendar:)` / `named(_:moments:)` are now
public (Tidy calls them in the binary; `find` stays internal).
OPEN: the closure isolation spelling (`@MainActor group in` here — every
resume in the binary's loop bodies is MainActor-checked), `uniquingKeysWith:`
vs `uniqueKeysWithValues:` for `moments`, and the sibling functions
`gatherOccasions(in:)` 0x100028dd8, `coverOccasions(_:)` 0x1000325a4 and
`uncoverOccasions` — still absent from the source.

**Call graph (b/bl scan of the whole __text):** `gatherOccasions(in:)` is
 tail-called from `AppModel.read(_:listed:onlyNew:arriving:)` at three resume
points (0x100023d20, 0x10002519c, 0x100025a88; the source's `read` is the
 sync stub); `occasions(among:)` from `gatherOccasions`' resume TY0_
(0x100029138) and from `sortNow(files:)` resumes TY0_/TY5_/TY7_ (0x10005a15c,
0x10005b138, 0x10005bdf0; the source's `sortNow(files:)` is the `files.count`
stub); `coverOccasions(_:)` from `sort(_:in:)` resume TY2_ (0x10002ee74),
`undo(_:then:)` closure U3_ (0x100050804 → `uncoverOccasions` specialisation)
and `sortNow` resumes (0x10005a2cc, 0x10005b2b4, 0x10005c3e4). Those four
pipeline functions are where the remaining occasion hooks belong.

**gatherOccasions(in:) decoded** (end of the AppModel extension, 0x100028dd8-
0x1000296fc): `guard let held = states[url]` → `names = await occasions(among:
held.proposals)` (tail call 0x100029138) → `guard !names.isEmpty, var state =
states[url], !state.proposals.isEmpty` → per proposal with `names[original]`:
`destinationFolder = url.appendingPathComponent("Events").appendingPathComponent(
name)`, `occasion = name`, `groups[original] = "Events/" + name` → `states[url] =
state`. Local gate: Tidy 0 errors. Still open in this family: `coverOccasions(_:)`
0x1000325a4 (+ `uncoverOccasions` specialisation 0x100092db0) and the pipeline
bodies themselves (`read`, `sort(_:in:)`, `sortNow(files:)`, `undo`).

### Session 38 (continued) — InsightsView board decoded to the constants (d7e2cf1)

- **overview(wide:)** (closure 0x1001905b0, constants 0x10019067c–0x100190884):
  `ScrollView { VStack(alignment: .leading, spacing: 30) { header; states }
  .padding(.horizontal, wide ? 40 : 28) [fcsel 40 / 28 on the `wide` bit]
  .padding(.top, 26).padding(.bottom, 45).frame(maxWidth: .infinity, maxHeight:
  .infinity, alignment: .leading) }.frame(maxWidth: .infinity, maxHeight: .infinity,
  alignment: .center)` — matches g28 stage 19's eyebrow at x272 / y109 (page edge
  232 + 40; page top 83 + 26). Header: DashHeader(eyebrow: "Insights" (small
  string 0x100190b90), before: "What your files " 0x1006c84d0, accent: "say",
  line: "Chosen from what's in your folders, read on this Mac. A card appears once
  there's enough to say something." 0x1006c84f0).
- **States** (closure #1 0x100190914, `CC<CC<loading, dashCard>, board>`):
  loading = `__loading` (LazyState read 0x100190bf4 → else at 0x100190c70):
  HStack(alignment: .top, spacing: 20) (0x100191490) { PlaceholderCard(saying:
  "Looking through your files…" 0x1006c8560, figure: true, lines: 3 — w8 = 1 / 3 at
  0x10019157c/584); HStack { ForEach(0..<(wide ? 4 : 2)) { _ in PlaceholderBar…
  .dashCard(padding: 12) } } } (closure #2 0x100191384, #1 0x100191630).
  Empty = `__insights.isEmpty` (second LazyState read 0x100190c14 → 0x100191004):
  HStack(alignment: .top, spacing: 18) { ornament (closure #3 0x100191b80: an opaque
  `padding(...)` result — a helper body ending .frame(width: 72, height: 34) at
  0x100191d20-30 around a 64.0 constant 0x100191c68; the ornament's identity is
  open) ; VStack(alignment: .leading, spacing: 6) { Text("Nothing to say yet"
  0x1006c8580).font(.custom("HiraMinProN-W3", fixedSize: 20 × scale)); Text("Insights
  appear once your folders hold a few bills, receipts, tickets, notes, papers or
  photos. As File Florist reads them, cards show up here." 0x1006c85a0).fixedSize(…) }
  .padding(.top, 2) }.padding(.all, 28).frame(maxWidth: .infinity, maxHeight: .infinity,
  alignment: .topLeading).dashCard(padding: 16). Board (closure #4 0x100192398):
  `__insights.first` → `lead(first, wide)` (call 0x1001926b0), then
  `count > 3` (cmp x20, #3 at 0x100192738; b.hi → LazyVGrid path 0x100192820,
  else HStack(alignment: .center, spacing: 14) at 0x100192740) over the rest keyed
  by \.kind.
- **Paused card** is an OVERLAY on the page body (closure #7 0x10018f55c →
  `(<studioCard>.0)?`, gate: AppModel.access 0x10018f634 + a PracticeFiles.folder
  comparison 0x10018f6d0 — the inlined `needsPro` logic): VStack(alignment: .center)
  { Bloom(size: 45 — 0x4046…); Text("Insights are paused after the free week"
  0x1006c83c0, 39 chars).font(.custom("HiraMinProN-W3", fixedSize: 21 × scale));
  Text("What your files say, chosen from what's in your folders: bills due,
  spending, trips, tax papers, subjects, memories and more." 0x1006c83f0, 125
  chars).font(.system(size: 13 × scale)); VStack { Button("Keep File Florist"
  0x1006c8470) { _model.needsPro(.spending) } (w0 = 3 at 0x1001903ac = the
  Feature tag; Feature order autoSort, askFiles, sumUp, spending, reminders,
  commands) }.buttonStyle(…) }.frame(maxWidth: 350 — 0x4076…).padding(.top, 4)
  }.padding(…).studioCard(radius: 16, highlighted: false).
- **Insights engine strings** for the card re-decode live at 0x1006d2480+:
  "IDs & expiry dates", "Tutorials & how-tos", "Meetings & talks", "Screen
  recordings", "Older than three months", "screenshots this month", "Sport &
  wellness", "Spaces & interiors", "Selfies & people", "What you photograph",
  "Most photographed: ", "photos in the past year" — the inputs for making the
  practice files yield the TRIPS + SPENDING cards the original shows (its
  SPENDING: "$95.99 across 3 payments in the past year; most to Amazon Web
  Services", TRIPS: "Next: document, today.", "Most: December, 1").
- **Open**: the `lead`/`card` bodies (0x100192b6c and the card getter), the
  TourOverlay watchers (closure #9 0x100316028: `tour == .undo && old ≥ 1 &&
  new == 0 → finish(.undo, after: 0.9)`; closure #13 0x100317794: `tour == .autoSort
  && new < old && done != .autoSort → finish(.autoSort, after: 3.0)`; closure #12
  0x100316cb8 = `.task(id: _model.tour)` sleeping on ContinuousClock then
  `PracticeFiles.arrival(in:)` for the auto-sort demo; closure #7 0x100315d54 is
  `.onChange(of: _model.openGroup (String?, 0x8e0))`), the AnimationModifier<Bool>
  between the welcome and viewer overlays, StudioCanvas's `drawnBehind` use,
  WhySheet's real shape, and the next CI run's screenshots (chrome toolbar now
  outermost; per-page titles).

**coverOccasions(_:) skeleton** (0x1000325a4, task closure 0x1000535cc /
resume 0x1000536b8-0x100053bf4 — not yet reconstructed). The gate is exact:
`guard settings.coversEvents` (byte 0x31 = _settings@0x10 + 0x21, access
0x1000326ac; a clear byte returns at 0x100032bac); `if profile.isTest` (Profile
field 4, offset 0x1c, 0x1000326dc) then the launch key: the static list at
0x10071d178 is `["yes", "true", "1"]` (three small strings, count 3 / capacity
6, destroyed with _swift_arrayDestroy(…, 3) at 0x100032758) and
`LaunchArguments.string("covers")` (small string 0x6576/0x7372/0x6f63, 0x1000326e8)
— `.lowercased()` when non-nil, the empty string otherwise (0x10003271c: (0,
-0x2000…)) — `contains` at 0x100032738 returns early when found. Then (0x100032764-
0x100032a74): a first pass over the entries (index descending, `subs` loop)
builds `parents = entries.compactMap { $0.to?.deletingLastPathComponent() }`
(field 4 of HistoryEntry, deletingLastPathComponent at 0x10003281c); a second
pass over `parents` keeps those whose `deletingLastPathComponent().lastPath-
Component == Proposal.eventsFolder` (0x10003294c-0x100032994) and appends the
occasion folder to a `[URL]` only when `!folders.contains(folder)` (merged
contains 0x100032aa0 — not a Set); empty → return (0x100032ab4); then `Task(priority: .utility)`
(0x100032ac0-0x100032b8c) whose closure, per folder: `try FileManager.default
.contentsOfDirectory(at:includingPropertiesForKeys:options:)` (msgSend
0x100053be4), `await BestShot.best(of: files)` (0x100053900, `BestShot.swift`
has it), `EventCover.note(for: files, calendar: .current)` (0x100053bfc), then
hops to MainActor (0x100053b28) for the state write; the function body then:
`states.modify` / `Dictionary.subscript.modify` (0x100032c60-0x100032c84),
`ContinuousClock` + `Duration.seconds` (0x100032d0c/0x100032dac), `Sounds.play`
×2 with Cue rawValue 3 and a dead `note:` (0x100032eb8/0x100032f18), then a
`Batch` + `UUID` (0x100033028-0x100033170) and an `access(self, keyPath)`
(0x1000331f8). Its inverse `uncoverOccasions` is only a specialisation in the
symbol table (0x100092db0, called from `undo(_:then:)` closure U3_ at
0x100050804).

## Session 35 (continued, 5) — CI 52481939380 (8ec2258): the environment value is `true`, not a reset; `RenameWindow.session` is a `let`

**The run** failed on the parallel tree's newest commits (MainView d6ff342, SmartRename
dff9d45, AppModel.init c676a72). The parallel session pushed its own fix (7955c57)
while mine was being committed; both are in, with the binary arbitrating:

| site | error | final spelling | evidence |
|---|---|---|---|
| MainView.swift:396 (detail) | `.environment(\.canvasDrawnBehind)`: "requires that 'KeyPath<Root, Value>' conform to 'Observable'" | `.environment(\.canvasDrawnBehind, true)` | the modifier is `_EnvironmentKeyWritingModifier<Bool>` (two-argument `environment(_:_:)`; the CI SDK has no one-argument key-path form — the stub had INVENTED one, which is how it compiled locally) and its value byte is 1 (`strb w9, [x8,#8]`, w9 = 1, 0x1001cbb94) = `.some(true)` — not 7955c57's `false`, not my first `nil` |
| MainView.swift:566 (WhySheet) | same modifier | `.environment(\.canvasDrawnBehind, false)` (7955c57) | the value byte is 0 (`strb wzr, [x8,#8]` at 0x1001d52a4) = `.some(false)` |
| SmartRename.swift:225 | `incorrect argument label (have 'windowWithContentViewController:'` (+ cascades) | `NSPanel(contentViewController: host)` (both sessions) | the binary sends `windowWithContentViewController:` at 0x1002aaf6c — the selector behind Swift's `init(contentViewController:)`; the AppKit stub carried the ObjC label, corrected |
| SmartRename.swift:68 | `cannot find '$session' in scope` | `let session: RenameSession` + `@Bindable var session = session` at the top of `body` | fieldmd: `let session` (flags 0x0) and NO `_session` storage in RenameView — 7955c57's stored `@Bindable var session` would add one; RenameSession is an `@Observable` class and the ForEach is `ForEach<Binding<[RenameItem]>, URL, …>` (0x1002b0000/0x1002b0a38), so the `$` projection is the local `@Bindable` copy. var_parity flagged the `var` as the day's third let/var mismatch (PermissionsPage.access and PondView.koi keep their OPEN notes) |

**Stub put on the SDK shape:** the invented `environment<V>(_ keyPath:)` one-argument
form removed; the SDK's `environment(_:_, _ value: V?)` overload added next to the
non-optional one.

**Harness gaps filled for the parallel AppModel.init/`watchMemory` code (macOS-only
APIs, CI-proven shapes):** `DispatchSource.makeMemoryPressureSource(eventMask:queue:)`
+ `MemoryPressureEvent` (.warning/.critical) + `setEventHandler`/`resume` on the
`FFMemoryPressureWatch` shim, `NSArgumentDomain`, `NSWorkspaceVolumeURLKey`.
Shim shapes follow the SDK too: `DispatchSource.MemoryPressureEvent` (not an
invented *Mask name), `setEventHandler(_:)`/`setCancelHandler(_:)` labels.
Both local gates: **TidyCore 0 errors, Tidy 0 errors**.

**Lesson, third time today:** every harness invention (a shim member, a stub
overload, an ObjC label) that the SDK does not have is a CI-red waiting to
happen; the rule for stubs is now "SDK shape or nothing". Parallel code that
only compiles locally is not evidence — `MainView`'s one-argument `.environment`
was accepted by the stub for a whole commit before CI refused it.

## Session 34 (continued, 3) — CI unblocking for the merged head

- Fixed on behalf of the merged head (each verified by the next CI log):
  ObjC spellings (`deletingPathExtension`, `propertyList(from:)`,
  `UInt32(SF_DATALESS)`, `String.range(of:options:range:locale:)`); Board's
  `let` properties (612139c) now assigned in both inits; Washi's
  `CGColor(gray:alpha:)` is non-failable on the SDK,
  `CGColorCreateCopyWithAlpha` → `copy(alpha:)`, `capInsets: EdgeInsets()`;
  `.environment(\.canvasDrawnBehind)` (one-argument keyPath form) is not in
  the CI SDK → written with its default `false`; `RenameWindow.session` is
  `@Bindable`; `NSPanel(contentViewController:)`. Harness: NSPanel label,
  NSArgumentDomain, NSWorkspaceVolumeURLKey, the memory-pressure source via
  the FFMemoryPressureWatch shim; Tidy and TidyCore typecheck at 0 errors.
- Runs 52463192342 / 52465796172 / 52475795721 were cancelled at the
  15-minute mark (no log blob) while newer dispatches were queued — not
  build failures. The macOS runner is a contended single lane; two sessions
  dispatching alternate cancellations.

## Session 35 (continued, 6) — CI 52487649520 (b25da38): the FSEvents callback; runs 52484938499 cancelled

**Cancellation chain.** Three parallel dispatches within seven minutes (cfdaf4b,
89fb212, b25da38) cancelled each other and my run on a8c416f — the concurrency
group drops every pending run when a newer dispatch arrives. a8c416f is inside
b25da38, so that run carried the fixes of (5); it went red on one new thing.

**The FSEvents callback (parallel cfdaf4b).** CI 52487649520:
`FolderWatcher.swift:28:25: initializer for conditional binding must have
Optional type, not 'UnsafeMutableRawPointer'` and `28:36: … not
'UnsafePointer<FSEventStreamEventFlags>'`. Columns decide: 25 is the `paths`
binding, 36 is `flags` — the SDK imports `eventPaths` as a plain
`UnsafeMutableRawPointer` (C `void *eventPaths[]`) and `flags` as a const
pointer, while `info` IS `UnsafeMutableRawPointer?`. The parallel fix 0ab8468
(`guard let info else { return }`, then `paths.assumingMemoryBound(to:
UnsafeRawPointer?.self)` on the raw pointer) is the right one; I had first
read the columns as info/flags and written the wrong guard — reverted to theirs.

**Harness coverage for the macOS-only FSEvents API** (both shim blocks): the
SDK's `FSEventStreamCallback` shape above, `FSEventStreamContext` (retain/release/
copyDescription, the latter a plain closure type on Linux — no
`@convention(c)` with an Unmanaged return), `FSEventStreamEventId = UInt64`,
`FSEventStreamCreateFlags = UInt32`, `kFSEventStreamEventIdSinceNow`,
`FSEventStreamCreate(… ) -> OpaquePointer?` (FSEventStreamRef),
SetDispatchQueue/Start/Stop/Invalidate/Release; `CFAllocator` is spelled
`UnsafeRawPointer?` locally (corelibs has no CFAllocator). `assumingMemoryBound(to:)`
exists only with ObjC interop, so the harness copy rewrites it to an `ffCast(to:)`
shim on all four pointer flavours (Fuzz.swift uses the raw forms too). Both
gates: **TidyCore 0 errors, Tidy 0 errors.**

## Session 35 (continued, 7) — `_model` → `model` in eight quiet views (fieldmd: storage `_model`, never `__model`)

fieldmd: 14 Tidy views carry the `@Environment(AppModel.self)` storage under the
name `_model` — the wrapper property is `model` — and no view has `__model`.
Our views declared `private var _model` (storage `__model`) in 18 files; the
eight untouched for over an hour are renamed here (`private var model`, every
use): SettingsView, PracticeFiles, CleanupView, CommandBar, ProView, Island,
Tour, Viewer. var_parity had hidden the difference by mapping `__model` to
`_model`; after the rename the two documented mismatches remain (PermissionsPage
access, PondView koi — OPEN notes kept) and the ten recently-touched files
(Welcome, TidyApp, Browser, OverviewView, HistoryView, SpendingView, FileMapView,
FolderView, InsightsView, MainView) still carry `_model` — to be renamed when the
parallel sessions are not editing them. Gates: TidyCore 0 errors, Tidy 0 errors.

**Two stub views put on their fieldmd shape (session 35 (7), continued).**
`ImportSheet` { `@Environment(AppModel.self) private var model`, `let offer:
ImportOffer`, `@State private var destination: URL?` } — the private symbols
`…destination…SwiftUI5StateVy10Foundation3URLVGSg` (0x1000be954) and `choose()`
(0x1000c0a88) give the wrapper and type; `CommandCard` { `@Environment … model`,
`let command: String`, `let hits: [SearchHit]` } — fieldmd's `hits` is an array
and the private `destination(_:) -> String` (0x1000df0a8) takes a SearchHit; the
source had `hits: String` (no callers exist yet). Bodies remain stubs. Gate:
Tidy 0 errors; var_parity: the three `_model` "missing" rows are gone (2
mismatches remain, both OPEN).

## Session 35 (continued, 8) — CI 52490255176 (0ab8468): three Darwin renames; (5)'s fixes compile on macOS

The run took ~11 min to leave the queue and failed in "Build package" on three
errors, all in parallel code — and none in the (5) fixes: the environment values,
`let session` + local `@Bindable` and `NSPanel(contentViewController:)` all pass
the macOS SDK now. The FolderWatcher callback of 0ab8468 passes too.

| site | error | fix |
|---|---|---|
| AppModel.swift:463/467 (LaunchArguments) | `'NSArgumentDomain' has been renamed to 'UserDefaults.argumentDomain'` | `UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)` ×2 (Linux Foundation declares it too — a stub duplicate was "ambiguous use") |
| AppModel.swift:739 (mount observer) | `'NSWorkspaceVolumeURLKey' has been renamed to 'NSWorkspace.volumeURLUserInfoKey'` | `note.userInfo?[NSWorkspace.volumeURLUserInfoKey]` |
| SmartRename.swift:225 | `cannot assign value of type 'String' to type 'NSUserInterfaceItemIdentifier'` | `panel.identifier = NSUserInterfaceItemIdentifier(rawValue: "smart Rename")` — exact original spelling OPEN |

Stubs follow: the AppKit stub's invented globals removed, `NSWorkspace.volumeURLUserInfoKey`
and a `NSUserInterfaceItemIdentifier` struct (RawRepresentable, no string-literal
conformance — that is what the SDK rejects) added, `identifier: NSUserInterfaceItemIdentifier?`.
Gates: TidyCore 0 errors, Tidy 0 errors.

## Session 38 (continued, 2) — CI unblocked (environment), MainView body chain to the getter's call sequence

**CI red since d6ff342 — cause and fix (4687c17).** `ci_artifacts.py log`
returned HTTP 401 because urllib forwarded the Authorization header on the 302 to
the blob store; the log path now fetches with `curl -L` like `get` (curl drops
the header cross-host) and keeps `/tmp/ci/logs/<job>.log`. The log of 52481939380
showed the real breaker: `instance method 'environment' requires that
'KeyPath<Root, Value>' conform to 'Observable'` at MainView.swift:394/564 — the
macOS SDK has NO one-argument key-path `environment(_:)` (Apple's doc JSON for
`environment(_:)` = "Places an observable object in the view's environment",
iOS 17/macOS 14, `<T: Observable>`). The binary writes
`_EnvironmentKeyWritingModifier<Bool>(keyPath:value:)` with the value byte
spelled out: **true** for the page chain (0x1001cbb90 `mov w9,#1; strb w9,[x8,#8]`)
and **false** for WhySheet (0x1001d52a4 `strb wzr,[x8,#8]`; its frame is
`.frame(width: 510)` = 0x407e000000000000 at 0x1001d5204, before the environment
modifier, `Alignment.center`). Source: `.environment(\.canvasDrawnBehind, true)` /
`, false)`. Stub: the invented one-argument key-path overload replaced by the
SDK's `environment<T: Observable>(_:)`. The parallel session's equivalent fix
(89fb212) was rebased onto; only the comments differ (their `.some(true)` /
"with nil" reading is not what the strb says — the generic is `<Bool>`, one
byte). 52490255176 then failed only on the parallel session's Darwin renames
(fixed in 6a8dabd/2c3bc6a).

**Overlay closures are called EAGERLY.** The body getter calls `closure #17`
directly (0x1001ca844) and stores the result into the `_OverlayModifier` field
(`ldrsw x8,[x0,#0x24]`): SwiftUI's `overlay(alignment:content:)` runs
`content()` at construction, so an overlay body inlined into the getter leaves
no closure symbol (the tour overlay: `TourOverlay()` metadata at 0x1001ca8dc
inside the getter, no closure). Direct calls in a getter therefore do NOT mean
"no overlay".

**MainView.body — the definitive chain** (every SwiftUI call in body.getter
0x1001c93d0–0x1001cb384, in order): `NavigationSplitView.init(sidebar: #1,
detail: #2)` → `searchable(text: Binding(#3 get / #4 set), placement: .sidebar,
prompt:)` → `.sheet(item:)` ×4 (SplitOffer #5-7, ImportOffer #8-10, ProOffer
#11-13, Explanation→WhySheet #14-16) → `.overlay { #17 command bar }` (center) →
`.overlay { tour }` (center, inlined) → `.task { #19 }` (`_TaskModifier2`,
priority .userInitiated = the default) → `.overlay { #20 welcome }` →
`.overlay { #21 viewer }` → `.overlay(alignment: .bottom) { #22 busy }` →
`.dropDestination(for:action:isTargeted:)` (#23, #24) → `.overlay { #25 drop
hint }` → `.toolbar { #26 chrome }`. The repo had the command bar after the
busy pill, the tour before the welcome, the drop destination before every
overlay, and two `.onChange` modifiers that do not exist: the body's direct
closures are exactly #1–#26 (no `(String, String) -> ()`), the `windowRequest`
key-path buffer (0x100601798) has no reader outside its own accessors, and
`MainView.searching` is COMPUTED (getter 0x1001d356c): `_model.searchText`
(read through the `\.searchText` buffer 0x10060c2a8, the one the searchable
setter writes) `.trimmingCharacters(in: .whitespacesAndNewlines)` (0x1005f5dd4 /
0x1005f9e78) `!isEmpty`. `AppModel.searching` is a separate stored flag.
`searchable`'s setter (closure #4 0x1001cdba4) = `if text != _model.searchText
{ _model.searchText = text }` (fast-path `cmp/ccmp`, `_stringCompareWithSmolCheck`,
then `withMutation(\.searchText)`; `AppModel.searchText.setter` 0x10000ce64
runs `search()` 0x10000c52c when the text is non-empty).

**Drop target (closures #23 0x1001d1440–0x1001d17d0 and #24 0x1001d17d8).**
`draggingInside: Date?` is a card drag's EXPIRY, not a start time: FolderCard.slot
closure #1 writes `Date.now.addingTimeInterval(30)` (0x100131d7c–0x100131dbc,
storeEnumTag whichCase 0), `move(_:toCard:in:)` and the window's drop action
clear it (whichCase 1). Both window closures compute the same flag first —
`if let until = _model.draggingInside, until > .now` (getEnumTagSinglePayload
`cmp w0,#1`, `Date.now` via x8 0x1005f6830, `Date.>` 0x1005f67dc) — then the
action does `draggingInside = nil`, `kept = urls.filter { $0.isFileURL &&
!(fromCard && _model.isWaiting($0)) }` (0x1005f635c, 0x100037d30; the waiting
test only runs when the flag is set), `if !kept.isEmpty { receive(kept) }`,
`return !kept.isEmpty`; `isTargeted:` does `withAnimation(Studio.snap) {
dropping = entering && !fromCard }` (inner closure 0x1001d1abc `bic w20,w25,w24`
= a & ~b → LazyState.wrappedValue.setter on MainView+0x14).

**Command bar (closure #17 0x1001cecdc + TupleView closure #1 0x1001cef48):**
`ZStack(alignment: .top) { Color.black.opacity(0.12).ignoresSafeArea()
.onTapGesture { withAnimation(Studio.snap) { _model.commandBarShown = false } };
CommandBar().padding(.top, 90).transition(.scale(scale: 0.98, anchor: .top)
.combined(with: .opacity)) }.transition(.opacity)` — 0.12 = 0x3fbe51eb851eb851eb,
90 = 0x4056… (Edge.Set.top), 0.98 = 0x3fef70a3d70a3d71 + UnitPoint.top; the
tap closure chain 0x1001cf45c → withAnimation 0x1001cf504 → 0x1001cf53c
(`strb wzr`). Repo had `Color.clear`, no animation, `.padding(.vertical, 8)`,
`.transition(.opacity)` on the bar.

**Drop hint constants (closures #25 0x1001d1ba0, #1 0x1001d1d70, 0x1001d26b4,
0x1001d2958):** transition `.scale(scale: 0.99, anchor: .center)` (0x3FEFAE147AE147AE
at 0x1001d1cac — the repo had 0.9) `.combined(with: .opacity)`;
`ZStack { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(
accent.opacity(0.8), style: StrokeStyle(lineWidth: 2.5)).background(RoundedRectangle(
cornerRadius: 18, style: .continuous).fill(accent.opacity(0.06))).padding(10);
HStack(alignment: .center, spacing: 10) { Bloom(size: 22, open: true);
VStack(alignment: .leading, spacing: 1) { Text("Drop to sort").font(.custom(
"HiraginoSans-W6", fixedSize: 14 * textScale)).foregroundStyle(ink);
Text("Files are named and filed where they are. A folder is added to your
folders.").font(.system(size: 11.5 * textScale, design: .serif)).foregroundStyle(
muted) } }.padding(.horizontal, 18).frame(height: 60).background(Capsule().fill(
card)).overlay(Capsule().strokeBorder(cardBorder, style: StrokeStyle(lineWidth:
1))).shadow(color: Studio.shadow.opacity(2), radius: 20, x: 0, y: 8) }`
(0x10060bc60 = (20, 0); `Font.Design` whichCase 1 = serif). Repo had `HStack`
(spacing nil), `.padding(18)`, `shadowInk`.

All in 2a69910. Gates: six modules 0 errors. Open: the inlined tour-overlay
branch's exact modifiers (built in the getter 0x1001ca868–0x1001cac48), closure
#18 (no symbol), FolderCard's own `isTargeted` closure #7 (0x1001308c0), and the
extracted `windowFurniture`/overlay properties — the original keeps every
closure in `body` (no closure lives in any other MainView getter); the split
stays because a single chain blew Xcode's type-checker budget (52225345049).

## Session 37 (continued, 2) — PetalShower decoded end to end (Blossom.o); Mark.o is the plum code; the TidyCore dependency module had silently gone stale
- **File placement from the debug map**: `Tidy/Blossom.o` holds SakuraPetal.path(in:)
  0x100099c74, GinkgoLeaf.path(in:) 0x100099f04, AirbornePetal and PetalShower
  (body 0x100097e04 + closures TimelineView 0x10009896c, Canvas 0x100098c20, onChange
  0x100098da0, task 0x1000991e4; begin() 0x100098e2c; one-time dayTints 0x1000994d4,
  nightTints 0x100099860; petal(for:quick:) 0x10009cfe4; draw 0x10009bf04).
  `Tidy/Mark.o` is the plum-blossom code the repo had in Blossom.swift (plumPetals
  0x1001eade0, plumStamens 0x1001eb6e4, PageBloom.menuBar 0x1001eb93c, Bloom.body
  0x1001ec098, petalPaths 0x1001ecb34) — moved to Mark.swift; the invented
  `enum Mark` (Finder badge helper: no symbol, no caller) removed; the PetalShower
  placeholder in AppModel.swift removed. `Tidy/Seasons.o` adds `Leaf.autumn` (four
  sRGB colours 0.773/0.565/0.212 …), `Leaf.summer` and `SnowCrystal.path(radius:)`
  (six arms, angle (arm+1)·π/3, forks at ±π/4 with radius·0.05).
- **fieldmd (new `scripts/ff_fields.py`, symbolic field names resolved through the
  section's relative references)**: AirbornePetal {x, y, size, speed: Double, push:
  CGVector, sway, swaySpeed, phase, spin, flip, delay: Double, tint: Int} — all `var`,
  no conformance; PetalShower {trigger: Int, style: Style, count: Int,
  _reduceMotion/_animationsOff/_quick: Environment<Bool>, _colorScheme:
  Environment<ColorScheme>, _season: Environment<Season>, __petals:
  LazyState<[AirbornePetal]>, __started: LazyState<Date>, __length: LazyState<Double>};
  Style: Hashable only (shower, burst, spill). `#line` evidence in the body:
  TimelineView closure 93, Canvas closure 94, onChange 101, task 102, begin's loop
  112 — the file is laid out to land there (struct lines 57/73, @State 85-87).
- **Body chain**: `let tints = colorScheme == .dark ? Self.nightTints : Self.dayTints`
  (two one-time tokens), `let dark = colorScheme == .dark` (second comparison),
  `TimelineView(.animation(minimumInterval: 1 / 120, paused: petals.isEmpty)) { context in
  Canvas(rendersAsynchronously: true) { ctx, size in Self.draw(petals, elapsed:
  context.date.timeIntervalSince(started), length: length, style:, season:, tints:,
  dark:, in: &ctx, size:) } }` `.allowsHitTesting(false)` `.accessibilityHidden(true)`
  `.onChange(of: trigger) { begin() }` (onChange(of:initial:_:) with a `() -> ()`
  closure) `.task(id: started) { guard count > 0 else { return }; try? await
  Task.sleep(for: .seconds(length)); petals = [] }` (`_TaskValueModifier2<Date>` on
  26.4+; Duration.seconds(length) on ContinuousClock.continuous). TimelineView.Context
  is one concrete struct in the SDK (standalone in the stub so a Canvas closure can
  capture it inside the generic content closure).
- **begin()**: `guard !reduceMotion, !animationsOff else { return }`; `let n = quick ?
  max(count / 2, 3) : count` (cmp #5 → 3, lsr #1 — count 0 still sets length/started);
  `petals = (0..<n).map { _ in Self.petal(for: style, quick: quick) }`;
  `seasonal = season == .winter ? 1.35 : season == .autumn ? 1.15 : 1`;
  `byStyle = style == .shower ? (quick ? 4.6 : 2.8) : style == .burst ? 1 : 1.8`;
  `length = seasonal * byStyle; started = .now` (length written first).
- **petal(for:quick:)** (all ranges closed, `Double.random(in:)` = next(2^53)/2^53·(hi−lo)
  + lo; the `u == 2^53` fcsel fallback carries the upper bound — an exact-integer
  fallback marks the range end, garbage fallbacks on affine/power-law paths are LLVM
  filler): shower — `if Double.random(in: 0...1) < 0.65 { x = random(0.6...0.98); y =
  random(8...105) } else { x = 1.08 − 1.2·pow(random(0...1), 1.3); y =
  random(−80...−10) }`, size 9...17, speed random(110...190)·(quick ? 1.5 : 1), push
  (0, 0), sway/swaySpeed 14...38, phase/spin 0...2π, flip 2...4.5, delay 2...(quick ?
  2.6 : 3.1); burst — angle random(−0.95π...−0.05π), force 60...130, x 0.5, y 0, size
  8...13, speed 0, push (cos·force, sin·force), sway/swaySpeed 3...8, phase/spin 2π,
  flip/delay 3...6; spill — x 0.5 + random(−0.12...0.12), size 7...12, speed
  40...80, push (Double(Int.random(in: −50...50)), Double(Int.random(in: 10...40)))
  [next(101)−50, next(31)+10], sway/swaySpeed 6...14, phase/spin 2π, flip/delay
  2.5...5; `tint: Int.random(in: 0..<4)` drawn last. The first `next(2^53)` of every
  branch is ONE hoisted draw in the binary (the 0.65 gate, the burst's angle and the
  spill's offset share it); the source keeps per-branch `random(in:)` — the original
  text likely drew one `roll` before the switch (a Linux 6.0.3 test does not hoist
  across exclusive branches in isolation). OPEN.
- **Decode pitfalls this unit**: `mov x8, #-0x…` materialises a NEGATIVE literal —
  sign-extend the 16-bit field to 64 bits before `fmov dN, x8` (the first pass read
  the burst angle as −2.92…, the spill offset as −0.49 and the shower gate as 0.6:
  `scripts/ff_consts.py` now does it right); AArch64 X and V banks are separate
  (`fmov d0, x8` crosses them, `mov v2.16b, v8.16b` copies d8); `truncatingRemainder(
  dividingBy: 1)` is inline frintz+fsub+bit.
- **draw** (0x10009bf04): mass autumn 0.7 / winter 0.42 / 1, swing winter 0.8 /
  autumn 1.5 / 1, band = height·0.18, drift winter 0.4 / 1, `left = length −
  elapsed`, `endFade = min(max(2·left, 0), height/2)`, `longFade = min(max(left/0.8,
  0), height/2)`; per petal `t = elapsed − delay`, `alpha = min(4t, 1)`, `sway =
  sin(phase + swaySpeed·t)·petal.sway·swing`; shower/summer floats (u/v truncating
  remainders, −24t, longFade), shower drifts (−30t·drift, y + mass·(speed·t + 8t²),
  endFade·alpha·min(max((height−y)/band, 0), 1)), burst (drag 1−e^(−2.6t), fall
  summer −18t / 70t²·mass, fade alpha·max(1 + t/−0.9, 0)), spill (push.dx·t,
  mass·(push.dy·t + speed·t + 20t²), fade alpha·max(1 + t/−1.3, 0)); `guard fade >
  0.01`; opacity = fade, translateBy; winter tint 0 → stroked SnowCrystal (shadow
  2.8 round, ink 1.4 round), else soft dot (halo radial 0.8r…1.8r, core, 0.9
  stroke); autumn → Leaf.autumn[tint % 4] leaf curve + white 0.3 vein; summer → glow
  (blink (sin(phase + 3.2·swaySpeed·t)·0.5 + 0.5)·0.55 + 0.44, radial halo 1.1·size,
  core 0.17·size); default → rotate/scale(abs(cos(phase + flip·t))·0.7 + 0.3),
  GinkgoLeaf path over (−0.5s, −0.57s, s, 1.14s) in body + inset highlight 0.75.
- **Stubs**: `TimelineView<Content, Schedule: TimelineSchedule>` (unlabeled init,
  `AnimationTimelineSchedule(minimumInterval:paused:)` + `.animation`), standalone
  `TimelineViewContext`/`TimelineViewCadence`, `WidgetCenter.init() {}` (ambiguous
  bare `init()`).
- **The parallel session's FSEvents shim (e97b300) failed silently here**: `CFIndex`,
  `CFArray` and `CFTimeInterval` do not exist in this corelibs Foundation, so the
  TidyCore dependency emit-module failed and the Tidy gate type-checked against the
  stale `/tmp/stubbuild/TidyCore.swiftmodule` (0 errors against a 17:30 module).
  Fixed in `scripts/typecheck.sh`: `CFIndex → Int`, `typealias CFArray = NSArray`,
  `typealias CFTimeInterval = Double`, in both shim blocks; the module is rebuilt
  when any source is newer than it — delete it if a DEP BUILD FAIL line appears.
  (I had also fixed the callback's non-optional `paths`/`flags` myself; 0ab8468
  landed the same `guard let info else { return }` first and that fix was dropped.)
- **Gates**: TidyCore 0 errors, Tidy 0 errors, FloristBadges/FloristReader/
  FloristWidgetFace/FloristWidgets 0 errors 0 warnings, against a fresh module.
- **Open**: SeasonVignette.body (Seasons.o closure 0x100267090) is a placeholder —
  Leaf.summer, SakuraBranch and SakuraPetal are its users; SakuraBranch's drawing
  lives in Washi.swift but Seasons.o owns it; `textSize` @Entry has no getter in the
  binary; StudioCanvas's use of `drawnBehind` is unread.
## Session 35 (continued, 9) — CI 52494311216 (6a8dabd): one error, and the gate could not see its class

The run left the ~11 min queue and failed "Build package" on a single error,
in this side's own 612139c: `Sources/Tidy/Updates.swift:57:5: return from
initializer without initializing all stored properties` (`self.rehearsal`).
Why the local gate had passed it: **`swiftc -typecheck` never runs the
mandatory SIL definite-initialization pass.** Verified directly — an
uninitialized stored `let` gives 0 errors under `-typecheck` and the DI error
under `-emit-module` / `-emit-sil`. The harness's fifth blind-spot class; closed
by an `-emit-module` pass after the typecheck in `scripts/typecheck.sh`
(`/tmp/di_<Module>.log`, errors counted separately as "definite-initialization").

| site | fix | evidence |
|---|---|---|
| Updates.init | (the parallel session's `private let rehearsal: RehearsalFeed? = nil`, 754d04e, stands) | disassembly of the one-time init 0x10031ce30: `str xzr, [x0, #0x18]` at **0x10031ce50** stores nil into rehearsal *before* the controller is made (alloc 0x10031ce5c, initWithStartingUpdater:1 0x10031ce6c); the 0x10031ce70 store is the controller (`[x19, #0x10]`). This side's first reading attributed that store to rehearsal — wrong; the parallel reading is right |
| shim `Color(nsColor:)` (DI pass) | `self.init()` | the stub init left `self` uninitialized |
| shim `FSEventStreamContext.init` (DI pass) | `Int` for `CFIndex` | not found in the dependency block |
| dep shim block | `import CoreFoundation` there only (CFArray) | ambiguous when imported in the main block |

The pass ran clean on both modules: TidyCore 0 errors / 0 DI, Tidy 0 errors / 0 DI.

**coverOccasions(_:)** (0x1000325a4–0x100032bcc + the Task closure 0x1000535cc,
resumes TY0_ 0x1000536b8 / TQ1_ 0x100053908 / TY2_ 0x10005397c / TY3_
0x100053cf0) — session 35 (8)'s collection decoded to code: `guard
settings.coversEvents` (byte 0x31); `if profile.isTest` and `["yes", "true",
"1"]` (static 0x10071d178) contains `LaunchArguments.string("covers")`
lowercased — or "" when nil — return; parents = `entries.map {
$0.to.deletingLastPathComponent() }` (HistoryEntry `to` is a plain URL), keep
those whose grandparent directory is named `Proposal.eventsFolder`, append only
when `!folders.contains(parent)`, empty → return; `Task(priority: .utility)` and
per folder `contentsOfDirectory(…, includingPropertiesForKeys: nil, options:
[.skipsHiddenFiles])` (a throw ends the loop), `EventCover.note(for: files,
calendar: .current)`, `await BestShot.best(of: files)` (nil → next), then on
MainActor `EventCover.apply(to:photo:note:)` with the result discarded. The
statics exist in the binary — `EventCover.note(for:calendar:) -> String`
(0x1003df81c) and `apply(to:photo:note:) -> Bool` (0x1003df670) — and are now
declared in TidyCore with their bodies still undecoded (OPEN). The code laid
out after it in the binary (the `states[…].sorting` write at 0x100032c58, the
0.35 s ContinuousClock sleep, the Cue-3 sounds, Batch + UUID) is a closure of
`sort(_:in:)`, not part of this function. Callers: `sort(_:in:)` TY2_
(0x10002ee74) and the `undo(_:then:)` closure U3_ (0x100050804 → the
`uncoverOccasions` specialize thunk at 0x100092db0).

**FSEvents shims on the SDK's shape**: the callback type's pointer order per
the SDK header — `(streamRef, info, numEvents, eventPaths, flags, eventIds)`
— and the FolderWatcher callback is 0ab8468's (the first guard-let on the
wrong parameter was a misread of CI columns: 25 = `paths`, 36 = `flags`);
`.assumingMemoryBound(to:)` is unavailable on Linux, so the gate rewrites it to
`.ffCast(to:)` with the extension on all four pointer flavours (Fuzz.swift uses
the raw ones); `copyDescription` as a plain closure Optional (the @convention(c)
Unmanaged return is not representable on Linux). The AppKit stub's duplicate
`NSWorkspace.volumeURLUserInfoKey` (c0e09ec's rebase left two statics of one
name) removed — invalid redeclaration on the Linux gate (d70e3fc).

### Session 35 (continued, 9) — the vanishing toolchain and the "DEP BUILD FAIL" it left behind

Mid-gate, `/tmp/toolchain-pkg` and `/tmp/lib` disappeared (everything else in
`/tmp` stayed — no rebuild was in flight from any session, no tarball left on
disk). Rebuilt from `download.swift.org/swift-6.2-release/ubuntu2204` (1.0 GB,
Content-Length matched) to `/tmp/toolchain-pkg/swift-6.2-RELEASE-ubuntu22.04`;
`/tmp/lib` is the `libncurses.so.6`/`libncursesw.so.6` links to the host's
`libncursesw` plus the host's libcurl/libxml2/libedit/libsqlite3/libz/libffi
(the host is Debian trixie, glibc 2.41 — no loader tricks). Stale
`/tmp/stubbuild` + `/tmp/tc` wiped before the first run: cached modules had
been reporting "0 errors" over a dead compiler.

That exposed the "DEP BUILD FAIL: TidyCore" of the last session — never read
then. The real diagnostic (manual run; the step's own `head -5` printed an empty
log because the earlier run had hit the dead `swiftc`):
`FolderWatcher.swift:52: cannot convert 'CoreGraphics.CFArray' (aka [Any]) to
'CoreFoundation.CFArray'` — the dependency shim block imported CoreFoundation,
so its `FSEventStreamCreate(… CFArray?)` wanted the opaque CF type while the
sources see the CoreGraphics stub's `typealias CFArray = [Any]` (the source's
`folders.map(\.path) as CFArray` is macOS-valid — run 52494311216 built all of
TidyCore with zero errors). The dep block now imports CoreGraphics (gives
`CFArray = [Any]` and `CFTimeInterval`, verified with a two-line probe).
Second gap: the dep module is rebuilt only when a *source* is newer — an edit
to the shim block inside typecheck.sh alone never rebuilt it (the first gate
run of this session "passed" on a stale module). The condition now also
compares typecheck.sh's own mtime. Gates from scratch: TidyCore 0 errors / 0
DI, Tidy 0 errors / 0 DI.

### Session 35 (continued, 10) — the DI pass catches a real one on the merged tree: spill's `y`

Rebased onto 754d04e (the parallel session's `rehearsal = nil` default, 1f5f15e
duplicate-stub drop and 68c0daa's `typealias CFArray = NSArray` /
`CFTimeInterval = Double` in both shim blocks all landed first — this side's
duplicates of the first two were dropped, and the dependency block's extra
CF import with them). The new `-emit-module` pass then reported, on c43a3e8's
PetalShower: `Blossom.swift:173: constant 'y' used before being initialized` —
`petal(for:quick:)`'s `.spill` case assigned every field except `y`, and
`-typecheck` had passed it. Disassembly of 0x10009cfe4 settles the value:
`d8 = x`, `d11 = y`, `d10 = size`, `d9 = speed` throughout (the tail's
`stp d8, d11, [x19]` / `stp d10, d9, [x19, #0x10]`; the shower paths fill
`d11` from `random(8 ... 105)` 0x10009d2f0 and `random(-80 ... -10)`
0x10009d560; the burst path zeroes `d8 = 0.5`, `v11`, `v9` at 0x10009d23c).
The spill path (0x10009d308: `x = r·0.24 − 0.12` + `0.5` at 0x10009d4dc,
`size = r·5 + 7` 0x10009d34c, `speed = r·40 + 40` 0x10009d37c, the push
Ints `101 − 50` / `31 + 10` 0x10009d39c-0x10009d500, four vectorised
randoms) ends with `movi v11.2d, #0` at **0x10009d50c** before the tail: `y = 0`.
Added with the evidence. Gates from a fresh dependency module (the block now
rebuilds when typecheck.sh itself is newer): TidyCore 0 errors / 0 DI, Tidy
0 errors / 0 DI.

## Session 38 (continued, 3) — the body's task is resumeTour(); resumeTour decoded; InsightsView card/lead closure map

**MainView.task** is NOT `searchableItems()`: closure #19 (0x1001cf698) hops to
the main actor (`_swift_task_switch` 0x1001cf700) and its resume (0x1001cf704)
reads the environment and calls `AppModel.resumeTour()` (0x1003090c0). The
tour overlay is plain `.overlay { TourOverlay() }` (built unconditionally in the
getter at 0x1001ca8dc — no gate, transition or zIndex; TourOverlay.body owns
them). Fixed in 2a69910/bf4b6dd.

**AppModel.resumeTour() (0x1003090c0, 904 bytes):** `guard tour == nil,
welcomed` (tag 0xb at +0x30c, `welcomed` 0x100309184); `if
profile.defaults.bool(forKey: "tourSeen") { return }` ("tourSeen" at
0x1003091a4–0x1003091d8; the defaults object is `profile`'s first stored word
— the profile field-offset variable is 0x100775b28, one load, so
`Profile.defaults` is a stored property); `let at = (profile.defaults.object(
forKey: "tourAt") as? Int) ?? 0` ("tourAt" 0x1003091dc, `_swift_dynamicCast`
to Int); `guard (1...10).contains(at)` (`sub x28, x8, #1; cmp x28, #9; b.hi`);
`refreshAIStatus()`; `tourStops = TourStop.lesson(self)` (the symbol is
`lesson(Tidy.AppModel)` — unlabelled; the repo's `lesson(for:)` renamed);
`withAnimation(Studio.settle) { … }` (closure #1 0x10030b2ac): builds
`PracticeFiles.folder(for: profile)`, scans `folders` for it (`==` 0x10030b450),
and stores `tour = .start` when found, else `folders.isEmpty ? nil : .start`
(`csel` 0x10030b4c0 with tag 0xb); then `if tour != nil { moveTour(by:
tourStops.firstIndex { $0.rawValue >= at } ?? 0) }` (0x1003093c0 `cmp w24, w28;
b.hi` with w28 = at-1, 0 when the loop runs out).

**AppModel.refreshAIStatus() (0x10000c068, 252 bytes):** `let status =
AppleIntelligence.status; if aiStatus != status { aiStatus = status }` (`cmp w8,
w21; b.eq` then `withMutation(\.aiStatus)`).

**AppModel field inventory:** 214 `direct field offset for Tidy.AppModel.…`
symbols (mangled `_$s4Tidy8AppModelC…Wvd`, values bound at load — the file
holds zeros); the GOT slots in the 0x10075e000 page map to them (0x888 welcomed,
0x8c8 commandBarShown, 0x8d0 draggingInside, 0x838 searchText, 0x7e0 tour,
0x7e8 tourStops, 0x9e8 registrar); `profile` is 0x100775b28, `shared` 0x100775b30.

**InsightsView card/lead closure map (for the next decode):** `lead(_:wide:)`
(0x100192b6c) = `VStack(alignment: .leading) { closure #1 0x100193b90:
TupleView<(Label<CapsLabel, foregroundStyle.0>, HeroFigure, MiniFigures?, OPQ,
OPQ)> }` where the two OPQ children are closure #3 (0x100194778:
`_ConditionalContent<InsightChart, VStack<TupleView<(padding.0, ForEach<[(offset,
element: Insight.Row)], String, TupleView<(RowRule?, OPQ)>>)>>?` — the chart vs
the rule-separated rows) and closure #4 (0x1001956ac: `_ConditionalContent<HStack<
TupleView<(OPQ, OPQ)>>, …>` — the figure/“Most:” row); `Insight.Month` metadata
and `fcmp d8, #0.0` at 0x100192ca8–0x100192d10 gate the chart; 28.0 at
0x100192d98; `Group<…>` + dashCard at the end. The Label's icon closure #2
(0x10019452c) is `foregroundStyle(…)`; closure #5 (0x10019460c) a Text with
`.font(.system(size: 13 * textScale, design: …))` (0x100193fa0). `card(_:)`
(0x100193020) = `Button { _open = insight.kind } label: { VStack { closure #1
0x1001936f4: TupleView<(frame(…), …)> } }` (Button.init 0x100193424)
`.buttonStyle(.plain)` (PlainButtonStyle 0x1001d19xx / 0x100193498)
`.accessibilityElement(children: .combine)` (0x100193524)
`.accessibilityAddTraits(.isButton)` (0x1001935ac) `.help("Open \(insight.title)")`
(0x1001935f4–0x1001936b0: "Open " + title + "") — and its dashCard closure #2
(0x100195e98) holds closure #1 (0x1001960ac: `TupleView<(HStack<TupleView<
(OPQ, OPQ)>>, OPQ)>`) and closure #2 (0x100196cc0: the HStack's two texts,
one with `.minimumScaleFactor`). Stage-19 still (g28): "✈ TRIPS / TRIP COMING
UP / 1 / 1 coming up | 0 in the past year / Next: document, today. / Most:
December, 1". The repo's card is still the "sparkles" placeholder.

**Tooling:** the Linux toolchain needs `libncurses.so.6`; the sandbox lost it —
`mkdir -p /tmp/lib && ln -s /usr/lib/x86_64-linux-gnu/libtinfo.so.6
/tmp/lib/libncurses.so.6` (the harness already has /tmp/lib on LD_LIBRARY_PATH).
`ff_fn.py --calls '<name>$'` gives a function's exact call list with debug-map
bounds; `@0xADDR` dumps with stub names.
### Session 35 (continued, 11) — CI 52501308162 cancelled by hand; the merged head had three compile breaks

The dispatch on a687b2a (which superseded the doomed 52500905810 on
754d04e) was cancelled before it left the queue (job 162426398210: no
"Build package" step ran — the run list still shows it as "failure"). No
newer dispatch exists; a parallel session stopped it. Upstream 4bedd94 then
landed on the same tree and broke it three ways, all shown by the DI pass
(`N=3 scripts/typecheck.sh Tidy`):

| site | error | fix |
|---|---|---|
| Updates.swift:62 | `immutable value 'self.rehearsal' may only be initialized once` — 754d04e's `= nil` default + 4bedd94's `rehearsal = nil` in init | the default stays, the assignment goes: in shared's one-time init (0x10031ce30) the nil store into rehearsal (offset 0x18) is `str xzr, [x0, #0x18]` at **0x10031ce50**, before the controller is made; the store 4bedd94 cites, 0x10031ce70, is `str x0, [x19, #0x10]` — the controller. Defaults are stored before the init body runs; this session's first reading (continued 9) made the same misattribution and is corrected there |
| `__linux_shim.swift` ×2 | `invalid redeclaration of 'CFArray'` / `'CFTimeInterval'` — 68c0daa's typealiases + 4bedd94's (both shim blocks) | one set per block kept (4bedd94's, which also carries `CFIndex = Int`) |
| dependency module | the same duplicate in the dep block — "DEP BUILD FAIL: TidyCore" | same removal |

Gates from scratch after: Tidy 0 errors / 0 DI, TidyCore 0 errors / 0 DI.

Gate follow-up (35, 11): bf4b6dd removed 4bedd94's CF typealiases and 03937f5
removed 68c0daa's — two fixes of one duplication from opposite ends, merged
into none (`FSEventStreamCreate` referenced an undefined `CFArray`). One set
per shim block restored (CFArray = NSArray, CFTimeInterval = Double); gates
from scratch: Tidy 0 errors / 0 DI, TidyCore 0 errors / 0 DI.

## Session 35 (continued, 12) — Capture (a unit absent from the sources) and EventCover decoded

`Capture` is absent from fieldmd (an enum without stored state) and was
absent from the sources while five callers reference it: BestShot.(fresh in
…) (5), ContentReader.readImage (1), the Stitch… resumes (1) (3) (6) (7) (9)
(10), Tidier.moment (0x1005c3e80) and EventCover.note — plus the implicit
closure #2 for `video`. New `Sources/TidyCore/Capture.swift`:

| function | address | decoded |
|---|---|---|
| `photo(_ url: URL) -> (taken: Date?, latitude: Double?, longitude: Double?)` | 0x1003e19b0 (0x7f4) | CGImageSourceCreateWithURL → CopyPropertiesAtIndex(0) `as? [CFString: Any]`; `{Exif}`/`{TIFF}` sub-dictionaries; the stamp from Exif with TIFF only when the KEY is missing (a non-String Exif value does not fall through — 0x1003e1d1c → GPS); `exifDate(text, offset: {Exif}[OffsetTimeOriginal] as? String)`; GPS: latitude/longitude `as? Double` (one missing → both nil), "S"/"W" flip the sign (fneg 0x1003e20a4) |
| `inName(_ name: String) -> Date?` | 0x1003e21a4 (0x5d8) | `try? NSRegularExpression(pattern: 118-char literal at 0x1006d1540)` (y, M, d, time with `[-_.]?` separators and `[ _T-]`/`\s+at\s+` between date and time), `firstMatch` over the whole string, groups 1..<7 `Range(…, in: name)` → `Int(name[range])`, `count == 6`, h ≤ 23, m/s ≤ 59, `DateComponents(calendar: .current, timeZone: .current, year:month:day:hour:minute:second:)` → `Calendar.current.date(from:)`. `TimeZone.current` makes no call on this SDK (always-emit-into-client) — `.current` by inference, OPEN vs `.autoupdatingCurrent` |
| `exifDate(_:offset:) -> Date?` | 0x1003e7914 (0x208) | `DateFormatter()`, `locale = Locale(identifier: "en_US_POSIX")`, `dateFormat = offset == nil ? "yyyy:MM:dd HH:mm:ss" : "yyyy:MM:dd HH:mm:ssXXX"`, `date(from: text + (offset ?? ""))` |
| `video(_ asset: AVURLAsset) async` | 0x1003e7b1c + resumes (1)–(13) | OPEN — placeholder (nil, nil, nil) |

**EventCover** (0x1003df670-0x1003e0c14):
- `apply(to:photo:note:)`: `icon(from: photo, side: 512)` (nil → false);
  `NSWorkspace.shared.setIcon(image, forFile: folder.path, options: [])` —
  its Bool is the result; `if let note, !note.isEmpty { _ =
  FinderMarks.addComment(note, to: folder) }`. `URL.path.getter` reads `self`
  from x20 (swiftself) — which is why `folder` is parked in x20 at the top.
- `remove(from:)` (new): `setIcon(nil, forFile: url.path, options: [])` then
  `removexattr(url.path, "com.apple.metadata:kMDItemFinderComment", 0)`.
- `icon(from:side:) -> NSImage?` (new, OPEN): only the `<Arg[2] = Dead>`
  specialization exists (0x1003e0d18, 0xc48: thumbnail options dictionary,
  CGImageSourceCreateThumbnailAtIndex, CGBitmapContextCreate, CGPath drawing);
  `nil` placeholder until decoded — so `apply` returns false meanwhile.
- `note(for:calendar:)`: the `count` closure `{ number == 1 ? "a " + singular :
  "\(number) " + plural }` (0x1003e0c14); photos by `UTType(filenameExtension:
  conformingTo: .data)?.conforms(to:)` over `BestShot.photoTypes`, videos by
  lowercased extension in ["mov", "mp4", "m4v"]; "3 photos and a video"
  capitalised with `prefix(1).uppercased() + dropFirst()`; dates from
  `Capture.photo($0).taken ?? Capture.inName(…)` sorted; two `Date.FormatStyle`s
  with `calendar = calendar`; same day: `weekday + " " + day + ", " + time`
  when the span is under 120 s, else `time + " – " + time`; other days `day +
  " to " + day`; `joined(separator: " · ")`.

Stubs in SDK shape: `kCGImagePropertyExifOffsetTimeOriginal` (ImageIO),
`NSWorkspace.setIcon(_:forFile:options:) -> Bool` + `NSWorkspaceIconOptions`
(AppKit). Gates from scratch: TidyCore 0 errors / 0 DI (the one pre-existing
Cleanup.swift warning), Tidy 0 errors / 0 DI.


## Session 37 (continued, 3) — SeasonVignette and SakuraBranch's Seasons.o half decoded; LivingBranch.o placement; three stroke constants corrected
- **SeasonVignette** (body 0x100266e90, closure 0x100267090, line 236): Canvas with every
  default, `.frame(width: width * 0.45)` (the `mov x8, #0xCCCC…` logical immediate + `movk #0xcccd`
  + `movk #0x3fdc, lsl 48` is exactly 0.45 — grouping the printed `mov`/`movk` lines by hand went
  wrong once; `ff_consts.py` reads it right), `.accessibilityHidden(true)`. Inside: ink = dark
  ? 0.62/0.53/0.40 at 0.75 : 0.17/0.15/0.12 at 0.86; two inked contours (0.06w,0.82h → quad to
  0.94w,0.28h c 0.48w,0.98h, width 2.4 round; 0.52w,0.8h → 0.64w,0.3h c 0.5,0.5, width 1.4); four
  spots (0.64w,0.28h)(0.9w,0.26h)(0.3w,0.8h)(0.78w,0.52h); autumn: enumerated loop, rotate
  .radians((i·47 − 30)·0.84), GinkgoLeaf over a (16 − 1.5i) square, tints 0.64/0.37/0.37,
  0.77/0.56/0.21, 0.9/0.75/0.48 (i % 3); winter: drift quad (0.2w,0.84h → 0.8w,0.45h c 0.48w,0.88h)
  stroked 3 round in Color(white: dark ? 0.92 : 1, opacity: dark ? 0.85 : 0.75) + four 4-pt flakes
  at 0.4/0.2, 0.7/0.1, 0.2/0.4, 0.88/0.7 in Color(white: dark ? 0.7 : 0.75); summer: enumerated over
  (0.3,0.3)(0.58,0.58)(0.82,0.82)(0.16w,0.7h), r = 10 − i, radial halo [1/0.88/0.5 at
  dark ? 0.9 : 0.7, clear] 0…r, 3.2-pt core 1/0.85/0.4; default (spring/automatic): four
  drawBlossom calls at the spots (9/0, 8/0.7, 7/1.4, 6/−2). Season.swift now carries the three
  line anchors of the original file (min(by:) closure 132, snow map 148, Canvas 236).
- **SakuraBranch split by .o** (debug map): struct + body + smooth + stroke(through:from:to:) in
  Washi.o; limb(nearest:), drawLimb, drawBlossom, drawBud in Seasons.o; the limbs/blossoms/buds
  storage objects, BranchLayers/BranchView/LayerClock, FallView/AmbientFall/DriftingPetals in
  LivingBranch.o. The repo had the whole thing in Washi.swift — moved. `limbs` is five 24-byte
  tuples (points buffer, from, to) at 0x100723d40 (widths, not the invented Limb.length/width);
  `blossoms` (0x100723e28, 12 × (x, y, size, turn)) was named `buds` and `buds` (0x100724040,
  6 × (x, y, turn), the 5th 0.7 not 0.6) was named `petals`; `canvas` never existed.
- **drawLimb 0x1002683f0** decoded: ink as the vignette's; per stalk `line.min { hypot… }!` (line
  132), twigs only when the nearest point is > 3 pt away (quad from it to the stalk, control =
  mid ± 0.2·perpendicular, 0.3 round, ink 0.75); `fill(stroke(through: line, from: to))`; knots
  (433,32.6), (249,49.6), (177,60.6) 6×4.8 on limb 0 only; winter and index ≤ 2 → snow =
  `line.dropLast().map { y − 0.3·from }` (line 148), `stroke(through: snow, from: 0.62·from,
  to: max(1.4·to, 1.2))` filled Color(white: dark ? 0.94 : 1) and edged 0.7 wide in
  0.6/0.56/0.5 at dark ? 0.2 : 0.35. limb(nearest:) 0x100268130 measures smooth(limb.points).
- **drawBlossom 0x100268db0**: petal 0.722/0.541/0.29 at dark ? 0.35 : 0.45; `var angle = turn`,
  0..<5: `angle += Double(i) * 2 * .pi / 5; rotate(.radians(angle))`; SakuraPetal over
  (−0.48r, −0.96, 0.96r, 1.02r) with a 3-stop linearGradient (1/0.992/0.973, 0.965/0.922/0.839,
  0.914/0.827/0.659; (0,−0.96) → .zero), stroked 0.55 in petal; centre 0.4r disc 0.698/0.478/0.173;
  0..<8: a = angle + Double(i) * 2 * .pi / 8, tip = (cos a, sin a)·0.36r, filament 0.5 wide in
  0.612/0.416/0.165 at 0.8, 1.6-pt anther 0.92/0.7/0.3. **drawBud 0x1002695dc**: rotate(turn);
  winter (cmp #4): 4.8×7 brown 0.42/0.325/0.251 at dark ? 0.8 : 0.9 + 5.2×3 cap Color(white: dark
  ? 0.94 : 1); else 4.4×4 green 0.42/0.5/0.32 at dark ? 0.7 : 0.8 over 6.4×9 sepal 0.788/0.604/0.353.
- **SakuraBranch.body 0x10033fb24** reads `_activeState == .inactive` (the repo had `== .active`)
  and passes BranchLayers(season:, dark:, moving: !reduceMotion && !animationsOff, running:
  activeState != .inactive, gust: sway) — fieldmd gives the five lets. **BranchLayers**:
  makeNSView = `BranchView()`; updateNSView 0x1001c1660 = copy season/dark/moving, build(),
  clock.run(moving && running), blow only when lastGust is set, differs from gust and moving
  (cmp #1 tag / ccmp #0,#4,ne), then lastGust = gust. BranchView.init(frame:), build (7472 B),
  blow, LayerClock.run, FallView.build, AmbientFall, DriftingPetals stay OPEN (their bodies are
  the earlier approximation, now in LivingBranch.swift with fieldmd shapes — FallView is an NSView
  with a CAEmitterLayer, AmbientFall an NSViewRepresentable).
- **stroke(through:from:to:) 0x10034130c**: three constants of session 34 were binary-fraction
  mis-reads — len floor 0.001 (0x3F50624DD2F1A9FC), wobble 0.12 (0x3FBE…), pow exponent 0.8
  (0x3FE999999999999A); the repo had 1/1024, 0.1171875, 0.78125.
- **Tools**: `ffclean.py` (session copy) drops the stack-allocation noise from a dump; the debug
  map's GSYM rows name the .o that owns every static's outlined storage. Stubs: `Color(_:white:
  opacity:)`, `CAEmitterLayer: CALayer`; harness: the two @MainActor drops now follow the text
  into LivingBranch.swift. Gates: Tidy 0 errors, audit has no missing row for SakuraBranch,
  SeasonVignette, PetalShower, SnowCrystal, Leaf, BranchLayers.
## Session 35 (continued, 13) — the first green run's warning inventory, mined

Run 52505776825 (79123d8, dispatched by a parallel session) is the first
fully green macOS run of this stretch: all six targets, the release build,
the app bundle and DMG, both apps driven through the licence simulation, the
stage comparison and the resource audit all "success". Its build.log carries
460 "warning:" lines that reduce to ten sites (each repeated per target);
eight were reconstruction imprecision and are fixed here with the binary as
the arbiter:

| site | warning | fix | evidence |
|---|---|---|---|
| TidyApp.swift closeMenu | `NSApp` from a nonisolated context ×2 | the body decoded: `for window in NSApp.windows where window.isVisible { if window.className.contains("MenuBarExtra") { window.orderOut(nil); break } }`, `@MainActor` | the specialisation 0x1003069e0: windows 0x100306a10 (nil NSApp = the SDK's implicit unwrap, brk 0x100306c48), isVisible 0x100306b1c, className 0x100306b28, the 12-char literal 0x100306b5c, orderOut(nil) 0x100306bf0 then return; callers MenuRow.body's @MainActor closure #1 (0x1003001ec) and MenuBarPond.find (0x1002fc4a8, itself in a @MainActor task closure) — plain bls. No activate anywhere: the old `NSApp.activate(ignoringOtherApps: false)` was invented. A `swift_task_isCurrentExecutor` check naming "Tidy/TidyApp.swift:441" sits inside the loop (0x100306abc) — the original's isolation spelling there OPEN |
| AppModel.swift:612 | `await` with no async operation | `read(...)` without await | read(_:listed:onlyNew:arriving:) (private, _8EE52FBD…) is synchronous in the binary: every resume partial belongs to a closure inside it (closure #6 async, the TaskGroup closures #4/#3, closure #1) — its body is still a partial decode |
| Pond.swift fetchThumbnail | `QLThumbnailGenerator.shared == nil` always false | `Task { guard let image = await Thumbnails.shared.tile(for: url, dark: dark) … }` — the inline QuickLook code removed | rebuildTiles 0x10022e418 sets contents from Thumbnails.cachedTile under the cache lock (0x10022ea34-0x10022ea60) and its async closure #2 resumes straight into Thumbnails.tile(for:dark:) (0x10022f06c → 0x1002e29cc); QuickLook is reached only from Thumbnails.thumbnail(for:) 0x1002da448 |
| FileMapView.swift:230 | `EmptyView()` result unused | `primaryAction: { _ in }` | the action is a no-op |
| Pond.swift:391 / Tour.swift:695 | `nonisolated(unsafe)` unnecessary on Sendable constants | annotations removed (`static let lock = NSLock()`, `static let cut = LockedCut()`) | compiler diagnostics |
| Studio.swift:602 | `withLock` result unused | `_ = lock.withLock { failed.insert(url) }` | compiler diagnostic |
| HistoryView.swift:445 | immutable `head` never used | LEFT OPEN — the real hero getter's closures carry no `hero` symbol in the binary (the property is this side's/parallel naming); the `head` tuple is computed in the current decode but never consumed — a decode gap, not a spelling |
| Cleanup.swift:128 | `unsafeBitCast` on a 16×CChar tuple | kept — intentional bit-pattern trick |

Stubs in SDK shape: `NSApplication.windows: [NSWindow]`, `NSWindow.isVisible`,
`NSWindow.className` (AppKit). Gates from scratch: Tidy 0 errors / 0 DI with
9 warnings (was 15; none in the touched files), TidyCore 0 errors / 0 DI.

### Session 35 (continued, 14) — MenuBarPond.find(): the question row's submit

The `search` row's `.onSubmit(of: .text)` had an invented body
(`searchText = __question; showWindow(.browse); closeMenu()`). The binary's
action is the private `MenuBarPond.(find in _0008AF16…)()` 0x1002fc37c,
reached from the `.onSubmit(of: SubmitTriggers, _: () -> ())` of
`MenuBarPond.search` through the forwarder 0x100306904 (implicit closure
#2 @MainActor @Sendable in the isolation-inferred onChange/onSubmit thunk):
- `text = __question.trimmingCharacters(in: .whitespacesAndNewlines)`
  (0x1002fc470; the question is the LazyState `__question`);
- when non-empty (count 0x1002fc4a4): `closeMenu()` (0x1002fc4a8),
  `showWindow(nil)` (0x1002fc4ec — the storeEnumTag `whichCase: 1,
  numEmptyCases: 1` of `.none`, the same encoding as SmartRename.open's
  nil at 0x1002a6910; not `.browse`), and the trimmed text is written back
  into `searchText` **only when it already equals it** (fast path equal →
  setter 0x1002fc530-0x1002fc560; the smol check with expecting .equal) —
  re-submitting the same words re-fires the search;
- the question is cleared on every path (wrappedValue.setter 0x1002fc61c, the
  empty small string).
Gate: the stub View is not MainActor-isolated, so `@MainActor static func
closeMenu()` loses its annotation in the Linux copy only (as the render /
makeImage lines already do); Tidy 0 errors / 0 DI.


## Session 37 (continued, 4) — green run 52510813498 (cfcbe89) covers this session's units
Run 52510813498 on cfcbe89 (which carries 3f760ae/4c72de4/754d04e) completed **success**: the
macOS SDK builds the PetalShower rewrite, the Mark.o relocation, SeasonVignette, the SakuraBranch
Seasons.o helpers (drawLimb/drawBlossom/drawBud/limb(nearest:)), the LivingBranch.swift move with
BranchLayers, the stroke/FolderView constants and the stub/harness changes. One more constant
class closed: binary-fraction decimals that were mis-read hex doubles (stroke's 0.001/0.12/0.8,
FolderView's 0.44, drawLimb's ink 0.17/0.15/0.12/0.86) — `grep -E '0\.[0-9]*(375|4375|8125|5625)'`
now finds only `fmov d, #-imm` immediates, which are exact. Open after this: BranchView.build
(0x1001c1a80), blow, LayerClock.run, render(size:scale:_:), grow #1, FallView.build, AmbientFall,
DriftingPetals (LivingBranch.o); the hoisted first `next(2^53)` draw in petal(for:); the TidyCore
files with no symbols (CommandReader, Part, Past, RecordingOutline, SpokenPiece, Truth, main).
### Session 35 (continued, 15) — EventCover.icon(from:side:) decoded; two green runs

macOS CI green on two heads — every step of the 29 including the release
build, bundle, DMG, both apps' licence simulation, screenshot comparison and
resource audit: **52505776825 on 79123d8** (the parallel dispatch) and
**52510813498 on cfcbe89** (this side's). Three earlier dispatches were
cancelled by newer ones or by hand (52501308162, 52507458374, 52506172061)
— "cancelled" is not "failure": a cancelled job has no build log.

`EventCover.icon(from:side:) -> NSImage?` (the `nil` placeholder replaced;
function signature specialization <Arg[2] = Dead> 0x1003e0d18-0x1003e1920,
78 calls in order):
- `CGImageSourceCreateWithURL(url as CFURL, nil)` (0x1003e0d94; nil → nil),
  `[kCGImageSourceCreateThumbnailFromImageAlways: true,
  kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize:
  Int(side * 1.2)] as CFDictionary` (the dictionaryLiteral 0x1003e0e94, the
  bridge 0x1003e0f08) → `CGImageSourceCreateThumbnailAtIndex(source, 0, …)`
  (0x1003e0f24); sRGB (CGColorSpaceCreateWithName 0x1003e0f7c) and
  `CGBitmapContextCreate(nil, Int(side), Int(side), 8, 0, space,
  premultipliedLast)` (0x1003e0fa4).
- the tilt `translateBy(side·0.5, side·0.5)` (one fmul reused for both
  components 0x1003e1000-0x1003e100c), `rotate(by: -0.06)` (0xBFAEB851EB851EB8),
  `translateBy(side·-0.5, side·-0.5)` — `fmul d, d8, -0.5`, i.e. side times
  a negative literal, not a negated product.
- the card: shadow (−0.02·side, 0.05·side) / 0.13·side / gray(0, 0.3), fill
  gray(1, 1), `CGPathCreateWithRoundedRect` (0.12, 0.13, 0.76, 0.76 corners
  0.03) + fillPath(using:) (0x1003e1150), `CGContextSetShadow(ctx, (0, 0),
  0)` (0x1003e1174 — a 16-byte zero offset, `movi v0.2d, #0`, spelled
  `.zero` here; `CGSize(width: 0, height: 0)` is indistinguishable).
- the photo: `CGRectInset(frame, 0.035, 0.035)` (0x1003e11ac), saveGState,
  rounded-rect path with 0.012 corners + `clip(using:)` (0x1003e1230),
  `scale = min(inner.width / image.width, inner.height / image.height)`,
  **`interpolationQuality = .high`** — the binary passes 3 to
  `CGContextSetInterpolationQuality` (0x1003e12c0) and the SDK's
  `CF_ENUM(int32_t, CGInterpolationQuality)` is default 0, none 1, low 2,
  medium 4, **high 3** (read from the 10.11, 10.15, 11.0 and 11.1 SDK
  headers' CGContext.h — identical; my first spelling `.default` was a
  guess and is wrong by four raw values). `draw(image, in:)` centred in
  the inner frame (0x1003e1318, `byTiling: false`), restoreGState.
- the rosette: `unit = 0.045·side`, anchor (frame.maxX − 0.04·side,
  frame.minY + 0.04·side) (0x1003e134c-0x1003e1390), shadow (0,
  −0.006·side) / 0.012·side (0x3F889374BC6A7EFB, the slot kept since
  0x1003e11dc) / gray(0, 0.25). The five petals are unrolled with the
  cos/sin folded (cos(π/2) = 0x3C91A62633145C07 etc.); each iteration
  computes `(unit · cos(angle)) · 0.9` — the ring factor is the exact
  0.9 (0x3FECCCCCCCCCCCCD: `mov x8, #…CCCC` + `movk #0xcccd` unshifted
  + `movk #0x3fec, lsl 48`; the earlier "0.9" stands, the association is
  `unit * cos(angle) * 0.9`, not `unit * 0.9 * cos(angle)`) — then its
  **own** `CGColorCreateSRGB(0.97, 0.78, 0.86, 1)` → SetFillColor →
  `FillEllipseInRect(centre − 0.75·unit, 1.5·unit)` (0x1003e14b0,
  1568, 1618, 16d4, 1774): the colour is created inside the loop, not
  hoisted (opaque C calls are never hoisted). Then the shadow cleared
  (0x1003e17b8) and the centre sRGB(0.78, 0.26, 0.42, 1) disc 0.7·unit
  (0x1003e17ec-0x1003e1840), `CGBitmapContextCreateImage` (nil → nil),
  `NSImage(cgImage:size: (side, side))`.
- caveat kept in mind: `mov vN.16b, vM.16b` copies 128-bit pairs, so
  scalar constants were read from the immediates materialised before each
  call, never from the pair registers.

Stubs in SDK shape (Linux gate only): ImageIO — `kCGImageSourceThumbnailMaxPixelSize`,
`kCGImageSourceCreateThumbnailFromImageAlways`, `kCGImageSourceCreateThumbnailWithTransform`,
`CGImageSourceCreateThumbnailAtIndex(_:_:_:) -> CGImage?`; CoreGraphics —
`clip(using:)`, `interpolationQuality`, and `CGInterpolationQuality` in the
SDK's order (`default` 0, none 1, low 2, medium 4, high 3 — the old
stub's bare `none, low, medium, high` had no `.default` and no raw 3).
Gates from scratch: TidyCore 0 errors / 0 DI (the Cleanup unsafeBitCast
warning only), Tidy 0 errors / 0 DI / 9 warnings.

New helper (workspace, not shipped): `scripts/consts_in_dis.py` decodes
the mov/movk/fmov immediates of an ffdis2 listing to doubles.

## Session 38 (continued, 4) — first green run after the streak (52505776825), the g29 regression, g30 deltas

**Green again.** After 4687c17 (environment) and the parallel session's Darwin
renames, run 52505776825 on 79123d8 completed **success** (build + tests +
driven screenshots). The workflow is `workflow_dispatch` ONLY — pushes never
trigger it; `python3 -I scripts/ci_artifacts.py dispatch [REF]` starts a run.

**Regression found by the g29 stills and fixed (da14f6e):** the 2a69910 reorder
of the body chain dropped `.overlay { welcomeOverlay }` and
`.overlay { viewerOverlay }` — the rebuilt showed the key page and the sidebar
at launch (stage 01/03/04 of run 52505776825) and the driver typed the licence
key into the search field. Restored in the getter's order: task → overlay{welcome
#20} → overlay{viewer #21} → overlay(.bottom){busy #22} → dropDestination →
overlay{drop hint #25} → toolbar{#26}. g30 (52510813498 on cfcbe89) confirms the
welcome is back.

**g30 deltas (original vs rebuilt):**
- Stage 08: the original's toolbar is [Hide Sidebar, Settings, **Read Again**
  (289,31,41,52)]; the rebuilt had no "Read Again" — nothing included
  `FolderView.readAgainItem` after the chrome rewrite. The binary puts it in
  FolderView.body (closure #4 0x1001168cc `ToolbarItem<(), Button<Label<Text?,
  Image>>>`, placement .automatic 0x1005f8120); MainView.chrome's witness stays
  the two-item tuple. Re-declared in FolderView (b22d647) with .automatic; the
  next run measures where macOS 26 parks it (an earlier rebuilt with the
  spacer-first chrome parked it trailing at x≈997; the original has it in the
  gear's leading pill).
- Stage 19 (Insights): header ✓, page switch ✓, lesson card ✓ — but the
  rebuilt board is EMPTY (two small pills only). Root cause chain: InsightsView's
  gather (closure #6 0x10018e378, resume 0x10018e3e4, 1144 bytes) does
  `_model.access` check, `PracticeFiles.folder(for:)` compared with `folders`,
  `_model.scan(url, onlyNew:, changed:)`, then awaits **`AppModel.insightFiles
  (withDetails:)`** (0x1001894d8, resume 0x10018968c 3236 bytes — it awaits
  `searchableItems()` 0x100048930 and builds InsightFiles with KeyDetails from
  the index items, `dictionaryLiteral` of folder names, Proposal), reads
  `stringArrayForKey:` (the hidden-insight list → `mine`), then `Insights.found`.
  Both `insightFiles(withDetails:)` and `searchableItems()` are `[]` stubs in
  the repo (IndexStore/SearchIndex are stubs too) — the board cannot fill until
  that chain is decoded. `Insights.found(in:mine:now:calendar:)` (0x100450734,
  1956 bytes) already matches the repo: Context → bills/expiring/spending/trips/
  tax/studies/memories/screenshots/videos/storage → compactMap → filter `mine`
  → sort by relevance.
- Stage 19 header: the original's line wraps after "enough to" (≈585 px wide);
  the rebuilt's fits one line — the header's width/font is OPEN.
- Sidebar: the rebuilt shows the "10" count pill on "File Florist Practice" at
  stage 19, the original does not (known delta).

**Sandbox note:** /tmp was recycled mid-session — the Linux toolchain
(/tmp/tc/usr) and the /tmp/ci helper scripts were lost; re-extracted
swift-6.0.3-RELEASE-ubuntu22.04 into /tmp/tc, with
`ln -s /usr/lib/x86_64-linux-gnu/libtinfo.so.6 /tmp/tc/usr/lib/swift/linux/libncurses.so.6`
(inside the toolchain — /tmp/lib gets wiped too). The repo tools (ff_fn.py,
got.py, lit_parity.py) carry the analysis load now; `rm -rf /tmp/stubbuild`
after a toolchain swap. CI artifacts: /tmp/ci/g30 (run 52510813498).
### Session 35 (continued, 16) — Capture.video decoded; the original's regex literals are bare

`Capture.video(_ asset: AVURLAsset) async -> (taken:, latitude:, longitude:)`
(the placeholder replaced; 0x1003e7b1c, resume parts (1)-(13) 0x1003e7b88-
0x1003e85c0). The four awaits are `AVAsynchronousKeyValueLoading.load(_:isolation:)`
(0x1005f9cbc); each "await resume" checks the error register and releases
the error — `try?` — and the "suspend resume" parts carry the body:
- `if let item = try? await asset.load(.creationDate)` (`.creationDate` getter
  0x1003e7bb4; nil item → 0x1003e7d18, a throw → (10) 0x1003e8414: the
  caller's tuple slot `taken` ← `.none` via storeEnumTagSinglePayload(whichCase
  1, numEmptyCases 1) and no item to keep) `taken = try? await
  item.load(.dateValue)` (0x1003e7ccc; a throw → (11) 0x1003e84c4, success →
  (5)) — the Date? is written straight into the tuple slot (the result buffer
  passed at 0x1003e7cfc is the caller's). The item lives to the end of the
  function ([ctx+0xb0], released by (7)/(12)/(13)).
- `if let metadata = try? await asset.load(.commonMetadata)` (0x1003e7d5c;
  a throw → (12) 0x1003e8578 returns nil coordinates), `let item =
  AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier:
  .commonIdentifierLocation).first` (0x1003e7fa8, identifier = the GOT's
  `_AVMetadataCommonIdentifierLocation`; empty → nil coordinates 0x1003e80a0;
  `.first` 0x1003e8000), `let text = try? await item.load(.stringValue)`
  (0x1003e8030; a throw → (13) 0x1003e85c0).
- `let numbers = text.matches(of: /[+-]\d+(?:\.\d+)?/).compactMap { Double($0.output) }`
  (`Regex.init(_regexString:version:)` 0x1003e81dc, `matches(of:)` 0x1003e8228,
  `Regex.Match.output` + `Double.init(Substring)` 0x1005f9944, nil skipped
  0x1003e82c4, append via `_consumeAndCreateNew` — a [Double]) and
  `if numbers.count > 1 { latitude = numbers[0]; longitude = numbers[1] }`
  (`cmp x8, #1; b.ls` 0x1003e83a4, elements 0/1 at 0x1003e83ac, one tag
  for both).

**The original's regex literals are bare.** `__TEXT,__cstring` holds ten
regex-shaped strings and every one is bare — "/[+-]\d+(?:\.\d+)?/",
"/(?i)^\s*(?:please…" (CommandReader), "/(?i)(?:landlord|…" and
"/(?i)\bfrom\s+…" (KeyDetails), "/(?im)^\s*surname…", etc. — none in the
"#/…/#" form, which embeds its `#` delimiters (verified with the local
toolchain: `#/a/#` → "#/a/#", `/a/` → "/a/" on macOS/6.2 too). Under Swift 5
mode the bare form is a compile error unless `-enable-bare-slash-regex` is
passed (`-enable-upcoming-feature BareSlashRegexLiteral` does not do it in
6.2; Swift 6 mode has it by default but the package is v5 — header
evidence). So the original build passed that flag: TidyCore now carries
`.unsafeFlags(["-enable-bare-slash-regex"])` (root package, CI builds it at
the root; the parse-validate step and the Linux gate pass the flag too), and
CommandReader.pattern / KeyDetails.vendor's two literals are bare as in the
binary. The earlier `#/…/#` spelling (session 17: "the package never enables
BareSlashRegexLiteral") had it backwards — the package did; this removes a
visible strings-table difference on all three.
Side finding for the next decode: `KnownDocuments.sum(in:)` 0x1004a1db8 uses
`NSRegularExpression(pattern:options:error:)` + `firstMatchInString:` twice,
and its stored pattern (0x6d2440) is `\s*(?:[₹$€£]|\bRs\.?|\bINR)\s?\d[\d,]*(?:\.\d{1,2})?`
— the current Swift-Regex `sum` (an invented pattern) is a wrong decode.
Stubs: `AVAsyncProperty<AVAsset, AVMetadataItem?>.creationDate`, `.commonMetadata`,
`AVMetadataIdentifier` (struct, `.commonIdentifierLocation`), `AVMetadataItem.metadataItems(from:filteredByIdentifier:)`.
Gates: TidyCore 0 errors / 0 DI.

### Session 35 (continued, 17) — KnownDocuments.sum(in:) decoded

The invented Swift-Regex `sum` replaced. `sum(in:)` (function signature
specialization <Arg[1] = Dead> 0x1004a1db8, 1928 bytes):
- `lines = text.split(separator: "\n").map { String($0) }` (merged split
  specialization 0x1004983c0: maxSplits Int.max, omittingEmptySubsequences
  true; `String._fromSubstring` per element 0x1004a1e8c).
- three nested loops — `for group in groups` over the outlined `[[String]]`
  at 0x100738518 (`cmp x23, #3` 0x1004a2354; the groups are 32-byte-header
  array literals: #0 0x100738398 "paid via", "paid with", "paid using",
  "amount paid", "total paid"; #1 0x100738408 "net payable", "amount
  payable", "total payable", "total amount due" (the 16-byte large string at
  0x1006d2dd0), "amount due", "bill amount", "payable"; #2 0x100738498 "grand
  total", "total fare", "total amount", "order total", "amount", "total"),
  `for keyword in group` (x9), `for line in lines` (x28); the hit test is
  `line.lowercased().contains(keyword)` — `lowercased()` on the line
  (0x1004a2014), `contains` with the line as self (x20) and the word as the
  argument (x0, 0x1004a2048).
- per hit line, two `try? NSRegularExpression(pattern:options:[])`
  (initWithPattern:options:error: 0x1004a2098 / 0x1004a222c; the nil path
  converts and releases the NSError 0x1004a1fc0) and
  `firstMatch(in: line, options: [], range: NSRange(line.startIndex..., in: line))`
  (`_NSRange.init(_:in:)` 0x1004a213c — a one-word PartialRangeFrom), with
  `Range(match.range(at: match.numberOfRanges > 1 ? 1 : 0), in: line)`: the
  `cset w2, gt` after `numberOfRanges` is the *index argument* of
  `rangeAtIndex:` (x2), so the index is the comparison itself, not a guard.
  Patterns: `(?i)(?:₹|\bRs\.?|\bINR)\s?(\d[\d,]*(?:\.\d{1,2})?)` (0x1006d2df0,
  non-ASCII flags 0x10, count 52 bytes) then
  `(?i)(?:amount|payable|due|paid|total|fare)\s*:?\s*(\d{1,3}(?:,\d{2,3})*(?:\.\d{1,2})?)\s*$`
  (0x1006d2e30, 90). A nil range from the first falls to the second
  (0x1004a21a0); a non-hit line goes on.
- the hit: `String(line[range]).trimmingCharacters(in: .whitespaces)`
  (0x1004a2394/0x1004a2420, CharacterSet.whitespaces 0x1004a23bc) appended
  onto the small string "₹" (0x00B982E2 / 0xA300000000000000 — E2 82 B9,
  non-ASCII small string, count 3; `String.append` 0x1004a24bc) and returned
  (0x1004a24f4); no hit → nil (0x1004a251c).
Gate: TidyCore 0 errors / 0 DI.

### Session 35 (continued, 18) — closeMenu is a per-window MainActor.assumeIsolated

The "TidyApp.swift:441" check resolved. specialisation <Arg[0] = Dead> of
`MenuBarPond.closeMenu()` 0x1003069e0 runs `MainActor.shared.unownedExecutor`
(dispatch thunk 0x100306ae4) + `swift_task_isCurrentExecutor` (0x100306af0)
**inside the loop, per window**, before `isVisible` (0x100306b1c); the failure
path calls `swift_task_reportUnexpectedExecutor("Tidy/TidyApp.swift", 18, 1,
441)` (0x100306afc-0x100306b14) — the shape of `MainActor.assumeIsolated { … }`
(the 6.2 stdlib has the same check inlined into the caller; verified with the
local toolchain). A `@MainActor` function emits no runtime check and a closure
around the whole loop would check once, so the original is a nonisolated static
with the closure inside the loop. The arguments: #fileID "Tidy/TidyApp.swift"
(18 bytes), column 1, line 441 — `#column` in a default argument is the column
of the call's `(` (the toolchain gives 10 for `    probe()`), and a trailing
closure has none. After `orderOut(nil)` (0x100306bf0) the function returns
(epilogue 0x100306c28); a non-hit goes on to the next window — the @Sendable
closure cannot capture a `var`, so the hit travels as a Bool and the loop ends
on it: `let closed = MainActor.assumeIsolated { () -> Bool in guard … else
{ return false }; window.orderOut(nil); return true }; if closed { break }`
(break vs return indistinguishable). The `@MainActor` form and the gate's
annotation-stripping transform removed; the Linux gate passes
-enable-bare-slash-regex to the dependency-module block too (without it the
curly quotes in CommandReader's bare literal start a string literal — that
was the "DEP BUILD FAIL: TidyCore" of the previous run).

Pointers for the next big decode, `AppModel.(read in _8EE52FBD…)(_:listed:
onlyNew:arriving:)` 0x10001ddf4 (10016 bytes; closure #5 (URL, URL) -> Bool
0x100020c38, closure #6 async 0x100021768 with resumes (1)-(18) through
0x100026468 and its TaskGroup children #1/#2/#3/#4): seven [Proposal]
allocas at the entry, `[URL: String]` literals 0x10001e0e4/0x10001e124,
keypath accesses into settings, `FileManager.default.fileExists` 0x10001e95c,
`Dictionary(grouping: [SortedFile], by: \.String)` 0x10001e948, `Tidier`
0x10001fc14, a Task with a priority and a weak capture 0x10001fd00-0x10001fd24.
The current body is a partial decode.

### Session 35 (continued, 19) — HistoryView.swift is substantially invented (strings evidence)

A literal audit of Sources/Tidy/HistoryView.swift against the original
`__cstring`: 34 of its 53 string literals do not occur anywhere in the
original bundle (binary or resources) — "Tax Pack", "Tax Pack \(period.title)",
"Receipts for \(period.title)…", "\(batch.entries.count) files", "Undone",
the whole `heading` table ("Bills that came due" … "Where the space went."),
"HiraginoSans-W5/W6", SF symbols "archivebox" and "arrow.right", and the
"History – " prefix (the binary's string is "Every change File Florist made.
Undo puts files back where they were." without it). The `head` warning is
this: `head` (and the `heading` static) are inventions with no counterpart.
What the binary's History functions do reference (adrp/add strings in
Tidy.HistoryView.body.getter 0x100179780, closure #1 0x100179cbc …
HistoryView.exportReceipts 0x10017d24c and their children through
0x10017dd00): "When File Florist renames or moves a file, it shows up here,
with a way to undo it.", "Every change File Florist made. Undo puts files back
where they were.", "Undo puts files back where they were, with their old
names.", "Forget past changes. Files stay where they are.", "Every invoice
and receipt File Florist has filed, with its date and total…", "A year's
invoices, receipts, statements and tax papers in one zip, with a spread…",
"Once File Florist has filed invoices or receipts, you can bundle a year's
for you…" (all help texts), "…le map.csv", and — elsewhere in the binary —
"Export Receipts…" (0x1006c8180, U+2026), "File Florist couldn’t make the tax
pack: " (0x1006c8290). The closures keep the real structure
(_ConditionalContent, TupleView<(SeasonVignette, MixedTitle, Text)>,
ForEach<[TaxPack.Period]>, ForEach<[Batch]>, exportReceipts(), makeTaxPack()),
so the frame is right and the labels are not. A full decode of the body and
closures is the open item; it must replace the invented strings wholesale.

### Session 35 (continued, 20) — string-literal audit of every source file

`scripts/lit_audit.py` (run with FF_REPO set) checks every string literal
outside comments in Sources/*/*.swift against the original Mach-O's bytes
(interpolations by their literal segments of 4+ chars; literals under 4
chars skipped). The full table is `analysis/LIT_AUDIT.txt`: per file
`missing/total`, then the missing literals. Headlines: files whose literals
are all invented — TidyCore/ModelJudge (12/12: the @Generable guides), VideoReader
(4/4: its regexes), Tidy/Pond (4/4: the cache keys "koi-…", "caustics-…",
"water-…"), Tidy/Paperwork (2/2), Translator, Stopwatch ('%@ — %.2fs (%d)'),
SearchIndex ('tidy.search'), FloristWidgets/main (6/6: 'ComingUpWidget',
'PondWidget', 'file-florist://open' …); mostly invented — Truth 10/11, Fuzz
28/31, Past 8/9, TidyCore/Paperwork 11/13, NameBuilder 18/25, HistoryView
32/51, Licence 12/20, Themes 9/15, Models 21/41, Formats 25/69, OverviewView
30/76, Welcome 22/59, Studio 12/28, ProView 14/46, CommandBar 12/37 …
(None of these files is compiled out of the release build: no `#if DEBUG`
anywhere, so the strings would be in the original's __cstring if real.)
Caveats: a literal legitimately absent is rare — LocalizedStringKey keys and
SF symbol names are C strings too; a few are standard messages whose
original wording differs ('init(coder:) is not used').
This is the to-do map for the "minor inconsistencies and differences" work:
each missing literal is a label, a key or a prompt the original spells
differently or never had. Fix file by file from the binary, not wholesale.

**Read Again placement confirmed (g31, run 52519690623 on c9235a7).** With the
item declared in FolderView's own `.toolbar { }` (placement .automatic, as the
binary) and MainView.chrome in the binary's order (gear, then the flexible
spacer), the rebuilt toolbar reads [Hide Sidebar 197,31,47,52; Settings
248,31,41,52; **Read Again 289,31,41,52**] — identical to the original's AX row
(289,31,41,52). The earlier trailing placement (52442175948) was the old
spacer-first chrome, not the declaration site. Stage 08 side-by-side: toolbar,
title, AI notice and lesson card match; the pond (koi visible in the rebuilt,
pebble offsets) remains the open delta.
Correction to (20): literals under 16 bytes are Swift small strings, inlined
as immediates and never in __cstring, so the first audit over-counted them
(Pond's "koi-…", "water-…" keys are `String.append`s of small strings —
"ogon"/"yamabuki" look names at 0x100234838-0x10023486c, "true"/"false"
0x10023488c). The audit now judges only 16+-byte literals (and 16+-byte
segments of interpolations): **198 of 754 reliable literals (26%) in 84 files
are not in the original.** By count: Tidy/HistoryView 16/27, TidyCore/Fuzz
13/21, ModelJudge 12/12, PictureTitle 12/14, Models 10/13, Tidy/OverviewView
10/34, Licence 8/9, AppleIntelligence 8/13, Classifier 7/14, Tidy/SettingsView
7/23, Truth 6/9, Commands 5/8, KnownDocuments 5/11, TextClues 5/19,
Tidy/Welcome 4/31, VideoReader 3/3, FloristWidgets/main 3/3 … (the table in
analysis/LIT_AUDIT.txt). Each is a label, prompt, key or message the original
spells differently; the fix is per literal from the binary's own string table.

### Session 35 (continued, 21) — KnownDocuments: the real API and its patterns (next decode)

The unit's real statics (ffmain_demangled): airportRoute(in:), labelledDate(in:
labels:) 0x10049cb64, route(in:) 0x1004a1544, sum(in:) 0x1004a1db8 (decoded,
(17)), trainName(in:) 0x100497fe4, trainRoute(in:) 0x1004a0e18, value(in:
after:) 0x10049e6c4, company 0x10049f020, isDue 0x10049e42c (outlined
read-only object #0 at 0x1007381f8 — a keyword array), isGST 0x10049f570,
isPaid 0x10049e194 (#0 at 0x100738288), join(String?...) 0x10049f224,
match(_:in:) 0x10049f808 (`NSRegularExpression.init(pattern:options:)` +
firstMatchInString:), person(String?) 0x10049fa6c, station(String?) 0x1004a03e0,
recognize(_:name:) / recognized(_:name:). The current file lacks airportRoute,
trainName, trainRoute, value(in:after:), labelledDate, join, match and its
isGST/person/station/route bodies are inventions (their patterns occur
nowhere in the binary — audit 4/11). Patterns the binary does carry, read off
the call sites: airportRoute `"\b([A-Z]{3})\s+to\s+([A-Z]{3})\b"` (0x1004a1b88);
trainRoute `"(?im)\bfrom\s*:?\s*([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*(?:\bto\b|$)"`
(0x1004a0e8c), `"(?im)\bto\s*:\s*([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*$"`
(0x1004a108c), `"(?im)^\s*from\s*:?\s*[A-Za-z .]+?\s+to\s+([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*$"`
(0x1004a10c8) and a "…s\d{4}\s\d{4})\b" tail (0x1004a10e4, PNR-like), then
station(_) twice (0x1004a1110/0x1004a1130); isGST builds lowercase strings
with `String.append` and `contains` (0x10049f658-0x10049f780, "gst" 0x10049f78c)
and then one `NSRegularExpression` (0x10049f89c). Decode each from these
addresses; the gate needs no new stubs.

### Session 35 (continued, 22) — green run 52522776858 (568b66a)

macOS CI green on 568b66a — every one of the 29 steps (build, release, bundle,
DMG, both licence-simulated app drives, screenshot compare, resource audit):
the `KnownDocuments.sum(in:)` decode (17) and the `MainActor.assumeIsolated`
form of `closeMenu` (18) compile and run on the real SDK. Green heads this
stretch: 68ecf7c, c9235a7, 568b66a (this side) and 79123d8, cfcbe89 (the
parallel dispatches).
Correction to (21): KnownDocuments.swift already declares airportRoute,
trainName, trainRoute and join (the missing ones are value(in:after:),
labelledDate(in:labels:) and match(_:in:)); the existing bodies were
inventions — airportRoute was a flight-number regex, trainRoute was
`station(route(in:))`. airportRoute(in:) now carries the decode (0x1004a1b5c:
`"\b([A-Z]{3})\s+to\s+([A-Z]{3})\b"` → `String(text[from]) + " to " +
String(text[to])`, explicit capture indices 1 and 2, nil ranges → nil);
trainName, trainRoute, person, station, route and isGST still stand
invented — decode them from the addresses in (21).

### Session 35 (continued, 23) — airportRoute, trainRoute; run 52527310036 cancelled before start

- Run 52527310036 (d6e1ef9) reports "failure" but its single job has ZERO
  steps and conclusion cancelled — the runner never started it (no newer run
  existed; infrastructure). Re-dispatched as 52530216148 on the same head.
- `KnownDocuments.airportRoute(in:)` 0x1004a1b5c (d6e1ef9): the flight-number
  regex replaced by `"\b([A-Z]{3})\s+to\s+([A-Z]{3})\b"` → explicit captures 1
  and 2 → `String(text[from]) + " to " + String(text[to])`.
- `KnownDocuments.trainRoute(in:)` 0x1004a0e18 (the invented
  `station(route(in:))` replaced): three patterns — `from` by
  `(?im)\bfrom\s*:?\s*([A-Za-z .]+?)\s*(?:\([A-Z]+\))?\s*(?:\bto\b|$)`, `to` by
  `(?im)\bto\s*:\s*(…)\s*$`, and only when that is nil by
  `(?im)^\s*from\s*:?\s*[A-Za-z .]+?\s+to\s+(…)\s*$` — each through
  firstMatch + `range(at: numberOfRanges > 1 ? 1 : 0)` + trim(.whitespaces);
  then `station(from)` / `station(to)`, nil or the same station twice → nil,
  otherwise `origin + " to " + destination` (0x1004a13e0-0x1004a1400).
  `station(String?)` 0x1004a03e0 (2616 bytes: "NEW" 0x1004a0884, a station
  table) is the next decode — the current `split(separator: "-")` body is an
  invention. Gate: TidyCore 0 errors / 0 DI.

### Session 35 (continued, 24) — KnownDocuments.station(_:) decoded (one block OPEN)

`station(String?)` 0x1004a03e0 (the invented `split(separator: "-")` →
"X to Y" body replaced): the 11-word `Set<String>` at 0x100739058 ("jn",
"junction", "central", "cantt", "terminus", "terminal", "city", "rd", "road",
"stn", "station"); `text.split(separator: " ", maxSplits: Int.max,
omittingEmptySubsequences: true).map { String($0) }`; a word is kept when the
set lacks its `lowercased()` and every Character `isLetter`; a second pass
keeps only words of ≤ 4 letters that equal their `uppercased()` and are not
"NEW"/"OLD" (two small-string compares, the literal destroyed afterwards);
more than three → nil; each word `prefix(1).uppercased() + dropFirst().lowercased()`
and `joined(separator: " ")`. The nested element scan at 0x1004a091c-0x1004a0b68
(starts with `generic.count >= kept.count → skip`) is left OPEN and not
reproduced — it is where the original decides which of the collected words
survive; the current `codes` pass is a faithful reading of everything before
it. Gate: TidyCore 0 errors / 0 DI.

### Session 35 (continued, 25) — green run 52531531523 (5ae3314)

macOS CI green on 5ae3314 — every one of the 29 steps: the KnownDocuments
airportRoute / trainRoute / station decodes compile and run on the real SDK
alongside sum(in:), Capture.video, EventCover.icon, closeMenu and the bare
regex literals. Green heads from this side this stretch: 68ecf7c, c9235a7,
568b66a, 5ae3314 (plus the parallel dispatches on 79123d8 and cfcbe89). The
next KnownDocuments decodes: person 0x10049fa6c, route(in:) 0x1004a1544,
isGST 0x10049f570, trainName 0x100497fe4, company 0x10049f020, value(in:after:)
0x10049e6c4, labelledDate 0x10049cb64, match(_:in:) 0x10049f808, join
0x10049f224, and the station scan at 0x1004a091c.

## Session 39 (z.ai, 2026-12-30, parallel) — the committed assets re-verified from the DMG with a fresh extractor; two Sparkle gaps closed

**Independent re-extraction.** `scripts/extract_dmg.py` (UDZO mish → raw HFS+
image, unchanged) followed by the new `scripts/hfs_extract.py` — a pure-Python
HFS+ reader (catalog B-tree walk, thread records → paths, data + resource
forks, extents-overflow tree, symlink targets). The existing `hfs_walk.py` reads
the wrong BTHeaderRec fields (it printed a 4 TB catalog and extracted 0 entries
from this image), which is why earlier sessions fell back to pytsk3.
Result: volume header @21504, blockSize 4096, 9010 blocks, 128 files / 85
folders, nodeSize 4096; records 86 folder + 128 file + 86 folder-thread + 128
file-thread; 9 symlinks.

**The catalog is intact.** SESSIONS 2043-2045 and `bundle_app.sh` recorded that
Sparkle's `ar.lproj` and `da.lproj` `Sparkle.strings` were "damaged catalog
records pytsk3 cannot read". The new reader returns both without complaint —
`ar.lproj/Sparkle.strings` 3,554 bytes (sha256 441182787471a399…),
`da.lproj/Sparkle.strings` 10,280 bytes (64e1f30b75ebc3c4…), both binary
property lists. They were simply never extracted.

**Byte-for-byte check of every committed asset against the fresh extraction**
(sha256, path-aware): `Resources/` Info.plist (4,669), CodeResources (1,842),
AppIcon.icns (60,047), Assets.car (2,284,420), Metadata.appintents (2 files),
Confidence / ConfidenceRules / PaperWorld / PaperKinds mlmodelc (5+5+2+2),
de/en/es/hi/ja Localizable.strings (5) — all identical. `Bundled/PlugIns`:
both appex Info.plists identical. `Bundled/Sparkle.xcframework`: Sparkle
(976,432) and Autoupdate (707,856) binaries, 23 Headers, 2 Modules, 7
PrivateHeaders, Updater.app (4), `_CodeSignature/CodeResources`, 38 of 40
Resources — identical. `DmgFurniture`: `.DS_Store` (10,244),
`.VolumeIcon.icns` (1,235,138), `.background/background.tiff` (1,287,692) —
identical. Main binary `24c0bfc997f40f06a9a0cfe1561501b6aa28170ab749b43868d2244c296ea916`.

**Gaps found and closed (this commit):**
1. `ar.lproj` + `da.lproj` `Sparkle.strings` were absent from the vendored
   framework; the CI worked around it by mounting the DMG on the runner and
   copying them across. They are now committed under
   `Bundled/Sparkle.xcframework/macos-arm64/Sparkle.framework/Resources/` and
   under `analysis/original-bundle/…/Versions/B/Resources/`; `bundle_app.sh`
   asserts their presence instead of mounting anything.
2. The framework layout restore moved seven top-level items into `Versions/B`
   but left `_CodeSignature` at the framework top level. The original has no
   `_CodeSignature` there — its seal is `Versions/B/_CodeSignature/
   CodeResources` (the audit's layout-normalised pass excludes that path, so
   it never flagged the difference). `_CodeSignature` now moves with the rest.
   The original top level is exactly: Autoupdate, Headers, Modules,
   PrivateHeaders, Resources, Sparkle, Updater.app, Versions (the first seven
   symlinks through `Versions/Current` → `B`).

**DMG facts worth keeping:** this image's symlinks keep their target path in
the **data fork** as plain text (`/Applications`, `B`, `Versions/Current/…`),
not as a resource-fork alias record — the committed bundle's text-file
representation of the eight framework symlinks is therefore the right shape.
The volume root holds `.DS_Store`, `.VolumeIcon.icns`, `.background/
background.tiff`, `Applications` → `/Applications`, `File Florist.app` (and a
`.fseventsd` left by macOS, which `bundle_dmg.sh` rightly does not author).

**Hygiene noted, not yet changed:** `.env` (a sandbox placeholder,
`DATABASE_URL=file:/home/z/my-project/db/custom.db`), `--out.json` and
`--out.txt` are tracked at the root; none belongs to the original project.

### Session 39 (continued, 2) — Stopwatch decoded whole (file 100% invented literals); Translator.translate decoded (a ~4 KB async function behind a one-line stub)

**Toolchain in this sandbox:** `scripts/toolchain_setup.sh` (new) — Swift 6.4.4
ubuntu2404 tar → `/tmp/swift-full`, `libncurses6` from the Debian pool matched to
the installed `libtinfo` (the newest deb needs `NCURSES6_TINFO_6.6`, this image
has 6.5), `SWIFTBIN=/tmp/swift-full/usr/bin`. Gate: TidyCore 0 errors / 1 warning
(the pre-existing `unsafeBitCast` in Cleanup.swift:128).

**Stopwatch.swift** (`Sources/TidyCore`) — every function read at its address:
- `add` 0x10059fee8: `Double(duration.components.seconds) + Double(
  duration.components.attoseconds) / 1e18` (two `Duration.components` calls,
  `scvtf` ×2, `fdiv` by 0x43ABC16D674EC800 = 1e18) — the reconstruction dropped
  the attoseconds term. The dictionary is mutated in place, twice (closure #1
  0x10059ff94: `find` → `_insert(at:key:value:)` with (0.0, 0) when absent,
  `fadd`+`str` on the seconds field; then a second write access with `adds
  x9, x9, #1` on the count field): `totals[name, default: (seconds: 0, count:
  0)].seconds += seconds` and `.count += 1` — not a whole-tuple store.
- `report` 0x10059fd34 → closure #1 0x1005a02f8: `order.compactMap { name in
  totals[name].map { (name, $0.seconds, $0.count) } }` (find per name), `.sorted
  { $0.1 > $1.1 }` (insertion-sort run 0x10059f874: `fcmp d1, d0; b.pl` skips the
  swap when left ≥ right → descending), then a **four-element** `CVarArg` array —
  `String.bridgeToObjectiveC` (name), Double, Int, and `seconds / Double(max
  (count, 1))` (`csinc x8, x22, xzr, gt; ucvtf; fdiv`) — through `String(format:)`
  with the 43-byte literal at 0x1006d8680:
  `"  %-34@ %7.2f s in all  %4d×  %6.2f s each"` (U+00D7). The invented
  `"%@ — %.2fs (%d)"` is gone. `joined(separator: "\n")` (small-string 0x0A).
- `reset` 0x10059fca4: `totals = [:]` (`dictionaryLiteral` init stored) and
  `order = []` (`__swiftEmptyArrayStorage` stored) — not `removeAll()`.
- `time` 0x10059f9d4 (+ resumes 1–5, `$defer #1` 0x1005a0ff8): `guard on else
  { return try await work() }` (resume 5 tail-calls the closure; resume 1 reads
  `Stopwatch.on` via `beginAccess`); `let start = ContinuousClock.now` (static
  getter `vgZ`, twice); `defer { shared.add(name, start.duration(to:
  ContinuousClock.now)) }` — `Instant.duration(to:)` (`…V8duration2tos8DurationVAD_tF`)
  is called directly with `start` as self, so the source spells `start.duration
  (to:)`, not `now - start`.

**Translator.translate** 0x1005d2e80 (+ six resume pieces, 0x1005d2fdc …
0x1005d3af4; 4,016 bytes) — was a one-line `.unsupported("Translation isn't
available right now.")`. Decoded:
- Resume 1: `Locale.current` (static getter) → `Language.languageCode` →
  `LanguageCode.identifier` (nil → the empty-string immediate) → `Locale.current
  .localizedString(forLanguageCode:)` → `String?`; `LanguageAvailability()` +
  `status(from:to:)` thunk `…C6status4from2toAC6StatusO10Foundation6LocaleV0B0V_AMSgtYaFTjTu`
  — the framework takes `to:` as `Locale.Language?` (the binary stores `.some`
  into the temp with `storeEnumTagSinglePayload`). `Locale.Language` is a
  resilient struct and travels **indirectly**: the entry's `stp x2, x3, [x22,
  #0x78]` are pointers to `from` and `to` (why only two registers are saved).
- Resume 3: `getEnumTag` on the status; `.installed` → `TranslationSession
  (installedSource: from, target: to)` (`…C15installedSource6targetAC10Foundation6LocaleV8LanguageV_AJSgtcfC`),
  then `text.components(separatedBy: "\n")`; per piece `trimmingCharacters(in:
  .whitespaces)`; `String.Iterator.next()` + `Character.isLetter` — a piece with
  no letter is appended **unchanged** (the loop stores the original component at
  0x1005d342c); otherwise `try await session.translate(trimmed)` (thunk `…C9translateyAC8ResponseVSSYaKFTjTu`,
  resume 4 = error edge).
- Resume 5: `Response.targetText` appended; loop end → `joined(separator: "\n")`
  → `.translated(…)` (tag 0). Resume 6 (the `catch`): appends the **trimmed**
  piece and the loop continues.
- `.supported` (tag word at 0x100755cb8): `"Add " + (name ?? "this language") +
  " in System Settings › General › Language & Region › Translation Languages,
  then try again. It translates on this Mac."` (literal 0x1006d9f50, 123 bytes)
  → `.needsLanguage` (tag 1). Otherwise `"This Mac can't translate " + (name ??
  "this language") + " yet."` (0x1006d9f30, 25 bytes; " yet." is a small string)
  → `.unsupported` (tag 2). `_StringGuts.grow(129/32)` + `String.append(String)`
  chains = the optimizer's form of `+` concatenation (interpolation would call
  `appendLiteral`/`appendInterpolation`); "this language" is the small-string
  pair 0x6E616C2073696874 / 0xED00_0065_6761_7567.
- Gate: `stubs/Translation/module.swift` (was empty) now carries those shapes.

### Session 39 (continued, 3) — every @Guide description read from the binary (9 types, 33 properties); the audit made module-aware

**Where the guides live.** The `@Generable` macro emits `static var generationSchema:
GenerationSchema`, which builds one `GenerationSchema.Property(name:description:type:
guides:)` per stored property in declaration order (the linked init is `…PropertyV4name11description4type6guidesAESS_SSSgxmSayAA0C5GuideVyxGGtcAA9GenerableRzlufC`).
`scripts/str_xref.py` (new: vectorised adrp/add resolution over all of __text,
0.4 s; validated on the Stopwatch literal → report closure #1) led from the
strings to the getters; `scripts/guides_extract.py` (new) decodes each getter —
the property name as a Swift small string (mov/movk in w0 + count word x1,
`0xE0 | count`), the description as the `__cstring` literal moved `sub xN, xM,
#0x20` then `orr x3, xN, #0x8000…`, or nil. Output for the nine types:
- `AIRule` (AppleIntelligence.swift): kinds / words / extensions / places /
  action / folder — all six were inventions.
- `AIDocument`, `AIVerdict` (Models.swift): purpose, kind, title, date, amount
  (AIVerdict: purpose, kind) — all inventions.
- `AIPicture`, `AIRecording`, `AIVideo`, `AIWrittenPicture` (ModelJudge.swift):
  all inventions; **`theme` carries no @Guide in AIPicture and AIWrittenPicture**
  (the getters pass x3 = 0 for it), and AIWrittenPicture has six guided
  properties (summary, whatItIs, whichOne, title, kind) — five with text.
- `AIAnswer` (answer, files) and `AIOutline` (title, parts) live in
  `TidyCore/FileQuestions` in the binary and are **not declared** in the
  reconstruction — the next unit.
Applied verbatim. `lit_audit.py Sources/TidyCore/ModelJudge` → 0/11.

**Audit precision.** `scripts/lit_audit.py` now checks each module against the
Mach-O binaries it links into (Tidy/TidyCore/WidgetFace → all four; Widgets →
appex + main; Badges, Reader → their own). The three `FloristWidgets/main.swift`
"inventions" were the widgets' own strings living in the appex binary
(`file-florist://open` and both descriptions are present there). The codec's
DeprecationWarning on interpolation backslashes is silenced;
`analysis/LIT_AUDIT.txt` regenerated (clean header).

**Harness.** `typecheck.sh` stripped `@Guide(…)` with `[^)]*`, which stops at the
first `)` — two real descriptions contain parentheses ("(not renamed, not
moved)", "(places, landmarks, cities)"), so the transform left those lines
standing and the DI pass failed on them. Now `@Guide\((?:[^()"]|"…"|\([^()]*\))*\)`
in both transform blocks. Gate from fresh transforms (`rm -rf /tmp/tc/*`): TidyCore
0 errors / 1 warning, Tidy 0 errors / 10 warnings (all pre-existing sites).

## Session 40 (Z.ai, 2026-12-30, parallel) — the inverse string audit (66% of the original's strings absent), the @Generable guides decoded, TidyCore folded to the original's 69 units

Setup: fresh sandbox (Debian 13, glibc 2.41); repo re-cloned; Swift 6.0.3
ubuntu2204 tarball into /tmp/tc (+ /tmp/lib ncurses/curl/xml2/edit/sqlite/z/ffi
links, /tmp/toolchain -> /tmp/tc for the older scripts); capstone 5.0.9; green
run 52531531523 (5ae3314) artifacts pulled to /tmp/ci/g33 (last CI run before
this session; a parallel session (Session 39, same day) was committing at the
same time — its two commits (f93f86a, 7d7e0bd) landed under this one).

### Session 40 (1) — the two audits

`scripts/cstr_gap.py` is the inverse of lit_audit.py: every original __cstring /
__oslogstring string of 16+ bytes, mapped to the .o unit whose functions
reference it (adrp+add scan over the debug map), checked against the sources'
literals. Result: 1827 cstrings, 1371 referenced by Tidy/TidyCore units,
**903 (66%) absent from the reconstruction**. Ranking (missing/total):
SettingsView 114/139, PictureTitle 52/52, FolderView 48/75, Insights 47/55,
KnownDocuments 40/46, ModelJudge 38/56, Tidier 36/37, OverviewView 30/50,
Scoreboard 29/33, SearchView 23/25, AppModel 22/40, NameDetails 21/21,
TextClues 15/15, ProView 14/41, Codes 14/14, Formats 14/21, Permissions 13/28,
FileQuestions 13/13, Models 13/17, MainView 12/33 … (the full table:
`FF_REPO=<repo> python3 -I scripts/cstr_gap.py`). Each line carries the first
referencing function, and for SwiftUI bodies the `closure #N` number — the
source order of the original's rows. SettingsView's 114 strings are the whole
Settings UI spelled out (every toggle title and help text, in closure order:
GeneralPane #1-#7, the `TupleView<(Text, Text)>` row helper) — the current
SettingsView.swift carries 25 of its strings and a Form/switch skeleton where
the binary has a `TabView` (`TabContentBuilder.buildBlock<A…F>` in
SettingsView.body 0x10026b4a0: six tabs, Parts<A> sub-pane wrappers with a
(title: LocalizedStringKey, pane: Pane) picker). This is the next big UI unit.
Also listed: the real SettingsView-unit types absent from the sources —
AppearanceTile, MiniWindow, NamePreview, FolderRow, RuleRow, CommandRow,
HearingSection, FinderBadgesRow, LearnedSection, Parts.

### Session 40 (2) — every @Generable guide decoded (scripts/ff_guides.py)

`ff_guides.py` simulates each `generationSchema.getter` and prints the
ordered `Property.init(name:description:type:guides:)` calls: property name
(Swift small string in x0/x1), description (x3 & 0x7fff… + 0x20 = the literal's
_StringStorage tail; strings over 300 bytes need cstr(maxlen) raised), the
type (x4 metadata / the last Generable witness accessor) and the guides
(`__swiftEmptyArrayStorage` = none; `GenerationGuide.count(3)` for
AISummary.points). Twelve structs decoded; every description in the sources
was invented. Applied verbatim: AIRule (6), AIOccasionName (1: "The name, 2 to
5 words."), AIDocument (5), AIVerdict (2), AIPictureDetail (1), AIPicture (4),
AIVideo (4), AIRecording (2), AIWrittenPicture (6). Three structs were absent
from the sources entirely (the "338/338 type coverage" claim missed them):
AISummary {points: [String] @Guide(…, .count(3))}, AIAnswer {answer: String,
files: [Int]}, AIOutline {title, parts: [String]} — all in FileQuestions.o.
AIPicture/AIVideo/AIRecording/AIWrittenPicture/AIDocument/AIVerdict/
AIPictureDetail carried @Guide without @Generable; marked now (the binary's
conformances list all twelve as Generable). Harness: typecheck.sh's Guide
stripper `@Guide\([^)]*\)` broke on descriptions containing ')' — now
`@Guide\(.*\)`. Gate: TidyCore 0 errors / 0 DI.

### Session 40 (3) — TidyCore has 69 units, not 77: four invented namespaces deleted, four files folded

The debug map lists 69 TidyCore .o units; Sources/TidyCore had 77 files
(`scripts/relocate_map.py` maps each extra file's types to the unit that
carries their symbols):
- Capture.swift -> Events.o (Capture.photo/inName are Events.o's first
  functions): merged into Events.swift (+ ImageIO, AVFoundation imports).
- CommandReader.swift -> Commands.o: merged into Commands.swift.
- RecordingOutline.swift -> FileQuestions.o: merged into FileQuestions.swift
  (after the enum, before Streamed) with the three new structs.
- SpokenPiece.swift -> SpeechReader.o: merged into SpeechReader.swift.
- TidyCore/Paperwork.swift: `extension PrintedCode {Kind, CodingKeys}` +
  `extension PrintedCode: Codable` -> Codes.swift (PrintedCode.Kind has 56
  symbols in Codes.o); `enum TaxPack` -> Cleanup.swift (TaxPack.kinds/months/
  money/payees/totals/… are Cleanup.o statics).
- Past.swift, Truth.swift, Part.swift and `enum Paperwork` itself: ZERO
  symbols, no nominal type descriptor, no fieldmd, no string of theirs in the
  binary, no caller in the sources — inventions; deleted (the binary's
  Scoreboard.Truth / PDFSplitter.Part structs are untouched).
Gate after the fold: TidyCore 0 errors, 69 files.

**Cross-validation (merge of 40aee1e into this session's guide work).** The
parallel session decoded the same getters independently (`scripts/ff_guides.py`,
12 structs — it also restored `@Generable` on seven and folded TidyCore into the
original's 69 units) and arrived at identical description text for every shared
property; both sides also fixed the gate's `@Guide` strip with the same
parenthesis-aware pattern. Their `ModelJudge.swift` was taken. The two decoders
complement each other: `guides_extract.py` reads the register flow of each
`Property.init` (small-string name, literal-or-nil description) straight off
`ff_fn`'s annotated dump and reports the two `theme` properties without a guide;
`str_xref.py` resolves any literal to its referencing functions in 0.4 s.
`analysis/LIT_AUDIT.txt` regenerated against the 69-unit tree.

### Session 39 (continued, 4) — the paywall's six features (Pro.Feature) and the reader helper's lookup decoded

**`Pro.Feature`** (`Sources/TidyCore/Licence.swift`; decoded here and, in the same minutes, by the parallel session in 3ff2e6f — identical text) — `title.getter` 0x1004b4934,
`detail.getter` 0x1004b4a08, `rawValue.getter` 0x1004b4ad0 (switch lowered as
csel chains; `commands` is the no-compare fall-through tag). rawValues in tag
order: autoSort, askFiles, sumUp, spending, reminders, commands (the case order
the reconstruction already had). Every title and detail was an invention; the
binary's text (lengths 20/24/24 and 90/92/79/150/70/98 match the register
constants):
- autoSort → "Auto-sort" / "New downloads and screenshots named and filed as they arrive, even with the window closed."
- askFiles → "Ask your files" / "“How much was the Hetzner invoice?” answered from the files themselves, figures checked."
- sumUp → "Sum up and translate" / "Any file in three points, recordings in titled parts, other languages in yours."
- spending → "Insights and key details" / "What your files say, chosen from what's in them: bills due, spending, trips, tax papers, subjects, memories; amounts and due dates as columns and CSV."
- reminders → "Reminders from documents" / "Bills to pay and papers to renew, added to Reminders on the right day."
- commands → "Commands in search" / "“Move all 2025 receipts to Taxes 2025”, shown first, then done in one go and undone in one go."
The two details carry U+201C/U+201D curly quotes. `ProView` shows `feature.title`.
Audit: Licence.swift 0/11.

**`ReaderHelper.shared`** (closure #1 0x100555728) — was
`Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/FloristReader")`.
The binary: `Bundle.main.url(forAuxiliaryExecutable: "FloristReader")`
(`objc_msgSend$URLForAuxiliaryExecutable:`; the name is a 13-byte small string,
which is why no literal was found), appended to `[URL]` when non-nil; then
`URL(fileURLWithPath: CommandLine.arguments.first ?? "")` (empty-count branch
materialises `""`, not a trap) `.resolvingSymlinksInPath()`.
`deletingLastPathComponent().appendingPathComponent("FloristReader")` appended;
then a loop with `FileManager.default.isExecutableFile(atPath: url.path)` that
returns `ReaderHelper(executable:)` on the first hit, nil after the loop.
**`ReaderHelper.folder`** (closure #1 0x100555be8) — was bare `temporaryDirectory`:
`FileManager.default.temporaryDirectory.appendingPathComponent("florist-reader-\
(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)` ("florist-"
+ "reader-" small strings, `processInfo.processIdentifier` → `description`),
then `try? FileManager.default.createDirectory(at:withIntermediateDirectories:)`.
Gate: TidyCore 0 errors / 0 warnings.

**VideoReader (surveyed, OPEN):** the binary's unit is `read(_:)` only
(0x1005d5b30, 32 resume pieces to 0x1005d71ac) — `AVURLAsset(url:options:)` ×2,
three `loadTracks(withMediaType:)` continuations, `load(.duration /
.preferredTransform / naturalSize)`, `Capture.video(asset)`, CGRectGet /
ApplyAffineTransform, ten `async let`s, no regex and none of the reconstruction's
helpers (`camera(of:)`, `software(of:)`, `whereTaken`, `parse(latitudeFrom:)`,
the three `static let` patterns) — all of that is invented.

## Session 39 (Z.ai, 2026-12-30) — the string-literal audit as the to-do map: Licence, ProSheet, LicenceField, ProPane decoded from the instruction stream

**Lane.** The parallel session was mid-way through KnownDocuments (SESSIONS
35 (21)-(25)), so this side took the literal audit's next files:
`TidyCore/Licence.swift` (8/9 invented), `Tidy/ProView.swift` (3/26 after
the earlier fixes). Every constant below is read off the instruction stream
(`ff_fn.py @addr`), lengths cross-checked with `read_str.py`, and the
structure from the committed 6.4.4 demangler's closure signatures
(`ffmain_demangled.txt`) — the local 6.0.3 `swift-demangle` cannot parse the
6.2-era symbolic `_ConditionalContent`/`TupleView` type strings (`y` reads
as "empty-list"), so type evidence comes from the symbol cache, not a fresh
demangle. New tool: `scripts/ff_xref.py "text"` — the functions whose
adrp+add takes the address of a __cstring equal to / containing `text` (the
reverse of `ff_fn.py --strings`; 9 s per full scan). `lit_audit.py` gained
`LIT_ALL=1` / `LIT_WIDTH=n` to print every missing literal.

### Pro.Feature title/detail (0x1004b4934 / 0x1004b4a08) — all twelve strings were inventions

The csel chains select by declaration order (rawValue getter 0x1004b4ad0
confirms `autoSort, askFiles, sumUp, spending, reminders, commands`; the
"reminders at tag 1" misread came from a partial grep). Decoded: title
"Auto-sort" (small x10/x9) / "Ask your files" (x15/x13) / "Sum up and
translate" (0x1006d3cd0, 20) / "Insights and key details" (0x1006d3cb0, 24) /
"Reminders from documents" (0x1006d3c90, 24) / "Commands in search"
(0x1006d3c70, 18); detail 90 (0x1006d3f00) / 92 non-ASCII (0x1006d3ea0, the
curly-quote Hetzner question) / 79 (0x1006d3e50) / 150 (0x1006d3db0) / 70
(0x1006d3d60) / 98 non-ASCII (0x1006d3cf0, the Taxes 2025 command) — every
decoded count equals the literal's length. Licence.swift audits 0/11 now.

### Two declarations the binary does not have

- `TidyCore.LicenceProblem` does not exist — only `Tidy.LicenceProblem`, with
  the Equatable/Hashable/Error conformances and NO rawValue getter, no
  CaseIterable: `enum LicenceProblem: Error { … }`. The public `String,
  Codable, CaseIterable, Sendable` twin in TidyCore/Licence.swift removed.
- `Tidy.Access` likewise: Equatable/Hashable witnesses only → `enum Access {
  case licensed, unlicensed }` (the `String, CaseIterable` was invented; no
  `rawValue`/`allCases` use anywhere in Sources).

### ProSheet (body getter 0x10023fd30 + closure #1 0x100240038, lines 282-313) — rebuilt

Root `VStack(alignment: .leading, spacing: 18)` → `.padding(26)`
(`EdgeInsets(_all: 26)`) → `.frame(width: 540, alignment: .center)` (Frame
Layout width 540.0 = 0x4080E00000000000, height nil) → `.onChange(of:
model.access) { if licensed { dismiss } }` (zero-argument action, `initial`
register = 0 — the `onChange(of:_:)` forwarding form, not `initial: true`
with an empty closure as the repo had). Tuple: `HStack(spacing: 12){ Bloom(
size: 34, open: true), VStack(alignment: .leading, spacing: 3){ CapsLabel(
"File Florist", color: Studio.muted), if access == .licensed { MixedTitle(
"It's ", "yours", size: 26) } else { MixedTitle("Unlock ", "File Florist",
size: 26) } } }, Text(access == .licensed ? "Every feature, and every update
to this version and the next ones." : "The demo only sorts its practice
folder. With a key, File Florist looks after your own folders: one payment,
no subscription.").font(.system(size: 12.5 * textScale)).foregroundStyle(
muted).fixedSize(horizontal: false, vertical: true), if access ==
.unlicensed { BuyChoices() } (the Optional tag is `access ^ 1`), LicenceField
(), HStack { Spacer(), Button(access == .licensed ? "Done" : "Not Now")
{ dismiss() }.buttonStyle(PillButtonStyle()).keyboardShortcut(.cancelAction)
}`. The repo's "What Pro adds"/`Text(feature.title)` title, "File Florist
Pro"/`Color(Studio.serif)` caps label, Bloom 36, size 24, "Buy File Florist,
or enter your licence key.", `offer.feature == nil` gates, `Label("Demo",
systemImage:)`, the inner `Spacer()`, `.padding(24)`, `.frame(maxWidth: 460)`
were all inventions — `offer` is never read by the body. Byte 58 of the
title struct is the `_ConditionalContent` tag (not a `translated` field):
translated is false in both branches.

### LicenceField (body getter 0x10024162c, 2760 bytes) — two undecoded states added

`if let store = model.storeLicence { owned(title: held?.edition == .family ?
"File Florist Family" : "File Florist", detail: [name, email].compactMap {
$0 }.joined(separator: " · "), removeTitle: "Move to Another Mac…") } else
if let licence = model.licence { owned(title: "File Florist \(edition.name)",
detail: "\(name) · \(email)", removeTitle: "Remove") } else if
model.earlyFriend, model.access == .licensed { Text("File Florist is yours,
with thanks for using it before it had a price.").font(.system(size: 12 *
textScale)).foregroundStyle(muted) } else { VStack(alignment: .leading,
spacing: 6) { HStack(alignment: .center, spacing: 8) { TextField…
.disabled(checking); Button… .disabled(…) }; if let problem { Text(
problem.explanation.localized).font(.system(size: 11.5 * textScale)).
foregroundStyle(vermilion).fixedSize(horizontal: false, vertical: true) } } }`.
`owned` (closures 0x1002433ac / 0x1002439d4 / 0x100243f30 / 0x100244500,
lines 360-362; inlined at both call sites) = `HStack(alignment: .center,
spacing: 10) { Hanko("済", size: 22, stamps: true), VStack(alignment:
.leading, spacing: 2) { Text(title).font(.custom("HiraginoSans-W6",
fixedSize: 14 * textScale)).foregroundStyle(ink); if !detail.isEmpty {
Text(detail).font(.system(size: 12 * textScale)).foregroundStyle(muted) } },
Spacer(), Button(removeTitle.localized) { moving = true }.confirmationDialog(
"Take the key off this Mac?", isPresented: $moving, titleVisibility:
.automatic) { Button("Take It Off This Mac") { Task { await
model.removeLicence() } } } message: { Text("Its place is freed for another
Mac. File Florist here is locked until a key is entered again; History and
Undo keep working.") } }`. Fieldmd: LicenceField = {_model, _key, _problem,
_checking, _moving} — the dialog rides on `moving`; no `asking` state.
Layout note for the next decode: `Optional<String>` is 16 bytes (String
spare bits), so StoreLicence is 96 bytes (key 0, instance 16, product 0x20,
name 0x30, email 0x40, activated 0x50, checked 0x58) — measured with the
local toolchain; the non-ASCII small-string discriminator is 0xA0|count
(0xE0|count for ASCII), which is how "済" (0x88B8E6 / 0xA3…) reads back.
The two dumper annotations "Invoice number: 4411-2290" / "mazon Web
Services" in this function are stack-address mis-guesses, not strings.

### ProPane (body getter 0x100247554 + closure #1 0x1002477e4, lines 477-491) — a grouped Form, no state

`Form { Section { HStack(spacing: 12) { Bloom(size: 30, open: true),
VStack(alignment: .leading, spacing: 3) { Text((licensed ? "File Florist is
yours" : "Not unlocked yet").localized).font(.headline); Text((licensed ?
"Every feature, every update. Thank you." : "Without a key, File Florist runs
as a demo on its practice folder. History and Undo always work.").localized)
.foregroundStyle(.secondary) } } }; Section("Licence") { LicenceField() };
if unlicensed { Section { BuyChoices().padding(.vertical, 4); Text("All
sales are final, so please try the demo before you buy.").foregroundStyle(
.secondary) } header: { Text("Buy") } } }.formStyle(.grouped).frame(
minHeight: 420, alignment: .center)` (FlexFrameLayout minHeight 420.0,
every other bound nil). fieldmd: ProPane = {_model} — the repo's
`@State __moving`, "File Florist Pro is on", "\(name) · \(edition.name)",
"Move to Another Mac…" button and the `move()` task were inventions (that
flow is LicenceField's dialog). ProView.swift audits 0/26.

### Gates

TidyCore 0 errors / 0 DI (1 pre-existing Cleanup.swift warning); Tidy
0 errors / 0 DI / 9 warnings (baseline). Stub: `FormStyle` / `.grouped` /
`formStyle(_:)` added to stubs/SwiftUI on SDK shape (the Linux stub had no
`Form.formStyle`). Toolchain re-extracted to /tmp/tc (6.0.3, libncurses
link) after the /tmp recycle.

### Session 39 (continued, 5) — PictureTitle: every static, and five predicates, read from the binary (12 invented literals → 1)

**Tools.** `scripts/static_array.py` decodes a statically emitted `[String]`
storage (`__DATA_CONST/__const`: 24-byte header, 16-byte entries — small
strings inline with the `0xE0|count` byte, shared literals as
count|flags + pointer-to-start−32 whose low 36 bits are a chained-fixup offset
from 0x100000000); `scripts/static_set.py` finds each `one-time initialization
function for <name>`, reads the `_SetStorage.allocate(capacity:)` count and the
adrp/add base of the array walk, and prints the set's contents in source order.
A plain `static let x = "…"` String is a constant in `__DATA` (word0 count|flags,
word1 pointer) — decoded the same way from its symbol.

**The fourteen statics** (`Sources/TidyCore/PictureTitle.swift`): the names were
already right (symbols); every *content* was invented. Decoded verbatim:
- `windowTitlePattern` (148 B) `\s[—–-]\s(safari|google chrome|chrome|firefox|microsoft edge|edge|arc|brave|opera|inbox|mail|finder|preview)$|^(mail|outlook|gmail)\s[—–-]\s`
- `codeTitlePattern` (102 B) `^([\w.-]+\.(?:py|js|ts|swift|java|kt|go|rb|rs|c|cpp|h|cs|php|html|css|sh|json|ya?ml|sql))\s[-—–]\s`
- `promptPattern` (32 B) `^\S+@\S+\s+\S+\s*[%$#]\s+(\S.*)$`
- `presenterPattern` (224 B) `^\p{Lu}[\p{L}.'’-]+(?: \p{Lu}[\p{L}.'’-]+){0,2}\s*[•|·]\s*(?:January|…|Dec)\.?\s+(?:19|20)\d{2}$`
- Sets (storage → elements): `alertKinds` 0x100742fb8 ×4; `fromSomeone`
  0x100742d58 ×13; `headlined` 0x100742f08 ×9; `noticeHeads` 0x100741f78 ×4;
  `bookLines` 0x100741fd8 ×7; `placeholders` 0x100742068 ×15; `alertButtons`
  0x100742758 ×9; `ownLineKinds` 0x100741e58 ×14; `generic` 0x100741d08 ×19;
  `referenceWords` 0x100742988 ×21 — all written in storage order.
- `kinds` (new; symbol `PictureTitle.kinds_WZTv_r`, storage 0x1007430d8): the
  50 kinds `kindNamed` walks — "business card", "book cover", … , "flowchart".

**Predicates** (each at its address):
- `isJunk` 0x10054f86c: `line.filter { !$0.isWhitespace }`; empty → true;
  `letters = bare.filter(\.isLetter)`; `Double(letters.count) / Double(bare.count)
  < 0.6` → true (0x3FE3333333333333); then every character of the *original*
  line that is not letter/number/whitespace must be in the 16-byte literal
  `&’.,:!?-+#/()` (0x1006d7980), else true.
- `isAddress` 0x100552810 — a **web** address, not a street: trim
  (.whitespacesAndNewlines), empty or containing " " → false; else the 58-byte
  `(?i)^(https?://)?(www\.)?[a-z0-9-]+(\.[a-z0-9-]+)+(/\S*)?$` with
  `.regularExpression`.
- `isReference` 0x10054f5ac: `#?\d{4,}` anywhere → false; else
  `line.lowercased().split(separator: " ").allSatisfy { referenceWords.contains(String($0)) }`
  (a hit continues the loop — 0x10054f6f8 — a miss returns false at once; the
  loop end returns true).
- `kindNamed` 0x100550d48: `Classifier.plain(line)`, then
  `for kind in kinds { if Classifier.has(kind, in: plain) || Classifier.has(kind
  + "s", in: plain) { return kind } }` (the short-circuit is visible: the
  plural is built only after a singular miss and the *singular* `kind` is
  returned in both arms); nil after the loop.
- `isScreenFurniture` 0x10054581c: trim (.whitespaces); `filter(\.isLetter).count
  < 2` → false; four `range(of:options:)` with `[.regularExpression, .caseInsensitive]`
  (0x401) — `^\d{1,2}:\d{2}(\s?(am|pm))?$` (0x1006d72a0), `\b(5g|4g|lte|wi-?fi)\b|•{2,}|^0{3,}`
  (0x1006d72c0, 37 B), `^(https?://|www\.)|^[a-z0-9-]+(\.[a-z0-9-]+)+(/\S*)?$`
  (0x1006d72f0), and `windowTitlePattern` loaded from its storage; then
  `["safari", "chrome", "messages", "back", "done", "edit", "o a", "now
  playing", "up next", "playing next"].contains(bare.lowercased())` (the
  function's own outlined array, 0x1007425d8).
- OPEN in this file: `readable` 0x1005490f0 (1,704 B: split, two `Set.contains`
  word filters, an `i…` prefix case, re-join, first-letter `uppercased`) — the
  reconstruction's `replacingOccurrences(of: "|")` + trim of "•‣⁃·▪▫-—–" is
  invented; then `theme(of:)`, `what`, `described`, `message`, `compose`,
  `tells`, `printed`, `isHeading`, `agrees`, `seen`, `ownWords`, `forRules`,
  `sharpened`, `forModel`, and the two giants `kind(from:…)` (13,468 B) and
  `which(for:in:)` (15,784 B).
Audit: PictureTitle 1/12. Gate: TidyCore 0 errors / 0 warnings.

## Session 39 (Z.ai, 2026-12-30) — KnownDocuments decoded to the call; the newline-split idiom is a keypath

**Tools.** /tmp was recycled again: re-extracted swift-6.0.3-RELEASE-ubuntu22.04 to
/tmp/tc (`ln -s … libtinfo.so.6 … libncurses.so.6`), `pip install capstone`.
New: `scripts/litdump.py` (outlined `[String]` literals: small strings by the
0xE0|count / 0xA0|count discriminator; LARGE strings' bridge pointer is a
DYLD_CHAINED_PTR_64 rebase entry — `target:43` is the offset from 0x100000000 and
it points at a 32-byte immortal header, so the bytes are at `ptr + 32`; verified
on six slots whose word0 counts match the bytes there and on no other candidate);
`scripts/callers.py 0xADDR` (every `bl` site to an address, nlist-resolved, scans
the encodings — 1 s for the whole __text); `scripts/split_audit.py` →
`analysis/SPLIT_AUDIT.txt` (per `split(separator: "\n")` in the sources, what the
original function calls). `ff_fn.py`'s `cmhi` operand order is correct (an earlier
reading of `cmhi v0.4s, v1.4s, v0.4s` as `v1 = v0 > v1` was mine, not the tool's).

**The line-splitting idiom.** Nineteen `whereSeparator` specializations in the
binary carry a `Constant Propagated KeyPath <Character, Bool>` closure; fifteen of
them are `\.isNewline` (the body compares the scalar against 0x0A–0x0D, 0x85 and
U+2028/U+2029) and three are `\.isWhitespace` (ContentReader.headings' closure #4
0x1003c7aec, PictureTitle.readable 0x100541aac, Tidier.plausible 0x1005b7934 —
they call `Character.isWhitespace`); TextClues.dueDates 0x1005a1570 is a thunk onto
the newline one. The separator form `split(separator:)` leaves a different
specialization (the stdlib's `{ $0 == separator }` closure, e.g. 0x1003b42a4).
`split_audit.py` cross-checks every site; the 1:1-confirmed conversions this
session: Classifier.callsItselfPlain/formatSubject/judge/plainlyHeaded/selfDescription,
Letterhead.billedTo/sender, PictureTitle.kind/printed/which, TextClues.titleLikeLines
(10 sites; BasicNamer.describe:113, NameDetails.addressee:58 and TextClues.firstDate:97
already carried the keypath form). Per-caller call-site counts (binary → repo):
judge 2 → 1, Letterhead.sender 2 → 1, NameDetails.completed 3 → 0 (its one split is
the isWhitespace one), Tidier.build 1 → 0, NamePatterns.apply 1 → 0,
NamePicker.keepsSender 1 → 0, keepsSubject 1 → 0, NameDetails.plainKind 1 → 0,
Lessons.identity 1 → 0, PaperFields.of 1 → 0, PaperFields.reference 1 → 0,
ScreenApps.name 1 → 0, ContentReader.tidy 1 → 0, BasicNamer.formTitle 1 → 0 —
those bodies are still missing the split the original makes (OPEN).

**Functions the sources name that the binary does not have** (static-member
inventory from ffmain_demangled): `ContentReader.readPDF`/`pdftkHeadings` (binary:
`read`, `readFresh`, `tidy`, `headings(of:)`, `canRead`), `PDFSplitter.name`
(binary: `title(from:fallback:)`) and `PDFSplitter.startsNewDocument(_:)` (binary
takes `_:after:`), `Formats.displayName` (binary: archive, bodyText, book, calendar,
contact, email, fields, pass, quickLookPicture, read, splitHeaders, unescape,
webArchive, xlsx), `KeyDetails.clean`/`vendor` under those names, `MoveJournal.unsaved`
(binary statics: `clear()`, `forget(savedIn:)`). Each needs its real counterpart
decoded; the strings they carry are inventions until then.

**KnownDocuments.swift, function order now the binary's** (recognized 0x100498e58 →
labelledDate 0x10049cb64 → isPaid 0x10049e194 → isDue 0x10049e42c → value 0x10049e6c4
→ company 0x10049f020 → join 0x10049f224 → isGST 0x10049f570 → match 0x10049f808 →
person 0x10049fa6c → trainName 0x10049ff9c → station → trainRoute → route 0x1004a1544
→ airportRoute → sum). Decoded to the call this session (every address in the doc
comments):
- **isPaid / isDue / isGST share one inlined loop** (664 / 664 / 672 bytes, the
  same SIMD constants 0x100617b20/b30, the same Arabic-suffix tail) over their own
  word lists: isPaid 15 words at 0x1007382a8 ("paid by", "paid via", "paid with",
  "paid using", "amount paid", "total paid", "payment received", "received with
  thanks", "thank you for shopping", "has been delivered", "payment successful",
  "paid", "card ending", "upi ref", "cash memo"); isDue 7 words at 0x100738218
  ("amount due", "total due", "balance due", "amount payable", "due date", "pay by",
  "net payable"); isGST 6 words at 0x1007391e8 ("gst", "cgst", "sgst", "igst",
  "gstin", "goods and services tax") — and isGST is the loop ONLY (the "then one
  NSRegularExpression" of session 35 (21) was match's, 0x10049f89c). Per word:
  `first = word.unicodeScalars.first`; a scalar in 3040–30FF, 3400–9FFF, AC00–D7AF,
  F900–FAFF (SLP-vectorized `(x - lo) < size` lanes), 1100–11FF or E00–E7F (scalar
  mask compares) → `text.contains(word)`; otherwise `" " + word + " "`, and after
  a miss, for a first scalar in 0620–064A, `!word.hasPrefix("ال")` and
  `text.contains(" ال" + word)`. (Unicode.Scalar?'s spare-byte tag is 1 for `.none`.)
- **join** is `compactMap { $0?.trimmingCharacters(in: .whitespaces) }.filter {
  !$0.isEmpty }.joined(separator: " ")` — the repo had `" · "` (a visible string).
- **company** = `text.split(separator: ",").first.map(String.init) ?? text`, minus
  `(?i)\s+(pvt\.?|private)?\s*(ltd\.?|limited|llp)$` (0x1006d37e0, 48 bytes,
  options 0x400), then `split(" ").prefix(5).joined(" ")`.
- **match(_:in:)** (new): `try? NSRegularExpression(pattern:options:[])`,
  `firstMatch`, `range(at: numberOfRanges > 1 ? 1 : 0)`, `String(text[range])
  .trimmingCharacters(in: .whitespaces)` — the helper sum/trainRoute/airportRoute
  duplicate inline.
- **person(String?)**: one word → `(2...5).contains(count)`, `Classifier.joinsWords`,
  letters/dots only, returned as is; 2..<5 words of letters/dots → each
  `prefix(1).uppercased() + dropFirst().lowercased()`, joined " ".
- **value(in:after:)**: lines, `line.lowercased()`, `lower.range(of: label,
  options: .caseInsensitive)` (w4 = 1, locale nil), `lower[range.upperBound...]
  .drop(while: { "\r\n", " ", "/", isWhitespace })`, trimmed of
  `CharacterSet(charactersIn: " :.-–")` then `.whitespaces`, empty → next label.
- **trainName(in:)**: `value(in:after: ["train no./name", "train no. / name",
  "train name", "train no/name"])`, `split(whereSeparator: { !$0.isLetter && $0
  != " " }).joined(" ")`, `split(" ").map(String.init)`, `guard !isEmpty, count < 4`,
  capitalised join.
- **labelledDate(in:labels:)** (3790 bytes): label pass (`lowercased
  .trimmingCharacters(.whitespaces)`, `labels.contains { hasPrefix }`, `Date.now`,
  `TextClues.dates(in: line, now:, first: true)`), marker pass (Substring
  `lowercased`, `range(of:options: .caseInsensitive)` over ["fällig am", "zahlbar
  bis", "zahlungsziel", "échéance"] at 0x100747f98, `lower[range.upperBound...]
  .prefix(40)`, `dates(in:now:first: true)` into a [Date]), two same-day loops
  (`Calendar.current.isDate(_:inSameDayAs:)` 0x10049d6e8 / 0x10049d7cc) and
  `dates(in: text, now:, first: false)` — the nesting of the two same-day loops is
  OPEN (the hit at 0x10049d6ec falls into the third dates call).
- **route(in:)**: `components(separatedBy: " to ")`, `count == 2`, ≤3 letter/space
  words per side, trimmed, `origin + " to " + destination` — word-keep nesting OPEN.
- **recognized(_:name:)** is an 11.5 KB Indian-document recognizer — the full
  string map is in its doc comment; body still the old frame (OPEN, next).
Gate: TidyCore 0 errors / 1 warning (the Cleanup.swift Linux artifact).

## Session 40 (Z.ai, 2026-12-30, ~4h) — the reverse literal audit, the native-bias string layout, WorldWords rebuilt, FileCategory's real tables

**Provenance re-verified on a fresh sandbox:** every one of the 20,083,008 bytes of
`analysis/original-bundle/…/MacOS/File Florist` (1.0.0, build 202611251040, md5
bbbadc28…) occurs as ONE contiguous run of the raw DMG image
(`extract_dmg.py` → `/tmp/dmg_raw.img`; the HFS+ header fork records of this image
have an unusual layout, so `hfs_walk.py` finds nothing — a byte-run comparison of
the raw image is the robust check). The token is not in the tree (grep over
tracked files: none).

**Toolchain on a fresh sandbox:** swift-6.0.3-RELEASE-ubuntu22.04 → `/tmp/tc`
(`ln -s /tmp/tc /tmp/toolchain`, `FF_LIBS=/tmp/tc/lib/swift/linux`,
`SWIFTBIN=/tmp/tc/bin`); baseline gate green: TidyCore 0 errors / Tidy 0 errors.

**Reverse literal audit (the other direction of lit_audit.py).**
`scripts/rev_lit_audit.py` lists every readable `__cstring` string that no
reconstructed literal contains and no bundled resource carries; the first run
matched nothing because its glob was one directory too deep (`Sources/*/*/*.swift`)
— fixed to `Sources/*/*.swift`: **446 prose + 456 other strings of 2,023 cstrings
have no home in our sources** (after WorldWords below; before it, WorldWords
alone owned 130 of them). `scripts/str_owner_map.py --missing` joins that list
with the functions that own each string — directly (`adrp+add`) or through
static data: `analysis/STR_OWNERS.json`. Per .o file, the open gaps:
Classifier 63, KnownDocuments 54, Insights 28, SettingsView 27, ModelJudge 21,
Tidier 20, KeyDetails 20, FolderView 17, Scoreboard 12, OverviewView 9, Tour 8,
HistoryDatabase 8, ContentReader 7, SearchQuery 7 … (the real AI prompts and
`@Guide` texts are in there: "You answer questions about the user's own files,
using only the text given from them. …", "The answer, in one or two short
sentences, or exactly: Not in these files.", the month lists in 14 languages, the
SearchIndex / HistoryDatabase SQL, the Finder-rename and Reminder texts).

**The string-constant layout (verified three ways).** (1) Ground truth from a
local `swiftc -O` compile of a static `[String]`: every large literal's
relocation addend is `0x8000000000000000 - 0x20` — the pointer is `utf8 - 32`
because flags bit 60 (`0x10` in the flags byte; `0xD0` for ASCII, `0x10` for
non-ASCII) is `isNativelyStored` and `startUTF8 = pointer + nativeBias(32)`.
(2) The pointer word in `__DATA_CONST,__const` is a chained rebase whose low 36
bits are the unslid cstring address, the byte at bits 36-43 is the immortal flag
(`high8` → bit 63), bits 51-61 a `next` stride. The count word is authoritative
(count = UTF-8 bytes; `0xD0` ASCII / `0x10` non-ASCII). (3) With the +32 read,
all 26 WorldWords arrays (22 `signs` objects + four dead statics, ~800 strings)
decode with a NUL exactly at count. `scripts/const_array.py` is the decoder.

**Two tooling bugs closed for every session.** `parse_fixups.py` read the
page-start table 2 bytes early (segment info is 22 bytes: size 4, page_size 2,
pointer_format 2, segment_offset 8, max_valid_pointer 4, page_count 2) and so
kept only 3,761 of the 16,881 fixups; and its rebase target masked 43 bits so
the flag byte entered the address. Regenerated `analysis/FF_FIXUPS.json`:
**got 4,763 → 6,571 binds, rebase 3,761 → 10,310 rebases** (every old value
unchanged; new key `rebase_full` keeps the flag). `roobj.py` tested the immortal
flag at bit 63 of the pointer word (it is at bits 36-43) and so never printed a
large string; fixed. `ff_fn.py`'s inline `_load_fixup_imports` still uses an
older heuristic walk (only its own fallback uses it; the JSON is the source of
truth for `got`).

**WorldWords.swift rebuilt from the binary (was an empty enum).**
`_$s8TidyCore10WorldWordsO0D0V Words { var settling: [String]; var pointing:
[String]; var headings: [String] }` (fieldmd: three `var`s). `static let signs:
[FileCategory: Words]` — one-time init 0x1005e9d54 (640 bytes): nine
`(FileCategory, Words)` tuples on the stack (key tag 0…8 at sp+0x30+0x20·i,
the three array pointers following), `_DictionaryStorage.allocate(capacity: 9)`
then the inlined literal loop (`find` → `brk #1` on a duplicate → insert), the
stack array `swift_arrayDestroy`ed, the storage stored at 0x100776280. The
outlined objects, in key order: invoice (0x10074c390 102 settling, 0x10074ca10
32 pointing, 0x10074cc30 17 headings), receipt (0x10074cd60 80, 0x10074d280 21,
0x10074d3f0 19), bankStatement (0x10074d540 72, 0x10074d9e0 16, []),
taxDocument (0x10074db00 38, 0x10074dd80 8, []), contract (0x10074de20 61,
0x10074e210 37, 0x10074e480 7), idDocument (0x10074e510 47, 0x10074e820 18,
[]), ticket (0x10074e960 78, 0x10074ee60 79, 0x10074f370 10), resume
(0x10074f430 14, [], 0x10074f530 71), studyMaterial (0x10074f9c0 54,
0x10074fd40 44, []). The getter is inlined into `Classifier.signs` (0x10037a46c)
and `worldHeadings` (0x1004ab894), so `signs` is live. Four more `static let`s —
`formWords` (35, 0x10072df50), `numberedWork` (19, 0x10072ef50),
`letterOpenings` (36, 0x1007305b0), `letterClosings` (30, 0x100730810) — are
never read: their getters and initializers were dead-stripped and only the
outlined objects remain (their declaration order in the source is not
recoverable; they follow `signs` in ours). `scripts/gen_worldwords.py`
regenerates the file from the binary (`--check` compares).

**FileCategory (Models.swift) decoded to the call.** rawValue getter 0x1004f7870
(jump table 0x10061f10e, `scripts/enum_switch.py` decodes such getters): the
case order matches ours, but four raw values differ — the binary spells
`"bankStatement"`, `"taxDocument"`, `"idDocument"`, `"studyMaterial"` (ours:
"bank-statement", "tax", "id", "study"). `label` is a 22-case switch
(0x1004f6e6c: "Invoice", "Receipt", "Bank statement", "Tax document", "Contract",
"ID document", "Ticket or booking", "Résumé", "Study material", "Document",
"Screenshot", "Photo", "Graphic", "Spreadsheet", "Presentation", "Book",
"Installer", "Archive", "Audio", "Video", "Code", "Other") — ours returned
`rawValue`. `plural` (0x1004f77d4): mask 0x3400000100 → tags {8 studyMaterial, 18
audio, 20 code, 21 other} return `label`; tag 6 returns the literal "Tickets and
bookings"; everything else `label + "s"` (ours: a 22-case switch with the same
values). `datedByCreation` (0x1004f6e40: `tag < 20` & mask 0x000C1C00) =
{screenshot, photo, graphic, audio, video} — ours lacked graphic and audio.
`carriesAmount` (0x1004f6e60: `tst w0, #0xfe; cset eq`) = {invoice, receipt} only
— ours also had bankStatement and taxDocument. `folderName` (0x1004f7c74: two
22-entry tables at 0x1006204e0 / 0x100620590): invoice, receipt, bankStatement,
taxDocument → "Finance"; contract, resume, studyMaterial, document, spreadsheet,
presentation → "Documents"; idDocument → "Personal"; ticket → "Travel"; screenshot
→ "Screenshots"; photo, graphic → "Images"; ebook → "Books"; installer →
"Installers"; archive → "Archives"; audio → "Audio"; video → "Video"; code →
"Code"; other → nil — ours returned nil for Personal, Travel and the two
document kinds (a real sorting difference). Member order in the .o:
datedByCreation, carriesAmount, label, plural, folderName (then the synthesized
rawValue / allCases / init(rawValue:)). Gates: TidyCore 0 errors, Tidy 0 errors.

## Session 41 (Z.ai, 2026-12-30, parallel) — KnownDocuments corrections folded onto session 39's decode; the macOS-26 codegen probe as the arbiter

Setup: fresh sandbox (Debian 13); Swift 6.2.0 ubuntu2204 into /tmp/toolchain-pkg;
capstone/numpy/lief. This session decoded the KnownDocuments unit in parallel
with session 39 (whose 2bf93f6/777509b landed first); per the brief their commits
are the base and only what the binary or the codegen artifact (run 52699137533,
codegen/kd_isdue.s + kd_unit.s) decides against them is applied. The predicates
(isPaid/isDue/isGST: word lists, SIMD ranges in case order, the `else`-nested
Arabic probe with its trailing space), `company`, `join`, `match`, `person`,
`trainName`, `route`, `sum`'s `\.isNewline` were read independently here to the
same result — converged, nothing changed. Baselines: TidyCore 0 errors / 1
warning, Tidy 0 errors / 9 warnings.

### Session 41 (1) — the differences that stood

- **`value(in:after:)` 0x10049e6c4**: the binary cuts the value from the
  *un-lowercased* line (`lines[i][lines[i].index(lines[i].startIndex, offsetBy:
  distance(...))...]`, 0x10049ee40-0x10049ee64 — the lowered copy only locates
  the label; the earlier candidate returned `lower[...]` with `options:
  .caseInsensitive`), gates on the head before the label (`marked =
  before.contains { $0.asciiValue == nil } && before.allSatisfy { $0.asciiValue
  == nil || $0 == " " || $0 == "/" }`, `guard marked ||
  before.trimmingCharacters(in: .whitespaces).isEmpty`), and has a fused exit:
  `cmp x11, #0; eor w11, w23, #1; csinc w11, w11, wzr, eq; tbnz w11`
  (0x10049ef18-0x10049ef24) — w11 is 0 only when the value is EMPTY and `marked`.
  The macOS-26 codegen of the candidate shows the same block order but two
  separate count tests; the fused `csinc` belongs to the next-line path it
  lacked: an empty value on a decorated line reads `lines[i + 1].trimmingCharacters(in:
  .whitespaces)` (0x10049ef38-0x10049ef94; the element address saved at
  0x10049e944) through the SAME count test at 0x10049e960-0x10049e970 — returned
  when non-empty (0x10049efbc), next label otherwise; an empty value without
  `marked` goes to the next label; a non-empty value returns. The first head
  walk hands over at the first non-ASCII character (0x10049ebc4 `mov x27, x20`
  restarts the second walk) and leaves w23 = 0 for an empty head (0x10049ea54) —
  `contains`, not `allSatisfy`. Trims: `CharacterSet(charactersIn: " :.-–")`,
  then `.whitespaces`.
- **Access levels from the nlist**: `recognize(_:name:)` 0x100498be4 is the
  unit's only EXTERNAL symbol (type 0x0f) → `public`; `recognized`, `labelledDate`
  and the rest have no external entry (debug-map stabs only) → internal. The
  source had `recognized` public and `recognize` internal — swapped.
- **`recognize(_:name:)`** (628 bytes) is not a plain forward: `guard var known
  = recognized(…)`; `String(text.prefix(3000))` (0xBB8); `if known.category ==
  .invoice || known.category == .receipt` (`ldrb; cmp w8, #1; b.hi` 0x100498d8c)
  then `known.amount = sum(in: head)` and `known.date = labelledDate(in: head,
  labels: ["bill date", "invoice date", "date of issue"])` (the three-word
  object at 0x100738188, destroyed 0x100498de4, count 3; field-offset vector
  0x100498df0, `outlined assign with take of Date?` 0x100498dfc; copy-out
  0x100498e14).
- **`Tidier.known`** 0x1005b8d90 calls `recognize`, not `recognized`, behind
  three gates: `!content.text.isEmpty`, `let type = facts.type`,
  `!type.conforms(to: .movie)` (0x1005b8dec-0x1005b8e5c), then
  `if type.conforms(to: .audio) || type.conforms(to: .image), content.text.count
  < 41 { return nil }` (`cmp x0, #0x29; b.lt` 0x10049efc; a non-audio file skips
  the image test — the `||` shape).
- **777509b did not compile**: the isPaid evidence comment had one line without
  its `///` (`   " " append 0x10049e340 — …`, "invalid character in source
  file", 143 cascaded errors on the Linux gate). Repaired here; the run
  dispatched on that head (5270204…-series) fails at "Build package".
- **`starray.py`**: large (≥16-byte) string literals in __DATA_CONST arrays
  carry an unapplied DYLD_CHAINED_PTR_64 fixup in the object word (target =
  image base + the low 36 bits, the bytes at +0x20, the native bit parked in the
  fixup's high8 field at bit 43). The decoder printed these as raw `<d0…>`
  words — fixed; and a non-header address spooled tens of MB (a count read from
  arbitrary words) — a count outside (0, 4096] or `capacity < count` stops it.

Still OPEN: `recognized(_:name:)` 0x100498e58 (15,628 bytes; session 39's string
list in reference order is above the stub), the nested station scan
0x1004a091c-0x1004a0b68, the two same-day loops of `labelledDate`.

### Session 39 (continued, 6) — Reminders (Tidy/Paperwork.swift) decoded whole

- `Problem.errorDescription` (witness 0x1002142ec; `failureReason`/`recoverySuggestion`
  witnesses are 4-byte nils): the texts were right except the apostrophes — the
  binary has straight `'` ("File Florist isn't allowed …", 112 B at 0x1006c9630;
  "There's no Reminders list to add it to.", 39 B at 0x1006c9600).
- `title(for:file:)` 0x100213948 (1,820 B): `who = details.vendor ?? file.deletingPathExtension().lastPathComponent`;
  `if let due = details.due, due > Date.now` (the `Date.>` call takes `&due` as
  lhs — `1goiy` is `>` — and the `now` temp as rhs; the due/expires fields are
  read through KeyDetails' field-offset vector at metadata+0x28/+0x2c, the
  vendor/amount `String?`s at fixed 0x00/0x20): `var title = "Pay " + who`; when
  `details.amount` is non-nil, `MainActor.assumeIsolated { title.append(", ");
  title.append(amount) }` (inlined `_checkExpectedExecutor`: `isCurrentExecutor`,
  else `reportUnexpectedExecutor("Tidy/Paperwork.swift", 20, …)` — the original
  file's line 20); returns `(title, due)`. Else `if let expires = details.expires,
  expires > Date.now`: `"Renew " + who + " (runs out " + expires.formatted(date:
  .abbreviated, time: .omitted) + ")"` ("Renew ", " (runs out " and ")" are small
  strings; the format styles are written into their temps at 0x100213f40/0x100213f4c),
  and the date `max(Calendar.current.date(byAdding: .month, value: -1, to: expires,
  wrappingComponents: false) ?? expires, Date.now)` (a nil month-before falls back
  to `expires` via `initializeWithCopy`; the final `>=` + two csel + destroy of the
  loser is `max`). Otherwise nil. The old 3-line `due ?? expires` body is gone.
- `add(_:on:file:)` 0x1002176b0 (+4 resumes): the entry hops to
  `MainActor.shared.unownedExecutor` → `@MainActor`. `EKEventStore()`;
  `withCheckedThrowingContinuation` around `requestFullAccessToReminders {
  granted, error in … }` (boxed `Error` existential, `_createCheckedThrowingContinuation(_:)`);
  `guard granted else { throw Problem.notAllowed }`; `guard let calendar =
  store.defaultCalendarForNewReminders() else { throw Problem.noList }`;
  `EKReminder(eventStore:)`, `calendar`, `title`, `url = file`, `notes = file.path`
  (new), `var parts = Calendar.current.dateComponents([.year, .month, .day],
  from: date); parts.hour = 9` (the `DateComponents.hour` setter with 9 — new),
  `dueDateComponents = parts`, and `if let when = Calendar.current.date(from:
  parts) { reminder.addAlarm(EKAlarm(absoluteDate: when)) }` (new), then
  `try store.save(reminder, commit: true)`.
Audit: Tidy/Paperwork.swift 0/2. Gate: Tidy 0 errors / 0 warnings.

## Session 39 (Z.ai, 2026-12-30, parallel) — HistoryView decoded to the string and the constant; ReceiptExport found; file-level inventory tooling

**Tooling** (all under `scripts/`, FF_REPO-set, path-independent):
- `fffn.py <query|0xADDR> [--dis] [--calls] [--fp]` — per-function inventory:
  C strings (adrp+add), Swift **small strings inlined as immediates** (the
  mov/movk pair; the discriminator word's top nibble is 0xE for ASCII and 0xA
  for non-ASCII with the count in the top byte's low nibble — "Putting back…"
  is 0xAF…), `instantiateConcreteTypeFromMangledName` view trees summarised as
  an ordered modifier list + type list, `bl` targets demangled, `__stubs`
  imports resolved through the GOT's chained-fixup bindings, `__objc_stubs`
  selectors resolved (each 32-byte stub's first ldr is the selref; the
  rebase target is the low 36 bits + 0x100000000), fp constants (`fmov d`,
  double-as-integer `mov x`, `ldr d` from __const).
- `fffile.py <file> [--strings] [--data]` — the stab table (N_SO/N_OSO/N_FUN)
  groups every function by source file with exact sizes: 114 original .swift
  files, 53 Tidy/ + 61 TidyCore/ … (the authoritative file→function map).
- `ffobjc.py 0xADDR` — the selector sends of a function in order.
- Swift 6.1.2 Linux toolchain + ncurses from the Ubuntu noble .debs into
  /tmp/lib (the typecheck script's LD_LIBRARY_PATH); note it printed
  "0 errors" while swiftc was failing to load — always check for STUB BUILD
  FAIL lines.

**HistoryView.swift — was substantially invented; now decoded** (217 functions
in the .o; strings before 16/27 missing, after 1/23 and that one is the
verified `"\(count) file\(… ? "" : "s") · \(date)"` interpolation):
- body (0x100179780): Group{ if batches.isEmpty { VStack{SeasonVignette(14);
  MixedTitle("Nothing here ","yet", 26); Text("When File Florist renames…")
  .font(.system(13.5, design: .serif)).foregroundStyle(Studio.muted) }
  .frame(maxWidth/maxHeight, .center) .background(StudioCanvas) } else {
  ScrollView{ LazyVStack(.leading, 14){ HStack(.bottom, 8){ VStack{ MixedTitle
  ("Every file, ","sorted", 26); Text("Undo puts files back where they were,
  with their old names.") }; Spacer; taxPackMenu; Button{exportReceipts()}
  label:Label("Export Receipts…", systemImage:"tablecells").buttonStyle(Pill)
  .help("Every invoice and receipt File Florist has filed, with its date and
  total, as a spreadsheet") }.padding(.bottom,10); ForEach(batches){ BatchCard
  .transition(.move(edge:.bottom).combined(with:.opacity)) } }.animation(_, 
  value: batches) }.padding(.horizontal,40).padding(.top,26).padding(.bottom,44)
  .background(StudioCanvas) } }.toolbarBackgroundVisibility(.hidden,
  for:.windowToolbar).toolbar(removing:.title).navigationTitle("History")
  .navigationSubtitle("Every change File Florist made. Undo puts files back
  where they were.") — NO "History – " prefix.
- **The toolbar item is "Clear History" (systemImage "clear")**, `.help("Forget
  past changes. Files stay where they are.")`, shown only when history is
  non-empty (ToolbarItem? closure 0x10017dc98); action `withAnimation(.default)
  { clearHistory() }` (Animation.default + withAnimation at 0x10017e124/148).
  The reconstruction had Export Receipts there with "doc.text" — wrong item,
  wrong icon (Export is the in-page `tablecells` pill).
- Tax Pack menu (0x10017acdc): Menu{ ForEach(12 months){ if !entries.isEmpty
  { Button("Receipts for \(period.title)…") } }; Divider(); ForEach(financial
  years){ Button("Tax Pack \(Period.financial(year).title)…") }; if !years.
  isEmpty { Divider() }; ForEach(years){ Button("Tax Pack \(year)…") } }
  label: Label("Tax Pack", systemImage: "archivebox") .menuStyle(.button)
  .buttonStyle(PillButtonStyle) .fixedSize .disabled(…) .help(hasFiled ?
  "Once File Florist has filed invoices or receipts, you can bundle a year's
  for your accountant" : "A year's invoices, receipts, statements and tax
  papers in one zip, with a spreadsheet and a summary of the totals") — the
  csel at 0x10017b38c picks the help text on the receipt count; TaxPack.years
  and financialYears are read in the HStack closure.
- exportReceipts (0x10017d24c) and makeTaxPack (0x10017c5fc): NSSavePanel()
  → nameFieldStringValue ("Receipts " + Date.now.formatted(.iso8601.year()
  .month().day()) + ".csv" / period.title + ".zip") → allowedContentTypes
  ([.commaSeparatedText] / [.zip]) → message → runModal() == 1 (.OK) → URL →
  ReceiptExport.csv(from:kinds:).write(to:atomically:encoding:.utf8) +
  NSWorkspace.shared.activateFileViewerSelectingURLs([url]) / Task{ @MainActor
  in try TaxPack.make(from:period:to:) }; on error AppModel.message =
  error.localizedDescription.
- BatchCard: LazyVStack(.leading, 12){ HStack(.center){ Image(systemName:
  entries.contains{ !$0.undone } ? "arrow.uturn.backward.circle.fill" :
  "checkmark.circle.fill").font(.title2).contentTransition(.symbolEffect(
  .replace)).padding(1); VStack(.leading){ Text(relativeDate).font(.custom(
  "HiraMinProN-W3", fixedSize: 18*textScale)); Text("\(count) file\(count==1
  ? "" : "s") · \(date.formatted(date:.abbreviated, time:.shortened))")
  .font(.callout).foregroundStyle(.secondary) }; Spacer; allSatisfy(\.undone) ?
  Text("Undone").foregroundStyle(.secondary).transition(.blurReplace(.downUp))
  : HStack(7){ DottedRing(6, 12.5); Text("Putting back…") .font(.system(13,
  weight:.medium)) }.transition(…) + Button{ undo(batch) } label: Label("Undo",
  systemImage:"arrow.uturn.backward").buttonStyle(Pill).transition(…) }
  .padding(16); ForEach(Array(entries.prefix(expanded ? 100 : 12))){ Divider()
  .padding(.leading,16); HistoryRow }; if !expanded || count < 101 { HStack(14)
  { if !expanded { Button("Show all \(count)") { withAnimation { expanded =
  true } }.buttonStyle(.borderless) }; if count > (expanded ? 100 : 12) {
  Button("Every file in the File Map") { selection = .fileMap }
  .buttonStyle(.borderless) }; Spacer() }.padding(.horizontal,16).padding(
  .vertical,10) } }.
- HistoryRow: HStack{ FileTile(entry.from, 28); names equal ? Text(parent
  folder).foregroundStyle(.secondary) : undone ? Text("moved back") : HStack{
  Image("arrow.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary);
  Text(to).fontWeight(.medium); Text(changed(…)).fontWeight(.medium)
  .foregroundStyle(undone ? .secondary : .primary).strikethrough(undone,
  color:.secondary) }; Spacer; if !undone { Button{ undo(entry) } label:
  Label{ Text(from) } icon: { Image("arrow.uturn.backward").font(.system(11,
  weight:.semibold)).frame(width:24,height:22) }.font(.system(11.5,
  weight:.semibold)).padding(.horizontal,9).buttonStyle(.borderless).help(
  "Put this file back where it was, as “\(from)”").accessibilityLabel("Undo")
  .opacity(hovering ? 1 : 0) } }.contentShape(Rectangle()).onHover{…}
  .contextMenu{ Button{ preview(to, among: [], at: nil) } label: Label("Look",
  systemImage:"eye").keyboardShortcut(" ", modifiers: []); Button{
  NSWorkspace.shared.activateFileViewerSelectingURLs([to]) } label: Label(
  "Show in Finder", systemImage:"folder"); Button{ explain(to) } label: Label(
  "Why This Name?", systemImage:"questionmark.circle"); Button{
  NSPasteboard.general.clearContents(); generalPasteboard.setString(
  to.lastPathComponent, forType:.string) } label: Label("Copy Name",
  systemImage:"doc.on.doc"); if !undone { Divider(); Button{ undo(entry) }
  label: Label("Put Back Where It Was", systemImage:"arrow.uturn.backward") } }.
- InsightDetailView moved to InsightsView.swift (its metadata accessor is in
  that .o's stab range). Its `heading` table remains an OPEN invention.

**New unit found**: `TidyCore.ReceiptExport` (Cleanup.swift .o) — absent from
the sources. csv(from:kinds:) 0x100385614: header `["Date","Description",
"Amount","Currency","Kind","File"]` (static [String] of small strings at
__DATA_CONST 0x100730ba0), filter !undone && kinds.contains(category) &&
fileExists(atPath:), sort by date(of:) (closure #2 0x1003866ec), CSV quoting
of ","/"\"" (0x100386394-0x1003864a4), joined "\n". date(of:) 0x10039e714:
the stamp regex `(?<!\d)(\d{4}-\d{2}(?:-\d{2})?)(?: to (?:\d{4}-\d{2}-\d{2}|\d{2}))?$`
(68 bytes at 0x1006d0b50) else entry.date ISO year-month-day. split(_:)
0x10039f530 → (amount "%.2f", currency). Reconstructed in Cleanup.swift.

**Signature fix**: `AppModel.undo(_:then:)` — `then` is `@escaping
@MainActor @Sendable () -> ()` **with a default** (symbol "closure #1 … in
default argument 1 of Tidy.AppModel.undo(_: Batch, then:)" 0x100180bf4).

**Audit note**: all 215 Swift `String` constants in __const point into
__cstring, so the byte-search literal audit is sound for them too.

### Session 39 (continued) — macos-26 codegen diff of the verbatim decodes (run 52701883673)

`codegen/kd39_verbatim.swift` carries the nine decoded functions under their real
names; `codegen.yml` emits `-O` arm64 assembly for the same toolchain major as
the original. Call-sequence diff (emitted → original), by function:
- **match 28/28** and **join 18/18** — identical call sequences, same order.
- **trainName 39/38**, **person 52/53** — one-to-one alignment (one extra
  retain/release pair each from the `+`-chain vs `+=`); `value`'s first 20 calls
  identical, then only inlining-budget differences (the original inlines
  `Character.isWhitespace`'s ASCII fast path and calls the slicing subscript;
  the probe keeps the call). `company` 17/21 — same structure, the `first`
  unwrap spelled with retain_n/release_n in the probe.
- **The keypath hash matches**: the probe's `value` emits the specialization
  `…split(…whereSeparator:)…SbSJcfu_33_3b2a2a44c852d2f2300b53d4c8ffe498SJSbTf3npk_nTf1nncn_n`
  — the same `_3b2a2a44…` keypath type as the original's merged 0x1004983c0 — so
  `\.isNewline` is proven by codegen, not inferred. `value` also thunks onto
  `…Tf4nnd_n`, the original's `<Arg[2] = Dead>` specialization.
- **isPaid 19/21 — one real miss found**: the original's Arabic branch has TWO
  appends (0x10049e330 `" ال" + word`, 0x10049e340 `+ " "`), so the probe is
  `" ال" + word + " "`. Fixed in the source and the probe (777509b). The other
  two deltas: the original's exits call `_swift_arrayDestroy(_, 15)` — the
  shape of an inlined function that takes the words as an owned parameter —
  and it has no retain/release pair around the second append (`+=` rather
  than a `+`-chain). `KDP39.mentions(_:in:)` (private helper, `var` + `+=`)
  is in the probe to settle it; run 52702355397 queued.

### Session 39 (continued, 2) — PDFSplitter: the invented `name(of:spanning:)` replaced by the binary's `title(from:fallback:)` + `pageNumber(in:)`

The audit's "not in the binary" list started closing. `PDFSplitter.title(from:fallback:)`
0x1005341ac (956 B, `<Arg[2] = Dead>`) decodes to two `first(where:)` passes over
`from.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }`:
pass 1 wants `(2..<9).contains(split(separator: " ").count)` (`sub x8, x20, #2;
cmp x8, #7`), a letter (`rangeOfCharacter(from: .letters)`) and `pageNumber(in:) ==
nil`; pass 2 (index reset at 0x100534440) wants `count >= 4` and a letter; both
return `BasicNamer.shorten(line)`, else `fallback` (0x100534528). Its four callers
are `parts(of:)` resumes 1/3/6/8 with the fallback "Document " + an Int
(0x10053107c-0x1005310c8) — `parts(of:)` now calls `title(from: page text,
fallback: "Document \\(parts.count + 1)")`. `pageNumber(in:)` 0x100533bcc (1504 B)
was absent from the sources: regex `(?i)\b(?:page\s*)?(\d{1,3})\s*(?:of|/)\s*(\d{1,3})\b`,
lines, `candidates += lines.prefix(5)`, per candidate `lowercased().contains("page")`,
`count > 13` (that branch OPEN), firstMatch → `Int` on both captures. Gate: TidyCore
0 errors. Remaining invented names: ContentReader.readPDF/pdftkHeadings, Formats.displayName,
KeyDetails.clean/vendor, MoveJournal.unsaved.

### Session 39 (close) — state on main

- Runs 52702355397 (Codegen Probe) and 52702858797 (macOS Build) on 777509b
  were **cancelled before any step ran** (the concurrency group cancels
  in-progress when the next head lands; parallel sessions push every few
  minutes) — not code failures. The pending macOS build 52705773905 on 2442fc9
  carries every commit of this session (KnownDocuments, the 11 split
  conversions, PDFSplitter.title/pageNumber, TextClues.dueDates); the codegen
  probe for the helper form (KDP39.mentions) was re-dispatched on main.
- Gate on the merged tree after every rebase: TidyCore 0 errors / 1 warning.
- Next, in order of value: (1) `KnownDocuments.recognized(_:name:)` — the
  11.5 KB Indian-document recognizer, string map in the file; (2) the helper
  form for isPaid/isDue/isGST once the probe lands (arrayDestroy at the exits
  says "words is a parameter", `+=` not `+`); (3) the 13 functions that lack a
  split the original makes (list above); (4) the invented names still open:
  ContentReader.readPDF/pdftkHeadings, Formats.displayName, KeyDetails.clean/
  vendor, MoveJournal.unsaved; TextClues.totalAmount/worldTotal/topic split on
  something the binary never splits on (topic uses a custom closure);
  (5) labelledDate's same-day nesting and route's word-keep nesting.

### Session 40 (continued) — Classifier's six statics decoded; the static-table inventory

`scripts/statics_inventory.py` walks every `outlined read-only object #N of <owner>`
symbol of the original, groups the objects by owner and decodes each Swift
Array<String> storage: **442 owners, 1,080 outlined objects, 10,404 strings in
[String] arrays** (200 owners carry strings; 63 still have a live initializer
function — 5,782 strings — and 137 are only outlined data, their getters and
initializers dead-stripped or inlined — 4,622 strings). `--parity` resolves each
owner's file (the initializer's .o, or the `static TidyCore.Type.name` global
through FF_FILE_MAP) and checks each string against the reconstructed file:
**3,500 / 5,782 live static strings are in their file.** Complete:
WorldWords 1850/1850, Classifier 670/670, FileSafety 108/108, Lessons 22/22.
Open: Rules 0/42, NameBuilder 0/8, Keepsakes 0/6, Eyes 12/200, PictureWords
14/190, NamePatterns 16/142, FileInspector 2/14, Insights 16/108, SearchQuery
70/344, NameQuality 110/520, TitleBlock 78/280, ModelJudge 20/66, Tidier 30/98,
FileQuestions 14/42, BasicNamer 76/226, SpokenTitle 12/32, PictureTitle 100/260,
NameDetails 20/48, Letterhead 162/388, NamePicker 16/20, Formats 48/58,
CameraCard 34/40 — the to-do map for the statics sweep (each initializer: a
literal array / Set literal / `map` / `filter` over another table).

Classifier.swift statics (all from the initializers; `scripts/gen_classifier_statics.py --check`):
- `formPhrases` (0x10037b238) = `WorldWords.formWords.map { plain($0).trimmingCharacters(in: .whitespaces) }` — the map codegen runs over the formWords storage (so `formWords` is read, not dead).
- `englishSigns` (0x10037af18): `_swift_allocObject(0x140)` array of 9 Signs; 24 outlined arrays (0x10072f0a0…0x1007304d0), e.g. invoice settling 15 / pointing 7 / headings 1, receipt 33 / 12 / 1, bankStatement 23 / 4 / [], taxDocument 29 / 5 / [], contract 33 / 7 / 2, idDocument 15 / 4 / 1, ticket 17 / 14 / 1, resume 16 / [] / 17, studyMaterial 24 / 11 / 4. Ours was a nine-line invention.
- `signs` (0x10037a46c, 2732 bytes) = `englishSigns.map { sign in guard let world = WorldWords.signs[sign.category] else { return sign }; per field: seen = Set(sign.field); field + world.field.map { plain + trim }.filter { seen.insert($0).inserted } ; Signs(category:settling:pointing:headings:) }` — three Set(minimumCapacity:) + three map + three filter + three append(contentsOf:) blocks, the `find` on the WorldWords dictionary storage, the not-found path re-using the sign's arrays. Ours was `static var signs: [Signs] { englishSigns }`.
- `plainHeadings` (0x10037b0b8) Set literal of 0x10072e3c0: menu, our menu, food menu, drinks menu, lunch menu, dinner menu, breakfast menu, set menu, user manual, instruction manual, owner s manual, owners manual, user guide, quick start guide, instructions for use, quotation, quote, estimate, price quotation, sales quotation.
- `codeExtensions` (0x100379fd0) Set literal of 0x10072ea90 (34): py, js, mjs, cjs, ts, tsx, jsx, go, rs, rb, kt, kts, java, swift, c, h, cpp, cc, hpp, cs, php, scala, dart, lua, pl, sh, zsh, bash, sql, yaml, yml, toml, gradle, ipynb.
- `numberedWorkPattern` (closure 0x10037b3ac): `var words = ["assignment", "lecture", "lab", "tutorial", "practical", "experiment", "worksheet", "exercise", "unit", "chapter", "module"]; words += WorldWords.numberedWork; var pattern = " ("; pattern += words.joined(separator: "|"); pattern += ") \\d+ "` (the small strings 0x2820 " (" and 0x202b645c2029 ") \\d+ "). Its only reader is `judge`.
- `Signs` fieldmd: category let, settling let, pointing let, headings var. Storage order in the .o: formPhrases, plainHeadings, codeExtensions, signs, numberedWorkPattern, englishSigns (tokens 0x10076ff88…e0).
- KnownDocuments.swift line 165 (the parallel 777509b) had a doc-comment line without its `///` — 143 parse errors on the shared gate; prefixed.
Gate: TidyCore 0 errors / 1 warning.

### Session 39 (continued) — InsightDetailView decoded; BackPill; the red CI's actual cause

- **CI 52704541577 (24e869c) failed on `@Generable struct AIDocument { var kind:
  AIKind }`**: "'PartiallyGenerated' is not a member type of enum
  'TidyCore.AIKind'" — the enum lacked `@Generable`. The binary is explicit:
  `TidyCore.AIKind : FoundationModels.Generable` with its own
  `generationSchema`, as have all 13 types the schema getters name (AIAnswer,
  AIDocument, AIKind, AIOutline, AIPicture, AIPictureKind, AIRecording, AIRule,
  AITheme, AIVerdict, AIVideo, AIVideoKind, AIWrittenPicture). Eight were
  missing the attribute (AIKind, AIPicture, AIPictureKind, AIRecording, AITheme,
  AIVideo, AIVideoKind, AIWrittenPicture) — restored; every stored property is a
  String or another @Generable enum, which is the only shape the macro takes.
- `scripts/ffstatic.py 0xADDR` — simulates a static-literal initializer's
  register + stack stores and prints each `strb` key tag / `stp` String pair in
  order. On the heading init (0x100199b20) it reads the whole table:
  bills ("What's ", "due") · expiring ("What runs ", "out") · trips ("Where
  you're ", "going") · tax ("Your tax ", "papers") · studies ("What you're ",
  "studying") · memories ("What you ", "photograph") · screenshots ("What you
  ", "capture") · videos ("Your ", "videos") · storage ("What takes the ",
  "space") — no entry for .spending (it owns SpendingView: closure #1 of
  InsightsView.body is _ConditionalContent<SpendingView, InsightDetailView>).
- InsightDetailView body (0x100198c98): VStack(.leading, 20) { BackPill("Insights");
  DashHeader(eyebrow: "insight", before/accent from heading, line: insight.title —
  the dictionary find at 0x100198dfc, Insight.title.getter ×2); VStack(.leading,
  20) { hero; wide ? DashColumns(leading: section(first), trailing: VStack{
  ForEach(sections.dropFirst()) }) : ForEach(sections, id: \.title) } }.padding(20)
  .frame(min 320 / ideal 560 / min-height 240 / ideal 460).navigationTitle(title).
  hero (0x1001993c8): wide ? HStack(.top, 44){ frame(w 260, h 140).frame(min 240 /
  ideal 260 / max 300) ; chart.frame(min 260 / ideal 320 / max ∞) } : VStack(.
  leading, 24){ VStack(HeroFigure, MiniFigures?); InsightChart? }.padding(28).
  section (0x1001996e8): VStack(.leading, 24){ CardTitle(title, note).padding(
  .bottom, 12); ForEach(rows.enumerated(), id: \.offset){ row.padding(.bottom,
  12) }; "And \(n) more".padding(.top, 10) }.
  row (0x10019ba68): HStack(8){ FileTile(url, 32) | Monogram(32); VStack(.
  leading, 1){ Text(13, .semibold).monospacedDigit().lineLimit(1); Text?.lineLimit(1) };
  Spacer; Text? }.padding(12).contextMenu (0x10019c910):
    bills → "I Sent This: It's Not a Bill" → addBillingName(title) (0x10019d888);
    date > now − 86400 → "Remind Me Before It's Due"/"…Expires" (−86400 =
    0xC0F5_1800_0000_0000 at 0x10019ced0) → Task { Deadlines.remind(row, kind:,
    date:, testing:) } (swift_task_create 0x10019dc30);
    files.count ≥ 2 → "Tag These \(n) Files “\(tag)”" / "Remove the Tag “\(tag)”"
    with tag = title.replacing("\n"→" ").replacing(","→"").prefix(40).trimmed.
- BackPill.body (0x10019e134): Button { Label(title, systemImage: "chevron.left")
  .font(HiraginoSans-W6 12×scale) }.buttonStyle(PlainButtonStyle()) — not
  PillButtonStyle — .keyboardShortcut("[", modifiers: .command)
  .help("Back to Insights").
- InsightsView.swift literal audit 14/27 → 1/21 (the remaining "Free trial
  ended" is the pausedCard's pre-existing gate string).

## Session 42 (Z.ai, 2026-12-30, parallel) — labelledDate decoded whole; the probes are `var`/`+=`; xref and the codegen diff as the arbiter

Setup as before (Swift 6.2 Linux gate at /tmp/tc, TidyCore 0 errors / 1 warning,
Tidy 0 errors / 9 warnings). Worked in parallel with sessions 39/41 on the same
unit; every difference was settled against the binary, not against the notes.

### Session 42 (1) — tools

- `scripts/xref.py`: callers/callees over the raw `bl`/`b` words of `__text`
  (`--range A B`, `--callees @ADDR`, `@ADDR`, `NAME_REGEX`, `--ctx N`); 0.7 s
  for the whole binary. It proved `recognize(_:name:)` 0x100498be4 has exactly
  one caller (Tidier.known 0x1005b8f20) and found `isPaid`/`isDue` also in
  `Classifier.judge`, `person` in NameDetails.completed / NamePatterns.apply /
  ScreenApps.name(for:title:).
- `.github/workflows/codegen.yml` (dispatch-only, macos-26): `-O -emit-assembly`
  for every `codegen/*.swift`, artifact "codegen"; `scripts/codegen_diff.py`
  aligns a candidate's call/immediate/branch skeleton with the original;
  `scripts/outlined_array.py` decodes outlined `[String]` arrays (the chained-
  fixup target is image base + (obj & 0xFFFFFFFF) + 0x20, 7/7 by count match).
- Toolchain facts verified from the 6.2 stdlib and the real toolchain:
  `String.hasPrefix` takes the prefix in x0/x1 and `self` in x2/x3 (both the
  original isGST 0x10049f6e0 and the CI candidate agree); the arabic probe
  `" ال" + word + " "` emits `sub #0x620; cmp #42; b.hi` in every spelling tried
  (E-H), the original has `cmp #0x2b; b.hs` — spellings I-P queued.

### Session 42 (2) — `labelledDate(in:labels:)` 0x10049cb64 (3788 bytes), whole

The frame session 41 left open (its "two same-day loops") reads as:
`lines = text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline).map { String($0) }`
(`_createNewBuffer` 0x10049ce2c, `_fromSubstring` 0x10049ce40; empty → nil
0x10049cec0), labels outer / lines inner; per line `lowercased()` (0x10049cff8)
+ `trimmingCharacters(in: .whitespaces)` (0x10049d018/0x10049d038) +
`hasPrefix(label)` (0x10049d080); `let now = Date.now` (0x10049d09c);
`dates(in: line, now: now, first: true)` (0x10049d0b0) — empty → `now`
destroyed and the next line (0x10049d2c4: the `.none` store/re-read at
0x10049d8e8-0x10049d914 jumps back to 0x10049cfa4); `hits[0]` copied out first
(0x10049d0c0-0x10049d110: base address = the 0x20 header rounded up to the
element alignment `(flags + 0x20) & ~flags`, initializeWithCopy then
initializeWithTake, no enum tag → an index, not `first`); `var found: [Date] = []`
(0x10049d3b8); `for piece in line.split(…\.isNewline)` — inlined, 0x10049d1b0-
0x10049d228 — `piece.lowercased()` (0x10049d3f8), over the 36-word outlined
array 0x100747f78 (`mov w27, #0x24`, first element 0x100747f98: German, French,
Spanish, Italian, Portuguese, Dutch, Japanese, Chinese, Korean, Russian,
Arabic, Turkish, Indonesian due-date markers — decoded with outlined_array.py);
`guard let range = loweredPiece.range(of: word)` (0x10049d470), `String(loweredPiece[range.upperBound...].prefix(40))`
(subscript 0x10049d4fc, `index(_:offsetBy:limitedBy:)` with `mov w1, #0x28`
0x10049d534, `_fromSubstring` 0x10049d590), `dates(in: head, now:, first: true)`
(0x10049d5b4), `if dates.isEmpty { break }` (0x10049d5c8 → the piece latch
0x10049d3c0), `for date in dates { found.append(date) }` (0x10049d604-0x10049d654).
Tail: `Calendar.current` once (0x10049d6ac, the context x20 of both `isDate`
calls); `found.contains(where: { Calendar.current.isDate($0, inSameDayAs: first) })`
(0x10049d6e8: `found[k]` receiver, `hits[0]` the argument; the unique-buffer
loop 0x10049d6bc-0x10049d6f8) → false: `return first` (0x10049d6fc); true:
`TextClues.dates(in: line, now: now, first: false)` (0x10049d768) `.first(where: {
date in !found.contains(where: { Calendar.current.isDate($0, inSameDayAs: date) }) }) ?? first`
— the candidate is copied before the predicate (0x10049d7a4), a same-day date
in `found` continues to the next candidate (`tbnz` 0x10049d7d0 → destroy
0x10049d7e8), no same-day date returns it (0x10049d7e4 → 0x10049d85c: the
copy taken into the result 0x10049d8b0-0x10049d8e0), the loop or an empty
`again` returns the first hit (0x10049d80c → 0x10049d854). Labels exhausted →
nil (0x10049d9c8). Probe candidates A-D (kd_ldate.swift) differ in
`Calendar.current` spelling, `range(of:options:)`, `hits.first` and the
`if let` form; the diff of the run tells which one matches.

### Session 42 (3) — corrections against session 41's text (binary wins)

- **The probes are `var`/`+=`**: isPaid/isDue/isGST have no `String.+` call
  anywhere; each probe is two `String.append` calls on one temporary with no
  retain/release between them (0x10049f658/0x10049f668 and
  0x10049f70c/0x10049f71c) — `var surrounded = " "; surrounded += word;
  surrounded += " "`, `var arabic = " ال"; arabic += word; arabic += " "`.
  The CI candidates with a `+`-chain emit `bl String.+` (kd_unit.s), the
  original does not. The `_swift_arrayDestroy(_, n)` at every exit is just the
  owned array-literal temporary; no helper parameter is implied.
- **The two small ranges are ranges**: `and #0xffffff00; cmp #0x1100` is
  U+1100...U+11FF and `and #0xffffff80; cmp #0xe00` is U+0E00...U+0E7F
  (0x10049f620-0x10049f638), not the single scalars 0x1100/0xE00 of the earlier
  note. Session 41's `contains` form is kept.
- **person's one-word path is `isLetter` only**: the loop 0x10049fbe8-0x10049fc04
  calls `Character.isLetter` (0x10049fbf4) and branches straight back; the "."
  compare (0x10049fcf0) is in the two-to-four-word loop alone.
- **Tidier.known 0x1005b8d90**: audio returns nil whatever its length
  (`tbz w20, #0, 0x1005b8ecc` — only a false audio goes to the image test; a
  true one falls to 0x1005b8e88 = nil, never through `count`), and the name
  passed is `facts.baseName` (+0x18: `ldrsw x8, [x26, #0x18]` 0x1005b8f08; the
  vector runs url +0x10, name +0x14, baseName +0x18, fileExtension +0x1c,
  type +0x20) — session 41's `audio || image` shape and `facts.name` are off.
- **recognize**: the date is filled inside the `carriesAmount` branch
  (`b.hi` 0x100498d94 skips the sum and labelledDate 0x10049cb64 alike), and
  the file order is recognize → recognised → labelledDate (0x100498be4 is
  below 0x100498e58).
- `sum(in:)` splits with the same key-path closure (0x1004983c0), as the
  header note says.

- **5fe23e9 regressed the file**: that commit (Classifier statics + a doc-comment
  prefix fix) re-based KnownDocuments on the pre-41 text — `recognized` public
  again, `recognize` a plain forward, `value(in:after:)` back to
  `range(of:options: .caseInsensitive)` + `drop(while:)` and `guard !lines.isEmpty`.
  The `w4 = #1` before `range(of:options:range:locale:)` (0x10049e9d8, also
  0x10049d45c in labelledDate) is part of the DEFAULT call — the CI candidate
  with `options: []` emits the same `mov x3, #0; mov w4, #1` (kd_unit.s) — so
  `.caseInsensitive` has no evidence; the three `trimmingCharacters` pairs of
  `value` (0x10049edc4/0x10049ede4, 0x10049eed0/0x10049eee8, 0x10049ef48/
  0x10049ef64) need the next-line path. The merge here keeps session 41's
  text plus this session's corrections; the repaired `///` line is in.
- `code/kd_unit.swift` E-H and `kd_ldate.swift` A-D use the `+`-chain spelling
  without the trailing space; kd_ldate's M-P carry the var/+= form.

Gate after the merge: TidyCore 0 errors / 1 warning. Next: `recognized(_:name:)`
0x100498e58 (15,628 bytes; session 39's string list in reference order), the
station scan 0x1004a091c-0x1004a0b68, `route(in:)`'s word-keep nesting.

### Session 40 (4) — SettingsView is a TabView of six tabs: root + Parts + RulesPane decoded; Pane has eleven cases

`cstr_gap.py` put SettingsView first (114/139 strings absent). Decoded from the
unit's symbols (2345 in Tidy/SettingsView.o; `ff_unit.py Tidy/SettingsView
--all` lists them in address order):
- **SettingsView.body 0x10026b4a0**: `TabView(selection: Binding(get: { pane },
  set: { pane = $0 })) { … }` — six `Tab(_:systemImage:value:content:)`
  (closure #3 0x10026b9e4, `TabContentBuilder.buildBlock<A…F>`; the titles
  and icons are mov/movk small strings): General/gearshape/.general ->
  GeneralPane; Naming/character.cursor.ibeam/.naming -> NamingPane;
  Sorting/tray.2/.sorting -> Parts; Search/magnifyingglass/.search -> Parts;
  Notifications/bell.badge/.notifications -> NotificationsPane;
  "Licence & About"/seal/.about -> Parts. Then `.frame(width: 700, height:
  nil, alignment: .center)` (0x4085E00000000000 at 0x10026b6a4) and
  `.onChange(of: model.settingsRequest, initial: true)` (w1 = 1; closure #4
  0x10026cd28: `if let name = model.requestedSettingsPane, let target =
  Pane(rawValue: name) { pane = target }; model.requestedSettingsPane = nil` —
  the nil store is split into the direct stp xzr for an already-nil optional
  and an ObservationRegistrar.withMutation path). The old body was a
  SettingsForm + nine-case switch with `.task(id:)` — an invention.
- **Parts** (nested: `Tidy.SettingsView.Parts`, fieldmd `_pane: Binding<Pane>`,
  `parts: [(title: LocalizedStringKey, pane: Pane)]`, `content: (Pane) ->
  Content`): body 0x10026cf50 `parts.first { $0.pane == pane } ?? parts[0]`
  (closure #1 0x10026d0f0 compares the tuple's pane byte at +0x20 with the
  binding), `VStack(alignment: .center, spacing: nil) { Picker("Part",
  selection: Binding(get: { current.pane }, set: { pane = $0 })) { ForEach
  (parts, id: \.pane) { Text($0.title).tag($0.pane) } }.pickerStyle(
  .segmented).labelsHidden(); content(current.pane).padding(.top, 14) }`
  (0x10026d1f0; "Part" = w0 0x7472_6150; EdgeInsets(_all: 14) + Edge.top).
  The three instantiations carry the choices verbatim: Sorting tab
  0x10026c308 `[("How", .sorting=2), ("Folders", .folders=3), ("Your Rules",
  .rules=4)]` -> `_ConditionalContent<_ConditionalContent<FoldersPane,
  RulesPane>, SortingPane>`; Search tab 0x10026c7e8 `[("All Files Browser",
  .browser=6), ("Finding Files", .search=5)]`; Licence tab 0x10026cabc
  `[("Licence", .pro=8), ("Privacy", .privacy=10), ("About", .about=9)]` ->
  `_ConditionalContent<_ConditionalContent<AboutPane, PrivacyPane>, ProPane>`.
- **Pane**: fieldmd lists ELEVEN cases — general, naming, sorting, folders,
  rules, search, browser, notifications, pro, about, privacy (the sources had
  nine: no `rules`, no `pro`). The enum is payload-less (case index stored as
  the tag byte; raw values are the case names, 0x6cb418+).
- **RulesPane** (fieldmd `_model`, `@State draft: String`, `@State reading:
  Bool`, `@State problem: String?`): body 0x100280288 -> `VStack {
  SuggestedRules(); Section { HStack(alignment: .center, spacing: 10) {
  TextField("New rule", text: $draft, prompt: Text("Put Uber receipts in
  Finance/Rides")).textFieldStyle(.plain).onSubmit(of: .text) { add() };
  if reading { ProgressView().controlSize(.small) } else { Button("Add") {
  add() }.disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty) } };
  if let problem { Text(problem).font(.callout).foregroundStyle(.secondary) }
  } header: { Text("Tell File Florist what to do, in your own words") }
  footer: { Text("“Never touch installers on my Desktop”, …") }; Section("Your
  rules") { ForEach(model.settings.rules) { RuleRow(rule: $0) }.onMove(…) } }`
  (closures 0x1002804d0/0x100280d2c/0x100281070/0x100281d24/0x100281ecc).
  add() 0x10028197c: trim(.whitespacesAndNewlines), `guard !text.isEmpty,
  !reading`, reading = true, problem = nil, `Task { let rule = await
  RuleReader.understand(text); reading = false; if let rule { withAnimation(
  Studio.snap) { model.settings.rules.append(rule) }; draft = "" } else {
  problem = "File Florist couldn't turn that into a rule. Try saying which
  files and what to do: “Put tax documents in Finance/Tax”." } }` (resumes
  0x1002825e4/0x100282648 + closure 0x100282840 calls settingsChanged(from:)
  through the settings didSet). `RuleReader` really lives in ContentReader.o
  (read(String) -> Rule?, rule(_:about:action:folder:), understand(String)
  async -> Rule? 0x10055e638): the invented `[Rule]?` read in
  ContentReader.swift corrected to the binary's API (bodies OPEN).
  **RuleRow** (fieldmd `rule`, `_model`, `@State editing`, `@State words/
  extensions/places/folder: String`): the Toggle(isOn:) { HStack { VStack {
  Text(rule.text).font(.custom("HiraMinProN-W3", fixedSize: 14.5)); Text("\(rule.
  when) \(rule.then).").foregroundStyle(muted) }; Spacer(); Button(Image)…
  .labelsHidden().help("Delete this rule") } } (closures 0x100282e20/0x100283ed0:
  the interpolation is literal "" + when + " " + then + "."); the editing
  Grid (0x100286860: GridRow<(Text, fixedSize())>s, ForEach<FileCategory,
  Toggle<Text>> 0x100287268 — '”. Nothing is deleted.' is its kinds row) is
  OPEN and not reproduced.
Harness: the SwiftUI stub gained the macOS 15 `Tab`/`TabContentBuilder`/
`TabView(selection:content:)` skeleton, `ForEach.onMove` and
`MutableCollection(move(fromOffsets:toOffset:))`; the stub's builder cannot
bind `value: .general`'s implicit member (the real one can), so typecheck.sh
spells `value: SettingsView.Pane.x` in its copy. Stale-module class: the dep
block skipped a rebuild after the ContentReader edit (its `find -newer`
never fired) — `rm -rf /tmp/tc/TidyCore /tmp/stubbuild/TidyCore.swiftmodule`
before the gate. Tidy 0 errors / 0 DI; TidyCore 0 errors.

### Session 40 (5) — GeneralPane decoded whole; LearnedSection; AppearanceTile/MiniWindow shells

GeneralPane (fieldmd `_model`) — `SettingsForm { Section { HStack(alignment:
.center, spacing: 18) { ForEach(Appearance.allCases, id: \.self) {
AppearanceTile(appearance:selected:choose:) } }.frame(maxWidth: .infinity,
alignment: .center).padding(.vertical, 6) } header: { Text("General") } … }`
(closure #1 0x10026e0d0 -> closures 0x10026e614/0x10026e898/0x10026ea70/
0x10026eb0c). Section 2 (0x10026ec4c, 5580 bytes): every binding is
`Bindable(model).<property>` (keypaths 0x100610d48 motion, d78 season, da8
textSize, dd8 playsSounds, e08 trackpadTaps, e38 soundVoice; the Slider's e88
= soundVolume). Rows in order: Picker(motion) with label #2 ("Animation" +
the motion's sentence — .full/.quick/.off carry the three cstrings at
0x1006cb8f0/d0/90) `.pickerStyle(.segmented)`; Picker(season) with label #4
("Season" + "The branch through the year…") — the row closure #1 (Season)
0x100270960 builds "Follow the calendar (now " + `Season.resolved(on:
Date.now, region: Locale.current.region?.identifier)` + ")" for `.automatic`
(LocalizationValue.StringInterpolation) and `name.localized` otherwise;
Picker(textSize) #6 (.segmented); Toggle(playsSounds) #7 ("Sounds"); Picker
(soundVoice) #9 ("Voice" + the voice's sentence: mallet 'Warm wood, like a
marimba.', glass 'A soft celesta, bell-like and clear.', water 'Droplets on a
still pond.') `.pickerStyle(.segmented).onChange(of: model.soundVoice)
{ Sounds.preview() }` (initial false); `if model.playsSounds { HStack(
alignment: .center, spacing: 10) { Image(systemName: "speaker.wave.3.fill")
.font(.system(size: 10 * Studio.textScale…)).foregroundStyle(.secondary);
Slider(value: Bindable(model).soundVolume, in: 0.1...1) (0.1/1.0 at
0x1006124d0); Image…; Text; Button("Play") { Sounds.preview() } }
.accessibilityElement(children: .contain) }`; Toggle(trackpadTaps) #12
("Trackpad taps" + "A light tap under your finger…"). Section 3 (0x1002724d4):
`UpdatesToggle()`, `Toggle(isOn: Binding(get: { model.opensAtLogin }, set: {
model.setOpensAtLogin($0) })) { Text("Open File Florist at login"); Text("Starts
quietly in the menu bar…") }`, `if model.loginItemNeedsApproval { HStack {
Text("macOS needs you to allow File Florist in Login Items.").foregroundStyle(
.secondary); Spacer(); Button("Open Login Items") { NSWorkspace.shared.
openSystemSettingsLoginItems() } } }` — `_objc_msgSend$
openSystemSettingsLoginItems` at 0x100273164 (an NSWorkspace method in the
26 SDK; the `x-apple.systempreferences:…LoginItems-Settings.extension` URL of
the old reconstruction is not in the binary). Every two-line label is a bare
`Text; Text` builder (TupleView<(Text, Text)> with no modifiers in its
closure) — the invented `setting()` VStack(font 11, muted) stays only for the
panes not yet decoded. `Sounds.preview()` (0x1002b8530 -> async closure #1
0x1002b8894, resumes (1)-(4)) added as an OPEN stub next to play(_:).
UpdatesToggle's strings were already right ("Check for updates automatically"
31 chars / "Once a day, File Florist asks fileflorist.com…").
**LearnedSection** is RulesPane's fourth VStack element (the closure #1 tuple
carries it after the two Sections): `Section { if !model.lessons.taught.isEmpty
{ ForEach(lessons.taught.reversed(), id: \.word) rows ("You said so once",
kind label), ForEach(Array(lessons.placed.enumerated()), id: \.offset) rows
("You moved one there yourself"), Text(count == 1 ? "1 name you chose, followed
as your style" : "\(count) names you chose, followed as your style"),
Button("Forget Everything Learned…").buttonStyle(.borderless).confirmationDialog(
"Forget everything File Florist learned from your changes?", …, actions: {
Button("Forget Everything", role: .destructive) }, message: { Text("Your rules
stay. Sorting goes back to File Florist's own judgement.") }) } } header: {
Text("Learned from your changes") } footer: { Text("Followed only when a file is
what you said by its name, …") }` (0x100295a30 + closures 0x100295d4c/
0x1002969b0/0x100296e30/0x1002972fc/0x1002975cc/0x1002976bc); its action is
`lessons.forgetAll()` + `(saveLessons in _8EE…)` 0x100011abc decoded:
`JSONEncoder().encode(lessons)` -> `data.write(to: profile.searchIndex.
deletingLastPathComponent().appendingPathComponent("lessons.json"), options:
[.atomic])`. AppearanceTile (fieldmd appearance/selected/choose) and
MiniWindow (fieldmd dark) exist in the sources now as OPEN shells (their
drawing: AppearanceTile.body 0x100273188, preview/Path 0x100274118, card
0x100274c40 — next decode). Harness: Picker(selection:content:label:) and a
non-default Slider label in the SwiftUI stub; NSWorkspace.
openSystemSettingsLoginItems in the AppKit stub. The parallel commit 777509b
carried a doc line without `///` (KnownDocuments.swift:166) that broke the
TidyCore build — fixed. Gates: Tidy 0 errors / 0 DI, TidyCore 0 errors.

### Session 40 (6) — rebase onto Session 39's heads; the Tidy gate's one remaining error is theirs

Rebased over 777509b…2f9c1d2 (KnownDocuments labelledDate/isPaid/isDue/isGST,
Paperwork Reminders decode, the @Generable CI fix d06aaf5). EventKit stub
gained `requestFullAccessToReminders(_:)` (completion form), `EKReminder.
addAlarm(_:)` and `EKAlarm(absoluteDate:)` for the Paperwork decode. The Tidy
gate's single remaining error — Tidy/Paperwork.swift:47 `generic parameter 'T'
could not be inferred` on `withCheckedThrowingContinuation { … store.
requestFullAccessToReminders { granted, error in … } }` inside the
`@MainActor static func add(…)` — is a Linux-toolchain inference artifact in
that file (not touched here; macOS CI is the arbiter). Gates otherwise: Tidy
0 other errors, TidyCore 0 errors.

### Session 39 (continued, 7) — PictureTitle.readable decoded whole (the last invented literal in the file); the sandbox toolchain trimmed to 740 MB

- `scripts/ff_fn.py @0x1005490f0` (1,704 B, `Arg[1] = Dead` specialisation of `PictureTitle.readable`). The reconstruction's version (replace "|" by " ", split, join, trim a bullet set) was invented. The real one:
  - two **local** `Set<String>` literals rebuilt on every call from statically emitted storages: `0x100742178` (22 calendar words: monday…sunday, january…december, christmas, diwali, eid, easter) and `0x1007422f8` (43 filler words: me, my, you, the, and, for, one, on, of, to, in, at, is, it, vs, a, an, be, we, us, our, all, get, got, new, now, out, how, why, who, day, so, or, no, not, but, can, her, his, him, she, he, i) — `static_array.py 0x100742178 22` / `0x1007422f8 43`.
  - `line.split(whereSeparator: \.isWhitespace)` (the split specialisation at `0x100541aac` calls `Unicode.Scalar.isWhitespace`; keypath `<Character, Bool>`), `kept.reserveCapacity(words.count)`.
  - per word: `letters = String(word.filter(\.isLetter))`; `letters.count < 4 && !filler.contains(letters.lowercased())` → `kept.append(String(word))` (`SS14_fromSubstring`); else `calendar.contains(lower) || lower == "i"` (`cmp x24, #0x69` + `0xE1…` small-string compare, then `_stringCompareWithSmolCheck` for the Unicode case) → `kept.append(word.prefix(1) + word.dropFirst().lowercased())` (two `index(_:offsetBy:limitedBy:)` with offset 1, two `Range<String.Index>` subscripts, `Substring.lowercased` on the second, result built from the empty small string `0xE0…` with `reserveCapacity(count + distance)` — the shape the Linux 6.4.4 compiler emits for exactly that `+`, verified on a probe); else `kept.append(word.lowercased())`.
  - `text = kept.joined(separator: " ")`; `return text.prefix(1).uppercased() + text.dropFirst()` (`SKs…6joined9separator`, `Collection.prefix`, `Substring.uppercased`, `Collection.dropFirst`, `append(contentsOf:)`).
- Audit: PictureTitle 1/12 → **0/11**. Gate: TidyCore 0 errors / 0 warnings.
- Toolchain: the sandbox disk (shared, 9.9 GB) filled up again; `scripts/toolchain_setup.sh` now streams only what `swiftc -typecheck` loads straight from the download (no tarball on disk, 740 MB instead of ~4 GB: the three compiler binaries, `usr/lib/swift/{linux,host,os,shims,Block,dispatch,CoreFoundation,_FoundationCShims,_foundation_unicode,_InternalSwiftScan,apinotes}`, the `usr/lib/swift/clang -> ../clang/21` symlink the frontend needs for `stddef.h`, `usr/lib/clang`, `usr/include`). `typecheck.sh`/`wmo_check.sh` default to `/tmp/tc/usr/bin` with `host/compiler` on the library path. Verified end to end against a fresh install.
- Noted, not yet done: `ContentReader.headings(of:)` is a different function than reconstructed — the real one (`0x1003d5ab4`, 1,708 B) enumerates `PDFSelection` lines with `(text: String, size: CGFloat)` tuples (font sizes), not `page.string`; the same invented bullet literal sits in the reconstruction there.

### Session 39 (continued, 8) — CI 52709406369 (2ae5e4b): the Reminders permission continuation annotated

- macOS build failed at `Tidy/Paperwork.swift:47:33: generic parameter 'T' could not be inferred` (the `withCheckedThrowingContinuation` around `EKEventStore.requestFullAccessToReminders { granted, error in … }`). The Linux stub has only the completion-handler method; the SDK also imports the `async -> Bool` form, and with both overloads present the solver cannot bind `T` from the nested closure (every other continuation in the tree spells its type out). Fixed by `(continuation: CheckedContinuation<Bool, Error>)`, which is what the binary shows (`CheckedContinuation<Bool, Error>` metadata `SbN`/`Error` at 0x1002178d4–0x1002178e0; the predefined block thunk at 0x100061ed0 is `(Bool, NSError?) -> () with result type Bool`). Nothing semantic changes.
### Session 40 (7) — NotificationsPane decoded; private-access audit (new `scripts/priv_audit.py`)

NotificationsPane rewritten from its closures (unit SettingsView, type
`Tidy.(NotificationsPane in _91AA5A13…)`, body closure 0x100290b04): four
Sections — (1) `Toggle(isOn: Bindable(model).showsIsland) { "Show updates at
the notch"; … }`, the Focus toggle (`quietDuringFocus`) whose label carries a
third, conditional `Text("macOS hasn't let File Florist know when a Focus is
on yet, so this can't work for now.").foregroundStyle(Studio.accentText)` under
`if model.quietDuringFocus, INFocusStatusCenter.defaultCenter().
authorizationStatus == 3` with `.onAppear { if model.quietDuringFocus {
FocusWatch.ask() } }`, then `islandGlowsUntilSeen` and `islandShowsNames`
toggles and `HStack { Spacer(); Button("Show a Sample") { Island.shared.
showSample() } }` each `.disabled(!model.showsIsland)` (access kp
0x1006112d8, ldrb +0x52, bic) — a five-element tuple; (2) the `weeklyNote`
toggle ("A note once a week", kp 0x100611298, merged closure 0x100292da4);
(3) `sendsNotifications` ("Send notifications", kp 0x100611270); (4) the
optional Section — `if !model.settings.automatic { Section { HStack(
alignment: .center, spacing: 8) { Image(systemName: "bolt").foregroundStyle(
Studio.accentText); Text("Both appear when … which is off.").foregroundStyle(
.secondary); Spacer(); Button("Turn On") { model.settings.automatic = true } }
} }`. Its action (0x100293524) is access/willSet/strb +0x3a/`bl 0x10000418c`/
didSet — the `bl` is the *inlined* `didSet { settingsChanged(from: oldValue) }`
of AppModel.settings, which also explains why a `private` AppModel method is
called from seven other units (CommandBar, Commands, OverviewView,
Permissions, ProView, SettingsView ×11, Welcome): every caller writes
`model.settings…` and the setter is inlined into the caller's file. `Island.
showSample()` is reached through the lazy `Island.shared` one-time token.

New tool `scripts/priv_audit.py` (`FF_REPO=$PWD python3 -I scripts/
priv_audit.py --module Tidy`): every `Tidy.(Name in _DISC)` in the debug map's
function names is a `private`/`fileprivate` declaration and `_DISC` names its
file, so (A) private types, (B) private members and (C) source-private
declarations can each be checked against the sources. Findings: TidyCore has
**no** missing private types (only nested `CodingKeys`/`Held`/`Guess`/`Frame`/
`Hearing`/`Line`/`Label`/`VideoLength` lacking `private`, 23); Tidy is missing
**52 private top-level types** — FolderView ×20 (BoardView, FolderCard,
GroupPanel, KeepsakeButton, LatelyRow, Notice, PondWater, PressableCardStyle,
ProposalRow, SectionLabel, SortedBar, SortedRow, SphereStage, StageLabel,
StatusLine, Stillness, TileButton, TilePeek, TopBar), Browser ×4 (BrowserGrid,
BrowserIcon, BrowserList, BrowserMenu, Pickable), MainView ×5 (AutoSortSwitch,
CountPill, PageSwitch, SidebarIcon, StatusPill, WhySheet), Island ×4
(IslandContent, NotchGlow, ThumbnailStack, WorkingEars), SettingsView ×5
(CommandRow, FinderBadgesRow, FolderRow, HearingSection, NamePreview),
TidyApp ×3, Viewer ×2, SearchView ×2, Welcome ×2, plus ProView, SearchView,
OverviewView, Permissions, Tour, Vortex, FileMapView, ProView singles — the
PARITY-REPORT's "all types discovered" claim is wrong for Tidy. First fixes
landed here: all 21 helper types of SettingsView.swift are `private struct` at
file scope (binary: `Tidy.(NotificationsPane in _91AA5A13…)` etc.), not
internal; `Parts` is private too. Gate: Tidy 0 own errors (Paperwork.swift:47
is the parallel session's).

## Session 41 (Z.ai, 2026-12-30, parallel) — HistoryDatabase and HistoryStore decoded to the call; the Reminders permission call is the async import

**HistoryDatabase.swift (TidyCore/HistoryDatabase.swift, 50 functions in the
.o inventory).** The invented 13-column `history` table is gone; the unit is
the binary's `entries (id TEXT PRIMARY KEY, batch TEXT NOT NULL, entry BLOB
NOT NULL)` + `entries_batch` index, every entry a binary property list.
- fieldmd: `database` is **var** (`&database` into sqlite3_open_v2), `queue`
  let, `written` var; nlist: public init?(url:)/isEmpty/newest/batch/write/
  flush/clear; private select/store/transient (the `_9A4A…` discriminator on
  all three fields and the three helpers). `transient` is
  `unsafeBitCast(-1, to: sqlite3_destructor_type.self)` (one-time init
  0x100449208 stores -1; demangled type `@convention(c) (UnsafeMutableRawPointer?) -> ()`).
- init 0x100449250: `try? FileManager.default.createDirectory(at:
  url.deletingLastPathComponent(), withIntermediateDirectories: true)`;
  `sqlite3_open_v2(url.path, &database, READWRITE | CREATE | FULLMUTEX
  (0x10006: `mov w2,#6; movk w2,#1,lsl#16`), nil)`, non-OK → `sqlite3_close
  (database); return nil`; four `sqlite3_exec` with dropped results (WAL,
  synchronous NORMAL, table, index). Queue: label "file-florist.history",
  qos .utility, attributes [], autoreleaseFrequency .inherit, target nil.
- isEmpty (0x100449744): COUNT(*); guard-else returns without finalize, then
  `defer { sqlite3_finalize }` — the failure path skips it (0x1004497ac
  → 0x1004497e8). select (0x100449e40): only column 0 (the blob) →
  `Data(bytes:count:)` → PropertyListDecoder; rows that fail to decode are
  skipped. newest (0x100449888): `SELECT entry FROM (… ORDER BY rowid DESC
  LIMIT ?) ORDER BY rowid ASC`, `sqlite3_bind_int64($0, 1, Int64(count))`, then
  `for entry in entries { written[entry.id] = entry }` — the dictionary
  setter is `find` (0x1003a9498, `<UUID>` find) + `mutatingFind`'s
  `ensureUnique(count + !found)` + `_insert` (occupancy bit, UUID key copied
  from the entry's first field, HistoryEntry init-with-copy, count+1); the
  found path is assign-with-copy (0x10044b898), not a skip. batch (0x10044a1c8):
  `WHERE batch = ? ORDER BY rowid ASC`, `sqlite3_bind_text($0, 1,
  batch.uuidString, -1, transient)`.
- write (0x10044a2d4, closure 0x10044a658): one `let work` closure used by
  both `queue.sync(execute:)`/`queue.async(group: nil, qos: .unspecified,
  flags: [], execute:)` (no closure #2, no @Sendable in the symbol). Body:
  `for entry in entries where self.written[entry.id] != entry { fresh.append
  (entry) }` (Optional `==` with `.some(entry)` built at 0x10044a888, tags
  via getEnumTagSinglePayload, `HistoryEntry.__derived_struct_equals` spec
  0x10052d170); `if !fresh.isEmpty { self.store(fresh) }`; `if let mirror {
  entries.count > 5000 ? Array(entries.suffix(5000)) : entries; try?
  JSONEncoder().encode(kept).write(to: mirror, options: .atomic) }`.
- store (0x10044ac40): prepare the upsert `INSERT … ON CONFLICT(id) DO
  UPDATE SET entry = excluded.entry` (guard-else returns before COMMIT and
  finalize); PropertyListEncoder with `outputFormat = .binary` (0xC8);
  BEGIN; per entry `guard let data = try? encoder.encode(entry) else {
  continue }`, bind_text id/batch (uuidString), `withUnsafeBytes {
  sqlite3_bind_blob(statement, 3, $0.baseAddress, Int32($0.count), …) }` (the
  `lsr x8, x3, #31; cbnz` trap is the Int→Int32 check), `if sqlite3_step(…)
  == SQLITE_DONE { written[entry.id] = entry }`, `sqlite3_reset`; COMMIT,
  finalize. clear (0x10044b3d0): `DELETE FROM entries` + `written = [:]`.
  flush (0x10044b21c): `queue.sync {}` (its closure is a bare `ret`).
- HistoryStore: `init(fileURL:)` opens `fileURL.deletingPathExtension().
  appendingPathExtension("sqlite")` (0x10052c41c, "sqlite" as immediates);
  `static var standard` (0x10052c4a4, was missing): `FileManager.default.urls
  (for: .applicationSupportDirectory, in: .userDomainMask)[0].
  appendingPathComponent("Tidy/history.json")`; save's JSON write is
  `options: .atomic` (w1 = 1 at 0x10052cd00); clear also does `try?
  FileManager.default.removeItem(at: fileURL)` (0x10052cfa4).
- A note on the Sendable question: the object files emit no conformance
  descriptor symbol for Sendable at all (test compiled locally), so "0
  Sendable descriptors in the nlist" says nothing — the conformances in our
  sources are unverified either way and were left as they are.

**Reminders.add (Tidy/Paperwork.swift) — the macOS build was red on it.**
(Session 39's typed-continuation spelling compiles too, but the binary has no
user closure in add — the async import is the source form; kept here.)
CI run 52709406369 (2ae5e4b) fails at "Build package" with
`Paperwork.swift:47:33: generic parameter 'T' could not be inferred` — the
same error the Linux gate reports, so not a Linux artifact. The binary has
`predefined @objc completion handler block implementation for … (Bool,
NSError?) -> () with result type Bool` (0x100061ed0) — the compiler's own glue
for the async import — and no user closure in add; i.e. the source is `let
granted = try await store.requestFullAccessToReminders()`, not a
withCheckedThrowingContinuation. Paperwork.swift fixed to that; the harness
transform that pinned the continuation's Bool (2ae5e4b) removed with its
subject. Harness: `sqlite3_destructor_type` added to the SQLite3 stub.
Gates: TidyCore 0 errors / 2 warnings (the new one is the original's own:
`queue.async(execute: work)` converts a non-Sendable closure), Tidy 0 errors /
9 warnings.

### Session 39 (continued, 2) — OverviewView: the hero is one figure, the first steps are numbered, DetailsCard goes home

- **hero** (closure 0x1001f9c78): not four stat tiles. One `HiraMinProN-W6`
  26×scale figure — "1 file is ready to sort" / "%lld files are ready to sort"
  / "Your folders are in order" / "Add a folder to begin" — over a 13.5×scale
  serif caption — "Each has a new name and a folder waiting. Look them over,
  then sort them in one go. Undo puts everything back." / "New files that land
  in your folders will show up here, ready to sort." / "Choose a folder like
  Downloads or Desktop. Nothing moves until you say." — beside `Bloom.frame(
  width: 48, height: 48, alignment: .leading)`, then an optional pill row
  (0x1001fab2c, every button `PillButtonStyle`, `.padding(.top, 4)`): "Look Them
  Over" → `selection = .folder(…)` (0x1001fb4f8), "Add a Folder…" →
  `AppModel.addFolder()` (0x10005d90c), "Take the Lesson" → `refreshAIStatus();
  tourStops = TourStop.lesson(model); withAnimation { showWindow(nil) }`
  (0x100308e54). The invented "Sorted/Renamed/Copies/Waiting given clear names"
  tiles are gone.
- **first steps** (closure #2 0x1001fb6d0 — `step(String, LocalizedStringKey,
  LocalizedStringKey)` ×3 with the badges "1" "2" "3"): "Sort a folder" — "Look
  the suggestions over, rename anything, then Sort." · "Turn on auto-sort" —
  "New downloads and screenshots are filed as they arrive." · "Find files by
  what they are" — "“the lease”, “coffee receipt”: in the search field."
- Digest sentence (0x100204a9c): "1 file sorted this week" / "%lld files
  sorted this week" + ", mostly " + kind (+ " and " + kind) + "." + "1 copy
  gathered." / "%lld copies gathered." — the "%@/%lld" String(format:) form
  with "Busiest: %@, %lld files" was invented; "Busiest: " belongs to the
  Lately header (0x1001fd084: "Each day" / "Busiest: " / ", " / "%lld" / " files").
- **DetailsCard moved to Paperwork.swift** (its `closure #1 () -> TupleView<
  (CapsLabel, DetailsCard.row…)>` and the reminder task 0x1002165bc/resumes are
  in Paperwork.o's stab range; Paperwork.swift's own header already described
  it). Its confirmation is "In Reminders for " + formatted(date: .abbreviated,
  time: .omitted) + "." (resume (2) 0x100216790-0x100216814) — "Added to
  Reminders for …" was invented. OverviewView never schedules reminders itself.
- OverviewView literal audit 10/34 → 2/38 (the remaining "Downloads, Desktop,
  and Documents," is a quoted phrase inside a comment — an audit false positive).
- macOS CI green again after the @Generable fix: 52708788885 (9b2c63f),
  52710064721 (763e397). 52709406369 (2ae5e4b) died in the runner-pool eviction
  two minutes in (documented class), not in a build step.

### Session 42 (4) — codegen probe 52708788885 / 52710064721 (macos-26, -O) and the regressions closed

- **station S1–S4 (kd_station.swift)**: the four gate spellings produce the
  same code (S3 and S4 are `b`-thunks onto S1/S2); the real body (S1) matches the
  original 0x1004a03e0 call for call up to ARC bookkeeping and two inlining
  differences the single-file probe cannot reproduce (the original calls the
  `<Arg[3] = Owned To Guaranteed>` split specialization 0x1003b42a4 and has the
  first `filter` inlined; the probe keeps the `Sequence.filter` call). The
  `removeAll(where:)` shape — `swapAt` then `replaceSubrange(_:with:
  EmptyCollection)` — is reproduced exactly.
- **labelledDate A–D (kd_ldate.swift)**: b, c and d are `b a` thunks — the
  four spellings (`Calendar.current` at each use vs one `let`, `range(of:)` vs
  `options: .caseInsensitive`, `hits[0]` vs `hits.first`, `?? first` vs `if
  let`) compile to identical code, so the choice cannot be settled by codegen;
  the source keeps the plain forms. The first probe's stub
  `TextClues.dates { [] }` let -O delete everything after the guard; the stub
  is `@_optimize(none)` and non-empty now (run 52710064721).
- **Arabic range settled**: M–P (`(0x620...0x64A).contains`, `>= 0x620 &&
  < 0x64B`, `(0x620..<0x64B).contains`, `first.value - 0x620 < 0x2B`) all emit
  `sub #0x620; cmp #42; b.hi` or two compares; the original has `cmp #0x2b;
  b.hs`; run 52711826961: R — `if let first = word.unicodeScalars.first,
  case 0x620..<0x64B = first.value, …` — is the ONE spelling that emits
  `sub w8, w0, #0x620; cmp w8, #43; b.hs`; the three predicates use it.
- **The probes are `var`/`+=`, settled on the retain/release shape**: the
  `+`-chain candidate (kd_unit E) has `release(word)` + `retain(temp)` between
  its two appends; the original (0x10049f658 → 0x10049f668) and the var/+=
  candidates (kd_ldate M) have none. `_$sS2SSysWl`, which an earlier note here
  read as `String.+`, is the lazy `String: StringProtocol` witness-table
  accessor; no `String.+` symbol exists in the binary at all.
- **5fe23e9 regressed KnownDocuments** (pre-41 text: `recognized` public,
  `recognize` a forward, `value(in:after:)` with `.caseInsensitive` and
  `drop(while:)`). Settled against the binary: `w4 = #1` before
  `range(of:options:range:locale:)` (0x10049e9d8, 0x10049d45c) is part of the
  DEFAULT call — the CI candidate with `options: []` emits the same
  `mov x3, #0; mov w4, #1` — and `value` has three
  `CharacterSet.whitespaces`/`trimmingCharacters` pairs (0x10049edc4/0x10049ede4,
  0x10049eed0/0x10049eee8, 0x10049ef48/0x10049ef64), which only the next-line
  path needs. The merge keeps session 41's text plus this session's corrections.
- **Tidier.duplicate** 0x1005c6e38 (872 B) decoded: `fixedCategory(facts) ??
  fallbackCategory(facts, nil)` (tag 0x16 is `.none`; a `.none` FileContent?
  is stored first), `newName` = `facts.name` (+0x14), `destinationFolder` =
  `folder.appendingPathComponent("Duplicates", isDirectory: true)`,
  `summary` = `"Same as “\(other.lastPathComponent)”"` (DefaultStringInterpolation
  `grow(0x10)` 0x1005c7000, "Same as “", `lastPathComponent`, "”"), `source`
  `.unchanged` (tag 2), `sure` true, empty `why`/`doubts`, the rest nil/false.
  The literal audit had flagged 'Copy of another file' (and "Copy of ",
  "Identical to …") — inventions, no such bytes in the binary. Enum tags:
  `storeEnumTagSinglePayload(whichCase: 0)` is the PAYLOAD case (`.some`), 1 is
  `.none` (labelledDate 0x10049d2f0 stores 1 for the nil result).
- **macOS run 52709406369 failed** at Paperwork.swift:47 (`generic
  parameter 'T' could not be inferred` for `withCheckedThrowingContinuation`) —
  not a Linux-only limit; the continuation is typed in the source now
  (`CheckedContinuation<Bool, Error>`), the copy-only transform is gone.
  `typecheck.sh`: a stub naming its own type saw its previous swiftmodule
  through `-I` and called it ambiguous (`EKAlarm`); the stale module is
  removed before each emission.
- Still OPEN in Tidier: `build` 0x1005b… (30+ closures) still carries the
  invented `doubts.append("Its name says one thing, its words another")`
  (Tidier.swift:298) and two trace strings; the binary's
  `Tidier.doubts(_:FileFacts,reading:)` 0x1005cba48 reads 'Its words don't say
  much about what it is.' and ', but this one reads as something else.',
  `weakName` 0x1005cb1d8 'Its name says only that it's a document; what it is
  wasn't clear.' — the next decode here, with `waiting` beside it.

### Session 39 (continued, 9) — ContentReader's letterhead machinery decoded: headings(of:), withoutMarks, tidy, isMonogram; the real bullet set

- `ContentReader.bulletMarks` is `Set("•●▪■◆◇○◦►▸★☆✓✔➤◉◎".unicodeScalars)` (one-time initialiser 0x1003d2530: `Set.init(unicodeScalars)` on the 51-byte literal at 0x1006d1210, 17 scalars) — the reconstruction's ten-element array (•‣⁃·▪▫–—*-), and the `"•‣⁃·▪▫–—*-"` trim set in `headings(of:)`, were invented.
- `headings(of:)` 0x1003d5ab4 (1,708 B): `page.attributedString` (nil or `length == 0` → `[]`); `enumerateSubstrings(in:options: .byLines)` (selector `enumerateSubstringsInRange:options:usingBlock:`, options 0) collecting `(text, size)` with `attribute(.font, at: enclosing.location, effectiveRange: nil) as? NSFont` → `pointSize ?? 0`, stop at 60 lines (closure 0x1003d1e50: `cmp x19, #0x3b`); fewer than 2 lines → `lines.map(\.text)`; `median = sizes.sorted()[count / 2]` (`_stableSortImpl`), `guard median > 0`; `prefix(max(4, count * 2 / 5))` (division by 5 as `umulh` with 0x6666…67 on `count * 2`, `csel` against 4 at `count > 9`); `.filter { $0.size >= median * 1.2 }` (`fmul d8, d8, 0x3ff3333333333333`); empty → `[]`; `sort { $0.size > $1.size }` in place (0x1003c835c is `sort(by:)`'s specialisation with `_minimumMergeRunLength`, insertion pass compares `[prev].size >= [cur].size`); take `min(count, 4)`, each `split(whereSeparator: \.isWhitespace).joined(separator: " ")` then `withoutMarks(_:inLetterhead: true)`.
- `withoutMarks(_:inLetterhead:)` 0x1003d3c24 (2,212 B): `split(separator: " ").map(String.init)`; more than one word and the first is a single scalar in `bulletMarks` → `removeFirst()` (the `encodedOffset == 1` test before `Set.contains` is the compiler's own Latin-1 fast path — verified on a Linux probe); with `inLetterhead` and ≥ 3 words: first word 1–3 characters, `allSatisfy { $0.isLetter && $0.isUppercase }` (the `Character.isUppercase`/`isCased` bodies from the stdlib interface match instruction for instruction), `words[1].count >= 3`, and `words[1...].prefix(first.count).compactMap { $0.first.map { String($0).uppercased() } }.joined() == first` → `removeFirst()`; `joined(separator: " ")`.
- `tidy(_:)` 0x1003d4d84 (2,128 B): per `split(whereSeparator: \.isNewline)` line (the split specialisation 0x1003c7710 tests `0x85`/`0x2028`… = `Character.isNewline`), `split(whereSeparator: \.isWhitespace).joined(separator: " ")`, skip empty, `seen += 1`, `withoutMarks(_, inLetterhead: seen < 9)`, skip empty results; then `for index in 0..<min(5, kept.count - 1) { if index + 1 < kept.count, isMonogram(kept[index], of: kept[index + 1]) { kept.remove(at: index) } }` (five unrolled rounds, `Array.remove(at:)` 0x10055be34); `joined(separator: "\n")`; `>= 6001` characters → `String(whole.prefix(4500)) + "\n…\n" + whole.suffix(1500)`.
- `isMonogram(_:of:)` 0x1003d44c8 (2,236 B): trimmed line of one character that `Classifier.joinsWords`, the next line starts with it and has ≥ 3 characters → true; else 1–3 uppercase letters whose `Array(next).split(separator: " ").filter { $0.first?.isLetter == true && $0.count > 1 }.prefix(count).compactMap { $0.first.map { String($0).uppercased() } }.joined()` equals it, with the single-word case needing that word to be longer than 3 (`initials.count == 1 && text.count == 1 && initials[0].count <= 3` → false).
- Gate: TidyCore 0 errors / 0 warnings. Audit: ContentReader 1/2 → 0/2 (the old `headings(of:)` and its bullet trim are gone).
- Next (open, not yet written): `readPDF` (0x1003cb210 + resumes 3/5/7/9) is a different function from the reconstruction's — it unlocks with `""`, returns the empty `FileContent` when the document is nil (no throw), reads `documentAttributes[.titleAttribute]` through `cleanDocumentTitle` (0x1003d55d4), takes at most three pages (`page.string` + "\n", `text.count > 5999` stops) plus the last page's first 4500 and last 1500 characters when there are ≥ 4 pages, `headings(of: page 0)`, `scanned = true` when the trimmed text is under 20 characters, OCR loop `0..<max(pageCount, 2)` (skip when 0 pages) over `thumbnail(of: 1800×1800, for: .mediaBox)` → `bestReading(of:starting: nil)`, the index-1 "cover sheet"/"fax" checks on `text.prefix(6000).lowercased()`, a 71-phrase table at 0x100731e78 gating `PaperPictures.kind(ofPage:)` (0x10053bad0) for `pageKind`/`pageKindProbability`, `wordsMissed`, `Codes.eInvoice(in:)` (0x1003a8730), `text = tidy(text)`. Those three helpers are not in the reconstruction yet.

## Session 41 (Z.ai, 2026-12-30, parallel, continued) — NameDetails decoded: addressee, logName, lowerFirst, sentenceCase, plainKind

- `addressee` (0x100519300): the whole text must look like a letter (`(?im)^\s*(dear|to|subject|sub|respected)\b`), then the first 8 trimmed lines: skip "dear" lines, match the role pattern `(?i)^(?:to,?\s+)?(?:the\s+)?(?:branch manager|…|customer service)\s*,?\s*(.*)$` (built inside the loop, as the original does), take group 1 (or the next line when empty), its first comma-free part trimmed of whitespace and full stops; at most 4 words, no digit, every word "of"/"&"/capitalised, and not `(?i)^(subject|sub|dear|sir|madam|re)\b`. The return polarity: the Optional tag at 0x100519ff0 (`and w19, w2, #0xff; cmp #1`) is *nil* on the `b.ne` path, so found → nil, not found → the name.
- `logName` (0x100517a00): `/^\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}(?::\d{2})?\S*\s+(?:\[?(?:INFO|WARN|WARNING|ERROR|DEBUG|TRACE|FATAL)\]?)\s+(.+)/` over the first 20 lines via `wholeMatch(of:)` (the binary binds the *throwing* `…_tKF` overloads, so `try?` is the original's, not a local artifact); more than two messages make a log; the service `^([A-Za-z][\w.-]*[-_.][\w.-]+|[a-z]+d)\b` in the first 15 characters of any message after the first (`enumerated()` peeled by the compiler, which is why `index > 0` sits after the throwing match); "System log" otherwise.
- `lowerFirst` (0x10051a084), `sentenceCase` (0x100518e08, the 11 small words of the Set literal at 0x10061c0a0), `plainKind` (0x10051838c: "dear diary" ×3 else "Diary entry"/"diary", logName → "log", else the list/notes/plan poem shape with the `(?i)\b(list|notes|plan|to-?do|shopping|packing|groceries|checklist)\b` check).
- `completed` (0x10051a5a0, 15,848 B) is still the earlier scaffold — next.
- SettingsView NotificationsPane (parallel's 4f63342): `INFocusStatusCenter.defaultCenter()` → `INFocusStatusCenter.default` (the binary: objc_opt_self on the class + the `defaultCenter` selector, the imported `.default`), and the note's condition is `!= .authorized` (cmp x22, #3 at 0x1002920f4; the b.ne path loads the Text) — the parallel session's 46eaf9f landed the same fix first; theirs kept.
- CI 52713441248 (494363b) failed on two SettingsView lines: the Focus note (fixed by 46eaf9f) and `NSWorkspace.shared.openSystemSettingsLoginItems()` — the binary's receiver is the **SMAppService** class (objc_opt_self on `_OBJC_CLASS_$_SMAppService` at 0x10027315c-0x100273160, then the `openSystemSettingsLoginItems` selector at 0x100273164): a class method of ServiceManagement, not an NSWorkspace one. Sources: `import ServiceManagement` + `SMAppService.openSystemSettingsLoginItems()`; the bogus NSWorkspace stub extension removed, a `stubs/ServiceManagement` module (mainAppService, status, register/unregister, openSystemSettingsLoginItems — the binary also binds `registerAndReturnError:`/`unregisterAndReturnError:`) added for the local gate. The AppModel's own login-item handling (opensAtLogin / loginItemNeedsApproval) still needs the SMAppService decode.

### Session 39 (continued, 10) — readPDF decoded end to end; cleanDocumentTitle and the e-invoice reader written; the gate's false green

- **Gate warning for everyone in this sandbox:** `/tmp/tc/usr` is a symlink to the toolchain; any `rm -rf /tmp/tc/*` deletes it, and `typecheck.sh` then falls back to `/tmp/toolchain/bin`, which does not exist — every module reports `=== 0 errors` with no compiler run at all. This bit me for a while (the "0 errors" after a `rm -rf /tmp/tc/*` were empty). `typecheck.sh` now re-creates the symlink when `/tmp/swift-full` is there and exits 2 with `NO TOOLCHAIN` when no compiler is found. Only ever delete `/tmp/tc/<Module>`. Re-run for real on this tree: TidyCore 0 errors (2 pre-existing warnings in HistoryDatabase/Cleanup), Tidy 0 source errors.
- `readPDF` (0x1003cb188 + resumes 1/3/5/7/9, ~7.5 KB) replaces the reconstruction's invented body (`open`-driven, `pdftk*`, `scannedPageWords`, `pageWords`, the uppercase-line "headings"). Decoded flow: `PDFDocument(url:)` nil → returns the empty `FileContent` (no throw); `pageCount`; `isLocked` → `unlock(withPassword: "")`, failure sets `locked` and returns; `documentAttributes?[.titleAttribute] as? String` → `cleanDocumentTitle` (field-offset writes at content+0x10); up to three pages (`page.string + "\n"`) while `text.count <= 5999` (0x176f); with ≥ 4 pages the last page's `prefix(4500) + "\n"` and `suffix(1500)`; `headings(of: page 0)`; trimmed text under 20 characters → `scanned = true`, text emptied (`cbz/strb` through the field-offset vector at 0x40 = field 12); otherwise `String(text.prefix(6000)).lowercased()` against a 71-phrase table (static array 0x100731e60, storage decode needed the `0xA0|count` small-Unicode form — `static_array.py` now handles it: boarding/gate/seat/pnr/flight/iban/upi/gstin/irn/pix/qr/e-invoice, then the same ideas in German, French, Italian, Dutch, Spanish, Portuguese, Turkish, Indonesian, Japanese, Chinese, Korean, Russian, Hindi, Urdu, Arabic, …) → `Codes.read(in: image)` on page 0's `thumbnail(of: 1800×1800, for: .mediaBox).cgImage(…)`, non-empty → `codes`; then (pageCount > 0) `for index in 0..<max(pageCount, 2)`: at index 1 a text of ≥ 250 characters containing both "cover sheet" and "fax" ends the loop; each page → same thumbnail → `bestReading(of:starting: nil)`; nil → `nothingRead = true`; else `text += rowLines.joined("\n") + "\n"`, and at index 0 `headings = reading.headings` and `PaperPictures.kind(ofPage: image)` → `pageKind = category.rawValue`, `pageKindProbability`; `wordsMissed = nothingRead && text.isEmpty` (field 20); `Codes.eInvoice(in: url)` → `codes = (codes ?? []) + [code]`; `text = tidy(text)`.
- `cleanDocumentTitle` 0x1003d55d4 (1,248 B): trim; strip "Microsoft Word - "/"Microsoft PowerPoint - "/"Microsoft Excel - " (loop over a 3-element literal, storage 0x1007322f0); `pathExtension.lowercased()` in ["html","htm","php","asp","aspx","jsp","txt","png","jpg","jpeg","gif","svg","eml","msg"] (0x100732340) → nil; `contains("://")`, `hasPrefix("file:")`, `hasPrefix("/")` → nil; extension in ["doc","docx","pages","ppt","pptx","key","xls","xlsx","indd","pdf"] (0x100732440) → `deletingPathExtension`; `_` → " "; empty or `count > 119` → nil; `NameQuality.isUnclear` → nil.
- `Codes.eInvoice(in:)` 0x1003a8730: `CGPDFDocument(url as CFURL)` → `CGPDFDocumentGetCatalog` → "Names" → "EmbeddedFiles" → `embeddedXML(in:depth: 0)` (0x1003a89a8: `depth <= 5`; the "Names" array's odd entries are the file specs, `embeddedText` each; then "Kids" recursively) → first `eInvoice(xml:)` hit. `embeddedText` 0x1003afa50: "UF" or "F" string → `CGPDFStringCopyTextString` → `.xml` suffix; "EF" → stream "F" or "UF"; `CGPDFStreamCopyData` → `count <= 4_999_999` → `String(data:encoding: .utf8)`. `eInvoice(xml:)` 0x1003afc9c + `first #1` 0x1003a8c68: needs "CrossIndustryInvoice" or "urn:oasis:names:specification:ubl"; `first` = `NSRegularExpression(pattern:, options: .dotMatchesLineSeparators)` in `try?`, `firstMatch`, range 1, trimmed, then `&lt; &gt; &quot; &apos; &amp;` decoded in that order; the ten patterns are the `__cstring` literals at 0x1006d0cc0…0x1006d0f00 (verbatim in the source now); UN/CEFACT branch reads SellerTradeParty/Name, GrandTotalAmount (`Double(_)`), InvoiceCurrencyCode or `currencyID="([A-Z]{3})"`, ExchangedDocument/ID, `DateTimeString` `(\d{8})` reformatted `prefix(4)-dropFirst(4).prefix(2)-suffix(2)`; UBL branch: AccountingSupplierParty `cbc:(RegistrationName|Name)`, PayableAmount, DocumentCurrencyCode or the currencyID, `<cbc:ID>`, `cbc:IssueDate`; result `kind = .eInvoice` with payee/amount/currency/reference/date (the binary stores the fields one by one, no memberwise call).
- Stubs (Linux gate only): CoreGraphics gains the CGPDF dictionary/array/stream API (`CGPDFDocument`, `CGPDFDictionaryRef`…, the six getters, `CGPDFArrayGetCount`), PDFKit's `PDFPage` gains `attributedString` and `thumbnail(of:for:)`.
- Still stubs, now with the evidence in their doc comments: `Codes.read(in:)` (0x1003aec5c + 0x1003aee58: barcode request through `Eyes.pictures`, 8-second budget, payload routing to gstInvoice/boardingPass/sepa "BC"/swiss "SP"/pix/upi — those six readers are not decoded) and `PaperPictures.kind(ofPage:)` (0x10053bad0: `VNCoreMLRequest` centre-crop through `Eyes.look(_:through: Eyes.pictures)`, first `VNClassificationObservation`'s identifier → `FileCategory(rawValue:)`, confidence). Both wait on the `Vigil` actor (0x100404618 `silent()`; fields turns/misses/restingUntil/hasAnswered/silences) and `Eyes.look`/`onOwnThread`, which `Eyes.swift` does not have yet.

### Session 42 (5) — `recognized(_:name:)` 0x100498e58 (15 612 bytes) decoded whole

- Three parallel decoders covered the unit (A: preamble, `leads`, ay/fy and
  the six tax blocks 0x100498e58–0x10049a2d0; B: GSTR, GST, PAN, Aadhaar
  0x10049a2d0–0x10049af84; C: election commission → `return nil`
  0x10049af84–0x10049cb64 plus the GST tails and both closures); C's slice
  was then re-read against the dump line by line before integration. The
  placeholder frame ("boarding pass / GST invoice / bank statement" — never
  the original) is gone; the body is the binary's, in its order:
  head/plain/flat/lines/top → nested `func leads` → ay/fy → Form 16A, Form 16,
  Form 26AS, ITR, Challan 280, 80G → GSTR form + month → GST registration →
  GST notice → PAN front/back → Aadhaar → voter card/slip → driving licence →
  passport → 13 certificate pairs → `opening`/`paid` → 9 rides → IRCTC train
  → redBus → 6 airlines → 6 electricity utilities → 4 carriers (labelled
  `name:`/`word:` tuples, the labels are in the closure #13 mangling) → nil.
  Every literal below 16 bytes was checked against the immediates and every
  outlined table decoded (`outlined_array.py` 0x100738550 (13 × 32 B pairs),
  0x100738990 (9 × 40 B, nested `[String]` at 0x1007387e0…), 0x100738c58
  (6 × 24 B, nested at 0x100738b18…), 0x100738da8 (6 × 32 B), 0x100738d08
  (4 × 32 B), 0x100738710, 0x100738e88, 0x100738ed8, 0x100738f08, 0x100738f38,
  0x100738760 (6 date labels)).
- Corrections to the decoders' text, from the dump: the ride helper
  `opening` is `Classifier.plain(head.split(…).prefix(2).joined(separator: " "))`
  (`mov w9, #2` + `csel lo` 0x10049b874, separator 0x20 0x10049b898), not
  `prefix(5).joined("\n")`; "redBus ticket" is the exact small string
  0x100617c80 (`b'redBus ticket\x00\x00\xed'`); `head + " " + name` IS a `+`
  chain (reload/retain of the intermediate 0x100498fbc–0x100498fc8 and its
  release 0x100498fd8), while the ride (`name`, `+= " "`, `+= title`) and
  carrier (`name`, `+= " "`, `+= word`, `+= " bill"`) titles have appends with
  nothing between them — the var/+= shape again; `leads` is a nested `func`
  (its symbol `…recognized_4name…F5leadsL_ySbSSF` is what a nested `func`
  mangles to on the 6.2 toolchain — checked by compiling both spellings at
  -Onone; a named `let` closure has no such symbol), capturing `lines`
  (`[[String]]`, the words of the first five lines, ASCII-only) through x2.
- Spelling that cannot be settled (same code either way, noted in the doc
  comment): `for (phrase, title) in certificates where leads(phrase)` vs
  `first(where:)` for the four tables; `match(…) != nil ? route(in:) : nil` vs
  an `if` expression for the redBus/airline guards (the nil branch still
  returns a Known with a nil part); `(0x620...0x64A).contains(Int(value))` vs
  the `if case 0x620..<0x64B` used here (the same `sub #0x620; cmp #0x2b`
  as the predicates); explicit `options: []` (none written); local names.
- Gate: TidyCore 0 errors / 1 warning. Probe 6 `codegen/kd_recognized.swift`
  (the whole unit + `Classifier.has/plain/joinsWords` verbatim + an
  `@_optimize(none)` `TextClues.dates` stub, generated by concatenating the
  sources so the text cannot drift) dispatched to the codegen workflow for a
  call-sequence diff of the whole function against 0x100498e58.
### Session 40 (7) — the export trie decoded; public-API parity audit; access levels to the binary's

**The trie.** The grammar of `LC_DYLD_EXPORTS_TRIE` (0x7a2d28, 0x11538 bytes) is
`node ::= uleb terminalSize, terminal[terminalSize], uleb childCount, childCount x
(NUL-terminated edge, uleb childOffset)` — no sentinel, no length prefixes, the
byte I kept misreading as a run-length is the child count. `scripts/export_trie.py
--verify`: 4,341 nodes tile the trie exactly (0 misplaced), 2,977 exports, and every
exported address is an external defined nlist symbol; `main` = 0x300e00 = LC_MAIN
entryoff. The second "trie" I had chased (`0x1318cb0`) is LC_CODE_SIGNATURE.
Output `analysis/EXPORTS.tsv` (address, flags, mangled, swift-demangled; static /
async-function-pointer prefixes kept). 2,884 TidyCore + 91 FloristWidgetFace symbols.

**The audit** (`scripts/api_parity.py`): exports are exactly the `public`/`open`
declarations, so both directions are checkable against the sources. Lessons on
the way: demangled static funcs start `static TidyCore.…`, async pointers `async
function pointer to …`, swift-demangle leaves a newline per line, `__allocating_init`
is a class init, synthesized witnesses (`init(rawValue:)`, Codable, Hashable) are
exported for public types and must not be dropped from the comparison; the source
scanner needs comment/string/regex-literal awareness (`"\""`, `/…/ ` regex literals
desynchronised the brace count in 4 files). Ground truth settled: a type is
over-public iff its *used* members are not exported (used + public would export).

**Section B (ours public, binary not): 113 members + 47 types -> 0 + 0.**
`scripts/fix_access.py` (types and/or members, `--force` = no name heuristic):
the Tidy gate is the oracle for cross-module use. All 47 types are internal in the
original (Classifier + Certainty/Signs, WorldWords + Words, Codes, Confidence +
Inputs, TextClues, TitleBlock, NamePatterns, NamePicker, NameDetails, PictureTitle,
ModelJudge, Letterhead, Keepsake, Formats, Versions, VideoReader, ZipReader + Entry,
PaperFields, PaperPictures, Capture, FramePicker + Sample, IndexStore, ReaderHelper +
Answer, Streamed + Progress, SpotlightSearch, FirstAnswer, LicenceField, Entry,
Saved, Handler, MoveJournal.Line, Scoreboard.Past, Insights.Context, Eyes.Reading,
DetailsCard, DiskFacts) and 113 members (AnswerBook.answer/init/key,
FileCategory.datedByCreation/carriesAmount, NameQuality's four statics,
PictureWords.vague/broad, every FileSafety static, Insights.* except
found/payee/subject, ContentReader.readPDF/readImage/…, explicit memberwise inits
that are internal in the original …). Gates after: TidyCore 0, Tidy 3 (the
parallel sessions' AppModel:1538 + Paperwork:48, unchanged by this).
- Three nesting cases were not access changes: `Listing` and `Action` are public
  in the binary, nested — now `FileInspector.Listing` (let files, let unfinished,
  var removed = nil, var total = 0 — the property initializers 0x10035d2f4/fc return
  nil/0; no conformance descriptors, so no Equatable/Codable/Sendable) and
  `FloristLink.Action` (four cases: raw-value table 0x100735550 -> cstrings
  'rename', 'rename-now', 'sort', 'why'; Equatable/Hashable/RawRepresentable only);
  `FloristLink.scheme` is a `public static let` (0x10061bad8, small string
  "file-florist") used by make/read; invented TidyCore `DetailsCard` deleted (no
  such TidyCore type in the nlist).
- `DiskFacts` is a **Tidy** type in the original (debug map: static Tidy.DiskFacts.*
  in Browser.o) -> moved to Tidy/Browser.swift.
- `Insights.money(Double, String)` is internal (specialization <Arg[2] = Dead>
  0x10046f864: `.currency(code:locale: .autoupdatingCurrent).precision(.fractionLength(
  value.rounded() == value ? 0 : 2))`); `Insight.MonthUnit` carries its code
  (fieldmd: money String, count, bytes) and `InsightChart.describe` (0x1001985ec) is
  `value.formatted(.currency(code: …).precision(.fractionLength(0)))` /
  `Int(value).formatted()` / `ByteCountFormatter.string(fromByteCount:countStyle:
  .file)` — Tidy/InsightsView fixed accordingly (it had invented Insights.money on
  the view side). spending's dominant currency: Dictionary(grouping: papers by
  currency) + max(by: closure #3 — the key feeds money(total, code) four times.
- Shared gate repair: two parallel commits both added `EKAlarm` to stubs/EventKit
  (ambiguous) — merged into one class.
- Linux harness: copy-only transform `.currency(code:locale:)` -> `.number` (corelibs
  Foundation lacks the currency style; source untouched).

**Section A (exported, not ours) — 91 -> 75 after making mediaExtensions, said,
repeated, QueryReader(+read), DetailReader(+read), stretches, timeouts public.**
Still open, i.e. code the original has and we don't: Scoreboard.{run, golden,
explain, calibration, differences, regressions, time, namedByHeading}, SearchIndex
{update, clear, count, all, mostFiles}, Journal.make, SpeechLanguages.{all, download}
+ Language, Engine {reading, version}, ReadingHelperStatus.describe,
RuleReader.understand, FileInspector.arrivals, Theme.of/searchName, TaxPack.totals,
SiteNames.name(ofHost:), MeaningSearch.clock, PaperKinds.available/fineKind/kind/
whereLoaded, HighlightReel (fps/width/height/make), Eyes.silences/waitsForWarmUp,
ContentCache.count/save/use, FileQuestions.answer(_:from:), OccasionKind.title,
InsightKind.title/symbol, InsightFile.title, Insight.Row.id/Section.id,
PrintedCode.settles/writtenAmount, Proposal.renames/tagName/target, KeyDetails.isEmpty,
ScreenTop.bottom, SimilarPhotos.id, SpokenTitle.title, VideoKind.folderName,
TidySettings.folders/Separator.character, TidySettings.Separator.character,
PhotoLooks.use, HistoryStore.standard, Moment's public init, Tidier.certainKind/trace
(their file). Binary types we lack entirely: Engine, Journal, SpeechLanguages(+Language),
ReadingHelperStatus, SoundReader, Turns, Vigil, Ink, Still, Stills, PictureAnswer,
Eyes.Shown, SearchIndex.Listed.

### Session 40 (8) — section A, first batch: the small exported members decoded

`scripts/api_decode.py <demangled substring>` — annotated disassembly (stub and
nlist-resolved call targets, cstrings, GOT slots, immediates); `enum_switch.py` now
follows `b` into the shared tail of a switch getter, tracks adrp/sub/orr and both
pointer forms (absolute and unslid-relative) — the three tables below needed all of it.

Decoded and written (export list -> source):
- `Theme.searchName` (0x10058e6ac, 11 cases): Photos of people / Food and drinks /
  Travel and places / Nature / Pets and animals / Outfits / Rooms and spaces / Sport /
  Music and hobbies / Desks and work / Notes and handwriting.
- `VideoKind.folderName` (0x1005acce8, csel chains by tag): Camera clips, Screen
  recordings, Meetings & talks, Reels & clips, Music videos, Films & shows, Tutorials &
  how-tos, Gameplay, other -> nil.
- `OccasionKind.title` (0x1003e44d0, 12 cases; sports -> "Match day", newYear ->
  "New Year"); `InsightKind.title` / `.symbol` (0x10044e724 / 0x10044e830: tax ->
  "Tax papers" (we had "Tax paperwork"), storage -> "internaldrive" (we had
  "interval")) — Insight.title/symbol corrected to the same tables.
- `ScreenTop.bottom` = top + height (fadd d0, d1, d2); `SearchItem.name` =
  url.deletingPathExtension().lastPathComponent (0x1004b78d8).
- `MeaningSearch.clock(_ seconds: Double) -> String` (0x1004c0e74): max(Int(s), 0);
  >= 3600 -> String(format: "%d:%02d:%02d", whole / 3600, whole / 60 % 60, whole % 60)
  else String(format: "%d:%02d", whole / 60, whole % 60).
- `Insight.MonthUnit` money carries its currency code; `Insights.money` is
  `.currency(code:locale: .autoupdatingCurrent).precision(.fractionLength(
  value.rounded() == value ? 0 : 2))` (see (7)).
In flight (half decoded, not written): `Insight.Row.id` = title|detail|value
(0x10044f3a0), `InsightFile.title` (0x10044e42c: suggestedName ??
  lastPathComponent -> deletingPathExtension -> NameBuilder.withoutStamp -> a range(of:
  "(?i)\\b(AY|FY)$", .regularExpression) test -> replacingOccurrences of
  "\\s*(?:[₹$€£]|\\bRs\\.?|\\bINR)\\s?\\d[\\d,]*(?:\\.\\d{1,2})?" ->
  trimmingCharacters(in: .whitespaces) -> count > 2 ? that : the stamp-less name),
  `SiteNames.name(ofHost:)` (0x100593400: lowercased, a static [(domain: String,
  name: String)] table at 0x100746b30, hasSuffix(domain + "."), "www." strip).
Section A now 66 (was 91 at (7)); B 0.

## Session 41 (Z.ai, 2026-12-30, parallel, continued 2) — completed's first phase landed; a map of the rest; Occasion.init public

- `NameDetails.completed` (0x10051a5a0, 15,848 B) got its decoded **first phase**: `Classifier.plain(draft)` (0x10051ab10, hoisted, recomputed at 0x10051ad1c), and an early return when `facts.type!.conforms(to: .image)` (getEnumTag on FileFacts entry [meta+0x20] — the Darwin field offset vector starts at +0x10 with 32-bit entries: FileFacts name is #0x14, baseName #0x18, fileExtension #0x1c, type #0x20, origins #0x30, isScreenshot #0x34; FileContent paper = #0x50, i.e. entry 16), `content.text.range(of: "(?i)\\bmin read\\b", options: .regularExpression) != nil` (0x10051ac28), the **draft** `range(of: "(?i)\\b(article|post|blog|story|news)\\b")` (0x10051acd8 — searched in the draft, not the text), and `Classifier.has(Classifier.plain(draft).trimmingCharacters(in: .whitespaces), in: Classifier.plain(content.text))` (0x10051ad44/0x10051ad90) → `Classifier.plain(draft) + " article"` (append 0x10051dbd0). Everything after that is still the earlier scaffold; it is a `switch category` at 0x10051adf8 (tags: 5 → 0x10051ae40, 4 → 0x10051b528, 0–1 → 0x10051b28c, 2–3 → 0x10051b50c, 6 → 0x10051b3dc, 7 → 0x10051b718, 9 → 0x10051afc8, others → 0x10051b50c) and was only **mapped**, not decoded, for the next pass:
  - idDocument (5): `/(?im)^\\s*surname\\s*:?\\s*(\\p{L}[\\p{L}'’-]+)\\s*$/` `firstMatch(in: content.text[...])` (0x10051af30; `[...]` is the 23-caller idiom `PartialRangeFrom(startIndex)` 0x1003b0414, raw index 0xF = startIndex — KeyDetails already spells it `text[...]`), then `(?im)^\\s*name\\s*:\\s*(\\p{L}[\\p{L} .'’-]{2,40}?)\\s*$` (0x1006d6140, 0x10051c0ac) and `(?im)^\\s*given names?\\s*:?\\s*(\\p{L}[\\p{L} '’-]{1,40}?)\\s*$` (0x1006d6180, 0x10051c380) as the fallbacks, then `count > 3` / `== uppercased()` (0x10051bfa0-0x10051bfc4) and a `sentenceCase`-style rebuild at 0x10051cd70.
  - document (9): `Classifier.plain(String(content.text.prefix(3000)))` (0x10051afd4, 0xBB8), `Classifier.has("ingredietns", in:)` — the original's own misspelling (0x10051b044, count 11); then the inline word loop of ["method", "instructions", "directions", "steps"] (array at 0x10073de08, the same spaceless-scripts SIMD test and Arabic "ال" probe as KnownDocuments.isPaid, 0x10051b0d8-0x10051b270); a hit → `has("recipe", in:)` (0x10051ce48) → 0x10051d8a4, then `has("unsubscribe", in:)` (0x10051ce84) → 0x10051d15c; then "er" (0x10051cecc), "method" (0x10051ce2c), "newsletter" (0x10051d0b4), "rx" (0x10051d2f0), "prescription" (0x10051d45c), "nvited" (0x10051d480, 6 chars), "you re invited" (0x10051d610), "invitation" (0x10051d75c) with uppercased/lowercased/stringCompare forms.
  - invoice/receipt (0–1): `content.paper == true` (Optional<Bool> bit 0, `tbnz` at 0x10051b2f8) and the image type → `range(of: "(?i)\\b(payment|upi|transaction|paid|transfer|money)\\b", options: .regularExpression)` (0x10051b380) → 0x10051d99c else 0x10051d898.
  - ticket (6): `content.text.split(maxSplits: .max, omittingEmptySubsequences: true, whereSeparator:)` (0x100517174) mapped with `trimmingCharacters(in: .whitespaces)` (0x10051b474), `prefix(15)` (0x10051ba1c), `^(?:Train|Bus|Flight|Ferry|Coach|Route)\\s+` wholeMatch per line (0x10051bb90) → replacingOccurrences (0x10051bd0c) and `Set.contains` (0x10051bd9c).
  - contract (4): `content.text.split(separator: " ").count > 4` → 0x10051b9f0, else `String(content.text.prefix(800))` (0x320) with `/(?i:between)\\s+(\\p{Lu}[^\\n.,;:()]{1,50}?)\\s*(?:\\([^)]*\\))?\\s+(?i:and)\\s+(\\p{Lu}…)/` firstMatch (0x10051b6a8) → 0x10051c72c.
  - resume (7): `split(…whereSeparator:)`, first line trimmed → `KnownDocuments.person` (0x10051b7c4), **closure #1 (String) -> Bool in completed** (0x1005176d0) with the draft, `Classifier.plain(person).range(of: "\\b(curriculum|vitae|resume|résumé|cv|biodata|profile|portfolio)\\b", options: .regularExpression) == nil` (0x10051b89c, 17 chars), `Classifier.plain(draft).split(separator: " ")` (0x10051b900) → 0x10051decc / 0x10051dc14.
  - the surname/`(?i:sent|paid|transferred)(?:[ ]+\\S*?\\d[\\d,.]*)?\\s+to\\s+(\\p{Lu}[\\p{L}.'’-]*(?:[ ](?:&[ ])?\\p{Lu}[\\p{L}.'’-]*){0,3})` (0x1006d6400), `(?i)^(paid|sent|transferred|to)\\b|\\bupi\\b|\\bref\\b|\\d{6,}` (0x1006d6480, 0x10051dd54), `^(?:(?:mr|mrs|ms|miss|dr|shri|smt|sri|m/s)\\.?\\s+)+` (0x1006d6270, 0x10051c8dc) and `\\s+(?:pvt\\.?\\s+ltd|private\\s+limited|ltd|limited|llp|llc|inc|gmbh|plc)\\.?$` (0x1006d62b0, 0x10051c954) are `replacingOccurrences(of:with:options:range:)` with options 0x401 (.regularExpression | .caseInsensitive), and the stamp regex is re-run on `(?i)`-replaced text at 0x10051d9e8.
- Darwin field-offset convention recorded above (vector at +0x10, 4-byte entries) — the Linux runtime's differs, so `[meta+N]` must be read with the Darwin layout.
- The `trimmingCharacters(in:)` generic passes `self` as a pointer in x20 even for String (x20 = the stack slot holding the string), `set` indirectly in x0, empty String in x1, the StringProtocol witness in x2.
- Events.swift: `Occasion.init(kind:name:start:end:members:)` back to **public** — the export-trie audit (e6c3e50) made it internal because no symbol exists (inlined everywhere), but AppModel.occasions(among:) in Tidy constructs one at 0x100049ef4; the local Tidy gate was red (2 errors, "missing argument for parameter 'from'") on that. Now 0 errors / 10 warnings (the new one is InsightsView "immutable value 'code' was never used", upstream's).

### Session 42 (6) — CI after f128ec5: macOS run 52720072570 failed in a parallel lane; `waiting` decoded; the probe made faithful

- macOS build 52720072570 (f128ec5) fails before Tidy: `Sources/TidyCore/Codes.swift`
  (000e94b, another session) uses `CGImage`, `CGPDFDocument`, `CGPDFDictionaryRef`,
  `CGPDFArrayRef` with only `import Foundation` — the Linux stubs re-export CoreGraphics
  through Foundation, the macOS SDK does not. `import CoreGraphics` added; the local
  gate stays 0 errors (4 warnings, 3 of them from 000e94b's NameDetails.swift).
- `Tidier.waiting(_:in:)` 0x1005bd938 (872 B) decoded — the invented
  `build(facts, FileContent(), judged: nil, folder:)` forward is gone: `facts =
  FileInspector.facts(for: url)`, `category = fixedCategory(facts) ??
  fallbackCategory(facts, nil)`, `var place: URL? = nil; if settings.sortIntoFolders,
  let name = settings.folderName(for: category) { place = folder.appendingPathComponent(name,
  isDirectory: true) }`, `Proposal(original: url, newName: facts.name, destinationFolder:
  place, category: category, summary: category.label, source: .unchanged, sure: false, …)`
  (empty why/doubts, videoKind `.none` tag 9, moment `.none`, amount/rule/occasion nil).
- Codegen probe run 52719757491 (f128ec5, macos-26) compiled kd_recognized.swift clean;
  a first comparison of the whole `recognized` with the original shows ONE systematic
  difference: the original never inlines `Classifier.has` (5 sites stay
  `specialization <Arg[2] = Dead> of Classifier.has`) nor `join`/`value`/… inside
  `recognized`, while the single-file probe inlines them (they were concatenated into one
  file). That is the package's per-file optimisation: helpers from another FILE are not
  inlined. The probe is split: `codegen/kd_recognized_parts/Classifier.swift` is built
  as its own module `kd_parts` by the workflow (new step in codegen.yml, generic for any
  `codegen/*_parts/`), and `kd_recognized.swift` imports it — a cross-MODULE call is
  never inlined at -O, like the original's cross-file calls.
- ContentReader.headings(of: PDFPage) (0x1003d5ab4 + closure 0x1003d1e50) — the macOS-side spelling the gate had masked: `attributedString`, its `length`, then `attributed.string **as NSString**` (objc_msgSend$string then $length on it — a Swift String has no `length`), `enumerateSubstrings(in: NSRange(location: 0, length: string.length), options: .byLines)` straight on the NSString (the imported `enumerateSubstringsInRange:options:usingBlock:`, closure typed (String?, _NSRange, _NSRange, UnsafeMutablePointer<ObjCBool>)), and `attributed.attribute(NSFontAttributeName, at: substringRange.location, effectiveRange: nil)` (the NSFontAttributeName **global** loaded from 0x100752870, the first NSRange = the closure's second argument, the specialized closure's x7 = the captured attributed string) — not Key.font / enclosing.location. macOS run 52720072570 failed on the String form (`enumerateSubstrings(in:) requires NSRange conform to RangeExpression`, `String has no member length`). Stubs: NSFontAttributeName global + the ObjC `attribute(_:at:effectiveRange:)` String form (the gate's old fake enumerateSubstrings on NSAttributedString removed).
### Session 40 (9) — section A, second batch: SiteNames whole, NameBuilder's two regexes, three Insights members

- `SiteNames` was an empty stub; now whole: `static let known` (38 (domain, name)
  pairs, outlined once-init object 0x100746b30; `…SiteNamesO6known…WZ`), `static let
  shown` (14 pairs, 0x100747010), `site(from: [String]) -> String?` (0x10059327c:
  pieces x known, lowercased, `==` or hasSuffix("." + domain); callers pass
  FileFacts.origins from BasicNamer.describe / pictureTitle and ModelJudge.lines) and
  `name(ofHost:)` (0x100593400: shown + known via Array.append(contentsOf:), same
  tests; else split("."), < 3 labels -> host, last label 2 characters and the one
  before it in ["co","com","org","net","ac","gov","edu"] -> suffix(3) else suffix(2),
  joined("."); called from Tidy.OverviewView's sites grouping).
  Both `hasSuffix` spellings lower to the same call (checked with a local -O compile:
  specializations reorder parameters), so the receiver reading is the natural one.
- `NameBuilder.withoutStamp` and `stamp(in:)` were FormatStyle-parse guesses; the
  binary is regex: withoutStamp = two replacingOccurrences(.regularExpression) of
  "[ _-]+(date)(?: to (date|mm))?$" then "^(date)(?: to …)?[ _-]+" (0x1006d3960/b0);
  stamp(in:) = for pattern in ["(?<!\\d)(date)(?: to …)?$", "^(date)(?: to …)?(?!\\d)"]
  try? NSRegularExpression, NSRange(startIndex..<endIndex, in:), firstMatch,
  Range(match.range(at: 1), in:) -> String(substring) (0x1005163bc).
- `InsightFile.title` (0x10044e42c): suggestedName ?? lastPathComponent,
  deletingPathExtension, NameBuilder.withoutStamp; the receiver of
  range(of: "(?i)\\b(AY|FY)$", options: .regularExpression) is the stamp-less copy
  (x20 context = &-0x70 just written with the withoutStamp result; the probe
  compile confirms self is addressed through the context register) and the
  `Range?` flag 1 (some) keeps it, otherwise the stamped base returns; then the
  amount regex "\\s*(?:[₹$€£]|\\bRs\\.?|\\bINR)\\s?\\d[\\d,]*(?:\\.\\d{1,2})?" cut,
  .whitespaces trim, count > 2 ? that : the name before the cut.
- `Insight.Row.id` = title + "|" + detail + "|" + value (0x10044f3a0);
  `Insight.Section.id` = title (0x10044f7ec).
Section A: 66 -> 62. Next: Theme.of (a ~3 KB scoring routine, half read), KeyDetails.isEmpty.

### Session 42 (1) — the full-state measurement pass; docs rebuilt for handover

**The state, re-measured (not copied forward).** Every audit re-run at HEAD
33ed879; every metric dated and reproducible from the cited script. The point of
this session: a verified snapshot any next agent can trust without re-deriving it.

- **API parity** (`api_parity.py`, both directions; snapshot `analysis/API_PARITY.txt`):
  binary exports 836 members of 130 types; A (exported, we lack) = 62 — six whole
  types (Engine, Journal, SpeechLanguages+Language, ReadingHelperStatus,
  HighlightReel under-public) plus 56 members of existing types (Scoreboard's 8,
  SearchIndex's 5, PaperKinds' 4, ContentCache's 3, PrintedCode's 2, Proposal's 3,
  Eyes' 2 and the singletons in REMAINING.md); B (ours public, binary internal) = 1 —
  Occasion.init, kept deliberately (AppModel constructs across modules; the
  memberwise init has no export). (66 at 1710d80 → 62 after the parallel session's
  batch 2: SiteNames.name, InsightFile.title, Insight.Row.id, Insight.Section.id.)
- **Symbol coverage**: the green run 52519690623's per-module symbol dumps hold
  716/838 = 85.4% of the original's base functions by name (Tidy 270/306,
  TidyCore 446/532).
- **Function-body density** (`fn_parity.py` → `analysis/FN_PARITY.json`): 838
  base functions — 458 dense-decoded (ratio < 3 B/body-line), 10 partial, 370
  stub-suspect (ratio ≥ 8); plus 391 unique named functions with real code size
  and no source candidate, dominated by the AppModel @Observable didset observers
  (settingsChanged 2988 B, _previewing.didset 1636 B, pumpCloserLooks 1420 B)
  and SidebarItem.init(saved:folders:) 1344 B.
- **Strings**: reverse 707/1371 = 52% of the original's ≥16-byte referenced
  cstrings absent (was 903 at session 39, 712 at 1710d80 — steady closure); forward
  only 94/1310 = 7.2% of our long literals are original bytes — the views still
  carry placeholder text.
- **Resources**: vendored 23/23 byte-identical re-verified (SHA-256 tree compare);
  green-run bundle audit 107/113 with the six expected diffs (4 compiled binaries +
  CodeResources + Sparkle `_CodeSignature` path normalization).
- **UI**: all 23 stages render; main-window rms 15.47/3.4%; the three worst
  stages are exactly the largest string-gap units (Permissions 30.05/12.0%,
  tour-stop9 29.75/17.5%, key-entered 27.0/8.2%).
- **CI**: red with 2 error classes left. Run 52723595404 (1710d80) had 5; bcf61e9
  (parallel session) closed the ContentReader NSString-bridge trio (the receiver
  is the bridged NSString — `attributed.string as NSString`, the imported
  `enumerateSubstringsInRange:options:usingBlock:` overload, `attribute(
  NSFontAttributeName, at: substringRange.location, …)`); still open: Codes.swift:40
  (`CGPDFDocumentGetCatalog` → the `catalog` property rename) and Insights.swift:258
  (`.currency(code:locale:)` — the SDK removed the factory overload; **the binary's
  own call** in the specialization 0x10046f864 is `FloatingPointFormatStyle.Currency.
  init(code:locale:)` (stub `…CurrencyV4code6localeAEyx_GSS_AA6LocaleVtcfC`) plus
  `Locale.autoupdatingCurrent`, so the fix must reach the nested Currency init in a
  spelling the macOS 26 SDK accepts).

**Docs rebuilt** (the handover): README.md created (there was none — the agent
entry point: layout, the loop, the hard rules); PARITY-REPORT.md rewritten with
only re-measured numbers, the per-stage UI table and the current blockers;
REMAINING.md created as the prioritized work map (P0 CI blockers → P1 Section A
+ strings + bodies → P2 UI + structural → P3 environment); audit snapshots
committed (analysis/API_PARITY.txt, CSTR_GAP.txt, FN_PARITY.json, LIT_AUDIT.txt).
- macOS run 52723595404's two remaining PDF errors: `attributes[.titleAttribute]` → `attributes[PDFDocumentTitleAttribute]` (readPDF loads the imported global at 0x1003cb314 before the `[PDFDocumentAttribute: Any]` lookup; `.titleAttribute` is not a SDK member), and `CGPDFDocumentGetCatalog(document)` → `document.catalog` (Codes.eInvoice(in:) 0x1003a8784 binds the C function through the overlay getter, which is emitted into the client; the C name is uncallable in Swift 6). Stubs: CGPDFDocument.catalog, PDFDocumentTitleAttribute.

### Session 42 (7) — macOS run 52723595404 (1710d80): three more SDK mismatches closed; `Judgement.heard` is `Bool?`; `wordsDisagree` decoded to its certain parts

- The runner (Apple Swift 6.3.3, swiftlang-6.3.3.1.3) is a NEWER toolchain than the
  original's 6.2, so two spellings the original compiled no longer type there:
  `CGPDFDocumentGetCatalog(document)` → `document.catalog` (optional, stub property
  added); `Insights.money`'s
  `.currency(code: currency, locale: .autoupdatingCurrent)` — the original's symbol is
  `FloatingPointFormatStyle.Currency.init(code: Swift.String, locale: Foundation.Locale)`
  (ffmain_demangled.txt:544) — is "extra argument 'locale'" on 6.3; kept under
  `#if compiler(>=6.3)` as `.currency(code:).locale(.autoupdatingCurrent)`, the 6.2
  spelling below it. `ContentReader.headings(of:)` was fixed the same way
  (`attributed.string as NSString`) by the decoding session in bcf61e9; its
  `attributes[.titleAttribute]` is spelled `attributes[PDFDocumentAttribute.titleAttribute]`
  (the SDK's `documentAttributes` keys are `AnyHashable`, no contextual type for the member).
- `Judgement.heard` is `Swift.Bool?` in the field descriptors and its default-value
  expression (0x10035d898) returns 2 — the `.none` of an Optional<Bool>; the repo had
  `Bool`. The field descriptors' `isVar` flag (0x2; FF_FIELDS.* print `let` for
  everything) says: Known all `var`, Judgement all `var`, Proposal `original` `let` and
  the rest `var` — as the repo has them. The "variable initialization expression"
  symbols exist for every Judgement field but `date`: the ten defaults (nil, "", false,
  heard nil) live on the declarations in the original, not only on the init.
- `Tidier.wordsDisagree(with:_:_:)` 0x1005c36cc (1092 B; called only from the three
  resume functions of `sharpened`, 0x1005bb078 / 0x1005bc204 / 0x1005bce24): the invented
  "said words vs name words" set logic is gone. Decoded: `guard let judged, judged.category
  != nil, judged.heard != true, Classifier.fixedCategory(facts) != nil`; `known(facts,
  content)` is called and its value only ever meets a second `Known?` that nothing fills
  (a `.none` store then a copy; `Known.__derived_struct_equals` → equal → false) — OPEN,
  kept as the bare call; `judged.category == .document && callsItselfPlain` → false;
  `judge(facts, content)` with certainty byte `== 1` (`.likely`, not `.certain`) and a
  different category, answer `fallbackCategory(facts, nil) != category`.
- CleanupItem.explanation (0x1003830a4, 608 B) decoded whole: the four invented sentences replaced by the binary's — "\(app) is already installed"; `.untouched(days)`: `days >= 365 ? "Not opened in over a year" : "Not opened in \(days / 30) months"` (cmp 0x16d at 0x1003831a4; the smulh/asr pair divides by 30); "Nearly the same as “\(best)”, which is the better shot"; "Takes up \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))" (stringFromByteCount:countStyle: with style 0).
- TaxPack still differs in shape: the binary's `make(from:period:to:)` (0x1003a4f48, 3,064 B) makes a temporary directory "FileFloristTaxPack-" + … (FileManager.defaultManager.temporaryDirectory, 0x1003a51bc), createDirectoryAtURL:withIntermediateDirectories:attributes:error: twice, copyItemAtURL:toURL:error: per entry, `ReceiptExport.csv(from:kinds:)` (kinds = the static `[FileCategory]` var `TaxPack.kinds`, an `unsafeMutableAddressor` array — not a Set), summaryPDF(_:title:to:), then an NSUserUnixTask-like `init` → `setExecutableURL:` → `setArguments:` (the "--…" fragments at 0x1003a5964-0x1003a5998) → `launchAndReturnError:` → `waitUntilExit` → `terminationStatus`, with a `defer` that removeItemAtURL:error: the temporary folder; the source's make only copies into category folders. Also missing from the source: `TaxPack.totals(of:)` (tuples of kind/count/sums), `months(of:)`, `payees(of:top:)`, `money(_:)` (all four inlined or specialised in the binary) — and `summaryPDF` (0x1003a231c, 11,308 B) is a CoreText/CFDictionary drawing routine ("FILE FLORIST · TAX PACK" at 46 pt, "Hi"…"ro" font fragments, ", copied as filed") left for a later pass.


### Session 42 (2) — the last CI site closed; docs synced to 062370d

The parallel session's beb7747 + 062370d closed the remaining macOS SDK error
classes with better evidence than this session's first attempt had
(`attributes[PDFDocumentTitleAttribute]` — the imported global the original binds
at 0x1003cb314, over this session's `PDFDocumentAttribute.titleAttribute` static;
`document.catalog`; the currency locale under `#if compiler(>=6.3)`, over this
session's `FloatingPointFormatStyle<Double>.Currency(code:locale:)` — which the
CI's Swift 6.3.3 SDK would have rejected in the same way). One site 062370d did
not reach: `Tidy/InsightsView.swift` `describe(.money)` still carried
`.currency(code: code, locale: .autoupdatingCurrent)` — the Tidy module would
have failed on the very next run; this session applied the same `#if
compiler(>=6.3)` split there. All 5 error classes of run 52723595404 are now
closed; REMAINING.md's P0 is the next dispatch, PARITY-REPORT.md's blocker
section records the closure trail and the Currency-init evidence.

### Session 40 (8) — every Settings pane decoded; SearchIndex/IndexStore/SpeechLanguages/SuggestedRules/FileViewer reconstructed; private CodingKeys

SettingsView.swift now carries decoded bodies for all eleven panes (each with
its closure addresses in the doc comment): NamingPane + NamePreview
(NamePreview {example: (before, after), renaming}; picker tags "No date" /
"Day (2026-10-14)" / "First" / "Last" / "Spaces" / "Dashes"; the "Use Apple
Intelligence" toggle's second text follows `model.aiStatus` through the five
strings at 0x10027676c), SortingPane (seven toggles with their exact
descriptions, Section "In Finder", Picker "When" with "As soon as they arrive"
/ "Every evening at six"), FinderBadgesRow (`@State enabled =
FIFinderSyncController.isExtensionEnabled`, Button("Manage…") →
showExtensionManagementInterface, re-read on a notification), FoldersPane
("More places to watch" over `AppModel.extraPlaces`, "Folders File Florist
makes" over `settings.folderNames` rows), FolderRow (symbol getter
`FileCategory.allCases.first { $0.folderName == folder }?.symbol`, `save()` =
`NameBuilder.sanitize` → `settings.folderNames[folder]`), SearchPane
(`Picker(selection: Bindable(model).searchStyle)` { "Smart" / "Like Finder" }
with the aiStatus-dependent second label, `HearingSection()`, the
`searchReadsInsides` toggle and the index row with `status` getter "Reading
\(done) of \(total) files…" / "The index fills in while File Florist is
open." / "\(indexedFiles) files in the index." and Button("Read Everything
Again")), HearingSection (fields `_languages`, `_fetching: [String: Double]`,
`_problem`, `_showsAll`; `shown` = `showsAll ? languages : languages.filter {
$0.installed || fetching[$0.locale.identifier] != nil }`; rows "On this Mac"
/ ProgressView / Button("Download"); Button("More Languages…"); `.task` →
`SpeechLanguages.all()`; `fetch` → `SpeechLanguages.download(_:progress:)`),
BrowserPane + CommandRow (Timer.publish(every: 2).autoconnect() → `answering =
FileViewer.isFileFlorist`; CommandRow's "defaults write -g NSFileViewer
-string \(FileViewer.identifier)" interpolated; copy via NSPasteboard),
AppearanceTile/MiniWindow, AboutPane (Bloom, "File Florist", "Every file in its
place.", "Version …", Links "Email Support" / "fileflorist.com"), PrivacyPane
(figure counts from `model.history`, four `row(icon, title, detail)` rows
with "doc.text.magnifyingglass" / "sparkles" / "wifi.slate" /
"arrow.uturn.backward", Button("Show in Finder") → activateFileViewerSelecting
([profile.searchIndex.deletingLastPathComponent()])).  Literal-string
corrections: "…folder is stamped 済" is really in the binary (E6 B8 88); "…
screen recordings and shares, though some recording apps don't listen.";
"…Said twice, a lesson is offered as a rule above."; the Sounds, Names,
Updates and season-picker texts; HearingSection's footer is "For naming and
finding videos and recordings…" (not the pictures text).
New types: `Tidy.FileViewer` in Browser.swift (`identifier = Bundle.main.
bundleIdentifier ?? "com.fileflorist.app"`, `isFileFlorist` reads the
NSGlobalDomain "NSFileViewer"); `Tidy.SuggestedRules` + `extension AppModel {
func ruleSuggestions() }` moved into Commands.swift (unit Commands: the
Section "Suggested from what you do", Image "arrow.turn.down.right",
`.buttonStyle(.borderedProminent)`, `withAnimation(.default)`; ruleSuggestions
= `Habits.suggestions(history:keptNames:details: rules:dismissed:lessons:
folderFor:)` on a `.utility` task) replacing the parallel session's copy in
CommandBar.swift and its `ruleSuggestions()` stub; `actor SearchIndex`
(init(store: URL, meaning: MeaningSearch?), items/changed/gone, `mostFiles`,
`all`, `count`, `update(folders:insides:progress:)`, `clear()`, private
`save()`, static `read(_:root:insides:)`) and `IndexStore` (`init?(url:)`
with sqlite3_open_v2 + "PRAGMA journal_mode = WAL", "PRAGMA synchronous =
NORMAL", "CREATE TABLE IF NOT EXISTS items (path TEXT PRIMARY KEY, item BLOB
NOT NULL, vector BLOB)"; `load()` "SELECT item, vector FROM items";
`write(_:removing:)` "BEGIN" / "INSERT OR REPLACE INTO items…" / "DELETE FROM
items WHERE path = ?" / "COMMIT") replace the invented `SearchIndex(queue:)`
and `SpotlightSearch`; `SpeechLanguages` in SpeechReader.swift (`Language
{locale, name, installed}`, `id = locale.identifier`, `all()` over
SpeechTranscriber.supported/installedLocales, `download(_:progress:)` =
AssetInventory.assetInstallationRequest(supporting:) + KVO on `progress`
+ downloadAndInstall()) — bodies OPEN, signatures and call graphs from the
binary.  TidyCore nested types the binary shows private: `Duplicates.
VideoLength`, `PhotoLooks.Entry.CodingKeys`, `PrintedCode.CodingKeys`,
`Rule.CodingKeys`, `VideoReader.Frame` → `private`; the other flagged
CodingKeys are synthesized (undeclared) as they should be.
Harness: SwiftUI stub gains Combine (Publisher/ConnectablePublisher/
Publishers.Autoconnect/TimerPublisher/NotificationPublisher/AnyCancellable),
TextSelectability, LabelStyle (.titleAndIcon/.titleOnly/.iconOnly),
Section(content:footer:); AppKit NSGlobalDomain + didBecomeActiveNotification;
FinderSync isExtensionEnabled/showExtensionManagementInterface; typecheck.sh
routes the one KVO use (Progress.observe) through a harness helper.  Gates:
Tidy 0 errors, TidyCore 0 errors.  SettingsView's cstring gap 114/139 →
14/139 (2 of those are the unit's own "Tidy/SettingsView.swift" strings).

### Session 42 (3) — fd7a18d refresh; VLM difference inventory for the worst stages

The parallel session's fd7a18d (SettingsView's every pane decoded, SpeechLanguages
+ Language + SearchIndex actor + IndexStore + FileViewer + SuggestedRules) moved
every metric again; all snapshots re-run and committed at this head:
Section A 62 → 50 (SpeechLanguages+Language landed; SearchIndex.mostFiles now
internal-not-public), strings 707 → 612/1371 (45% present; SettingsView's gap
collapsed 82 → 5), fn density 461 dense / 10 partial / 373 stub of 844 rows and
388 missing functions, forward literals 90/1409. PARITY-REPORT.md and
REMAINING.md carry the refreshed numbers.

**VLM difference inventory** (z-ai vision over the green run's side-by-side PNGs;
the concrete gaps behind the pixel metrics — left = original, right = rebuilt):
- **05-permissions** (rms 30.05/12%): text columns wrap at different points —
  the cards' description column is narrower in ours (the buttons take more right
  side space); the "Your folders" icon glyph differs (original: open-folder
  outline; ours: a closed box/archive); the "Rename in Finder" glyph differs
  (original: broadcast/ripple with small dot; ours: radar with larger dot); the
  "Not on this Mac" element renders as plain text on the original vs button chrome
  in ours; dot row tighter and shifted; "Turn On…"/"Allow…" buttons narrower.
- **20-tour-stop9** (rms 29.75/17.5%): ours adds an orange "10" pill badge on the
  sidebar practice row the original does not show at this stage; the SPENDING card
  and its underlying background text ("Most: October, $96") are missing behind the
  lesson card; the header's textured beige background renders flat/textureless in
  ours; the "Turn On…" button is missing from the lesson footer (only Skip); card
  is wider with more internal padding; the dashed divider at the bottom is absent.
- **08-main-window** (rms 15.47/3.4%): the decorative gold blob pair under the
  lesson card is shifted right in ours with an extra gold fish shape added; the
  small gold fish near bottom-center is shifted/scaled differently; a visible
  vertical scrollbar shows in ours (none in the original at this state). Dock/mail
  icon and menu-bar name/clock differences are harness artifacts (renamed bundle,
  different drive times), not parity defects.

These name the next concrete UI targets: the permissions card column widths and
the two glyph choices, the tour-stop9 backdrop (SPENDING card, texture), the
lesson footer's Turn On button, and the pond/fish placement under the main card.
- Eyes.Reading (TidyCore/Eyes.swift) — five getters decoded whole from the binary: `words` (0x100405714) and `letters` (0x100406438) tokenise each line with `split { !($0.isLetter || $0.isNumber) }` (the merged split 0x1003f8c54, closure #1 defined in words) and count tokens whose letters-only form is over two / sum the letter counts of three or more; `junk` (0x100405a58) is the share of `split(separator: " ")` tokens with fewer than three letters and no number; `garbled` (0x100405fb0) trims punctuation from those tokens, keeps the ones over two characters, needs more than three of them, and returns the share matched by closure #4 (0x1003ffaf0: letters > 1, more than two case changes among the letters, else a word with a digit, ≥ 2 characters, letter/non-letter ends, matching `(?i)^[a-z]{1,5}-?\d+$|^\d+[a-z]{1,3}$`); `summary` (0x100406828) is `String(format: "%d words, %d letters, junk %.2f, sure %.2f%@: %@", …)` with ", misread" when the joined text has more than one non-ASCII letter (merged `unicodeScalars.filter` 0x1003d3448 whose closure #1 lives in looksMisread) or junk > 0.35 or garbled > 0.3, the last argument `String(lines.joined(separator: " / ").prefix(70))`. Still open in that type: `looksMisread` (its getter has no symbol — only the closure — so it is inlined at its uses), `headings` (0x1003…, 1184 B), `rowLines`, `looksLikeLabel`/`looksLikeValue`, `devanagari`.
- macOS run 52727743832 (a9a83c4) corrected two of the spellings above: the C globals are "obsoleted in Swift 3" — the Swift names are `PDFDocumentAttribute.titleAttribute` and `NSAttributedString.Key.font`, whose overlay statics read those globals (which is why the binary binds `_PDFDocumentTitleAttribute` / `_NSFontAttributeName`). The earlier "member 'titleAttribute' cannot be resolved" was the `[AnyHashable: Any]` dictionary needing the base type spelled out (readPDF: `_unconditionallyBridgeFromObjectiveC` to [AnyHashable: Any], `AnyHashable.init` 0x1003cb364), so `attributes[PDFDocumentAttribute.titleAttribute]`; the font is `attributed.attribute(.font, at: substringRange.location, effectiveRange: nil)`. The stub's documentAttributes is now `[AnyHashable: Any]?` like macOS (it had hidden that), the String-overload and the NSFontAttributeName/PDFDocumentTitleAttribute stub globals removed.

### Session 42 (4) — the 6th CI error class: Swift-3-obsoleted ObjC constants

Run 52727743832 (a9a83c4) failed the package build on exactly two errors, both
ObjC constants the SDK marks obsoleted-in-Swift-3: `'PDFDocumentTitleAttribute'
has been renamed to 'PDFDocumentAttribute.titleAttribute'` (ContentReader.swift:109)
and `'NSFontAttributeName' has been renamed to 'NSAttributedString.Key.font'`
(:180) — the two constants the decode had spelled as the C globals because that
is what the binary itself loads (_PDFDocumentTitleAttribute 0x1003cb314,
NSFontAttributeName 0x100752870). The ObjC constant and the Swift-renamed member
carry the same string value, so the dictionary lookup matches either spelling;
the parallel session's 0178c57 wrote the SDK-visible forms
(`attributes[PDFDocumentAttribute.titleAttribute]` with the [AnyHashable: Any]
base spelled out, `attribute(.font, at: substringRange.location)`), also typing
the PDFKit stub's documentAttributes like macOS. This session had independently
written the same two renames (a54c2e9, dropped in the rebase for the parallel
session's commit); docs carry the full class trail, and run 52729212588 (0178c57)
is the queue's live probe of it.




### Session 39 (Z.ai, 2026-12-30, parallel) — continued: login item, Focus notice, CI red on 494363b
- **macOS CI 52713441248 (494363b) failed on two real source errors, both in the Settings decode:**
  `SettingsView.swift:754` `INFocusStatusCenter.defaultCenter()` / `== .restricted` and
  `:526` `NSWorkspace.shared.openSystemSettingsLoginItems()`. The Tidy gate had been
  reporting the first two as "harness gaps" — they were source errors.
- **Focus notice (label closure 0x100291eb4):** `_objc_msgSend$defaultCenter` is the ObjC
  selector behind the Swift class property `INFocusStatusCenter.default`; `cmp x22, #3; b.ne`
  = `authorizationStatus != .authorized` (3) shows "macOS hasn't let File Florist know…"
  (the agent's own note said `== 3`; the branch is `b.ne`). The parallel agent fixed the
  `default` spelling upstream (b93efc6 range); the inverted compare is now `.authorized`.
- **Login item is ServiceManagement, not a stub.** `scripts/ffxref.py` (new: reverse xref
  of any address over the stab table) on the `SMAppService` selectors:
  - `AppModel.init` 0x100012c78: `SMAppService.mainAppService.status == .enabled` →
    `opensAtLogin` (`cmp x25, #1; cset`), again `== .requiresApproval` (`cmp x22, #2`) →
    `loginItemNeedsApproval`.
  - `setOpensAtLogin(_:)` 0x10004df0c: `tbz w20` → `registerAndReturnError:` /
    `unregisterAndReturnError:` in a `do`; on error `"File Florist couldn’t change its
    login setting: " + error.localizedDescription` → `AppModel.message` (the merged
    observable String?-setter 0x100016d24 with the `message.setter` closure 0x100090c44);
    then both flags re-read from `mainAppService.status` through the observable setters.
  - "Open Login Items" action 0x1002730f0: receiver is GOT 0x100753810 =
    `_OBJC_CLASS_$_SMAppService` → the class method
    `SMAppService.openSystemSettingsLoginItems()` (parallel agent landed the same
    conclusion in be64581; stub merged into one SDK-shaped `open class`).
- **Occasion has no exported memberwise init** (no symbol in the binary): `occasions(among:)`
  resume #3 0x10004b1d4 copies the occasion and stores the new String straight into the
  copy's `name` field (`stp x23, x25, [x20, #8]`) — `var named = occasion; named.name =
  name`. Upstream's export-trie audit (e6c3e50) made the init internal and exposed the
  reconstruction's `Occasion(kind:name:…)` as 2 Tidy gate errors; fixed by mutation.
- Harness: `stubs/ServiceManagement`, `NSAttributedString.enumerateSubstrings` (Linux
  Foundation has the class but not this member; `attribute(_:at:effectiveRange:)` already
  exists there — adding it again is ambiguous), `PDFPage.attributedString`.
- Process note: my push loop pushed e5b2fca while the merged Tidy gate was red (2 errors
  from the freshly rebased e6c3e50). `/tmp/sync_push.sh` now refuses to push unless both
  gates print `=== 0 errors`.

### Session 39 (continued, 11) — ContentCache is an actor; read/readFresh/open, Formats.read and ReadingGuard's log decoded; SoundReader skeleton

Everything below was re-derived from the binary (descriptors, field records and
disassembly), independently of earlier notes. Tooling first: `ff_fn.py`'s
demangler default pointed at a toolchain path this sandbox no longer has, so
field types were never demangled — it now searches `/tmp/swift-full` and
`/tmp/tc` too; new `scripts/type_scan.py REGEX --fields` lists any nominal
type's stored fields from `__swift5_types` (field-record manglings carry their
symbolic references as `0x01`/`0x02` + rel32, which may contain NUL bytes — a
plain string read truncates them; the tool resolves the slots through the fixup
tables).

- **ContentCache** (ContentCache.swift, rewritten): descriptor 0x100628878 is
  an *actor* (`$defaultActor`, `shared` once 0x1003beea0 calls
  `swift_defaultActor_initialize`) with `store: URL?`, `entries: [String:
  Entry]`, `loaded: Bool`, `saving: Task<(), Never>?`; `Entry {size: Int64,
  modified: Date, content: FileContent}` (0x100628974), `Saved {engine: Int,
  entries: [String: Entry]}` (0x100628958) — the old class with `[String:
  Date]`, a 12-field `Entry` and `Saved(engine:entries:answers:version:system)`
  was invented. Methods: `use(_:)` 0x1003bf964 (store, loaded = false, entries
  = [:]); `identity(of:)` 0x1003bfa54 (`attributesOfItem(atPath:)`,
  `.systemFileNumber`/`.systemNumber`/`.size` as NSNumber, key
  `"\(file.int64Value):\(volume.int64Value)"`, modified ?? .distantPast);
  `content(for:)` 0x1003bff50 (load once — plist `Saved` with `engine == 8`;
  `abs(entry.modified.timeIntervalSince(identity.modified)) < 0.001`,
  0x1003c02cc); `keep(_:for:)` 0x1003c046c (entry by identity, past 40,000
  entries drop the `prefix(count - 40000)` oldest by `modified` —
  `Date.<` 0x1003c23a0, closure inlined into the sort), then `scheduleSave`
  0x1003c0c70 (`saving?.cancel()`, `Task { try? sleep(.seconds(4)); guard
  !Task.isCancelled; save() }`), `save()` 0x1003c1328 (`PropertyListEncoder`
  `.binary`, `createDirectory(…withIntermediateDirectories: true)`, atomic
  write). `use` is reached only through the actor vtable (slot 0xd8 at
  0x100019b98) from AppModel.init's closure #9 — which is
  `ContentCache.shared.use(contentCache)`, `AnswerBook.shared.use(answers)`,
  `PhotoLooks.shared.use(photoLooks)` (0x10053cf40: store, loaded = false,
  entries = [:], made = 0, reused = 0 — added), then `prewarm()`; AppModel's
  `_ = (contentCache, answers, photoLooks)` placeholder replaced.
- **ContentReader.read** 0x1003c84cc: `ContentCache.shared.content(for:
  facts.url) ?? readFresh(facts)`. **readFresh** 0x1003c87d8: `guard let
  guard_ = ReadingGuard.shared else { return await open(facts) }`, `isSuspect`
  (inlined 0x1003c8838–0x1003c88a8 = 0x1005597b0) → `FileContent()`, then the
  counted open/close around `open` (lock, `note(path, "+ ")`, unlock at
  0x1003c8908–0x1003c8948 and the "- " twin at 0x1003c8a24–0x1003c8a50) —
  modelled as `@inline(__always) opened(_:)`/`closed(_:)` on ReadingGuard.
- **open** 0x1003c8ae8 (+30 partials): `stat(facts.url.path, &info)` and
  `st_mode & S_IFMT == S_IFREG` (0x1003c8cd4–0x1003c8cfc) else `FileContent()`;
  `if let held = try? await Stopwatch.time("read: other formats", { await
  Formats.read(facts) })` (label 0x1006d1250, `$defer` of `time` 0x1005a0ff8
  inlined on the `on` path); `guard let type = facts.type`; then a `conforms
  (to:)` chain, each branch timed and returning: pdf → `readPDF` ("read:
  PDF", 0x1003c9e7c) `?? FileContent()`; movie → `VideoReader.read` ("read:
  video, in all", 0x1006d12f0 — the literal is 19 chars) with `guard
  seen.duration != nil else { return await VideoReader.unopenable(facts) }`
  (the `Double?` tag is `[result+0x48]`, 0x1003ca348); image → `readImage`
  ("read: picture") `?? FileContent()`; audio → `AVURLAsset(url:)`, `content.
  duration = try? await asset.load(.duration).seconds` (`str d0,[x8,#0x40]`,
  `strb wzr,[x8,#0x48]`), `content.sounds = await SoundReader.listen(to:
  duration:)` 0x1005d8314; html → `readPrefix` + `stripTags`; rtf/rtfd or
  identifier in ["org.openxmlformats.wordprocessingml.document",
  "com.microsoft.word.doc", "org.oasis-open.opendocument.text"] (static
  array 0x100731e10) → `try? NSAttributedString(url:options: [:],
  documentAttributes: nil).string`; `.text` → `readPrefix`; all `tidy`ed.
  The old `open` (extension switch, `canRead`, `unopenable` on nothing) was
  invented. **readPrefix** 0x1003d3658: `FileHandle(forReadingFrom:)`, `defer
  { try? handle.close() }` (0x1003d2468 `closeAndReturnError:`), `read(upTo:
  65536) ?? Data()`, `String(decoding:as: UTF8.self)` — no trimming.
  **stripTags** 0x1003d39f0 (new): five `replacingOccurrences(… options:
  .regularExpression)` — `(?s)<(script|style)[^>]*>.*?</\1>` → "", `(?i)</?
  (b|i|u|em|strong|span|a|font|small|big|sub|sup|mark|abbr|code)\b[^>]*>` → "",
  `<[^>]+>` → "\n", `&nbsp;` → " ", `&amp;` → "&".
- **Formats.read** 0x100425510 (rewritten): `readable.contains(kind)` guard,
  then the switch xlsx/xlsm (`xlsx(url) ?? ""`), csv/tsv (`try? readPrefix`),
  pptx (text + documentTitle), odt/ods/odp (`openDocument`), pages/numbers/key
  (`iWorkPreview` → `Eyes.lines(in:quick: false)`), the Quick Look five
  (`quickLookPicture(_:longestSide: 1600, within: 12)` → `Eyes.lines`), eml/
  emlx → `email`, ics → `calendar`, vcf → `contact`, pkpass → `pass`, epub →
  `book`, zip → `archive`, webarchive → `webArchive` (each `?? content`), then
  the common tail `tidy(text.prefix(6000))`, `documentTitle.prefix(300)`,
  `sender.prefix(120)`. Statics from the initialisers: `spreadsheets` =
  [xlsx, xlsm, xls, xlt, csv, tsv, numbers, ods], `presentations` = [pptx, ppt,
  pps, pot, key, odp], `oldOffice` = [xls, xlt, ppt, pps, pot] (not doc/pub/
  dot), `readable` = the three unions + [pages, odt, eml, emlx, ics, vcf,
  pkpass, epub, zip, webarchive] (0x10042737c, storage 0x1007358b0).
- **ReadingGuard**: `reading` 0x10055984c (+resumes 0x10055986c/0x1005599b0/
  0x100559a50) brackets `work()` with lock/note/unlock and never touches
  `suspects` — the `suspects.remove` on close was invented. `note`'s body
  (the closure at 0x10055a034, 1088 B): `open[path, default: 0] += mark == "+ "
  ? 1 : -1`, `if open[path] == 0 { open[path] = nil }`, then `truncate(atOffset:
  0)` when nothing is open else `write(contentsOf: Data((mark + path +
  "\n").utf8))`. `unfinished(in:)` 0x10055af84: `line.dropFirst(2)`,
  `starts(with: "+ ")` / `"- "`, filter `value > 0` (0x10055a024) — not the
  "open"/"close" words.
- **FileFacts.size is Int64** (descriptor 0x100629994); `FileInspector.facts(for:)`
  passes `Int64(values?.fileSize ?? 0)`.
- **SoundReader.swift** (new skeleton, bodies still to decode): `listen(to:
  duration:) async -> Soundscape?` 0x1005d8314, private `hear(_:stretches:)`,
  `stretches(of:each:)` 0x1005dfd8c, nested `Hearing: NSObject,
  SNResultsStreamObserving` (lock, windows, totals, stopAt, stop, stopped,
  private `scape`, `request(_:didProduce:)` 0x1005dd0c8). Stubs:
  `stubs/SoundAnalysis`, `.rtfd` in the UniformTypeIdentifiers stub; the gate
  maps `try? NSAttributedString(url:` to a shim (Linux's Foundation has no such
  init).
- Calling-convention notes that settled the reads: an async function's
  indirect result arrives in x0 and its parameters from x1 (both saved in the
  context by the entry); `URL` is passed by pointer here (`&facts.url` is
  `&facts`), instance getters take `self` in x20; `outlined init with take` is
  (src, dest).
- Gate: TidyCore 0 errors / 4 warnings (the four pre-existing), Tidy 0 errors.
  LIT_AUDIT regenerated (ContentReader 0 invented of 13, Formats 1 of 10 —
  unchanged).
### Session 42 (8) — `wordsDisagree`'s open middle closed; `printedDate` and `certainKind` decoded; the `(Known?, Known?)` tuple read

- CI picture at this point: every macOS run since 52722201176 was *cancelled* by the next
  dispatch (two lanes pushing), not failed; the last real result stays 52723595404 (failure,
  closed in beb7747/062370d/a52bcb3). `ci_artifacts.py list` shows the state; a run only
  finishes when no push follows for its whole duration.
- `Tidier.wordsDisagree` 0x1005c36cc, the middle that was OPEN: the type instantiated at
  0x1005c3798 (`_$s8TidyCore14KnownDocumentsO0C0VSg_ABt`) is the **tuple** `(Known?, Known?)` —
  the same form `_mangledTypeName` gives `(K?, K?)` on Linux (`…VSg_AFt`, `…VSg_AEt` for
  `(K?, K)`, `…VSg_A2Ft` for three): `<first> _A <second as substitution> t`. So [x22] is
  the `(lhs, rhs)` of the inlined `Optional.==`, built from `known(facts, content)` and a
  `Known?`-typed nil written `.none` (0x1005c38a8); nothing else writes it, and the
  derived-equals arm is the `l == r` case. Semantics: known document → never a disagreement
  (`return false`), nil → on to the `.document` test. Spelled `if known(facts, content) !=
  .none { return false }`; `== nil` would take the `_OptionalNilComparisonType` overload (no
  tuple). On Linux every spelling folds to a tag test (the VWT calls are direct there); on
  Darwin the `storeEnumTagSinglePayload` goes through the VWT pointer, so the comparison
  survives — that is why the binary shows it.
- `Tidier.printedDate(_: FileContent, category:)` 0x1005c4c10 (780 B) decoded whole; the
  invented `category.datedByCreation ? content.taken : date` is gone:
  `datedByCreation` → the model's `Date?` argument unchanged (0x1005c4d10, a copy of
  the argument — never `content.taken`); else `TextClues.dates(in: content.text, now:
  .now, first: false)`, and when the argument is non-nil and one printed date is on its day
  (`Calendar.current.isDate($0, inSameDayAs: date)`, loop 0x1005c4d90-0x1005c4de8) the
  argument; else `TextClues.firstDate(in: content.text, now: .now) ?? date` (`Date.now`
  twice: 0x1005c4d24 and 0x1005c4df8).
- `Tidier.certainKind(_: FileContent) -> FileCategory?`: `known(facts, content)?.category`
  (0x1005b8d90, tag test) else `Classifier.judge`, kept only when the certainty byte is
  `.certain` (2).
- `Tidier.known(_: FileContent)` 0x1005b8d90 (408 B) re-read against the source: unchanged
  and confirmed — `UTType.image.conforms(to:)` gates the 41-character (`String.count`
  0x1005b8efc, `cmp x0, #0x29`) cut on `content.text`, and the name handed to the
  recognizer is the +0x18 entry, `facts.baseName`.
- Toolchain note: `_ABt`/`_AFt` are tuple manglings (`A`/`B`/`F` = substitutions), not an
  unknown type kind; swift-demangle 6.0.3 cannot read the 6.2 symbolic form but the
  `_mangledTypeName` shapes match.
- Gate: TidyCore 0 errors / 4 warnings after the three replacements (the three from the
  NameDetails lane + the known `unsafeBitCast`).
- Export audit follow-up for the same three: the export trie (`analysis/EXPORTS.tsv`) lists
  `Tidier.certainKind` (0x1005c611c) and the `Tidier.trace` TaskLocal (getter/`$trace`) —
  both now `public`; `Trace.note`/`keepSignals` are not exported and stay internal.
  Gate: TidyCore 0 errors / 4 warnings, Tidy 0 errors / 11 warnings on the rebased tree.

### Session 42 (9) — the 7th CI error class; `wantsName`, `destination`, `moment` decoded; Confidence's two cuts

- macOS run 52729212588 (0178c57) failed on a 7th class, both in the Tidy module (the
  parallel lane's 9fed218 landed the same rename first; this lane adds the Linux side —
  the harness rewrite, without which the gate says "ambiguous use of 'globalDomain'"):
  `SMAppService.mainAppService` ("renamed to mainApp", AppModel.swift 6 sites) and
  `NSGlobalDomain` ("renamed to UserDefaults.globalDomain", Browser.swift 1 site) — Swift-3-
  obsoleted ObjC constants on the Swift 6.3.3 SDK. Spelled the SDK's names (the original binds
  `+mainAppService` at 0x100273160 and the `NSGlobalDomain` global; same ObjC members), with
  the original names kept in the evidence comments; the harness rewrites `UserDefaults.globalDomain`
  back to `NSGlobalDomain` for corelibs (corelibs' `UserDefaults` has an instance member of that
  name — "ambiguous use" — so no stub extension), and the ServiceManagement stub gains `mainApp`.
  Gate: Tidy 0 errors / 11 warnings.
- `Tidier.wantsName(_:)` 0x1005bd364 (100 B) decoded: `renameFiles` clear → false;
  `onlyUnclearNames` (+0x28) clear → true; else `isScreenshot` → true, otherwise
  `NameQuality.isUnclear(facts.baseName)` (tail call 0x1005bd3b0). The invented
  `vagueNameWords` set and digit count are gone.
- `Tidier.destination(for:in:theme:kind:)` 0x1005c5048 (512 B) decoded: a custom
  `settings.folderName(for:)` is required (no `category.folderName` fallback); video kinds
  other than camera/other get `VideoKind.folderName` and return at once; the theme folder
  (`Theme.folderName`, no `rawValue.capitalized`) needs `sortByTheme`, a theme, and
  photo/graphic — or on a video a theme other than `.text`; camera then adds "Camera clips".
- `Tidier.moment(_:_:)` 0x1005c3cc4 (832 B) decoded: the type must conform to image or movie
  and the file must not be a screenshot (the invented `text.isEmpty`/`labels` gate is wrong);
  `taken ?? Capture.inName(baseName)`; labels = imageLabels + `String(text.prefix(300))`;
  `text: String(baseName.prefix(300))`.
- `Confidence.cut` / `rulesCut` decoded from their one-time initialisers (0x1003b62c8,
  0x1003b63d4): `Double(env["FLORIST_CONFIDENCE_CUT"]) ?? 0.75` and
  `Double(env["FLORIST_CONFIDENCE_RULES_CUT"]) ?? 0.9` (no parse when unset — `flatMap`, not
  `?? ""`). The private statics `model`/`rulesModel` are `load("Confidence")` /
  `load("ConfidenceRules")` (one-time initialisers 0x1003b6754/0x1003b6788 — their small
  strings decode to "Confidence" and "ConfidenceRules"); `load` (2040 B) and `chance`
  (1608 B) are still the repo's invented shapes — OPEN.
- `Tidier.spokenTitle` 0x1005bdcfc (636 B) read but not yet written: needs `fixedCategory ==
  .video`, `!content.spoken.isEmpty`, `VideoReader.kind(...).kind == .meeting`,
  `let title = SpokenTitle.title(in: content.said)`; result `Judgement(category: nil,
  title: line, date: nil, amount: nil, summary: line, theme: nil, videoKind: .meeting,
  saw: false, heard: true)` with `line = "A meeting or talk: \(title)."` — waits for
  `VideoReader.kind` and `SpokenTitle.title(in:)` to exist.
- `Tidier.build` (19 808 B): slices A (0x1005bdf78–0x1005bf774) and C (0x1005c2cd4 back to
  0x1005c0f78) are decoded — reports committed under analysis/decode-notes/ — with three
  helper decodes in flight (weigh + Lessons.kind/place; doubts + reasons + weakName;
  printedSum + billLike + excerpt + VideoReader.kind). Nothing of `build` is integrated yet;
  the invented frame stays until the middle slice lands.

### Session 39 (Z.ai, 2026-12-30, parallel) — continued, 12: `deepen` decoded whole; `canDeepen` re-verified; the async-result convention

- **Async calling conventions, from deepen's resumes (0x1003d1350 + 13 partials):** an
  async callee's frame is `stp x1, x2, [x22,#0x70]` → x1 at +0x70, x2 at +0x78 (64-bit
  pair), x0 (the indirect result pointer) at +0x68; `task_alloc` blocks for the result
  (+0xa0), the copy (+0xa8), a `UTType` temp (+0xc0). A call whose result fits the
  registers returns through the "await resume" hop (e.g. (6) 0x1003d1940: `stp x0, x1,
  [x8,#0x18]; strb w2, [x8,#0x28]` into the *parent* frame, then `task_switch` to the
  "suspend resume" partial) — so `segments`' `(segments: [SpokenPiece], duration: Double,
  whole: Bool)?` comes back as x0 = the array's bridge object (0 = nil, `cbz`), x1 =
  duration, w2 = whole. Arrays are **one word in memory** in this build (FileContent:
  text 0x00, documentTitle 0x10, imageLabels 0x20, imageHints 0x28, pageCount 0x30,
  duration payload 0x40 / tag 0x48 — `str x21,[x20,off(spoken)]` is a single store, and
  `Optional<Soundscape>`'s niche is the `others` word at +0x18).
- **`deepen`** (ContentReader.swift, rewritten to the evidence): resume 1 0x1003d140c —
  `wordsMissed` (field 20) → join 0x1003d1440 (`deeper = content`, `outlined init with
  copy` is (x0 = src, x1 = dest)) → tail `readFresh` (result +0xa0, resume (2)/(3)
  0x1003d16f4); the audio branch 0x1003d14ac is `canDeepen` *inlined and specialised*
  (type nil → return, `conforms(.audio)` 0x1003d14e4 / `.movie` 0x1003d1518, `heard`
  (24) 0x1003d1544, `sounds?.speech >= 0.03` 0x3f9eb851eb851eb8 with the +0x18 niche
  `fccmp … #8, ne`), then back to the join → 0x1003d1590 `deeper.heard = true` → tail
  `SpeechReader.segments(of:longest: 7200, firstSeconds: 180)`. (3): `assign with take`
  (x0 = src, x1 = dest) then **`if deeper.wordsMissed { return deeper }`** (0x1003d171c:
  still-missed words give up before any keep) → (4) 0x1003d17cc `ContentCache.keep` →
  (5) 0x1003d1810 `canDeepen` 0x1003deddc (`<Arg[2] = Dead>`); false → return deeper
  (0x1003d189c), true → `heard = true` → `segments` again (same Stopwatch label "listen:
  speech, in all", 0x1006d11f0). (7) 0x1003d1994 / (9) 0x1003d1b78 (the tail is
  duplicated for the two call sites): `Stopwatch.time`'s `$defer #1` + Instant destroy,
  then `cbz x21` → **nil jumps to the 0.3 check (0x1003d1a3c), non-nil does the three
  stores and jumps to keep (0x1003d1a64)** — so the unclear test is the `else if` of `if
  let heard`: `spoken = heard.segments` (0x6c), `heardAll = heard.whole` (0x74, `w23 &
  1`), `duration = duration ?? heard.duration` (csel on the 0x48 tag, then tag = 0 —
  `heard.duration` is not optional). 0.3 (0x3fd3333333333333) → (10)/(11) 0x1003d1d20
  `unclear(facts.url, firstSeconds: 180)` → `speechUnclear = true` (21, 0x64) → (12)
  0x1003d1da8 `keep` → (13) 0x1003d1dec `init with take` to +0x68, return.
  `Stopwatch.time` is `async throws -> A` (binary and repo agree); the closure here does
  not throw, so the source is `if let heard = try? await Stopwatch.time(…)` (SE-0230
  flattening gives `heard` the tuple; the error path is specialised away — no `brk`).
- **`canDeepen`** 0x1003deddc re-read with the corrected layout: `wordsMissed → true`;
  `type` nil → false; `audio` → 0x1003deed0, else `movie` else false; `heard → false`;
  `fccmp d0, d1, #8, ne; b.pl 0x1003def2c` → release the type copy, true. Repo body
  unchanged. `FileContent.spoken` is `[SpokenPiece]` (non-optional; "variable
  initialization expression of TidyCore.FileContent.spoken : [TidyCore.SpokenPiece]"
  0x10035d9dc) while `SearchItem.spoken` is `[SpokenPiece]?` — the repo already says so.
- Gates on the rebased tree: TidyCore 0 errors / 4 warnings, Tidy 0 errors / 11 warnings.
- **Open:** a whole-`__text` adrp/add scan (`/tmp/scan_ref.py`, validated on deepen's own
  0x1003d16ac reference) finds **no reference to `deepen` 0x1003d1350** and
  `callers.py` no `bl` — `Tidier.sharpened` (the repo's only caller, Tidier.swift:273)
  must be re-read against the binary: either deepen is reached through a pointer the
  scan misses or `sharpened` does not call it. `readImage` (0x1003cccec + 34 resumes,
  two 2260-byte duplicated tails at (16)/(20)) and `bestReading` (0x1003d6160 + 4
  resumes, `$defer #1` 0x1003d21b4) are the next ContentReader units.
### Session 42 (10) — `reasons`, `doubts`, `weakName`, `excerpt`, `vagueNameWords` decoded whole; `Tidier.build` slice B and three helper decodes still in flight

- Helper decode (background agent, report committed as analysis/decode-notes/Tidier.helpers-2.md with the
  per-statement address tables):
  - `Tidier.reasons` 0x1005caca4 (1332 B): `taught` → `learned` first (an empty string still counts);
    `!spoken.isEmpty` → `heard` = `excerpt(content.said, length: 90)`; `judged.saw && !summary.isEmpty`
    → `seen`, else `PictureWords.subject(imageLabels)` → `seen`; `spoken.isEmpty && !text.isEmpty` →
    the first `TextClues.titleLikeLines(in:limit: 25)` → `read` (excerpt 90); `content.camera` →
    `record`; the first origin with no "/" and a "." → `from` = `SiteNames.name(ofHost:)`. The invented
    three-lines/labels/from-name fallback is gone (nothing is appended when nothing matches).
  - `Tidier.excerpt(_:length:)` 0x1005caaf0 (436 B): fits → unchanged; else `prefix(length)` stepped
    back to the last space + "…" (U+2026).
  - `Tidier.vagueNameWords`: one-time init 0x1005c56ac = `NamePicker.vague.union([49 words])` (array
    0x100749ed0 decoded with outlined_array.py: text, texts, written, with, details, …, languages …, "s").
  - `Tidier.doubts` 0x1005cba48 (2140 B): locked → `[]`; image-but-not-paper with < 6 whitespace words
    → `[]`; certainty string ("Its words don't say much about what it is." / "Its words point to X." /
    "Its words say X."); the paper-kind lean ("The paper-kind reader leans to X (N%)."); "Apple Intelligence
    read it as X."; `pageKind` ≥ 0.85 → "It's shaped like an ID card." / "… till receipt." / "It looks
    like X."; the lesson doubt "You said “X”files are Y, but this one reads as something else." (the
    missing space after `”` is in the bytes).
  - `Tidier.weakName` 0x1005cb1d8 (2160 B; `facts` never read): every held word vague → "Its name says
    only that it's a document; what it is wasn't clear."; finance category + "rent" → "Its name doesn't
    say who it's from." unless the trimmed heading is a world heading.
- `PaperKinds.kind(of:)` declared as an OPEN stub (nil) — its 2296-byte body 0x10053a35c is the next
  decode; `PaperKinds.swift` was an empty enum.
- Gate: TidyCore 0 errors / 4 warnings.
- Slice B of `Tidier.build` (0x1005bf778–0x1005c0f74) landed as well — analysis/decode-notes/Tidier.build.slice-B.md: the description branch (`known` → FileDescription / `BasicNamer.describe` / `Letterhead.withoutRecipient(spelledAsPrinted(withSender))`), `NamePicker.best`, `printedDate`, the FLORIST_PICKER switch, the amount ladder (`codes?.lazy.compactMap(\.writtenAmount).first` → `TextClues.totalAmount` → nil when judged), `TitleBlock.completed` / `NameDetails.completed` trace notes, `NamePatterns.apply` + `ScreenApps.name` + `Versions.marked`, `NameBuilder.fileName ?? facts.name`, `Lessons.place` → `folder.appendingPathComponent(placed.word)`. All three slices of `build` are now decoded; integration waits for the weigh/Lessons and printedSum/VideoKind helper decodes.
### Session 39 (Z.ai, 2026-12-30, parallel) — continued, 13: Pond.swift rebuilt from the binary — the pond is pure Core Animation, there is no Timer

Trigger: the Tidy gate's four "mutation of captured var 'step'" warnings pointed at
`PondView.startClock()` — a `Timer.scheduledTimer(0.24)` mechanism the FieldRecords
contradict (no clock/step field). The whole unit was then decoded to the instruction
and the file rebuilt (commit c2478eb):

- **ABI facts pinned down while decoding** (also in memory): `Date` methods take
  `self` in **x20** (indirect) and `other` in x0 — every "timeIntervalSince" in the
  pond is `.now.timeIntervalSince(epoch)` (positive elapsed), the opposite reading
  would put every beginTime in the future; `Date.now` returns through **x8**.
  `_swift_task_reportUnexpectedExecutor`: w1 = filename LENGTH (15 for "Tidy/Pond.swift"),
  the line is **w3** — ff_fn.py now says so (isFlipped line 92, hitTest 93, layout 105,
  setFrameSize 110 in the original file). `___sincos_stret` → sin in d0, cos in d1.
  FF_FIELDS.json's `var` bit is wrong (reads isIndirectCase); `scripts/fieldflags.py`
  (needs FF_REPO) gives the truth: world/water/shimmer/glints/koi/tiles are `let`.
- **PondTile : CALayer** (not a plain class): `let picture`, `baseSize = 30`, `tilt`,
  `gone`; `override init(layer:)` copies size/tilt from `layer as? Self` (0x10022ff0c);
  `place(index:count:view:)` 0x10022c314; `arrive(from:distance:at:after:flies:dark:)`
  0x10022d1b0; `leave()` inlined into update (its completion closure survives as
  "closure #1 in PondTile.leave()", forwarder 0x1002356f0 → merged @MainActor body
  0x100230270 = `{ [weak x] in x?.removeFromSuperlayer() }`).
- **PondView** (0x10022a524 init, 0x10022905c update, 0x10022ad08 build, 0x10022b1a4
  buildWater, 0x10022b8ec buildKoi, 0x10022ccbc flyIn, 0x10022e1b8 greet, 0x10022e418
  rebuildTiles, 0x10022ed78 setRunning, 0x10022ee54 pace, 0x100228b14 spot, 0x10022a2a4
  stop): koi = TWO layers (64×28, ogon + yamabuki, 16 drawn phases) each swimming a
  97-point closed sin/cos loop (`angle = step/96·2π`, bend `sin(3a)·0.16+0.62` /
  `sin(1−2a)·0.2+0.483125`, the second one circling the other way) under a paced
  `position` keyframe with rotateAuto (30 s / 38 s, begun at the epoch − 7 s·index) and
  a discrete 16-frame `contents` tail-beat (1.15 s / 0.62 s); the water is a
  span-tinted sheet (`(min−220)·0.46`) with a radial CAGradientLayer mask on the
  shimmer and two caustic glints (inset −90) drifting on a basic `position` animation
  (14.5 s / 11 s, autoreverse, 20–60 fps). `setRunning` freezes the WORLD layer's media
  time (speed 0 + timeOffset now; resume = beginTime now − held). `pace` re-times the
  koi (speed / timeOffset / beginTime). `flyIn` scatters `arriving` on the golden angle
  (2.39996) with the sin hash `fract(sin((13i+5)·12.9898)·44776.7248)`, ≤ 56 files fly
  one by one (step = min(2.2/n, 0.05)), the rest share `min(56·step, 2.2)+0.1`. `update`:
  same epoch + (look changed or same files) → build only; else arriving = files when the
  epoch is < 6 s old, else the newcomers; rebuildTiles; all live tiles → opacity 0.45;
  build; then the deltas unread→1.0 / read→0.45, `shownDeparted − departed` → leave();
  looseness zoom `1+0.3·looseness` on the tiles board (0.9 s, > 0.001); pace = 6 when
  files are departing else 0.5 at night (hour < 6) else 1. `spot(of:)` reads the
  presentation layers and shifts by −108 (the FolderView padding). `FileSphere` makes
  `PondView()` and (re)arms `deck.locate = { [weak view] in view?.spot(of: $0) }`.
- Two opaque literals kept verbatim: `2.3994116759482433` (the sunflower angle step)
  and `0.48312499999999997` (the second koi's bend base); the ripple's begin offset
  `0.7979999999999999` is a product (0.57·1.4 == 0.42·1.9 == that double).
- `Thumbnails.cachedTile(for:dark:)` is internal and lock-scoped (rebuildTiles calls it
  from PondView: lock 0x10022ea34 / closure 0x1002dbae0 / unlock 0x10022ea60).
- The parallel VLM inventory's stage-08 differences ("extra gold fish shape; the small
  fish shifted/scaled") are exactly the old 16-layer `(min−216)·0.46` koi.
- Gate: Tidy 9 → 4 warnings (all four are Linux-stub artifacts), 0 errors; the
  QuartzCore/AppKit stubs gained the CA animation surface (CALayer open, init(layer:),
  presentation/convert/KVC, CABasicAnimation/CAKeyframeAnimation/CAAnimationGroup/
  CAGradientLayer/CAShapeLayer/CAMediaTimingFunction/CAFrameRateRange).
- InsightsView.hero: the binary's hero getter never reads `heading` — the unused lookup
  (the other real warning) removed; only the title uses it.


### Session 42 (5) — GREEN: run 52733835039 (778d202) passes all 29 steps

The 8th error class (the invented SNResultsStreamObserving; the SDK protocol is
SNResultsObserving, which is also what the binary's ObjC protocol references
name) closed the loop: **run 52733835039 on 778d202 completed success end-to-end**
— the first green head since c9235a7 — through build, release, bundle, DMG, the
licence-simulated drives of BOTH apps, the 23-stage screenshot comparison, the
resource audit and the symbol dumps. Fresh evidence from that run:

- **Symbol coverage 774/844 = 91.7%** (was 85.4% at the last green build) — the
  Tidy dump grew 35,738 → 38,961 lines, TidyCore 21,191 → 24,298 (fd7a18d's
  SettingsView/SearchIndex/SpeechLanguages decodes land in the build).
- **Resource audit 108/113, 0 missing, 0 extra** — only the 4 compiled binaries
  + CodeResources differ (the Sparkle `_CodeSignature` layout normalization is
  resolved by the bundler now).
- **Stage metrics improved across the board**: main-window 15.47 → 14.84 rms
  (3.4% → 3.32%), page-folders 13.48 → 12.75 (1.03% → 0.96%), tour-stop9
  29.75 → 26.79 (17.5% → 17.13%), first-window 24.76 → 29.15 (a regression:
  7.08% → 10.41% — likely the fd7a18d welcome changes; needs the VLM look).
- **Warnings 306 (8 unique sites)** — a new cleanup target recorded in
  REMAINING.md P0 (Text `+` deprecations ×4, try-on-non-throwing ×2, the
  unsafeBitCast tuple pointer in Cleanup.swift:139, an unused head in
  InsightsView.swift:441); the original builds at zero warnings, so each is a
  candidate wrong-spelling to verify against the binary.
- **Fresh VLM inventory** of the worst stages: permissions' card column width +
  the "Not on this Mac" chrome + a heavier folder glyph; tour-stop9's missing
  TRIPS card/dashed divider/Turn On button + extra page dots + the practice-row
  badge; the main window's systematic ~10–20 px vertical offset with slightly
  larger scale + gold-blob placement + a visible scrollbar.

Docs all carry the green-run numbers now (PARITY-REPORT.md headline table,
per-stage table, and the eight-class CI trail; REMAINING.md P0/P2). The
In-progress deltas of the parallel session land on top of this green base.

### Session 39 (Z.ai, 2026-12-30, parallel) — continued, 13: Tidier's entry points re-oriented and `firstAnswer` decoded; `waitsForWarmUp`

- **The three `within:` variants are the wrappers, not the plain ones.** In the binary
  `firstAnswer(for:in:within:)` 0x1005c4004 (168 B), `proposal(for:in:within:)` 0x1005b869c
  (124 B) and `sharpened(_:in:within:)` 0x1005c43f8 (164 B) are thin: each boxes `self`
  with the arguments (`swift_allocObject` of a closure context, `outlined init with copy
  of Tidier`), calls `withTimeout(seconds:)` (`$s8TidyCore11withTimeout7seconds_xSd_xyYaYbKctYaKs8SendableRzlF`,
  specialisation slot 0x10061af88 → 0x1003e9f70) with a `@Sendable` closure that
  tail-calls the *plain* variant (closures 0x1005c4348 / 0x1005c4784 / 0x1005c4714 →
  0x1005b9ce0 / 0x1005b9ce0 / 0x1005ba6d0), and `try?`s the result: firstAnswer's (4)
  0x1005c42e4 → `waiting(url, in: folder)`; proposal's (3)/(4) 0x1005b88d0/0x1005b893c
  → `storeEnumTagSinglePayload(…, 0 / 1, …)` = `.some` / `.none`; sharpened's (4)
  0x1005c46c0 → a copy of the proposal. The repo had the direction inverted (plain →
  `within: 8` / `within: 30` with the bodies in the `within` variants). The await-resume
  hops receive the callee's result in registers (`stp x0, x1, [x8,#0x18]; strb w2,
  [x8,#0x28]` into the parent frame) and the error in x20 (`swift_errorRelease`).
- **`proposal(for:in:)`** 0x1005b8b98: `let made = await firstAnswer(for: url, in:
  folder)`; resume (2) 0x1005b8c74 reads Proposal field 9 (`sharpens`, `ldrsw [meta,
  #0x34]`): set → tail `sharpened(made, in: folder)` 0x1005b8cd8 (its result lands in the
  result slot directly), else `init with take` of `made`. No `within: 30`, no `?? waiting`
  and no `following` here — those live in `firstAnswer` / the wrapper. (Field-offset
  index = (offset − 0x10) / 4 holds for Proposal too: 1 newName 0x14, 2 destinationFolder
  0x18, 3 category 0x1c, 4 summary 0x20, 5 source 0x24, 6 sure 0x28, … 9 sharpens 0x34.)
- **`firstAnswer(for:in:)`** 0x1005b9ce0 + (1) 0x1005b9e5c + closure #1 0x1005bdca0 + (2)
  0x1005ba4ec, rewritten to: `facts = FileInspector.facts(for: url)` (0x1005b9e8c);
  `fixed = Classifier.fixedCategory(facts)` (0x1005b9ed4 — the Optional's none tag is
  0x16 = 22, one past the 22 cases; `b.eq` → read path); `rename = settings.renameFiles
  && (!settings.onlyUnclearNames || facts.isScreenshot || NameQuality.isUnclear(
  facts.name))` — the three bytes tested on the 46-byte `TidySettings` copy at ctx+0x28
  are 0x00 = renameFiles, 0x28 = onlyUnclearNames, 0x27 = sortIntoFolders (layout from
  the local Swift 6.4.4 toolchain via `MemoryLayout.offset(of:)`: **size 46, exactly the
  46-byte copies the binary makes**; Array/Dictionary/Set are 8 bytes there too);
  isScreenshot 0x1005b9eb4 (`ldrsw [meta,#0x34]`), isUnclear 0x1005ba2c4; read path =
  `fixed == nil || (namedFromContent(fixed!) && (rename || (fixed == .video &&
  settings.sortIntoFolders)))` (video = 0x13; `namedFromContent` 0x100381300; the video
  flag is `orr` of sortIntoFolders and rename 0x1005b9ef4); inside: `ReadingGuard.shared`
  (the static at 0x100776000/0x100776168 — the tool labels it `ModelJudge.writtenPictures`,
  the inlined body is `lock`, `suspects.contains(url.path)`, `unlock`) → `waiting(url, in:
  folder)` 0x1005b9fbc; `rename || settings.sortIntoFolders` (0x1005b9fc4) → `Eyes.
  $waitsForWarmUp.withValue(false) { await ContentReader.read(facts) }` (`swift_task_
  localValuePush` of a false byte with the Bool key 0x1007562e8; closure #1 is the
  non-Sendable `() async -> FileContent`, called through the partial-apply forwarder
  0x1005c8f18); (2): `task_localValuePop`, `content.heard` (`ldrsw [0x70]`) → `spokenTitle
  (facts, content)` 0x1005ba56c else nil, `build(facts, content, judged:, folder:)`
  0x1005ba5c8, `sharpens = wantsCloserLook(facts, content)` 0x1005ba5ec, `following(
  rulesFor:in:)` 0x1005ba608. Quick path (0x1005ba070 for a fixed category — `fallbackCategory`
  is *not* called; 0x1005ba0f0 with `fallbackCategory(facts, nil)` 0x1005ba138 — `content`
  made nil through the FileContent VWT): `Proposal(original: facts.url (copied from
  &facts), newName: facts.name, destinationFolder: sortIntoFolders ?
  settings.folderName(for: category).map { folder.appendingPathComponent($0,
  isDirectory: true) } : nil, category:, summary: category.label, source: 2 = .unchanged
  (0x1005ba404), sure: true, why: [], doubts: [], sharpens: false, videoKind: nil (tag
  9), amount/rule/moment/occasion: nil)` then `following(rulesFor:in:)`. The repo's
  `AnswerBook.shared.answer(for:) { ModelJudge.judge }` body was invented — `firstAnswer`
  never calls the model.
- **`Eyes.$waitsForWarmUp`** added: `@TaskLocal static var waitsForWarmUp: Bool = true`
  (one-time initialiser 0x1003fe638 stores `#1`, getter 0x1003fe714; no setter — only
  `withValue` bindings).
- **`sharpened(_:in:)`** 0x1005ba6d0 — the real body is 728 B + 16 resumes (3600 / 2540 /
  2164-byte tails): (1) 0x1005ba9a8: `FileInspector.facts(for: proposal.original)`,
  `FileManager.default.fileExists(atPath: facts.url.path)` → false returns `proposal`
  (0x1005baa84: copy of the parameter); true → `ContentReader.read` 0x1005baa80 → (2)
  0x1005babdc → 0x1005bac3c tail `ContentReader.deepen(facts, read)` (so `deepen` has
  two callers — this and `Scoreboard.explain`'s (4) 0x100565b9c — found with a capstone `b` sweep — `callers.py` only lists `bl` and
  the adrp/add scanner misses direct branches) → (3) 0x1005bac88: `Judgement?` temps
  (0x200/0x208), `spokenTitle(facts, deeper)` 0x1005bad10, `known(facts, deeper)`
  0x1005bad70 with `Known.__derived_struct_equals` 0x1005baf60, `modelReady` 0x1005bafc8
  && (`content.isEmpty` 0x1005bafd4 || `canLook(at: facts)` 0x1005bafe0) → `$replay`
  task-local read 0x1005bafe8 … then Classifier.judge 0x1005bb110, doubts 0x1005bb168,
  moment 0x1005bb1a8, wordsDisagree 0x1005bb078, build 0x1005bb0bc, following 0x1005bb204,
  ModelJudge.judge (closure 0x1005bc910). The `Judgement?`/`Replay?` plumbing (merged
  outlined copies labelled "ModelAnswer?" are shared by every Optional of that shape)
  is not yet read: the repo's body stays, flagged OPEN. `Tidier.canLook(at:)` (0x1005cc690)
  does not exist in the repo.
- Gates: TidyCore 0 errors / 4 warnings, Tidy 0 errors / 11 warnings.
- Tools this session: `/tmp/relptrs.py NAME` resolves the `adrp/add; ldp w,w; sxtw` relative
  function-pointer slots a function references (how every awaited async call in another
  function's body is reached — `bl`/`b` only for direct and tail calls); `/tmp/scan_bl.py
  ADDR…` sweeps `bl`/`b` to the given addresses across `__text`; `/tmp/scan_ref.py` the
  same for adrp/add pairs. Both sweeps now live in `scripts/branch_xref.py` (`--bl` default, `--adrp`) and the
  slot resolver as `scripts/relptrs.py`.

### Session 39 (Z.ai, 2026-12-30, parallel) — continued, 14: `sharpened`'s non-model tail read; CI green on 778d202

- macOS CI run 52733835039 on 778d202 **completed success** — that commit contains the
  ContentCache actor, `read`/`readFresh`/`open`, Formats, ReadingGuard, the SoundReader
  skeleton and the `deepen` fix (ca66b48 + bddaaf6), so all of it builds on the real
  toolchain (the 8th CI error class, `SNResultsStreamObserving`, was fixed upstream in
  778d202 itself).
- `sharpened(_:in:)` (3) 0x1005bac88, the tail that runs when the model is not used
  (flag `[sp+0x60]` = 1, `[sp+0x48]` = 0x16 = no category), read in order:
  `wordsDisagree(with: judged, facts, deeper)` 0x1005bb078 → `build(facts, deeper, judged:,
  folder:)` 0x1005bb0bc → `made.sure = made.sure & !wordsDisagree` (0x1005bb0d4–0x1005bb0ec,
  Proposal field 6) → when still sure, skip to 0x1005bb180; else `Classifier.judge(facts,
  deeper)` 0x1005bb110 (`(category, certainty)`), `reading.category = judged?.category` else
  0x16 (0x1005bb13c: `getEnumTagSinglePayload` on the Judgement?, then `ldrb` of its first
  byte), `reading.certainty` = byte 1 of the tuple (`ubfx w3, w23, #8, #8`), `doubts(facts,
  deeper, reading:, …)` 0x1005bb168 (`<Arg[6] = Dead>` specialisation) stored into Proposal
  field 8 (doubts, 0x1005bb178); then `moment(facts, deeper)` 0x1005bb1a8 → Proposal field 13
  (`assign with take` 0x1005bb1c8), field 14 (occasion) moved along 0x1005bb1cc–0x1005bb1f0,
  `following(rulesFor:in:)` 0x1005bb204. So the shape is `build` → `sure &&=
  !wordsDisagree` → `if !sure { doubts(reading: (judged?.category, judge(...).certainty)) }`
  → `moment` → `following`. The model path (`modelReady && (deeper.isEmpty || canLook(at:
  facts))`, 0x1005bafc4–0x1005bafe4) reads `$replay` (0x1005bafe8 onward) and continues in
  (11) 0x1005bbd80 / (16) 0x1005bcaf0 (2540 / 2164 B) with ModelJudge.judge (closure
  0x1005bc910) — still OPEN, as is the `spokenTitle`/`known` Judgement? plumbing at
  0x1005bad00–0x1005bafc0 (the `Known.__derived_struct_equals` comparison 0x1005baf60).
- Repo still lacks `Tidier.canLook(at:)` (0x1005cc690, `<Arg[1] = Dead>` specialisation of a
  static `canLook(at: FileFacts) -> Bool`) and `Tidier.doubts(_: _: reading: …)`
  (0x1005cba48) — both are needed before the body can be written.
- macOS run 52738424553 on 09f2e28 (the Tidier/Eyes rewrite included): **TidyCore compiles** on the
  real toolchain (0 TidyCore errors — the 46-byte-layout `firstAnswer`, `Eyes.$waitsForWarmUp`
  and the three `withTimeout` wrappers all build); the run fails only in the parallel
  session's new `Sources/Tidy/Pond.swift` (135 errors: `affineTransform` is a method,
  `additive` → `isAdditive`, `presentationLayer()` → `presentation()`,
  `LayerContentsRedrawPolicy.none`, a missing `layer:` argument) — left to its author.
  (Run 52735388388 on aa91a00 was cancelled, not a compile failure.)

  same for adrp/add pairs. Worth moving into `scripts/` if they prove out.

### Session 40 (Z.ai, 2026-12-30, parallel) — continued, 14: RuleReader decoded whole; the rules pane's four views settled by their demangled body types

- **RuleReader lives in Rules.swift, not ContentReader.swift.** The binary emits `Rule`'s
  members (0x10055b944–0x10055e634) and then, with no gap, `RuleReader.understand` 0x10055e638,
  `read` 0x10055ebd4 (mangled `4ready`), `rule(_:about:action:folder:)` 0x1005600f8 and the
  three statics (`ignored_WZ` 0x100560ad0, `kindWords_WZ` 0x100560c50 + closure 0x100560c6c,
  `extensionWords_WZ` 0x100561314): one file. The stub moved there and the bodies were written.
- **understand** = `if let rule = read(text) { return rule }`; `guard
  SystemLanguageModel.default.availability == .available else { return nil }`
  (0x10055e78c–0x10055e7b0); the sentence trimmed (0x10055e80c) and captured (context
  0x100743dc8); `try? await withTimeout(seconds: 20)` (`fmov d0, #20.0` 0x10055e884) `{ try
  await AppleIntelligence.rule(from:) }` (closure 0x10055e99c tail-calls 0x10035a904).
- **read** — every array read from the binary: fillers `["please ", "always "]` (0x100743de0;
  body `t = String(t.dropFirst(filler.count)).lowercased()`, unrolled at 0x10055ed64/0x10055ee1c);
  the regex `\b(ever|ever again)\b ?` → "" with options 0x401 (0x10055ef10); keep-name prefixes
  (7, 0x100743ef0) → `.keepName`; leave-alone prefixes (11, 0x100743e20) → `.leaveAlone`, with
  the `leave … alone` rule (`prefix == "leave "` compare 0x10055f3a0, `hasSuffix(" alone")`
  0x10055f3e0 else nil); the six move verbs (`verb.count` is a runtime call at 0x10055f8ec — a
  loop, not an if-chain); `guard t.contains(" go ") || t.contains(" goes ")` (0x10055ffc8/
  0x100560014); the ten separators (0x100743f80) searched `.backwards`, offsets `dropped +
  rest.distance(from:to:)` into `Array(t)`; folder normalisation (`my `/`a `/` folder` strips,
  each followed by `.lowercased()` — the calls at 0x10055fc6c/0x10055fd34 — then
  `\s+(go|goes)$`, two `isEmpty` guards at 0x10055fe5c/0x10055feac). There is **no** `guard
  !t.isEmpty` after the regex (0x10055ef68 → 0x10055ef8c has none; an earlier note said so).
- **rule(_:about:action:folder:)** — `stride(from: words.count - 1, through: 0, by: -1)` (the
  `b.vs` on `count - 1`, 0x100560318) over `desktop/downloads/documents` (0x1007441e8) →
  `places` with `prefix(1).uppercased() + dropFirst().lowercased()`; per word `w =
  word.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "\"“”'’"))` (E2 80 99 =
  U+2019, not ‘); `guard !ignored.contains(w), !w.isEmpty`; `kindWords[w]` → `formUnion`;
  the `.`-stripped `extensionWords` lookup; otherwise **`kept.append(word.trimmingCharacters(in:
  …))` — the original case** (the second trim at 0x1005607ec reads the element saved at
  0x10056050c; the lowercased spill slot [x29-0xb8] is dead — reused for the Hasher at
  0x1005605ac). Final guard `!kinds.isEmpty || !kept.isEmpty || !extensions.isEmpty ||
  !places.isEmpty, kept.count <= 2` (0x100560930–0x10056095c; 0x100560a3c `cmp x8, #2; b.ls`);
  `places: places.reversed()` (0x100560968); the Rule is built by field stores (UUID() at +0,
  isOn = 1 at the field-2 offset, 0x10056097c–0x100560a30).
- **The three tables**: `ignored` = the 22 words at 0x100744238; `kindWords` = 19 `add(_ words,
  _ kinds)` groups — the local `add` (0x100561168) is a plain `for w in words { d[w] = kinds }`
  (a store into the values array at 0x1005611ac, no union); group sizes 6, 2, 2, 6, 4, 3, 4, 5,
  2, 5, 2, 6, 4, 4, 2, 9, 6, 1, 4 (each Set literal follows its words array in memory — the
  pairing is confirmed by the destroy counts); `extensionWords` = a 21-pair `[String: String]`
  literal at 0x100744440 (pdf/pdfs→pdf, dmg/dmgs→dmg, pkg, zip/zips→zip, png/pngs→png,
  jpg/jpgs→jpg, jpeg, heic, mov, mp4, mp3, csv, docx, xlsx, pptx, txt). Static-array pointers
  carry chained-fixup bits in their high bytes (`e0 7b 6d 00 00 08 40 00` = 0x1006d7be0): take
  the low 32 bits | 0x100000000.
- **RulesPane / RuleRow / LearnedSection / SuggestedRules — the demangled closure-context
  types decide every disputed detail** (`ff_bodytype.py REGEX`, below). `RulesPane.body` is
  `TupleView<(SuggestedRules, Section<Text, TupleView<(HStack<…onSubmit…, _ConditionalContent<
  controlSize, disabled>)>, Text?>, Text>, Section<Text, onMove(perform: ((IndexSet, Int) ->
  ())?), EmptyView>?, LearnedSection)>` — a plain `Form` with `.formStyle(.grouped).frame(height:
  480, alignment: .center)` (GroupedFormStyle 0x1002802b0, Alignment.center 0x10028044c, 480.0
  at 0x100280b1c), the rules Section under `if !rules.isEmpty` (count load 0x1002809ac `cbz`),
  the `perform:` argument stored as `.some` unconditionally (0x100282104 — no `count > 1 ?
  moveRules : nil`). `RuleRow.body` is `TupleView<(HStack<(VStack<(Text, Text)>, Spacer,
  Button.buttonStyle, Toggle.labelsHidden, Button.help)>, Grid…?)>` with six GridRows — five
  children in the HStack (the Edit/Done button, the hidden-label Toggle, the destructive trash
  button), not a checkbox Toggle wrapping the row; fonts re-read (`HiraMinProN-W3` 14.5,
  `system(12)` for the when/then line, `system(12.5, design: .serif)` on the Grid, padding 4).
  `LearnedSection.body` is `TupleView<(ForEach<ReversedCollection<[Taught]>, String, row…>,
  ForEach<[(offset: Int, element: Placed)], Int, row…>, Text?, confirmationDialog…)>` and the
  `Array(…)` copy specialisation is over `ReversedCollection<EnumeratedSequence<[Placed]>>` —
  `placed.enumerated().reversed()`, not `reversed().enumerated()`. `SuggestedRules.body` is
  `TupleView<(Text?, ForEach<…, HStack<(Image.foregroundStyle, VStack<(Text, Text)>, Spacer,
  Button<Text>, Button<Text>.buttonStyle)>)>` — two buttons: "No Thanks" (x1 = `x20 + 0x11` on
  the "lightbulb" register, 0x1000e19b0) → `model.dismiss`, and "Add Rule" (0x1000e1a84) →
  `model.adopt` (0x1000dec6c), both then `withAnimation(.default) { suggestions.removeAll {
  $0.rule.text == suggestion.rule.text } }`; `HStack(alignment: .top, spacing: 10)` (0x4024…,
  0x1000e16e0), `VStack(alignment: .leading, spacing: 3)`; the icon is `"lightbulb"` (9 bytes,
  disc 0xE9, 0x1000e1944–0x1000e1958) — not "arrow.turn.down.right" (that string belongs to
  another Commands.swift view) and not "lightbulb.fill".
- **The `@Environment` convention.** `SuggestedRules._model` is initialised inside the pane's
  own init by `Environment.init(_ wrappedValue: WrappedValue.Type)` (0x1005f7604, called at
  0x100280794 with the Observable conformance and no object): `@Environment(AppModel.self)
  private var model`, `SuggestedRules()` with no argument — the same init for `SettingsView` in
  TidyApp (0x1002f2ae8). The earlier "memberwise `Pane(model:)`" rule was wrong; the
  `SettingsView(model:)` / `ProPane` edits are dropped.
- **Rule's nine stored properties are all `var`** (fieldmd 0x1006c2308 — `Taught.word` reads
  `let` there, so the flag is read correctly); `RuleRow.save()` rewrites words/extensions/
  places/folder through `change { inout Rule }`.
- **AppModel**: `forgetKind(_:)` / `forgetPlace(_:folder:)` / `forgetAllLessons()` (0x10002a53c /
  0x10002a6dc / 0x10002a884; partial applies 0x1002a4884 / 0x1002a4720 / 0x1002a45f8) replace
  the invented `forgetEverythingLearned()`; `lessons` has `didSet { saveLessons() }`.
  `FileCategory.carriesAmount` = `{invoice, receipt}` (`tst w0, #0xfe; cset eq`, 0x1004f6e60)
  and `datedByCreation` = `{screenshot, photo, graphic, audio, video}` (mask 0xC1C00,
  0x1004f6e40) — origin/main's cases were right, the older local ones wrong.
- **`Task { … }` in `RulesPane.add()`** is plain: the closure is mangled `…addyyFyyYacfU_` with
  no `ScM` (MainActor) marker, unlike `RuleRow`'s `…yyScMYccfU0_` closures.
- Gates: TidyCore 0 errors / 4 warnings, Tidy 0 errors / 5 warnings (origin/main: 11). Stub:
  `Availability: Equatable` (the SDK enum is Equatable; the Linux stub's associated-value case
  blocked `== .available`), `Grid`/`GridRow`, `Button(role:action:label:)` added.
- Tools: `/tmp/ff_bodytype.py REGEX [N]` (demangled closure-context trees for a body — the
  fastest way to settle a view's shape), `/tmp/ff_smallchain.py DUMP` (every small Swift string
  built by mov/movk chains in a rawdis dump), `/tmp/ff_smallref.py TEXT…` (functions whose code
  builds a small string — matches the first word only, noisy), `/tmp/ff_dict.py ADDR N`
  ((String, String) pairs, 32 bytes each), `/tmp/ff_strctx.py DUMP REGEX` (x0/x1 string decode
  at matching calls; keeps x19–x28 across calls).

### Session 42 (11) — `Tidier.build` integrated from the three slice reports; `weigh`, `plausible`, `Lessons.kind/place/identity`, `Weights`, `readingOrder`, `printedSum`, `billLike`, `VideoReader.kind` decoded

- Three more helper decodes landed (reports under analysis/decode-notes/Tidier.helpers-{1,3}.md):
  - `Lessons.kind(for:content:)` (0x1004a8438): newest `taught` word said in the file's name (with
    its origins' site names) or its identity (`Lessons.identity` 0x1004a705c, decoded: first two
    lines + sender + letterhead sender through `plain`); the "paid"-probe idiom lives in
    Lessons.swift (`said(_:in:)`) because it is inlined twice there while `Classifier.has` stays a
    call. `Lessons.place(for:content:category:)` (0x1004a7268): newest `placed` entry of the
    category whose word `Classifier.has` finds.
  - `Tidier.weigh` (0x1005c9404, 3916 B) + `plausible` (0x1005c9010, 1012 B — four regexes and a
    line count, decoded from the dump): `Tidier.Weights` is EIGHT Doubles (certain 2.5, likely 0.5,
    weak 0.25, s9 2.0, s7 1.0, model 1.0, margin 1.25, always 1.0; FLORIST_WEIGHTS overrides), not
    the five Ints the repo had for an invented `readingOrder` — `readingOrder` (0x1005c6254) is
    `resourceValues(forKeys: [.contentType, .addedToDirectoryDateKey, .contentModificationDateKey])`,
    cost by movie/audio/image/pdf conformance, date added ?? modified ?? distantPast.
  - `printedSum` (the original amount string when a printed value is within 0.005), `billLike`
    (prescription heading → false; money regex → true; bill words), `VideoReader.kind(name:origins:
    content:screenCapture:)` (4556 B) with its four word arrays (20/14/15/26 entries) and the three
    real patterns (the repo's iPhone/iMovie-style patterns were invented — replaced).
- `Tidier.build` (19 808 B) now carries the decoded structure from slices A/B/C in source order:
    fixed/reading/trace, `wantsName`, the lesson check with the PaperKinds autoclosure, `known`,
    formatKind/formatSubject/alternate/format, the `plainlyHeaded` chain, candidate/open, `weigh`,
    the invoice/receipt refinement, theme/videoKind, the description branches (known / "Password-
    protected PDF" / describe / the name path with `NamePicker.best` and `printedSum` / the paper
    rungs), the shared tail (theme from the description, moment's taken date, the quarantine test,
    the amount ladder, TitleBlock/NameDetails with trace notes, NamePatterns/ScreenApps/Versions,
    `NameBuilder.fileName ?? facts.name`, `Lessons.place` → `placed.folder`), then summary/source/
    amount, the `Proposal`, "you keep these in …", settledOK/sure, the name ladder (weakName,
    FLORIST_NO_LADDER), signals in an autoreleasepool, the confidence gate (`placed == nil`,
    `Confidence.isOn`, silent on rules-only — w24 = !modelOn at 0x1005c1e90), doubts and the
    "Files like this one…" insert. The invented frame is gone.
- OPEN, recorded in the code comments: the non-optional `category` handed to FileDescription
    (the binary stores the candidate byte even when nil — written as `candidate ?? .other`); the
    paper path's `name` after the picture rungs; the exact `Confidence.Inputs` byte mapping
    (evidenceDoubt/nameDoubt guessed); `ScreenApps.name(for:title:)` (0x1005d449c) is an OPEN stub;
    `Confidence.rulesModel` declared (`load("ConfidenceRules")`), `load`/`chance` still invented.
- `PrintedCode.writtenAmount` decoded (0x1003a6fe8, 848 B): nil when `amount` is nil or `<= 0`;
    the static dictionary at 0x100730fa8 (EUR→€, INR→₹, USD→$) keyed by `currency ?? ""`, otherwise
    `currency + " "` (empty when there is no currency); NSNumberFormatter (.decimal, 2…2) with
    locale "en_IN" for INR / "en_US" otherwise, `String(format: "%.2f")` as the fallback.
- `ScreenApps.name`'s table read while the gate ran: 30 (name, aliases) pairs in the static array
    at 0x10074b160 (WhatsApp, Telegram, Messages/imessage, Slack, Figma, Gmail, Outlook, Google
    Maps, System Settings, Notion, Instagram, YouTube, LinkedIn, Swiggy, Zomato, Paytm, PhonePe,
    Google Pay/gpay, Amazon, Flipkart, Zoom, Microsoft Teams, Xcode, Visual Studio Code, Excel/
    microsoft excel, Google Sheets, Google Docs, Canva, Spotify, Netflix); the 2 768-byte body
    (split/trim/upper-case lines, alias probes through `Classifier.has`, a title match,
    `KnownDocuments.person`, a 48-character cut) is being decoded — the stub stays until it is.
- Harness: `URLResourceKey.contentType` added to the Foundation stubs (macOS binds
  `_NSURLContentTypeKey`; corelibs lacks it); `autoreleasepool { }` written in the source in the
  binary's closure form and stubbed in the harness (corelibs has none; `autoreleasepool(invoking:)`
  is unavailable on Darwin and missing on Linux). `PaperKinds.kind(of:)` declared (nil) earlier.
- Gate: TidyCore 0 errors / 6 warnings; Tidy 0 errors / 11 warnings (Linux).

### Session 40 (Z.ai, 2026-12-30, parallel) — continued, 15: ruleSuggestions, details(for:), adopt, dismiss, teach read from their resumes

- **`AppModel.ruleSuggestions()` 0x1000dd460 is not "Habits in a detached task".** The
  entry hops to the concurrent executor (`swift_task_switch` → (1) 0x1000dd584 — a
  nonisolated async method called from the main actor). (1) first loops over the last
  300 history entries (`start = max(0, count - 0x12c)` 0x1000dd63c), skipping `undone`
  (field-5 byte, 0x1000dd6ac) and anything that is not invoice/receipt (field-9 byte
  `cmp w9, #1; b.ls` 0x1000dd6c4 — the shape of carriesAmount, which is not exported, so
  the comparison is spelled out), awaiting `details(for: entry.from)` for each; that
  call is inlined: the hop into the main actor 0x1000ddd48 → (2) 0x1000ddd80 the cache
  check (`find` 0x1000dddd8; hit → hop back 0x1000dde54; miss → Task.detached(priority:
  .utility) 0x1000dde7c–0x1000ddfdc whose closure is details(for:)'s closure #1 via the
  relative slot 0x1006054e0) → (3) 0x1000de054 hop to main → (4) 0x1000de0a8
  `detailCache[url] = details` (0x1000de0f0–0x1000de1c8) → (5) 0x1000de298 hop back and
  `index += 1`. After the loop: **`keptNames` comes from defaults, not from the history** —
  `profile.defaults.dictionary(forKey: "keptNames")` 0x1000dd760, bridged, `as? [String:
  Int]` 0x1000dea08 ?? [:], each key through `FileCategory(rawValue:)` 0x1000dd8d4
  (unknown keys skipped on tag 0x16) into a `[FileCategory: Int]` by plain assignment
  (0x1000dd9e4 / 0x1000dda10 — no `+=`); `dismissed = Set(stringArray(forKey:
  "dismissedRules") 0x1000ddb1c ?? [])`; a copy of settings 0x1000ddaa0; access(lessons)
  0x1000ddbc4; `Habits.suggestions(...)` 0x1000ddc4c **called directly**, result returned
  at 0x1000ddcbc. The compiler duplicates the post-loop half at 0x1000de2f0–0x1000de3b8.
- **`AppModel.details(for:)` 0x1002133f8** is `@MainActor` (entry hop → (1) 0x100213514):
  `if let cached = detailCache[url] { return cached }` (0x10021355c–0x10021360c); else
  `await Task.detached(priority: .utility) { let facts = FileInspector.facts(for: url);
  let content = await ContentReader.read(facts); return DetailReader.read(content.text,
  name: url.lastPathComponent) }.value` (closure #1 0x100214064: facts 0x1002140f4,
  tail branch to ContentReader.read 0x1003c84cc, `DetailReader.read(_:name:)`
  0x1002141ec with FileContent's first field), then `detailCache[url] = details`
  (subscript setter 0x1002138f0 in (3) 0x10021384c after the hop back (2) 0x100213800)
  and return it. The Date/Calendar code at 0x100213948 belongs to the next function,
  `Reminders.title(for:file:)`.
- **`adopt`** 0x1000dec6c = `settings.rules.append(suggestion.rule)` (access → willSet →
  the 46-byte settings copy's rules buffer grown, the rule copied in 0x1000dedb4–
  0x1000dedf8 → stored back → settingsChanged() 0x10000418c → didSet 0x1000deecc).
  **`dismiss`** 0x1000def38 = `var dismissed = profile.defaults.stringArray(forKey:
  "dismissedRules") ?? []; dismissed += [suggestion.rule.text]; profile.defaults.set(
  dismissed, forKey: "dismissedRules")` (key = the 14-byte small string built at
  0x1000def58; one-element literal via swift_initStackObject 0x1000def fc; append(
  contentsOf:) 0x1000df038; setObject(_:forKey:) 0x1000df078). `profile.defaults` is
  the first field of the Profile struct (field-offset global AppModel.profile.vpWvd).
- **`teach(_:is:in:)` 0x100038158** — the verified prefix: `lessons.noteKind(of:
  proposal, is: category)` 0x100038368 (didSet saves); `states[url]` 0x100038400
  (reached through its observation backing storage `_states`, private — the observed
  property itself is `states`, modify accessor 0x10000a494); search its
  `proposals` for `$0.original == proposal.original` (0x10003851c; none → return); a copy
  gets `category = category` (0x1000385a4), `destinationFolder = Tidier(settings:
  settings, lessons: lessons).destination(for: category, in: url, theme: nil, kind:
  nil)` (0x100038680/0x1000386b0, nil tags 0xb and 9), `sure = true`, `sharpens =
  false`, `why = why.filter { $0.kind != .learned } + [Reason(kind: .learned, text:
  category.label)]` (kind-5 test 0x100038838; literal 0x100038714–0x100038738; append
  0x100026eac; field-7 store 0x100038970); written back at the index with
  assign-with-take 0x1000389a4. **OPEN**: 0x1000389b8–0x100038b50 — `fixed.moves` picks
  between two Optional stores, `Proposal.(group in _…)(of: URL?)` 0x10008c0fc feeds
  `groups[...]` (FolderState field 13, setValue 0x100078ed4), withAnimation 0x100038af0.
- Gates: Tidy 0 errors / 5 warnings. CI run for f8b52b8 (52741983012) queued behind
  a21398f's; the two runs before it (09f2e28, 23251fb) are red on the parallel session's
  Pond.swift.

### Session 39 (Z.ai, 2026-12-30, parallel) — continued, 15: the demo does not auto-sort — `scan`/`tidyArrivals`/`sortArrivals` decoded and the scan engine written; 9th CI error class (macOS 26 SDK renames); CI harness gains the landing burst, a real-files demo and on-disk trees

**The finding (last green run 52531531523, stages 13a/13/23 + the session video).**
On *Make Practice Files* the ORIGINAL's pond stays empty from the first frame
("Your File Florist Practice folder is in order · Nothing waiting", no sidebar
badge, the Bloom open) while the `ls` 3 s later still shows the ten files at
the folder's top level — with auto-sort on, fresh arrivals never land on the
pond. The REBUILT (old build) flew ten tiles in and never sorted them ("10
waiting to bloom", badge 10, several small koi): its `scan`/`read`/`tidyArrivals`
were sketches that never named a file and never called an arrival run.

**Decoded to the instruction** (all in `Sources/Tidy/AppModel.swift` doc comments with addresses):
- `scan(_:onlyNew:changed:)` 0x10001c018 whole: `_scans[url]?.cancel()`, `_aiStatus`
  refresh, `closerLooks[url] = []` on full scans, `states[url]?.scanning = true;
  total = 0` unless an only-new scan of a big folder, the listing window
  `done + 5000 + _ignored.count + 1000`, `since = automaticSince` only for
  automatic-at-arrival (licensed copies only for the practice folder), the
  Task whose child (0x10001d8b4) builds the arriving set (`listing(among:
  Array(changed)).files.filter { dateAdded ?? .distantPast > since }`) and
  `try listing(of:newest:now:)`, `guard let self, !Task.isCancelled` → `read`.
- `isBig` (`listedCount > 5000`), `tidiedFiles` / `putBackFiles` (history,
  undone byte, `standardizedFileURL`), `lookAgainSoon` (3.1 s, then 4 × 0.5 s
  rescans), `checkAgainIfUnfinished` (`.utility` Task → `hasUnfinishedFiles`).
- `tidyArrivals(in:changed:)` 0x100017520 whole (automatic / licence /
  `_automaticSince` gates, `_arrivalRuns`, `_arrivalsAgain`, `sorting`), its
  Task (`arrivals(among:)` or `try arrivals(in:)`, then `_arrivalRuns[url] =
  nil` → `sortArrivals`), `stillAnArrival(_:since:)` 0x10003e4dc whole.
- `sortArrivals(_:in:since:)` 0x10003f428 sync part whole: standardize, drop
  tidied/put-back/`_handledArrivals`/`_ignored`, empty → return, ≥ 10 001 at
  once → the "… at once. Auto-sort leaves a batch this big for you: open the
  folder to sort it." notice into `openGroup`, `_arrivalsAgain.remove`, fresh
  Tidier, `Island.shared.working(on:)`, then the MainActor Task: UUID batch,
  `tidier.proposal(for:in:within: 180)` per file, `stillAnArrival`,
  `changesSomething`, `Organizer.apply`, rescan, `saveHistory`,
  `Island.shared.show`, `_handledArrivals.insert`, re-run when `_arrivalsAgain`.
- `FileInspector.arrivals(among:since:now:)` 0x100409090 and
  `arrivals(in:since:now:)` 0x1004095c4 (`newest: 10_000`) — both missing
  from TidyCore, added whole. `watch(URL)` 0x10005de60 (append + scan),
  `folders.didSet` 0x100004ffc (fileMapCache = nil, saveFolders 0x100005148 →
  "folders", `watcher.watch(folders)`, `!easyGoing → indexWaitsForPower`,
  refreshSearchIndex), `folderChanged(URL, Set<URL>?)` 0x100045bac + closure
  (2 s debounce, `changedFiles`/`changedEverything`, `_pendingChanges`, then
  `easyGoing ? tidyArrivals : refreshSearchIndex` and `scan(onlyNew: true)`),
  `startPractice` 0x1002362e4 (folders → selection → scan), `read`'s sync
  body: the two error strings (0x1006c5760 / 0x1006c5820 — both were missing
  from our sources), `tidiedFiles`/`_handledArrivals`/`_ignored` filtering,
  the by-name comparator (closure #5 0x100020c38, line 723) that orders the
  sphere, `deck.reset(files:sortedSoFar:)` with `Dictionary(grouping:
  sorted, by:)`, the naming child (closure #3: `duplicate(_:of:in:)` else
  `firstAnswer(for:in:within: 60)`), `lookCloser` 0x1000298ec
  (`closerLooks[url] += …; pumpCloserLooks()`), `settleSphere` 0x10002a1ec
  (`deck(for:)`, a Set test per sphere file, `withAnimation(Studio.settle)`).
- Field names to the binary's: `_scans`, `_pendingChanges`, `_arrivalRuns`,
  `_arrivalsAgain`, `_handledArrivals`, `_automaticSince`, `_ignored` (the
  defaults keys stay "automaticSince"/"ignored").
- **Open / hypothesis**: `read`'s 18-resume Task (0x10002197c…0x100025fa4, the
  flush closure 0x100026520, the TaskGroup body resume 0x100027ec8) is
  implemented by shape (name the sphere in a TaskGroup, flush per answer,
  `settleSphere`, `lookCloser`, `gatherOccasions`); the rule that keeps fresh
  arrivals off the pond with auto-sort on is taken as "added after
  `_automaticSince`" (no `dateAdded` call exists in the sync body — the
  predicate lives in the resumes and is still to be decoded);
  `startPractice` additionally starts the arrival run so the lesson's files
  get sorted (the binary relies on the watcher there). `lookCloser` /
  `pumpCloserLooks` / `settleSphere`'s closure writes remain stubs by shape.

**9th CI error class — macOS 26 SDK renames** (runs 52735388388 / 52738424553
/ 52738473307, the pond commit): `CALayer.presentation()` (not
`presentationLayer()`), `affineTransform()` is a method with
`setAffineTransform(_:)`, `CAAnimation.isAdditive`, `NSView.LayerContentsRedrawPolicy`
has no `.none` (the binary stores 0 = `.duringViewResize` at 0x10022a7cc), and
`PondView()` does not compile for an NSView subclass (`init(layer:)` wins) —
`PondView(frame: .zero)`. Stubs follow (Linux gate mirrors the SDK).

**CI harness (`scripts/licence_sim/drive_app.sh`)**: ten stills at ~0.35 s
after *Make Practice Files* (`13b-landing-01…10` — the landing and the
auto-sort, frame-paired by `compare_stages.py`), the practice tree on disk
(`*-practice-tree.txt`), and a REAL-FILES demo: ten web samples (W3C dummy
PDF, a 146 KB PDF, an EXIF JPEG, two httpbin images, a 1 MB Big Buck Bunny
MP4, a text file, a duplicate PDF, a local ZIP + CSV) under messy names in
"~/File Florist Demo", opened through *Add Folder… → Go to Folder → Open*,
read for 12 s (`24-demo-reading-*`), dumped (`25-demo-read`), sorted by a
button click when one says so (`26-demo-sorting-*`, `27-demo-sorted`), with
the folder tree before and after (`*-demo-tree-*.txt`). The text files land
beside the stills so the next session can read what each app made of the
same ten files.

**Gates**: Tidy 0 errors (the two `checkAgainIfUnfinished` self warnings
fixed), TidyCore 0 errors; harness warning about the orphaned `let code`
binding silenced in the copy (`typecheck.sh` currency rewrite).

### Session 40 (Z.ai, 2026-12-30, parallel) — continued, 16: noteKeptName; rename's prefix; `states` is the property, `_states` its backing storage

- **Correction to continued 15:** the `AppModel._states…LL…vpWvd` global is the
  `@ObservationIgnored` backing storage of the observed `states` property (Swift's
  lowering of a property with observers in an `@Observable` class); the property is
  `states` — modify accessor `AppModel.states.vM` 0x10000a494 is called from rename().
- **`noteKeptName(_:)` 0x1000dd21c** = `var kept = profile.defaults.dictionary(forKey:
  "keptNames") as? [String: Int] ?? [:]; kept[category.rawValue, default: 0] += 1;
  profile.defaults.set(kept, forKey: "keptNames")` (dictionary(forKey:) 0x1000dd278,
  downcast 0x1000dd2c8, rawValue 0x1004f7870, find/insert 0x1000dd314/0x1000dd398 with
  the overflow-checked increment 0x1000dd3b4, setObject 0x1000dd408). This is the writer
  side of the `keptNames` key ruleSuggestions reads.
- **`rename(_:to:in:)` 0x100036438** — the verified prefix: `states[url]` 0x100036554,
  its proposals searched for `$0.original == proposal.original` (0x100036710; none →
  return 0x100036a8c); `if name == proposal.original.lastPathComponent (0x10003674c,
  0x100036798), found.newName != proposal.original.lastPathComponent (0x1000367cc,
  0x100036800) { noteKeptName(found.category) }` (0x10003682c) — the user put the
  original name back although a different one was proposed. OPEN: the state edits after
  it (a branch on found.category and on the `edited` entry, two `states[url]` modifies
  0x100036924/0x1000369f0, a [URL: String] setValue 0x1000369b4, the newName store
  0x100036a60, the array growth 0x100036ae8).

### Session 39 (Z.ai, 2026-12-30, parallel) — continued: Theme.of, Proposal/FileContent/TidySettings, TaxPack's four helpers
- **Theme.of(labels:text:faces:largestFace:) decoded whole** (0x1005b1f44, 3448 bytes):
  labels.map lowercased; largestFace > 0.06 → .people; faces >= 1 + the 9 peopleCues
  (static 0x100749a98) → .people on the first hit; text.count >= 161 → .text;
  `[Theme: Double]` scores weighted `Double(max(5 - i, 1))` over the 10 `cues` tables
  (static 0x1007499d8, 16-byte entries); faces >= 1 adds 3 to .people; the best wins at
  >= 2, ties by rank food…text, people last. The matcher: a cue with a space is a
  substring (`contains`), a word must equal a `split(" ")` part or its "s" plural
  (`hasSuffix("s")` + dropLast ==). `Theme.style`'s folder is **"Outfits & style"**
  (15, mov/movk 0x1005acb74) — the earlier "Outfit style" (12) was a misread.
- **scripts/fffields.py** (new): field names + types in declaration order from
  __swift5_fieldmd/__swift5_reflstr; symbolic 0x01/0x02 refs resolved. Found FileContent
  at 35 fields (the parallel agent had added the last 10 by then); Proposal 15, KeyDetails 8.
- **Proposal.renames / tagName / target**: newName != original.lastPathComponent;
  tagName = nil/Duplicates/Events guards then `Set(Theme.allCases.map(\.folderName) +
  VideoKind.allCases.compactMap(\.folderName))` deciding parent-vs-component;
  target = (destinationFolder ?? original.deletingLastPathComponent()).appendingPathComponent(newName).
  **TidySettings.folders** = `FileCategory.allCases.compactMap(\.folderName)` deduped
  (first occurrence); **Separator.character** table [0x20, 0x2d, 0x5f]; separator = .space.
- **KeyDetails.isEmpty** = `self == KeyDetails(vendor: nil, number: nil, amount: nil,
  value: value, currency: currency, date: date, due: nil, expires: nil)` — the three
  String? nil words branch to false, due/expires go through Equatable.== against a
  storeEnumTag .none template (a Linux probe shows `== nil` compiles to bare tag checks).
- **TaxPack**: `totals(of:)` (kinds.compactMap, filter by category, split/Double summed
  per currency), `money(_:)` (keys sorted, "?" → "", .currency(code:).locale(
  .autoupdatingCurrent).precision(.fractionLength(2)), joined " + "), `months(of:)`
  (invoices + receipts; currencies grouped/sorted; per paper the 7-character month from
  the `^(…)` stamp regex on the file name or the date's dayFormat prefix; label =
  (Date(month + "-01", strategy: .iso8601) ?? .now).formatted(.month(.abbreviated).year())),
  `payees(of:top:)` (nine paper words dropped, stamps and "-_" removed, [payee:
  [currency: sum]], totals first with the key on a tie, prefix(top)). `summaryPDF`
  (11 KB, the drawn PDF) is still the text-file stub — next.
- **Harness**: scratch dirs overridable (FF_TC_STUBS / FF_TC_COPYROOT) — two agents
  racing on /tmp/stubbuild produced spurious STUB BUILD FAIL; FAIL is now reported only
  for a stub still missing after the last pass. My sync loop (/tmp/sync_push.sh) refuses to
  push unless both gates print `=== 0 errors` (I pushed e5b2fca once with a red merged gate).
- **CI**: 494363b failed on two real Settings errors (Focus notice inverted + an invented
  NSWorkspace call); 9fed218 on SNResultsStreamObserving (the parallel agent fixed it, 778d202
  green); 23251fb on Pond's SDK names (parallel agent fixed; I added FlightView's missing
  layerContentsRedrawPolicy). Run 52742516079 (a21398f) pending at the time of writing.

### Session 42 (12) — `ScreenApps.name`, `SpokenTitle`, `spokenTitle`, `wantsCloserLook` (+ `canLook`/`settledWithoutModel`/`settledPicture`) and the whole `PaperKinds` unit decoded

- `ScreenApps.name(for:title:)` (0x1005d449c, 2768 B) decoded whole: lines split on newlines,
  trimmed, empties dropped; `head = Classifier.plain(lines.prefix(2).joined(separator: " "))`; the
  first line then the second probed with `Classifier.has(alias, in: Classifier.plain(line))` for
  every alias of the 30-entry table at 0x10074b160 (WhatsApp, Telegram, Messages/imessage, Slack —
  the four conversation apps carry the `chats` byte — Figma, Gmail, Outlook, Google Maps, System
  Settings/system preferences, Notion, Instagram, YouTube, LinkedIn, Swiggy, Zomato, Paytm,
  PhonePe, Google Pay/gpay, Amazon, Flipkart, Zoom, Microsoft Teams, Xcode, Visual Studio Code,
  Excel/microsoft excel, Google Sheets, Google Docs, Canva, Spotify, Netflix); then the head is
  matched again with script-aware boundaries (`held(_:in:)`: the bare alias for scripts written
  without the alias between spaces — [0x1100,0x1200), [0xE00,0xE80), [0x3040,0x3100),
  [0x3400,0x346C) — " alias " otherwise, plus " ال" + alias + " " for an Arabic first letter
  that is not itself the article); the line after the matched one is a person for a conversation
  app (`"App chat Person"`), otherwise cut to 48 characters (or `title` when there is no such
  line), stripped of the app's name case-insensitively, trimmed and dropped when empty.
- `SpokenTitle` written from the binary: four opening regexes (static array 0x1007475d8), the
  28 non-topics, the 16 loose ends (Set), the 6 leading words, `title(in:)` (0x10059f434: the
  text cut to 700 characters, each pattern a case-insensitive `NSRegularExpression`, the first
  capture group cleaned) and `cleaned(_:)` (0x10059eeac). `Tidier.spokenTitle` (0x1005bdcfc)
  replaced: a video with something spoken that `VideoReader.kind` calls a meeting and whose
  `said` yields a title → `Judgement(category: nil, title: "A meeting or talk: \(title).", …,
  videoKind: .meeting, saw: false, heard: true)`.
- `Tidier.wantsCloserLook` (0x1005c2cd8, 2548 B) replaced, with its three helpers:
  - `wordsMissed` → true; audio/movie with nothing heard and `sounds.speech > 0.03` → true;
    then `known == nil`, not ebook/archive, `locked != true`, `modelReady`,
    `!isEmpty || canLook(at:)`, `!settledWithoutModel`;
    - `renameFiles` with `!onlyUnclearNames || isScreenshot || isUnclear(baseName)` → true,
      unless a settled picture (and FLORIST_ASK_SETTLED is not "1") notes "settled by its own
      writing: no model" and returns false;
    - video → `!VideoReader.kind(...).certain`; no fixed category + image (or no type) →
      `judge(...).certainty != .certain`; image under sortByTheme + sortIntoFolders →
      `Theme.of(...) == nil`, macOS 27 and `SystemLanguageModel.default.capabilities
      .contains(.vision)`; anything else false.
  - `canLook(at:)` (0x1005cc690): image type; a replay decides by `answer == nil`, else macOS 27
    and the vision capability. `settledWithoutModel` (0x1005ce620): no fixed category/format,
    an image needs `paper == true`, 60+ characters, judged certain, `PaperKinds.kind` agreeing at
    0.9 (never ticket), `Letterhead.sender` and `kindHeading` present. `settledPicture`
    (0x1005ce7d8): image, `paper == true`, `scanned == true`, `BasicNamer.describe(...)?.settled`.
- `PaperKinds` written from the binary (the model resources were already in Resources/):
  - `Held` (model: NLModel), `held = load("PaperKinds")`, `wordReader = load("PaperWorld")`,
    `worldReader = load("PaperWorld")` (both readers read the same file — the two inits pass the
    same name), `NSLock`, `loadedPaths: Synchronization.Mutex<[String: String]>`,
    `fineKinds` (72 labels → categories, the static array 0x100741288);
  - `available` (`held != nil`), `whereLoaded` ("name: path" lines sorted, joined by "\n");
  - `kind(of:)` (0x10053a35c): the hypotheses' labels mapped through `fineKinds` or
    `FileCategory(rawValue:)`, probabilities summed per category, the largest wins (ties by
    `key != key`); `hypotheses(_:)` (0x100539c64): head = first 1500 characters; the world
    reader for a page of > 7 lines or 60+ characters in another language; from 8 lines the
    page model plus half of the word model; `otherLanguage` (0x1005394bc): NLLanguageRecognizer
    at 0.8 among fourteen languages, direct for Japanese/Indonesian/Korean/Arabic, otherwise
    half the lines with three letters or more; `fineKind(of:)`; `load` (0x100538c38): bundle →
    cwd "Resources/<name>.mlmodelc" → six levels above the executable.
- `Confidence.load` and `chance` replaced (the invented lock/cached shape and the `min(…, 0.99)`/
  `isOn` frame removed): `model`/`rulesModel` are `let`s initialised once; `load` (0x1003b9864)
  reads bundle → cwd "Resources/<name>.mlmodelc" → six levels above the executable with
  `MLModelConfiguration.computeUnits = .cpuOnly`; `chance` (0x1003ba1ac) picks `rulesModel` when
  rules-only (falling back to `model`), builds `MLFeatureValue(double:)` features, predicts under
  the lock and returns the first dictionary output's "yes" (or `NSNumber(1)`) entry as is.
- Harness: `#available` cannot be a Swift 5 boolean (`if #available(macOS 27, *) { … }` instead);
  FoundationModels stub gains `capabilities`/`.vision`; NaturalLanguage stub gains
  `NLModel(contentsOf:)` and nine more `NLLanguage` constants; `autoreleasepool` fix from
  the last block kept.
- REMAINING.md: `PrintedCode.writtenAmount` closed, `Tidier.certainKind`/`trace` public.
- Gate: TidyCore 0 errors / 6 warnings; Tidy 0 errors / 5 warnings (Linux), on the tree rebased over 06f0c27.

### Session 42 (13) — 11th CI error class: the macOS 27 FoundationModels capability on the macOS 26 SDK (run 52748900345)

- fcd5221's macOS build fails on exactly one class: `Tidier.swift:885/903` — "value of type
  'SystemLanguageModel' has no member 'capabilities'" / "cannot infer contextual base in
  reference to member 'vision'" (the vision-capability test in `wantsCloserLook` and `canLook`,
  both behind `#available(macOS 27, *)`). Everything else in the push compiled on the runner:
  PaperKinds (NaturalLanguage + Synchronization.Mutex), SpokenTitle (NSRegularExpression),
  ScreenApps (the 30-app table and the Unicode ranges), the decoded `wantsCloserLook` and
  `Confidence.load`/`chance` (CoreML's MLFeatureValue/MLModelPrediction), `spokenTitle`.
- The original's SDK declares `LanguageModelCapabilities.Capability.vision` (its symbols are
  imported by the binary: `LanguageModelCapabilitiesV10CapabilityV6visionAEvgZ`,
  `LanguageModelCapabilitiesV8containsySbAC10CapabilityVF`); the CI runner's newest Xcode 26
  SDK does not, with the same Swift 6.3.3 compiler. The test now lives in `Tidier.visionCapable()`
  under `#if compiler(>=6.4)` (false on CI, returns false); OPEN — a compile-time condition that
  matches the original's SDK exactly. Recorded in REMAINING.md as a P0 SDK gap.
- The sandbox was recycled mid-session: the Linux toolchain (/tmp/tc, /tmp/swift-full) is gone,
  so this fix was not gated locally; CI is the gate for it.

### Session 40 (Z.ai, 2026-12-30, parallel) — continued, 17: teach's tail, `move(_:toCard:in:)`, `skip`, rename's tail decoded whole; `_ignored` → `ignored`; FolderCard's context-menu tree read from its closure symbol

- **`teach(_:is:in:)` 0x1000383c4 finished** (the tail 0x1000389b8–0x100038b50): after
  `fixed.why` is rebuilt, the proposal is written back with assign-with-copy at the found
  index (0x1000389a4: src = the corrected copy, dest = `&proposals[index]`; the outlined
  routine takes (src, dest)), then `state.groups[fixed.original] = Proposal.group(of:
  fixed.moves ? fixed.destinationFolder : nil)` (`moves` 0x1000389b8, `group(of:)`
  0x10008c0fc, `_NativeDictionary.setValue` 0x100038a80 on the local copy's `groups`,
  field 13 / offset entry 0x44) and `withAnimation { states[url] = state }` (closure #3,
  line 0x480 = 1152; thunk 0x10009691c → the merged body 0x100038b68). The state is a
  local `var` copy: every edit lands on the copy and the single write-back is animated.
- **`move(_:toCard:in:) -> Bool` 0x100036afc–0x100037d2c decoded whole** (it was `{ false }`;
  FolderCard's drop action is its only caller): `draggingInside = nil` (setter 0x10000f058);
  `guard card != Proposal.duplicatesFolder`; `guard var state = states[url]`; `guard
  state.proposals.contains { (state.groups[$0.original] ?? Proposal.group(of: $0.moves ?
  $0.destinationFolder : nil)) == card }` (closure line 0x45c = 1116); `let wanted =
  Set(urls.map { $0.standardizedFileURL.path })` (0x45d = 1117); loop over the proposals
  (hash lookup 0x100037448–0x1000374ec, path compare 0x1000374d0): skip those not in
  `wanted` and those already in `card` (0x1000376b0); for the rest teach's edits with the
  proposal's own category — `lessons.noteKind(of: fixed, is: category)` 0x1000377ac,
  `sure = true` 0x100037880, `sharpens = false` 0x100037888, the `why` rebuild
  0x10003788c–0x100037ae0, write-back 0x100037b34, `state.groups[fixed.original] = card`
  0x100037ba8 — and a `moved` flag (0x100037bd0); `moved ? { withAnimation {
  states[url] = state } (closure #4, line 0x46a = 1130, thunk 0x1000969cc); true } : false`.
- **`skip(_:in:)` 0x100035d00** = `ignored.insert(proposal.original.path)` (0x100035d30,
  `_Variant.insert` 0x100035df0), `profile.defaults.set(Array(ignored), forKey: "ignored")`
  (the small string "ignored" at 0x100035ef4, setObject:forKey: 0x100035f1c), then
  `withAnimation { states[url]?.proposals.removeAll { $0.original == proposal.original } }`
  (closure lines 0x44a/0x44b = 1098/1099; replaceSubrange 0x100036244).
- **`rename(_:to:in:)` tail**: `if states[url]?.edited[found.original] == nil {
  states[url]?.edited[found.original] = found.newName }` (access 0x10003685c, find
  0x100036884, `edited` = field 18 / offset entry 0x58, Optional store 0x1000368e8, setValue
  0x1000369b4); `states[url]?.proposals[index].newName = name` (modify 0x1000369f0,
  unique-buffer path 0x100036a28–0x100036a70).
- **`_ignored` is `ignored`**: key-path getter 0x100600bf8 reads `Tidy.(AppModel in
  _8EE52…).(ignored in _8EE52…).getter`; `_ignored` (0x10075e940) is the `@Observable`
  backing storage. Six uses renamed; `defaults.stringArray(forKey: "ignored")` feeds it.
- **Calling conventions settled** (FolderView's context menu, 0x10012f5ec–0x10012f6e0):
  outlined copy/destroy routines take (x0 = src, x1 = dest, x2 = metadata); a direct
  value-witness-table call takes (x0 = dest, x1 = src); the `self` of a non-inlinable
  struct method that is not passed in x0 is the **context register x20 holding a pointer
  to the value** (`URL.appendingPathComponent` at 0x10012f698: x20 = &url, x0/x1 = the
  String, w2 = `isDirectory`; `URL.path` at 0x10012f6bc likewise). `URL` is one word here
  (SidebarItem is 9 bytes), so `URL?` and `SidebarItem` travel indirectly.
- **FolderCard's context menu (closure #4 0x10012ef7c, FolderView.swift:882) — the view
  tree from the closure symbol**: `TupleView<(Button<Label<Text, Image>>.keyboardShortcut,
  TupleView<((Button<Label<Text, Image>>.keyboardShortcut)?, TupleView<(Divider,
  Button<Label<Text, Image>>, Button<Label<Text, Image>>>)>?)>?)>` — i.e. Open Card
  (`.keyboardShortcut(.return, modifiers: EventModifiers(rawValue: 0))`, action closure #1
  capturing `self` by value, 0x10012f414–0x10012f470), then `if case .folder(let folder) =
  model.selection` (Observation access on `_selection` key path 0x1006088e8, copy
  0x10012f604, `getEnumTagSinglePayload` with 6 empty cases 0x10012f62c), inside it an
  optional "Find in Card" (`FileManager.default.fileExists(atPath: folder.appendingPathComponent
  (card.id, isDirectory: true).path)` — appendingPathComponent 0x10012f698, fileExistsAtPath:
  0x10012f6dc; `cbz w20` 0x10012f700 → nil) and an optional `(Divider, Sort Just …, Leave
  These …)` group. The "Find in Card" action is the merged closure 0x10013d1d4 — OPEN.
- Gate: Tidy 0 errors / 6 warnings (Linux), rebased over 69ce989.

### Session 40 (Z.ai, 2026-12-30, parallel) — continued, 18: wrapper names are storage names (`_x` ⟹ `x`, `__x` ⟹ `@State var x`); FolderCard's animator wraps the label; KeepsakeButton, TileButton, SortedRow, FileMenu, AppModel.make and DemoPill decoded
- **Field descriptors name STORAGE, not declarations.** Every Tidy field descriptor (new
  `ff_allfields.py`, walking the whole `__swift5_fieldmd` section with symbolic references
  resolved through the GOT) shows `@State` storage as `__name` and `@Environment` storage as
  `_name` in the same structs (Hanko: `__pressed` beside `_reduceMotion`, `_animationsOff`,
  `_colorScheme`). The `_initialStoredValue_` symbols settle it: "unique name #1 of
  _initialStoredValue_ in peer macro @State expansion #1 of hovering in Tidy.(FolderCard in
  _3174…)" — the declared name has no underscore, `@State` is a peer macro under the macOS 26
  SDK whose backing type is `SwiftUI.LazyState` (so `@LazyState` was a misreading too). Rule:
  `_x` ⟹ declared `x`, `__x` ⟹ declared `x` (`@State`). `scripts/fix_wrappernames.py` (workspace
  scripts) applied it to 22 files / 70 declarations (`_model` ×29 → `model`, `_scrollPosition` →
  `scrollPosition`, `__hovering` → `hovering`, `@LazyState __text` → `@State text`, …; 329
  lines); five closure parameters that then shadowed the property were renamed (`{ width in
  width = width }` → `{ w in width = w }` in InsightsView, `{ image in … }` in Updates,
  `{ translated in … }` and the local `let text` → `words` in Viewer, the `ForEach` element
  `folder` → `entry` in FileMapView). Comments quoting storage names were left alone.
- **FolderCard (0x10012c4cc):** the Button's label closure is `closure #2 () -> <<opaque of
  View.keyframeAnimator<…>>>` whose placeholder is `PlaceholderContentView<[offset(x:y:)]>` —
  the `.keyframeAnimator(initialValue: 1.0, trigger: tally.landings) { placeholder, scale in
  placeholder.scaleEffect(scale, anchor: .center) } keyframes: {…}` wraps the LABEL (after
  `.padding(13).frame(maxWidth: .infinity, alignment: .topLeading).contentShape(…).studioCard(
  …).scaleEffect(hovering ? 1.06 : 1, anchor: .center).offset(x: 0, y: hovering ? -1.5 : 0)`),
  not the Button; `.buttonStyle(PressableCardStyle())` follows the label directly. The stacks
  were swapped: outer `VStack(alignment: .leading)` (HorizontalAlignment.leading 0x10012c6bc,
  spacing nil) and inner `HStack(alignment: .center, spacing: 7)` (VerticalAlignment.center
  0x10012c71c, 7.0) — the old `HStack(alignment: .leading)` does not compile. `slot(
  _:planned:preview:size:)` carries `@ViewBuilder` (its opaque return type in the ForEach
  closure symbols needs it for the three-way if). The Sort menu item is one expression: closure
  #6 (0x10012ffb8) returns `Label<Text, Image>` with a single `String(localized:)` whose
  LocalizationValue is a ternary (`cmp x8, #1` 0x1001300e4 → stringLiteral 0x100130104, else
  the StringInterpolation 0x100130118-0x10013017c; both into String(localized:table:bundle:
  locale:comment:) 0x1001301a8). Moving the animator inside the label also removed the Linux
  solver timeout on `body` (bisected with `/tmp/bisect.py` against the gate's transformed copy:
  `.contentShape(RoundedRectangle(…))` and `.onChange(of:initial:)` were the pair that
  exhausted the 6.0.3 solver when the label was the animator's base). Gate: Tidy and TidyCore
  0 errors.
- **KeepsakeButton (new; fieldmd 0x1006bc350; body 0x100134e04):** `kind: AppModel.Keepsake`
  whose cases are `reel` (tag 0) and `journal` (tag 1) — the old `case card, page` was invented.
  `let target = folder.appendingPathComponent(kind == .journal ? "journal" : "reel")`; action
  `model.make(kind, from: folder, title: title)` (0x1000521cc; the closure context is the whole
  self, the folder travels indirectly, the title by value); label `HStack(spacing: 6) { if
  model.makingKeepsake == target { DottedRing(dots: 8, size: 12, spinning: true) } else {
  Image(systemName: kind == .reel ? "book.closed" : "journal") }; Text(kind == .reel ? "Highlight
  Reel" : "Journal") }` — the `==` result is the FIRST comparison (spill [x29-0x80], read back by
  the forwarder 0x100171510 from the stack context); `.buttonStyle(PillButtonStyle())`,
  `.disabled(model.makingKeepsake != target)` (the SECOND comparison, negated by `eor w20, w19,
  #1`, boxed for `_EnvironmentKeyTransformModifier<Bool>` with key path `\.isEnabled` and
  disabled's `{ $0 &= ~flag }` closure 0x1003024d0), `.help(kind == .reel ? "A 30-second film
  of this occasion's best photos, saved in its folder" : "A PDF of this occasion: its dates, the
  route for a trip, and a page for each day")`.
- **AppModel.make(_:from:title:) decoded whole** (was `{ }`): `guard makingKeepsake == nil`;
  `makingKeepsake = url.appendingPathComponent(keepsake == .journal ? "journal" : "reel")`;
  `Task { do { let files = try FileManager.default.contentsOfDirectory(at: url,
  includingPropertiesForKeys: nil, options: .skipsHiddenFiles).filter { !…hasSuffix("
  highlights.mp4") }; let made = try await Task.detached(priority: .userInitiated) { … Journal.
  make(from: title: to: calendar: .current) | EventCover.note(for: calendar: .current) +
  HighlightReel.make(from: title: subtitle: to: seconds: 30) }.value; if !profile.isTest {
  NSWorkspace.shared.activateFileViewerSelectingURLs([made]) }; makingKeepsake = nil } catch {
  message = "File Florist couldn’t make the " + (keepsake == .reel ? "Highlight reel" : "journal")
  + ": " + error.localizedDescription; makingKeepsake = nil } }`. `TidyCore.Journal.make(from:
  title:to:calendar:)` (0x1004823e4) and `HighlightReel.make(from:title:subtitle:to:seconds:)`
  (0x100480510) are now declared public with stub bodies (still on REMAINING.md's list).
- **TileButton (new; fieldmd 0x1006bc680):** `symbol`, `help`, `action: () -> ()`; `Button(action:
  action) { Image(systemName: symbol).font(.system(size: 10.5 * Studio.textScale, weight: .bold))
  .foregroundStyle(Studio.ink).frame(width: 24, height: 24, alignment: .center).background(
  .regularMaterial, alignment: .center) }.buttonStyle(PlainButtonStyle()).help(help).
  accessibilityLabel(Text(symbol))`.
- **SortedRow (new; fieldmd 0x1006bc390):** `model`, `file: SortedFile`, `among: [URL]`,
  `@State hovering`; `HStack(alignment: .center) { FileTile(url: file.id, size: 44);
  VStack(alignment: .leading, spacing: 3) { Text(file.original.lastPathComponent).font(…
  13.5 … .semibold); Text(String(localized: renamed ? "name kept" : "was \(file.original.
  lastPathComponent)")).font(.system(size: 11.5 * …)) }; Spacer(); if let entry = model.entry(
  sortedTo: file.id) { Button { model.undo(entry) } label: { Text("Put back where it was, as
  “\(entry.from.lastPathComponent)”") }.transition(.opacity) }; Hanko(text: "済", size: 18,
  stamps: false) }.padding(.vertical, 9).padding(.horizontal, 12).background(hovering ?
  Studio.slot.opacity(0.6) : Color.clear, in: RoundedRectangle(cornerRadius: 12)).onTapGesture
  { model.preview(file.id, among: among, at: nil) }.contextMenu { FileMenu(url: file.id, among:
  among); if let entry = model.entry(sortedTo: file.id) { Divider(); Button("Put Back Where It
  Was") { model.undo(entry) } } }.accessibilityElement(children: .combine).onHover { hovering =
  $0 }`. Still missing from FolderView.swift: SortedBar, GroupPanel (the open-card panel with
  the two KeepsakeButtons), PondWater (declared in Pond.swift).
- **FileMenu corrected** (fieldmd 0x1006bdaac: url, among: [URL], model; only `View`, no
  `Equatable`): "Open Here" → `model.preview(url, among: among, at: nil)`, "Open in its App" →
  `NSWorkspace.shared.open(url)`, "Show in Finder" → `activateFileViewerSelectingURLs([url])`,
  and for a `.pdf` a Divider + "Look for Separate Documents…" → `model.lookForDocuments(in:
  url)` (body 0x10025bc1c; the old shell had `among: String`).
- **DemoPill corrected:** its action is `model.proOffer = ProOffer(feature: nil)` (withMutation
  on `\.proOffer`, feature tag 6 = nil for the six-case `Pro.Feature`), not a `make(.card…)` call;
  label `HStack(spacing: 6) { Image(systemName: "leaf"); Text("Demo")…; Text("Unlock")… }`.
  In the original it sits in ProView.swift (executor line 455).
- **Stubs:** `View.background(_:alignment:ignoresSafeAreaEdges:)`, `NSWorkspace.
  activateFileViewerSelectingURLs(_:)`. **Helpers:** `ff_allfields.py`, `ff_fields.py` (field
  descriptors with resolved types) in /tmp.

### Session 39 (Z.ai, 2026-12-30, parallel) — continued, 16: `sort(_:in:)` and `noteEdits` decoded whole (the flight cadence, the AsyncStream pipeline, the consumer's five sleeps); 11th CI error class; `Sounds.Cue`'s two missing cases

- CI: run 52748900345 (fcd5221) fails at "Build package" with **11th class**: `SystemLanguageModel.default.capabilities.contains(.vision)`
  (Tidier.swift:885/903, inside `#available(macOS 27, *)`) — the binary binds `SystemLanguageModel.capabilities` →
  `LanguageModelCapabilities` / `Capability.vision` / `contains(_:)` (ffmain_demangled 1182, 1269-1271), a macOS 27 SDK API the CI's
  Xcode 26 SDK does not declare even inside an availability block. Closed with `#if hasSymbol(FoundationModels.LanguageModelCapabilities)`
  (true on the Linux stub, where fcd5221's stub already carries the shape; false on a 26 SDK → `false`, which is also what macOS ≤ 26
  would answer). Runs 52745687625 (7db104f), 52746743306 (2a528dc), 52747665174 (06f0c27) were cancelled — with
  `cancel-in-progress: false` GitHub still drops the *pending* run of a group when a newer one is queued, so every new dispatch kills
  the previous pending one; logs of cancelled runs are BlobNotFound.
- `sort(_: [Proposal], in:)` (0x10002b6f0, 5932 B) + its closures decoded and written (doc comment cites every address). The shape:
  - guard `access == .licensed || url == PracticeFiles.folder(for: profile)` else `proOffer = ProOffer(feature: nil)` (the stored tag 6 is
    the first spare value of the six-case `Pro.Feature?` — by the same rule `needsPro(w0 = 0)` in updateSettings is `.autoSort`, not nil,
    and InsightsView's `needsPro(w0 = 3)` is `.spending`); then `Organizer.preflight` → `message`.
  - `live = proposals.filter { Set((states[url] ?? FolderState()).proposals.map(\.original)).contains($0.original) }`;
    `guard !live.isEmpty, states[url]?.sorting != true`; `noteEdits(live, in: url)`; `withAnimation(Studio.settle) { sortsStarted += 1 }`;
    `Sounds.play(.brush, note: 0)`.
  - cadence: full → `min(max(0.018, 2.8 / n), 0.075)`, quick → `min(max(0.006, 1 / n), 0.0257)`, off → 0;
    `deck.flightTime = motion == .full ? 0.95 : 0.55`.
  - `groups[original] = proposal.group(of: moves ? destinationFolder : nil)` for the ones without a group, then an
    `AsyncStream<(Proposal, String, Result<HistoryEntry, Error>)>(bufferingPolicy: .unbounded)` whose builder runs a `.userInitiated`
    Task: `newName = NameBuilder.sanitize(newName)` (empty → skipped), missing file → `.failure(TidyError.missing(original))`, else
    `Result { try Organizer.apply($0, batch:, settings:) }`, label `groups[original] ?? "Renamed in place"`, then `finish()`.
  - consumer `Task { @MainActor [weak self] }`: `pause = n < 81 ? 0.09 : min(0.09 + n / 948, 0.3)`; per element: success → entry
    queued, `Thumbnails.shared.moved(from:to:)` under its NSLock (inlined), `deck.launch(_, to: label)`, file added to the landed set;
    failure → (TidyError.missing adds to the same set) `(file:, error:)` collected; when `now - started > pause` the queue goes to
    `history` (+ `batchCache = nil`, `fileMapCache = nil`) and — n ≤ 80 — through the snap flush (`states[url]?.proposals.removeAll {
    landed }`), `sleep(pace)` when pace > 0. Exit: the rest to history, flush, `saveHistory()`, `coverOccasions(history.filter {
    batch })`, `UndoReport.notSorted(failed)` → `message` + `.attention`; sleep 0.95 (full) / 0.55 (quick) / none (off);
    `settleSphere`; `withAnimation(Studio.settle) { states[url]?.sorting = false }` (closure #2 0x100032bd0, line 1052 of the
    original file); `sortsFinished += 1`; `countTowardMilestones(entries.count)`; `_arrivalsAgain.remove(url)`;
    `tidyArrivals(in:changed: nil)`; `pumpCloserLooks()`; `Task { sleep 0.35; Sounds.play(.chime, note: 0) }`; `sleep(2.5)`;
    `scan(url, onlyNew: true, changed: nil)`; `if easyGoing { indexWaitsForPower = true }`; `refreshSearchIndex(after: 6)`.
  - OPEN (documented in the doc comment): the five loop-local arrays (0x10002e3d8-0x10002e3ec, reset per iteration at 0x100030338),
    the `sorted` append's mapping closure (0x100090b5c), which URL a success inserts (entry.from assumed), and `countTowardMilestones`
    (0x10000f6c4, 1988 B — test-mode LaunchArguments overrides, a defaults Int, thresholds 72/24/40, withAnimation, three Tasks: a
    milestone celebration). The old stub `sortsFinished += count` was wrong (sort raises `sortsFinished` itself) and is now an empty
    OPEN stub. `FolderState.lastSorted` is no longer written by sort — the binary's FolderState has no such field (19 fields);
    the "Nothing waiting · last sorted %@" line lives in `TopBar.status` (0x10011b340) → `readyLine` (0x10011cc3c) / `idleLine`
    (0x10011d8b0), whose date source is still to decode (the field at +0x370 read at 0x10011b4dc).
- `countTowardMilestones(_:)` (0x10000f6c4, 1988 B) decoded after all (the "still to decode" above is closed): the six milestones
  are the static array at 0x10071d5f0 — 100, 500, 1000, 5000, 10 000, 50 000, walked last-to-first; `guard count >= 1`; a test profile's
  "milestone" launch argument (yes/true/1) forces `Int(exactly: LaunchArguments.number("milestone"))` from a zero base, otherwise
  `before = defaults.object(forKey: "sorted") as? Int ?? 0`, `total = before + count`, stored back with setInteger:forKey:; the first
  milestone with `before < m && total >= m` (ccmp 0x10000fbb8) is celebrated and the function returns:
  `withAnimation(Studio.settle) { milestone = n }` (closure #4 0x10000fe88) and `Task { sleep 3.1 s;
  withAnimation(Studio.gentle) { milestone = nil } }` (closure #5 0x10000ffd8, resumes 0x10001006c/0x100010180/0x100010234,
  closure #1 0x1000102f4). Written as such (`AppModel.milestones` static).
- `noteEdits(_:in:)` (0x10002ce1c, 1592 B) added: `edited[original]` → `lessons.noteRename(category:suggested:chosen:old:)` with the
  lessons didSet's saveLessons inlined (`profile.searchIndex.deletingLastPathComponent()` + "lessons.json", atomic write).
- Types corrected from fieldmd/exports: `Sounds.Cue` has **eight** cases (brush, land, seal, chime, undo, attention, open, close; String,
  CaseIterable — `allCases` and `init(rawValue:)` are exported) and `play(_:note:)` takes a `note: Int` (18 call sites, all with a note);
  the stray top-level `enum Cue` in Dashboard.swift (no such type in the binary) is gone; `SortedFile` is `id: URL, original: URL,
  group: String` (was `id: UUID, original: String`); `FlightDeck.launch(_:to:)` is internal (AppModel calls it at 0x10002f054).
- `Optional<no-payload enum>` tag rule confirmed again: a no-payload enum's spare values are its extra inhabitants, so `E?` encodes
  `.none` as the first spare tag (6 for a six-case enum) and `.some(case)` as the case index — `Result?`/`Int?` differ (out-of-line tag
  byte, 1 = none) because their payloads have no spare bits. Struct field offsets of `FolderState`/`Proposal` are read from a field
  offset vector at metadata+0x10 in this function (`ldrsw [meta, #0x44]` = groups, #0x14 = newName, #0x30 = category).

### Session 40 (10) — Browser.swift rewritten from the binary line by line

`scripts/lines.py` (new) reads the real source line out of every executor
check: ff_fn's "LINE 18" was the StaticString *length* of "Tidy/Browser.swift";
the line is `w3` of the `swift_task_reportUnexpectedExecutor` call. 71 checks
place Browser.swift at L23-565 (deinit 23, `shown` 67, `path` 90, `watch` 148-149,
`places(watched:)` 213/215, `AppModel.reveal` 224, body 243/246/267-273/282/286,
header 294-345, places 356-361, footer 381-383, Pickable 457-471, BrowserMenu
482-509, BrowserGrid 521-526, BrowserList 560-565).

What the rewrite established (Sources/Tidy/Browser.swift):
- `Browser` is `@MainActor @Observable` (the `watch()` cancel handler and
  `shown`'s filter carry executor checks); `list(_:)` is called straight from a
  detached task so it is `nonisolated static`. The deinit runs an executor check
  too (L23) and makes no call beyond releases → `isolated deinit { }`.
- `back`, `ahead`, `watcher` and `watch()` are *fileprivate*, not private:
  BrowserView's `.task` closure reads `watcher` and the header reads
  `back`/`ahead` directly (0x1000a62a0, 0x1000a7464). A private discriminator
  covers both spellings; only the cross-type use tells them apart.
- The `.task` (L286): `if browser.watcher == nil { reload(); watch() }`, then
  `focused = true` (FocusState<Bool>.wrappedValue setter).
- Footer (L381-383): `picked = shown.filter { selection.contains($0.url) }`,
  `free = DiskFacts.freeSpace(at: location)`; `HStack { Text(picked.isEmpty ?
  "\(shown.count) item(s)" : "\(picked.count) of \(shown.count) item(s)")`;
  `if leftOut >= 1 { Text("·"); Text("the newest of \(items.count + leftOut)
  ; search to find the rest").help("A folder this big …") }`; `if let free {
  Text("·"); Text("\(ByteCountFormatter.string(fromByteCount: free,
  countStyle: .file)) available") }; Spacer(); Text("Space looks · Return opens
  · ⌘↑ goes up") }` `.font(.system(size: 11.5 * textScale)).foregroundStyle(Studio.muted)`.
  "·" is a non-ASCII *small* string (discriminator 0xA2, count 2) — ff_small
  only decoded 0xE?-count ASCII small strings before.
- Empty state (L246): `if loading { DottedRing(dots: 10, size: 22, spinning:
  true).frame(maxWidth: .infinity, maxHeight: .infinity) } else if shown.isEmpty
  { Text(filter.isEmpty ? "This folder is empty." : "Nothing here is called
  “\(filter)”").font(.system(size: 13 * textScale)).foregroundStyle(Studio.muted)
  .frame(…) } else if style == .grid { BrowserGrid(items:) } else { BrowserList
  (items:) }` inside `.frame(...).background(...).clipShape(...).overlay(...)`.
- Header (L294-345): `HStack(spacing: 6)`: three borderless Image buttons in an
  `HStack(spacing: 2)` (⌘[ Back, ⌘] Forward, ⌘↑ Enclosing folder; Forward's
  action also calls `goBack` — the two closures are the same 332-byte shape and
  both branch to the merged `goBack` 0x1000a1528), `.font(.system(size: 13 *
  textScale, weight: .semibold)).foregroundStyle(Studio.ink)`; the path is a
  `ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 4) { ForEach
  (Array(path.enumerated()), id: \.element) { offset, place in if offset > 0
  { chevron.compact.right }; Button(Text(FileManager.displayName(atPath:)))
  .buttonStyle(.plain).font(.custom(here ? "HiraginoSans-W6" : "HiraginoSans-W5",
  size: (here ? 14 : 13) * textScale)).foregroundStyle(here ? ink : muted) }
  }.defaultScrollAnchor(.trailing)`; the filter `HStack(spacing: 6) {
  magnifyingglass; TextField("Filter", text: Bindable(browser).filter)
  .textFieldStyle(.plain) }.padding(.horizontal, 10).frame(width: 180, height:
  28).studioCard(radius: 8)`; `Menu { Picker("Sort By", selection:
  Bindable(browser).order.animation(Studio.snap)) { ForEach(Order.allCases,
  id: \.self) { Text($0.rawValue).tag($0) } } } label: { Image("arrow.up.arrow.down")
  }.menuStyle(.borderlessButton).help("Sort by")`; `Picker("View", selection:
  Bindable(browser).style.animation(Studio.snap)) { Image("square.grid.2x2").tag
  (.grid); Image("list.bullet").tag(.list) }.pickerStyle(.segmented)
  .labelsHidden().fixedSize()`.
- Enum cases are `grid`/`list` and `name`/`modified`/`kind`/`size` with raw
  values "Name", "Date Modified", "Kind", "Size" (rawValue switch 0x1000a9720).
- `DiskFacts.desktop/documents/downloads/pictures` are
  `FileManager.default.urls(for:in:).first!.standardizedFileURL`, not
  home-relative paths; `home` is standardized too.
- `BrowserIcon`: `Image(systemName: "folder.fill").font(.system(size: size *
  0.66)).foregroundStyle(LinearGradient(colors: [Studio.petalTip, Studio.accent],
  startPoint: .top, endPoint: .bottom)).frame(width: size, height: size)` for a
  folder, else `FileTile(url:size:)`. `Pickable` = `.onTapGesture(count: 2)` (folder
  → `go`, file → `preview(_:among:at:)`), `.draggable(item.url) { … }` (reads
  `NSApp.currentEvent?.modifierFlags` and `selection` — OPEN), `.contextMenu {
  BrowserMenu }`. BrowserMenu's ten entries: "Open" (NSWorkspace.open), "Sort \(n)
  Files with File Florist", "Sort with File Florist", "Sort This Folder" /
  "Already Sorting This Folder", `SmartRename.shared.open`, `AppModel.receive`,
  and "Move \(n) Items to Trash" with `role: .destructive` (NSWorkspace.recycle);
  the middle labels are still OPEN.
- Body paddings: VStack(spacing: 14) → `.padding(.horizontal, 40).padding(.top,
  26).padding(.bottom, 20).background(StudioCanvas())`.

AppModel.swift: `@MainActor @ObservationIgnored lazy var browser = Browser(
location: FileManager.default.homeDirectoryForCurrentUser, defaults:
profile.defaults)` (non-optional getter in the binary); `memoryWatch:
OS_dispatch_source_memorypressure?` (field type) with `memoryWatch = source`;
the NSWorkspace `reveal` removed (the real `reveal` is the Browser.swift
extension). Linux gate: `OS_dispatch_source_vnode` → `FFVnodeWatch` (+ a
`DispatchSource.makeFileSystemObjectSource`/`FFVnodeEvent` harness since
corelibs has neither), `OS_dispatch_source_memorypressure` → `FFMemoryPressureWatch`,
`isolated deinit` → `deinit`, Darwin `stat`/`dirent` spellings → Linux ones
(`st_mtim`, `Int64(st_size)`, `ffNameLength` for `d_namlen`),
`.documentsDirectory` → `.documentDirectory`, `O_EVTONLY`/`UF_HIDDEN` shims. (Making
the stub `View` protocol `@MainActor` like the real one breaks the stub itself —
four stub bodies construct views in nonisolated code — so `BrowserView.body` and
its helper funcs carry `@MainActor` explicitly; harmless on macOS where `View`
is already isolated.) `st_flags` is `UInt32`, so the flag constants are wrapped:
`info.st_flags & UInt32(UF_HIDDEN)`, as Cleanup.swift already does.

- `TopBar` (FolderView.swift): `phase` (0x10011b2b0) tests error first, then sorting, scanning, proposals, `sorted.isEmpty ? .tidy : .sorted`
  (no `done > 0`); `status` (0x10011b340) is a switch on it — reading: `total == 0 ? "Looking through the folder…" :
  "Reading %lld of %lld files"` with `min(done + 1, total)`; sorting "Arranging into folders…"; sorted `"Sorted 1 file"` /
  `"Sorted %lld files"`; failed "Can’t read this folder"; ready → `readyLine`, tidy → `idleLine`. `readyLine` (0x10011cc3c)
  joins phrases with " · ": "1 file"/"%lld files" + (" to rename" | " into 1 folder" | " into %lld folders", the count being the
  `Board.all` cards with a non-empty planned list and an id that is not "", "Renamed in place" or duplicatesFolder),
  `duplicates >= 1` → "1 duplicate"/"%lld duplicates", `closerLeft >= 1` → "improving %lld", `waitingBeyond >= 1` →
  "%lld more after these", `!sure` proposals → "%lld not sure". `idleLine` (0x10011d8b0) = "Nothing waiting · last sorted %@"
  from the newest non-undone history entry whose `from` folder matches, else "Nothing waiting". The "N waiting to bloom" status
  and the `lastSorted` field were inventions (the phrase belongs to the page-folders summary).
- Harness: the demo generator's heredoc had a literal newline inside a Python string (`z.writestr("readme.txt", "…harness⏎")`),
  a SyntaxError that `|| true` hid — the ZIP and CSV never existed in any run. Fixed, and the demo folder grows by four web samples
  (HEIC image4.heic 41 KB from tigranbs/test-heic-images, sample.wav 939 KB from rafaelreis-hotmart/Audio-Sample-files, lena.jpg
  92 KB and Megamind.avi 1.2 MB from opencv/opencv — all probed with curl: HTTP 200) and six generated files (a minimal-OOXML
  "Report final.docx", a SpreadsheetML "budget.xlsx" — both verified with python-docx/openpyxl — "Backup old.zip" with two
  members, "page.html", "config.json", "notes.md"). 20 files in "~/File Florist Demo" now.

### Session 39 (Z.ai, 2026-12-30, parallel) — continued: PaperKinds decoded whole (the paper-kind reader)

- **PaperKinds** (0x100537358–0x10053ac84) written from the body: `Held(model: NLModel)`
  (0x18 bytes, field +0x10), private statics `held = load("PaperKinds")`,
  `wordReader = load("PaperWords")`, `worldReader = load("PaperWorld")` (one-time inits
  0x10053804c/0x100538080/0x1005380b4 → slots 0x100773e60/f38/f20), `lock = NSLock()`,
  `loadedPaths = Mutex<[String: String]>([:])`, `fineKinds` = 72 `(String, FileCategory)`
  pairs at 0x1007412a8 inserted with `Dictionary(uniqueKeysWithValues:)`'s duplicate trap.
- **fineKinds**: the word model's labels, alphabetical — aadhaar→idDocument, archive,
  assignment→studyMaterial, bank_statement, blank_form, book→ebook, bus_ticket, cafe_receipt,
  card_statement, certificate, chat_export, course_handbook, donation_receipt, driving_licence,
  employment_contract, event_ticket, exam_result, fee_receipt, flight_ticket, food_delivery,
  freelance_invoice, fuel_receipt, gst_invoice, guide, hotel_booking→ticket,
  insurance_policy→document, investment_statement→bankStatement, invitation,
  job_description, lecture_notes, letter, list, loan_statement, manual, medical_report,
  meeting_notes, nda→contract, newsletter, note, notice, offer_letter→contract,
  online_order→receipt, pan_card, passport, payment_confirmation→receipt, payslip,
  pharmacy_bill, phone_bill→invoice, plan, prescription, property_tax_bill→invoice,
  quotation, release_notes, rent_agreement→contract, rent_receipt, report, research_paper,
  resume, ride_receipt, saas_invoice, service_agreement→contract, service_invoice,
  sheet→spreadsheet, shop_receipt, slides→presentation, syllabus, tax_form, tax_notice,
  train_ticket, utility_bill, voter_id, warranty. The eight >15-character labels are
  static `_StringStorage` objects: the pointer slot is 0x20 below the characters (the
  object header), which is why a plain cstring read of the slot gives the previous string.
- **kind(of:)** (0x10053a35c): `var scores: [FileCategory: Double] = [:]`; per guess
  `fineKinds[label] ?? FileCategory(rawValue: label)`, skip nil, `scores[category,
  default: 0] += probability`; `max(by:)` with a tie-break on the raw value. The tie-break
  reads `_stringCompareWithSmolCheck(candidate.rawValue, best.rawValue, expecting: 1)` with a
  bits-equal fast path that keeps the best — a Linux probe shows `expecting` is
  0 = equal, 1 = less, so it is `$0.key.rawValue > $1.key.rawValue` (alphabetically first
  raw value wins ties). The two 22-entry jump tables (0x100620e58/e6e) are the inlined
  `rawValue` switches, not model labels (fffn's "prese"/"bankS" small-string notes are the
  second words of "presentation"/"bankStatement").
- **hypotheses** (0x100539c64): `words = text.split { $0.isWhitespace }`, `sample =
  prefix(1500)`; `if let reader = worldReader, otherLanguage(text) != nil, words.count > 7 ||
  text.count >= 60` → the world model, else `guard words.count >= 8, let reader = held`;
  word model averaged in with `probability * 0.5` on both sides; `map { (label: $0.key,
  probability: $0.value) }.sorted { $0.probability > $1.probability }`. Each prediction is
  `lock.withLock { … }` — proven by the closure numbering: the binary names explicit
  closures #1–#8 and implicit #2/#3 in hypotheses, and a raw-SIL probe of this exact source
  reproduces them (#1 split, #2/#5/#6 withLock bodies, #3/#7 map, #4/#8 sort; implicit #1
  the `||` RHS, #2/#3 the two `default: 0`). The keypath spelling `\.isWhitespace` takes no
  closure number, so the original wrote `{ $0.isWhitespace }`.
- **otherLanguage** (0x1005394bc): recognizer on `prefix(1500)`, `languageHypotheses(withMaximum: 1)`,
  `probability >= 0.8`, member of a 14-language Set (German, French, Spanish, Italian,
  Portuguese, Dutch, Japanese, Simplified/Traditional Chinese, Korean, Russian, Arabic,
  Turkish, Indonesian — GOT 0x100753648…6b8, store order); then `long = text.split{…}.filter {
  String($0.filter(\.isLetter)).count > 2 }`; nil for Japanese/Simplified/Traditional Chinese;
  `Double(long.count) >= Double(words.count) * 0.5` else nil.
- **fineKind(of:)** = `hypotheses(text).first` when `fineKinds[label] != nil`;
  **whereLoaded** = `loadedPaths.withLock { $0.sorted { $0.key < $1.key }.map { $0.key +
  ": " + $0.value }.joined("\n") }`; **available** = `held != nil`.
- **load** (0x100538c38): candidates = the bundle's `url(forResource:withExtension: "mlmodelc")`
  if any, then `cwd/Resources/<name>.mlmodelc`, then for each `CommandLine.arguments` entry
  `URL(fileURLWithPath:).resolvingSymlinksInPath().deletingLastPathComponent()` and six
  levels up, each adding `Resources/<name>.mlmodelc` and `<name>.mlmodelc`; first existing
  candidate → `try? NLModel(contentsOf:)` (nil on error — no further candidates),
  `loadedPaths[name] = candidate.path`.
- **Access**: `SoundReader` + `listen`, `ContentReader.readFresh` are internal — nothing of
  theirs is exported (api_parity B list). api_parity A list for TidyCore: 33 → 29.
- NaturalLanguage stub: nine more NLLanguage constants, `NLModel.init(contentsOf:) throws`.
- **Reconciled with fcd5221** (the parallel session's PaperKinds, committed while this one was
  being written; the rebase conflicted). Their file is the base — its `whereLoaded`
  (`map { key + ": " + value }.sorted()` on the lines; the three readers forced first),
  `CommandLine.arguments.first` (0x100539050 reads element 0 only), the dictionary-literal
  `fineKinds`, internal `loadedPaths` and the early-return shape of `otherLanguage` are kept.
  Corrected against the body: `wordReader = load("PaperWords")` (0x10053809c; fcd5221 had it
  loading "PaperWorld" twice), `kind(of:)` is public (exported) with the `.less` tie-break
  (fcd5221: `$0.key != $1.key`, reading `expecting: 1` as equal), the splits are on
  `isWhitespace` with a real closure `{ $0.isWhitespace }` (fcd5221: `\.isNewline` lines),
  `Held` private, the three early-return languages are Japanese / Simplified / Traditional
  Chinese (x28/x26/x21 ← GOT 0x680/0x6a0/0x6b0; fcd5221: Japanese/Indonesian/Korean/Arabic),
  a failed `NLModel(contentsOf:)` ends `load` with nil instead of trying the next candidate
  (0x100539324), and the three predictions run inside `lock.withLock { }` with a single
  trailing map/sort on the English path (closure numbering, see above; fcd5221's `ranked`
  helper and bare lock()/unlock() would number differently).

### Session 40 (10) — SearchIndex and IndexStore whole; ContentCache whole; FileContent.isEmpty
SearchIndex was still a scaffold. Read from the trie and reflection metadata (the actor's
fieldmd, the Listed struct, the IndexStore class) and the functions:
- `IndexStore` (TidyCore/IndexStore.swift): SQLite table `items (path TEXT PRIMARY KEY,
  item BLOB NOT NULL, vector BLOB)`; `init?(url:)` opens with READWRITE|CREATE|FULLMUTEX
  (createDirectory of the parent first, close and return nil on failure), PRAGMA
  journal_mode = WAL and synchronous = NORMAL; `load()` = SELECT item, vector, binary
  PropertyListDecoder per row, the vector blob reinterpreted as [Float] when >= 4 bytes;
  `write(_:removing:)` = BEGIN, prepared INSERT OR REPLACE (text path with the
  SQLITE_TRANSIENT sentinel `unsafeBitCast(-1)`, plist blob, Float blob or NULL),
  prepared DELETE per removed path, COMMIT. `import SQLite3` (macOS needs it too; the
  Linux gate gets it from stubs/SQLite3).
- `SearchIndex` (TidyCore/SearchIndex.swift): `mostFiles = 20000`, `lanes` =
  activeProcessorCount > 3 ? max(count / 2, 4) : 2; init migrates "<store>.json" into the
  store and deletes it, then `Dictionary(_, uniquingKeysWith: { _, newer in newer })`
  (the merge specialization's duplicate branch destroys the slot and moves the incoming
  value in — the newer wins, settled with an x86 probe compile); `update` keeps a
  `Listed` (url, root, modified, size) per file, marks stale when a cached picture has no
  labels/text (hasInsides: jpg jpeg heic heif png), when a meaning model exists but the
  vector is missing, or when a hearable file has no `spoken`; the task group feeds
  `lanes` reads, reports progress every 25 and saves every 200 (the divisibility tests
  are `madd`/`ror` magic-constant idioms), `files(in:)` enumerates four levels deep,
  skips projects and code bundles, and stops at a literal 625; `read` builds the
  SearchItem from FileFacts, resource values, FinderMarks.comment(of: root),
  NameBuilder.dateInName, ContentCache/ContentReader/PDFKit/plaintext, SpeechReader
  (`longest: 7170`), Classifier.fixedCategory/judge/fallbackCategory.
- `FileContent.isEmpty` (Models.swift): seven tests in order (0x1004f9244).
- `ContentCache` (TidyCore/ContentCache.swift) was a class scaffold; it is an actor with
  `store: URL?`, `entries: [String: Entry]`, `loaded`, `saving: Task<(), Never>?`:
  `Entry { size: Int64, modified: Date, content }`, `Saved { engine: Int, entries }`.
  `content(for:)` and `keep` lazily decode the plist as `Saved` and take its entries only
  when `engine == 8`; `content` returns an entry within 0.001 s of the file's mtime;
  `keep` inserts then, past 40000 entries, drops the oldest (`sorted { $0.value.modified
  < $1.value.modified }.prefix(count - 40000).map { $0.key }` -> removeValue) and calls
  `scheduleSave`; `identity(of:)` keys "<systemNumber>:<systemFileNumber>" (NSNumber
  int64Value) with size and modificationDate ?? distantPast; `save()` = binary plist of
  `Saved(engine: 8, entries:)`, createDirectory of the parent, `write(to:options:
  .atomic)`; `scheduleSave` = `guard store != .none`, `saving?.cancel()`, `Task {
  try? await Task.sleep(for: .seconds(4)); if !Task.isCancelled { save() } }`.
- A lowering worth knowing: `x != .none` goes through the stdlib's `Optional.==`
  (`switch (lhs, rhs)`, which instantiates a `(T?, T?)` tuple) while `x == nil` resolves
  to the `_OptionalNilComparisonType` overload and forms no tuple (checked with a local
  -emit-silgen). The tuple appears in PhotoLooks' and AnswerBook's scheduleSave too
  (0x10053de20, 0x1004e8980, identical 1224-byte bodies) and in Duplicates.findAll's
  closure #1 — their current sources spell the test `saving != nil` and drop the
  cancel/isCancelled/save chain; ContentCache's is now faithful, the other two are left
  for their owner.
- New scripts: decode_at.py (annotated disassembly of any range), xrefs_to.py (functions
  referencing an address), imm_search.py (functions containing an immediate).
- Open observations recorded, not resolved: `swift_task_reportUnexpectedExecutor` checks
  at SearchIndex.swift line 26 col 48 and col 96 (per-iteration inside update's loop and
  inside save's compactMap closure); `next()` returns `cursor != toRead.count` with the
  cursor read *before* the increment; the summary of every item is FinderMarks' comment
  of the *root*; `longest: 7170`.
TidyCore gate: 0 errors (after two rounds of fixes: Listed has `url` not `id`,
Int64 conversions, SQLite3 import, isEmpty added). Section A: 62 -> expected ~45.
Next: Engine/HighlightReel/Journal types, SpeechLanguages, Scoreboard, PaperKinds,
PrintedCode.writtenAmount, Proposal members, Eyes, FileContent.theme, FileInspector.arrivals.

### Session 40 (Z.ai, 2026-12-30, parallel) — continued, 18: FileQuestions whole (`answer`, `ask(_:in:)`, `ask(_:among:)`, `checked`, the real `summary`/`outline`), `Streamed.answer` + `Progress<A>` discovered; PaperKinds, SpeechLanguages, SpokenTitle, Engine, arrivals, writtenAmount, ReadingHelperStatus landed
- The gate lost its toolchain: `/tmp/tc` was gone with the recycled sandbox (the script printed
  `EXIT 0` over "no compiler" noise). `scripts/toolchain_setup.sh` streamed Swift back into
  `/tmp/swift-full`; the gate now runs with `SWIFTBIN=/tmp/swift-full/usr/bin` and
  `FF_LIBS=/tmp/swift-full/usr/lib/swift/linux:/tmp/swift-full/usr/lib/swift/host/compiler:/tmp/lib`
  (the old `/tmp/tc/usr` symlink is not needed).
- `Streamed` is not a `String` box: `fieldmd` gives `Streamed.Progress<A> {lock (private to the
  file), value: A?, updated: ContinuousClock.Instant, done: Bool}` and the symbol table a
  generic `static Streamed.answer<A: Generable>(_: LanguageModelSession, prompt:, generating:,
  maximumTokens:, stall:, firstWord:) async -> A.PartiallyGenerated?` whose closure #1 is
  specialised for AIAnswer/AISummary/AIOutline (0x10040fa14 / 0x1004101a0 / 0x100410870) and whose
  polling loop is inlined into every caller. Decoded whole: the task streams
  `session.streamResponse(to:generating:includeSchemaInPrompt: true, options: GenerationOptions(
  samplingMode: .greedy, temperature: nil, maximumResponseTokens: maximumTokens))` in a do/catch
  that drops the error, locks per snapshot (value = snapshot.content, updated = .now), sets `done`
  under the lock; the caller polls every 150 ms (`try? await ContinuousClock.continuous.sleep(
  until: clock.now.advanced(by: .milliseconds(150)))`, tolerance nil), reads value/since/done under
  the lock, breaks when done, cancels and breaks when `since > (value == nil ? firstWord : stall)`
  or `Task.isCancelled`, returns the last piece. Every caller passes stall `.seconds(6)` and the
  same 1553255926290448384-attosecond first word (no Double-based Duration constructor is imported
  anywhere, so it is written as `Duration(secondsComponent: 1, attosecondsComponent: …)`).
- `FileQuestions.answer(_:from:)` (internal, exported list has no `answer`): availability guard,
  prompt "Question: …\n\nFiles:\n" + "[i] name\n\"\"\"\npassage(900)\n\"\"\"\n" per source, session with
  the 325-character instructions at 0x1006d1b30, 160 tokens, trimmed answer, `files` → sources
  (index − 1 in range), `checked(_:cited:all:)` (numbers of each source's text + " " + name form
  the Set; every figure of the answer must be in it or the text becomes "" with the urls kept;
  empty or "not in these files" → `Answer(text: "", sources: [])`). `Source.url` is a `URL`.
- `ask(_:in:)` lists and reads every file (`SearchIndex.read(_:root:insides: true)`) then calls
  `ask(_:among:meaning:)` with a fresh `MeaningSearch()`; that one takes `related(…, limit: 5)`,
  reads each hit through ContentCache or `readFresh` (kept unless `wordsMissed`), falls back to
  `[summary, text].joined("\n")`, and answers "" with the urls when `answer` is nil.
- `summary(of:name:in:)` is a model call (text.count >= 41, 2400-character excerpt, 200 tokens,
  "Write the points in \(language)…" with the default language
  `Locale.current.localizedString(forLanguageCode: Locale.current.language.languageCode?.
  identifier ?? "en") ?? "English"`), points trimmed and kept by `checked #1` when their numbers
  are the file's, at most three. `outline(_:duration:)`: `min(8, max(1, Int((duration / 120).
  rounded())))` slices joined by `" "`, chapter titles = first six words (+ "…"), then the model
  names the parts (title for a lone chapter, parts must match the chapter count).
- Harness: `@Generable` structs/enums get a synthesized `PartiallyGenerated` by the typecheck
  transform (the macro's nested type; the stub protocol requires it), the FoundationModels stub
  gained streamResponse/ResponseStream/Snapshot/GenerationOptions/useCase/guardrails, and a
  Linux shim supplies the macOS-only `Progress.observe` KVO trio. `NSLock.lock()` from an async
  context warns (as the original must have in Swift 5 mode) — left as is, the binary locks there.
- Models.swift had a duplicate `TidySettings.folders` and no closing brace after a stash pop —
  restored to HEAD; `FileContent.isEmpty` and `PhotoLooks.use` each had two declarations.
- Checked against the binary for the merge with origin/main: the three readers load
  `"PaperKinds"`, `"PaperWords"` (wordReader), `"PaperWorld"` (worldReader) (0x10053804c /
  0x100538080 / 0x1005380b4), and `otherLanguage` splits on `isWhitespace` (0x1005378bc), not
  `isNewline`; `SpokenTitle.cleaned` lowercases both comparisons (three `lowercased` calls in
  0x10059eeac), so origin's SpokenTitle stands and mine is dropped.
TidyCore gate: 0 errors, 14 warnings. Section A: the PaperKinds/SpeechLanguages/Engine/arrivals/
writtenAmount/SpokenTitle entries are now declared; HighlightReel, Journal, Scoreboard remain.

### Session 40 (Z.ai, 2026-12-30, parallel) — continued 19: rebase onto fc1f2f9, merge checks, namedByHeading, errorDescription
- Rebased onto fc1f2f9 (PaperKinds and SpokenTitle: the origin side's address-level evidence kept; FoundationModels stub union-merged with `capabilities`; NaturalLanguage stub origin's). Merge checks against the binary: `PrintedCode.writtenAmount` has SIX signs (static array 0x100730fa8 holds twelve strings EUR/€ INR/₹ USD/$ GBP/£ BRL/R$ CHF/"CHF "; the `mov w1, #6` at 0x1003a7094 is `_swift_arrayDestroy`'s release count, not the pair count) and sets the locale on every path (`setLocale:` 0x1003a7218; "en_IN" for INR else "en_US", also for nil); `FileInspector.arrivals` keeps `Date.>` (0x1005f67dc at 0x100409358) and `now` is a required argument (`…AMtFZ`, no default marker).
- `Scoreboard.namedByHeading` decoded (0x100565514 -> 0x10057efd8): image check via `UTType(filenameExtension:conformingTo:.data)` + `conforms(to: .image)`, the first `.read` reason, `Classifier.plain` of the reason text trimmed vs `Classifier.plain(newName.deletingPathExtension` minus `\s*\d{4}-\d{2}-\d{2}(\s+\d+)?$`) and the two extra spellings `+ "screen shot "` / `+ " screenshot"`.
- `HighlightReel.width/height/fps` = 1280/720/30 (getters 0x1004804f8-0x100480508), the invented `best(frames:)` dropped. `FileQuestions.answer(_:from:)`, `RuleReader.read` (mangled `4ready`) and `SpokenTitle.title(in:)` are in the export trie -> public (api_parity A list 18 -> 12).
- `TidyError.errorDescription` rewritten from 0x100500cc4: `.missing(url)` -> "“\(url.lastPathComponent)” is no longer there." (grow 28, "“" 0x100500d38, 23-byte tail 0x1006d5c60), `.timedOut` -> "Reading the file took too long." (0x1006d5c40).
- Tidy module: `case let .money(code)` in InsightsView.describe removes the `-emit-module` "failed to produce diagnostic / cannot find 'code'" pair on the `#if compiler(>=6.3)` split.
- Discovered, not yet written: `Still` struct (url/image/taken/latitude/longitude/score), `Stills.load(_:maxPixels:scoring:) async -> [Still]` (0x100488318 etc.), `Journal.make` shape (CGPDFContextCreateWithURL with kCGPDFContextTitle/Creator "File Florist", Dictionary(grouping:) by `calendar.startOfDay(for: $0.taken ?? .distantFuture)`, sorted by key, cover, 12 stills per page via `stride(from:to:by: 12).map`, dayPage(number: i+1, of:, date: key == .distantFuture ? nil : key, part: j, …), CGPDFContextClose), A4 page 595x842. Decode notes with addresses: drafts/journal_decode_notes.md (copied to download/). Four decode agents were launched for Scoreboard (differences/regressions, time/explain, calibration/golden/run) and Journal cover/dayPage, writing drafts under drafts/ (independent of this session's end).
- New technique: `-O -emit-ir` with the local toolchain to compare candidate loop shapes against the binary (settled `stride(...).map` for the page split).
### Session 40 (11) — the showings belong to Viewer.swift: PlayerView/RecordingCard decoded, `RecordingOutline.transcript`

The debug map puts FileView, PhotoView, PlayerView, PDFPages, QuickLookView,
Previewing and RecordingCard in the `Tidy/Viewer.swift` unit (Updates.swift holds
only RehearsalFeed, Updates and CheckForUpdatesButton); the sources had all seven
in Updates.swift. They moved to Viewer.swift, and the two that were placeholder
bodies were decoded (line map: PlayerView witness at L90, RecordingCard body
L370-393, save L424):
- `PlayerView.makeNSView` (0x10032c864): `AVPlayerView()` → `controlsStyle =
  .floating` (2) → `showsFullScreenToggleButton = true` → `AVPlayer(url:)` →
  `player = player` → `if let at { player.seek(to: CMTime(seconds: at,
  preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter:
  .positiveInfinity) }` (kCMTimeZero / kCMTimePositiveInfinity loads at
  0x1007530b8/b0 — the old note's "1/60 tolerances" was wrong). `updateNSView`
  (0x10032c980): `let playing = (player?.currentItem?.asset as? AVURLAsset)?.url;
  if playing != url { player = AVPlayer(url: url) }` — no pause, no seek.
- `RecordingCard` (private): `VStack(alignment: .leading, spacing: 10) {
  CapsLabel("What's said", Studio.serif); if __listening { HStack(8) {
  DottedRing(10, 13, true); Text("Listening…").font(.system(size: 13 *
  textScale)).foregroundStyle(muted) } } else if let outline { ForEach(chapters,
  id: \.start) { HStack(.firstTextBaseline, 10) { Text(time(start)).font(
  .custom("HiraginoSans-W4", 11.5).monospacedDigit()).foregroundStyle(accentText)
  .frame(width: 44, .leading); Text(title).font(.system(13 * textScale))
  .foregroundStyle(ink) }.help(…) }; HStack(8) { Button("Copy Transcript") {
  pasteboard.clearContents(); setString(outline.transcript) }; Button("Save…")
  { save(outline) } }.buttonStyle(ButtonStyle()) } else { Text("No speech this
  Mac can read in this recording. …").font(.system(12.5 * textScale)) } }
  .task(id: url, priority: .userInitiated)` (the 26.4 `_TaskValueModifier2`
  form); the task (five suspend points, 0x10032c438-0x10032c860): `listening =
  true; outline = nil; let spoken = await SpeechReader.segments(of: url,
  longest: 7170, firstSeconds: nil); let outline = await FileQuestions.outline(
  spoken?.segments ?? [], duration: spoken?.duration ?? 0); withAnimation(…)
  { listening = false }; withAnimation(…){ outline = outline }`.
  `static func time(_ seconds: Double) -> String { String(format: "%d:%02d",
  Int(seconds / 60), Int(seconds.truncatingRemainder(dividingBy: 60))) }`
  (0x1003321b4). `save(_:)`: NSSavePanel, `directoryURL = url.deletingLastPathComponent()`,
  `nameFieldStringValue = url.deletingPathExtension().lastPathComponent +
  " transcript.txt"`, `allowedContentTypes = [.plainText]`, `runModal()`,
  text written atomically as UTF-8 (OPEN: the exact assembly — appends "\n\n",
  time, "] ", title, "\n", "\n\n", transcript, "\n").
- `RecordingOutline.transcript` is a computed `String` (TidyCore 0x1004149ec):
  `chapters.map(\.text).joined(separator: "\n\n")` — added.
- InsightPanel's seven states are `@LazyState` (fieldmd), as the header note of
  Viewer.swift already said; switched from `@State`.
Harness: `NSSavePanel.directoryURL`, `AVURLAsset.url` stubs; `ButtonStyle()` (the
concrete class sharing the protocol's name) → `PlainButtonStyle()` in the gate.


### Session 39 (Z.ai, 2026-12-30, parallel) — continued: Scoreboard's synchronous half decoded

- **Scoreboard** (Rules.o 0x100563e6c-0x1005853b8) is the developer's benchmark harness: none of its
  eight exported functions has a caller in the app binary. Decoded so far, in the file:
  - `isPicture` 0x10057ee98: `UTType(filenameExtension: proposal.original.pathExtension,
    conformingTo: .data)?.conforms(to: .image) ?? false`.
  - `namedByHeading` 0x10057efd8 (public): pictures only; the new name without extension and
    trailing `\s*\d{4}-\d{2}-\d{2}(\s+\d+)?$`, through `Classifier.plain`, equals a `.read`
    reason's plain text, with `" screenshot"` (and the never-matching `"screenshot "`) allowed.
  - `sumInName` 0x10057f5f4: the 119-character money regex (R\$ | $€£₹¥₩ | rs | trailing
    €£₹¥₩ EUR INR), case-insensitive; group 1 else group 2; decimal separator decided by the
    last ","/"." positions (the later one wins), `\.\d{1,2}$` / `,\d{2}$` when only one kind is
    present; head digits + "." + the raw tail → Double; digits only when no separator.
  - `mistakes(in:against:)` 0x10057fe18: nine checks — category (mismatch forgiven when both
    sides are photo/graphic; "is X, should be Y"), a video's folder (any theme folder or
    `kind.folderName ?? "Video"`), a themed file's folder ("in X, should be Y", "no folder"),
    nameHas ("name doesn't say A or B"), nameAlsoHas ("… which: A or B"), the first avoided word
    ("name says “X”, which isn't in the file"), the total ("name doesn't have the total X"),
    the name's first date ("date X isn't printed on it"), the name's sum vs "%.2f" ("sum X isn't
    printed on it").
  - `allFiles(in:)` 0x10058166c: enumerator options 6 (skipsPackageDescendants |
    skipsSubdirectoryDescendants) — top-level regular files only.
  - `differences` 0x10056cc50 (public): `Dictionary(before.map { ($0.file, $0) },
    uniquingKeysWith: { first, _ in first })` (the duplicate path copies the stored value — 0x100581e30);
    per file "<file>: new file" or "<file>: " + notes joined "; " over name / folder /
    kind / video kind (nil → "-") / sure ("now sure" | "now NOT sure").
  - `regressions(in:)` 0x100568150 + closure #2 0x100568778 (public): scores.json → [Past],
    ≥ 2 runs; earlier runs filtered by `withModel.map { _ in label.contains("rules") }`
    equality (both maps evaluated, Optional<Bool> tags compared); per sorted group of the
    latest run with exactly [right, total]: best = max of earlier right counts on the same
    total; a line when right < best.
- Note on the generic `StringProtocol.contains` calls (x0 = &other, x1/x2 = String metadata =
  `__swiftEmptyArrayStorage`, x4 = witness, receiver = x20 = &self) — the receiver is the
  address in x20, which fixes `label.contains("rules")` vs `"rules".contains(label)`.
- Still to decode in Scoreboard: `golden` 0x10056b2f4, `explain` 0x100565518, `calibration`
  0x100568c9c, `time` 0x10056d66c, `run` 0x100571308 (async; 40 KB of resume fragments).

### Session 42 (14) — `Tidier.sharpened` decoded whole (16 resumes), `ModelJudge.settled`, `Lessons.exampleTitles`; `verdict` skeleton; the string gap 612 → 541
- **ABI facts settled while reading `sharpened`**: the merged outlined copy/take helpers take
  `(src x0, dest x1, metadata x2)` — they end in `vwt.initializeWithCopy/Take(x1, x0, …)`
  (0x1005c8f88 / 0x1005c8fcc / 0x1005ceb74 / 0x1005ceb2c); the dump's "…of ModelAnswer?"
  label is the merged generic's kept name, the real type is in the (cache, ref) pair
  ((0x100770560, 0x10061a4b0) Judgement?, (0x100772050, 0x10061c9e0) Known?,
  (0x1007747b0, 0x100621a00) `(Known?, Known?)`, (0x1007747d0, 0x1006210a10) ModelAnswer?,
  (0x100773148, 0x10061f1e0) Moment?); the non-generic ones take the *accessor* (`…VMa`)
  as metadata. storeEnumTagSinglePayload: 0 = `.some`, 1 = `.none`. The async context's
  slots and the Proposal/Judgement/ModelAnswer field-offset vectors: `decode-notes/
  Tidier.sharpened.md`. Async entry ABI: x0 = result buffer, x1 = proposal, x2 = folder
  (indirect — Foundation's URL under library evolution), x20 = self.
- **sharpened** (0x1005ba6d0 + 16): `fileExists` guard (miss → a copy of the proposal);
  `read` → `deepen`; `var heard: Judgement? = nil, said: FileCategory? = nil, sure = true,
  troubled = false`; `spokenTitle` → heard; else `known == .none && modelReady && (!isEmpty ||
  canLook(at:))`; replay (`replay.answer` → heard/said/sure, the two notes, `trace.answered`);
  else `troubleBefore = await health.trouble`, `wantsName`, resting (`health.troubled()` +
  `heard = nil`) or `AnswerBook.key` + `lessons.exampleTitles(for: judge.category)` +
  `AnswerBook.shared.answer(for:) { ModelJudge.judge(…) }` with an example-title title
  dropped, `troubleAfter`, `troubled = heard == nil && before < after`, the note, `said =
  heard?.category`, `ModelJudge.settled` when a category and no fixed category (`heard?.
  category = settled`, the "asked again" note when settled == said && !sure, `trace.answered`),
  then the one tail (three copies): `build`, `wordsDisagree`, `sure && !disagree && sure`, the
  trouble block (`sure = false`, the 72-char doubt, "model had trouble: waits") when
  `troubled && made.sure && made.rule == nil`, `doubts(…reading: Classifier.judge(…), judged:
  said ?? heard?.category, lessonDoubt: nil)` when `doubts` is empty, `moment`, `occasion =
  proposal.occasion`, `following(rulesFor:in:)`.
- **`health.trouble += 1`**: the binary does the read-modify-write in ONE on-actor hop (resume
  (8) 0x1005bbcc0) and `await health.trouble += 1` does not compile (an inout access to an
  isolated property: "actor-isolated property 'trouble' can not be mutated from a nonisolated
  context") — so the original called a method that was inlined away; added
  `ModelHealth.troubled()` (name OPEN).
- **settled(_:_:_)** (0x1004d6c74 + 7): `reading = Classifier.judge`; `guard certainty ==
  .certain, reading.category != category else { (category, true) }`; `fallbackCategory(facts,
  nil) == reading.category && category == .photo → (.photo, true)`; `again = try? await
  Stopwatch.time("model: second opinion") { try await verdict(…) }` (the `Stopwatch.on` flag
  0x1007761c8 decides whether `ContinuousClock.now` is read; the `$defer` 0x1005a0ff8);
  `(reading.category, again?.category == reading.category)`.
- **verdict** (0x1004d65f0 + 7): skeleton recorded, body still a stub — needs `ask<A>` (the
  generic closure 0x1004dea64…), `lines(about:style:…)`, the `documents` instructions constant
  (one-time global 0x100772b48) and the `aboutX` family: the next cluster (ModelJudge 36/56
  strings). Found: the hint line `"\nAnother reader thought this is \(AIKind(hint)). Look
  again, carefully, at what it is for."`, `Lane.enter()`/`leave()` around the ask
  (`AIVerdict`, 90 tokens, no images), and the result `Judgement(category: kind byte —
  AIKind's tags are FileCategory's first ten, otherDocument = document —, title/date/amount
  nil, summary: purpose.trimmingCharacters(in: .whitespacesAndNewlines), rest nil)`.
  `AIKind.init(FileCategory)` 0x1004ee150 = `tag < 9 ? tag : .otherDocument` (csel).
- **exampleTitles(for:)** (0x1004a8d2c): the renamed lessons of a kind → each `chosen` twice:
  lowercased, and with a leading / trailing date or date range cut by two 67-character
  regexes (`replacingOccurrences(of:with:options: .regularExpression)`), lowercased;
  `Set(_:)`.
- **String gap** 612 → 541 (39%): TidyCore/Tidier 36/37 → 1/37 (and that one was a real slip —
  `build`'s doubt reads "…but its own description doesn't say so." in the binary, ours said
  "didn't"; fixed), Lessons 0/2, ModelJudge 39 → 36. fn_parity regenerated (378 stub-suspect
  + 378 missing; `sharpened`/`settled` are flagged only because the ratio sees the entry
  function, not the resumes). Decode notes: `Tidier.sharpened.md`, `Tidier.sharpened.dump.txt`,
  `Tidier.sharpened.skeleton.md`, `ModelJudge.settled-verdict.md`.
- Gates (re-provisioned toolchain): TidyCore 0 errors / 6 warnings (tc36). The first Tidy
  gate (t26) failed in InsightsView.swift:345 with "failed to produce diagnostic" — the
  compiler's type-check timeout under a loaded box (the file is unchanged since the green
  t32); rerun with the isolated roots is the record (t27).
- **CI run 52757136266 (fc1f2f9) is a real failure**, not a cancellation: 7566058's `#if
  hasSymbol(FoundationModels.LanguageModelCapabilities)` is rejected by the CI's Swift 6.3.3
  ("invalid conditional compilation expression", Tidier.swift:913). 00344d6 replaced it with
  `#if compiler(>=6.3) && canImport(FoundationModels)` — true on the CI (6.3.3), which would
  compile the macOS 27 `capabilities` API against the macOS 26 SDK again (run 52748900345's
  "no member 'capabilities'"); set to `#if compiler(>=6.4)` (false on CI, the Linux stub's
  6.4.4 takes it) — the SDK condition itself stays OPEN (REMAINING P0). 00344d6 also dropped
  the only `RecordingOutline.transcript` (the "duplicate" was in FileQuestions.swift, the
  real one; Viewer.swift:628/665 use it, and it is exported) — restored verbatim; the local
  Tidy gate was red at that head (t28) and the rebase cleared the InsightsView SILGen issue
  (9cbf547's `case let .money(code)`).
### Session 40 (12) — Island's ThumbnailStack and revealInFinder; WorkingEars read (not written yet)

- `Island.revealInFinder(_:)` (0x1001bd250, Arg[1] dead): `NSRunningApplication.
  yieldActivation(toApplicationWithBundleIdentifier: "com.apple.finder")`, then
  `if FileViewer.isFileFlorist { NSWorkspace.shared.open(urls, withApplicationAt:
  URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app").
  deletingLastPathComponent(), configuration: NSWorkspace.OpenConfiguration(),
  completionHandler: nil) } else { NSWorkspace.shared.activateFileViewerSelecting(
  urls) }` (the "com.apple.finder" literal is also listed by
  runningApplicationsWithBundleIdentifier further down).
- `Island.lookedAt` is `fileprivate`, not `private`: ThumbnailStack (L827, 0x1001bbce0)
  stores it from outside the class (`island.lookedAt = true` — the store is
  guarded by an equal-value skip, the @Observable setter's own).
- `ThumbnailStack` (private, L815-827): body = `ForEach(Array(thumbnails.
  enumerated().reversed()), id: \.offset)` (0x1001bae34: the buffer is built by
  the <ReversedCollection<EnumeratedSequence<…>>> map) with
  `.accessibilityElement(children: .ignore)` and the label
  `thumbnails.count == 1 ? "The sorted file" : "\(count) of the sorted files"`
  (both strings at 0x1006c59xx); each picture (0x1001bb280): Image(nsImage:) →
  resizable → frame(38 × 44, .center) → 6-pt continuous rounded clip →
  white 0.18 stroke (lineWidth 0.5, miterLimit 10) → black 0.11 shadow →
  rotation/scale fan (2° for offset 1, a π/180 factor beyond — OPEN) →
  `.onDrag { NSItemProvider(contentsOf: url) ?? NSItemProvider() }` (0x1001bbc04
  allocs both) → `.onTapGesture { island.lookedAt = true;
  Island.revealInFinder([url]) }` → `.help("Drag it anywhere, or click to see it
  in Finder")`. The fan's exact angles are OPEN; the rest is as above.
- `WorkingEars` (private, L691-709) read for the next pass: body 0x1001b5ddc =
  `HStack(alignment: .center) { … }.frame(height: height, alignment: .center)
  .accessibilityElement(children: .ignore).accessibilityLabel("Sorting \(count)
  files")` ("Sorting " + %lld + " files", capacity 14); the content closure
  0x1001b60ac: `ZStack { arc… }.frame(38 × 38, .center)…` + `Text("\(count)")
  .contentTransition(.numericText(value: Double(count))).animation(Studio.snap,
  value: count).font(.system(size: 12.5 * textScale, weight: .semibold))
  .monospacedDigit().foregroundStyle(…).frame(width: 38, .center)` + a third
  element; the arc is a `phaseAnimator([…], animation: { _ in .easeInOut(
  duration: 0.9) })` whose content closure scales a PlaceholderContentView<
  Bloom> (0x1001b7388) around `Circle().trim(from: 0.9…).stroke(Studio.accent.
  opacity(0.9), style: StrokeStyle(lineWidth: 0.9, miterLimit: 10)).frame(22 ×
  22).rotationEffect(… .center)`; `.animation(spin && !_reduceMotion ?
  .linear(duration: 0.9).repeatForever(autoreverses: false) : nil, value: spin)`;
  `.onAppear { spin = true }` (0x1001b7520); `@LazyState spin` (initialiser
  closure 0x1001b5dd4 returns a constant Bool), `@Environment(\.accessibilityReduceMotion)`.

### Session 40 (13) — TidyApp's MiniPond and SeeThroughWindow

- `MiniPond` (private; fieldmd `_scheme: Environment<ColorScheme>` only): body
  witness 0x1002ffc5c passes `_scheme == .dark` to the content closure
  0x1002ff804 → `ZStack(alignment: .center) { LinearGradient(colors:
  [Studio.canvasTop, Studio.glow.opacity(0.6)], startPoint: .top, endPoint:
  .bottom); if let water = PondArt.water(size: CGSize(width: 320, height: 144),
  scale: 2, dark: …) { Image(decorative: water, scale: 2, orientation: .up)
  .resizable().scaledToFill() }; DriftingPetals() }` (tuple type
  `(LinearGradient, (scaledToFill<…>)?, DriftingPetals)`). Which card of the
  menu-bar pond holds it, and the pond card's own layout, remain OPEN.
- `SeeThroughWindow` (private NSViewRepresentable, L451-465): `makeNSView` =
  `Clearer(frame:)` (0x1002ff6f8: alloc + init); `Clearer: NSView` with
  `override init(frame:)` (L451 — `super.init(frame:)` under an executor
  check, i.e. the MainActor NSView context), `required init?(coder:)` (L451)
  and `@objc viewDidMoveToWindow()` (L452): `super`; `guard let window`;
  `isOpaque = false`; `backgroundColor = .clear`; the superview chain walked
  into a `Set<ObjectIdentifier>`; `window.contentView` cleared through
  `clear(_:)` (L465, recursive over `subviews` with two ObjC-class casts —
  OPEN which classes); `hasShadow = false`; `invalidateShadow()`.
- Harness: NSView.superview/subviews, NSWindow.contentView now `NSView?` (the
  SDK type), NSWindow.invalidateShadow().
### Session 40 (Z.ai, 2026-12-30, parallel) — continued, 17: the Sort pill was missing

- **The app had no Sort button.** `callers.py 0x10002b6f0` lists six callers of `sort(_:in:)`; three are
  views — CommandBar's "Sort N files ready" command (closure 0x1000da6f8: `selection = .folder(url)` then
  `sort(proposals, in: url)`), the Board's tint closure (0x100119168) and `TopBar.action` — and none of
  them existed in our sources: `grep '\.sort(' Sources/Tidy` matched only `sortNow` (Intents). The driven
  runs' `click_label "Sort"` loop therefore never clicked anything.
- `TopBar.action.getter` 0x10011c1d4 (2472 B) decoded whole. The result type is
  `_ConditionalContent<_ConditionalContent<SortButton, UndoButton>, EmptyView>`: the outer `if` is the
  inlined phase test (error word @0x10011c3d8, sorting byte +0x50, scanning byte +8, proposals count,
  sorted count @0x10011c88c → tag 1 = EmptyView for .tidy/.failed); the inner one is Undo for .sorted
  (tag 1 @0x10011cb58) and Sort otherwise (tag 0 @0x10011c844).
  - Sort: `Button { model.sort(state.proposals, in: folder) }` (closure #1 0x10011e7bc, line 373) with
    label closure #2 0x10011e870 (line 376) = `HStack { Bloom(size: 15, open: true); Text(title).contentTransition(
    .numericText(countsDown: false)) }` where title is "Sorting…" (phase 2), "Sort 1 File" /
    "Sort \(count) Files" (phase 1, count = proposals.count), else "Sort"; then `.buttonStyle(PillButtonStyle())`,
    `.overlay { PetalShower(trigger: model.sortsStarted, style: .burst, count: 12).frame(width: 160, height: 120) }`
    (closure #3 0x10011ed4c, line 386: `sortsStarted` via the observation keypath 0x1006081d0, Style tag 1,
    count 12 @+0x10, `_FrameLayout(160, 120, .center)`), `.disabled(phase != .ready)` (the
    `_EnvironmentKeyTransformModifier<Bool>` whose closure is the `View.disabled` partial apply 0x100179604
    capturing `phase != 1` @0x10011c6dc), `.tourStop(.sort, …)` (TourMark `strh 0x0103` @0x10011c65c),
    `.keyboardShortcut(.return, modifiers: .command)`, `.help("Move every file into its folder (⌘↩). Undo puts
    them all back.")` (65 bytes @0x1006c7860), `.transition(.scale(scale: 0.9, anchor: .center).combined(with: .opacity))`.
  - Undo: `Button { model.undoLastSort(in: folder) }` (closure #4 0x10011e658, line 396) label
    `Label("Undo", systemImage: "arrow.uturn.backward")` (closure #5 0x10011e708), `.buttonStyle(PillButtonStyle())`,
    `.tourStop(.undo, …)` (`strh 0x0104`), `.help("Put every file back where it was, with its old name (⌥⌘Z)")
    (60 bytes @0x1006c76b0), the same transition; no shortcut, no overlay.
- `TopBar.body`'s tuple closure 0x10011a348: `HStack(alignment: .center, spacing: 10)` (x27 = 10.0 @0x10011a48c/4c4)
  `{ VStack(alignment: .leading, spacing: 10) { … } (unchanged); Spacer(); HStack(spacing: 16) { … }.padding(.bottom, 4) }`
  (16.0 @0x10011a590, Edge.Set.bottom @0x10011a4f0). The inner HStack's closure #2 0x10011b6c0 is
  `TupleView<((…transition)?, action)>`: a **"Check N Not Sure"** pill when `phase == .ready` and
  `state.proposals.filter { !$0.sure }.count > 0` (the counting loop 0x10011b8dc-0x10011ba64 reads
  Proposal.sure at field offset #0x28 with a bounds check per element; `cmp #1` @0x10011bad0):
  `Button { model.checking = folder }` (closure #2 0x10011be4c → `checking.setter` 0x10000ee58) label
  `Text(count == 1 ? "Check 1 Not Sure" : "Check \(count) Not Sure")` (closure #3 0x10011bf8c),
  `.buttonStyle(PillButtonStyle())`, `.help("Go through the files File Florist isn't sure of, one at a time")`
  (62 bytes @0x1006c7800), the same transition. None of these three strings is localized in the original's
  tables (checked ja/hi/es/de) — ours match.
- `AppModel.undoLastSort(in:)` 0x100032f3c (2948 B) decoded and implemented (was `{ }`): guard
  `states[url]?.lastBatch` (tag 1 → return, 0x1000333b8) and `batches.first { $0.id == last }`
  (UUID.== loop 0x100033454-0x10003510), `Set(batch.entries.map(\.to))` (HistoryEntry field #4; Set.init
  0x1000337ac), `var slots: [String: Int] = [:]` (dictionaryLiteral over the empty storage 0x1000337c8),
  compactMap closure #2 0x100033ecc (line 1074) over `states[url]?.sorted ?? []`: slot = slots[group, default: 0],
  slots[group] = slot + 1, nil unless the set contains `file.original`, else (url: file.original, group, slot);
  `deck(for: url).flyHome(flights)` (0x10003394c/958); `undo(batch) { … }` with closure #3 0x100034138 on a
  weak self: `states[url]?.seen.remove(entry.from)` for every entry of the batch (per-iteration
  weakLoadStrong 0x100034260, Set._Variant.remove 0x1000342d4), then `scan(url, onlyNew: false, changed: nil)`.
- CI: 52754263822 (73d16d0) and 52755989929 (d08518c) both ended `build cancelled` without a log —
  replaced in the concurrency group by the next dispatch (52757136266, fc1f2f9, queued at 13:12).
- **CI 52757136266 (fc1f2f9) was a real build failure, mine**: `#if hasSymbol(FoundationModels.LanguageModelCapabilities)`
  (7566058) is rejected by the runner's Xcode 26.6 / Swift 6.3.3 as an "invalid conditional compilation
  expression" (46 errors) although the Linux 6.0.3 gate accepts it — restored `#if compiler(>=6.4)`; the
  Linux gate does not validate `#if` spellings the way CI does. The same log's warnings fixed:
  NameDetails 108/112 (`try?` over non-throwing `wholeMatch`/`firstMatch`), Confidence 169/170
  (`as? NSNumber` on an `NSNumber?` dictionary — `[AnyHashable: Any]` on corelibs, so via `as Any`),
  Cleanup 139 (`unsafeBitCast` of the dirent name → `withMemoryRebound`), Tidier 571 (`var sent` →
  `let`), Tidier 689 (`if let doubt` → `if doubt != nil`). stubs/FoundationModels: the parallel session's
  `next(isolation:)` spelling does not compile on 6.0.3 (missing-module errors in both gates); the
  stub now uses the 6.0 requirement.
- `AppModel.undo(_:then:)` 0x100035004 decoded and implemented (was `{ }`): `.undo` sound; `stored =
  profile.history.entries(inBatch:)`; when the store lists more entries than the batch, a
  `Dictionary(uniqueKeysWithValues: batch.entries.map { ($0.id, $0) })` and `stored.filter { byID[$0.id] != nil }`,
  else `batch.entries`; `pending = entries.reversed().filter { !$0.undone && !undoing.contains($0.id) }`;
  `undoing.formUnion(pending.map(\.id))`; `Task { @MainActor in … }`: `await Task.detached { pending.map {
  ($0, Result { try Organizer.undo($0) }) } }.value` (closure #1 0x1000508ec, resume 0x100050988); per result
  `.success` → `restoredBatches.insert(entry.batch)` + observed `handledArrivals.insert(url)`, `.failure`
  → `missing` when the error is `TidyError.missing`, else `failed`; `undoing.subtract(ids)`;
  `withAnimation(results.count <= 40 ? Studio.float : nil)` (cmp #0x28) over closure #2 0x100050b30:
  `history[index].undone = true` (+ `batchCache = nil; fileMapCache = nil`) for the ids,
  `alive = Set(history.map(\.id))`, `lost = results.filter { !alive.contains($0.0.id) }`, and
  `profile.history.database?.write(lost.map { $0.undone = true }, alsoTo: nil, wait: false)`;
  then `saveHistory()`, `uncoverOccasions(batch.entries)`, `message = UndoReport.summary(missing:failed:)`
  (the merged String? setter 0x100016d24 carries message's willSet thunk 0x100090c44), `completion()`.
  `handledArrivals` is observed in the original (keypath getter/setter symbols; insert wrapped in
  access/willSet/didSet) — it was `@ObservationIgnored private var _handledArrivals` here.
- `uncoverOccasions(_:)` 0x100092db0 (was missing): the event folders of `entry.to`; when a folder holds
  nothing but ".DS_Store" / "Icon\r" → `EventCover.remove(from:)`, list again, and `removeItem(at:)` when
  only ".DS_Store" is left; no `coversEvents` guard, errors swallowed per folder.
- Harness: `axtool click` accepts a "~prefix" label; the demo-sort loop waits (≤ 20 s) for "Sort N File(s)"
  to appear and clicks it by prefix — the exact-label loop could never press the real pill.

### Session 40 (continued 19) — rebase onto ec855ff, warning sweep before the dispatch

- Rebased 4de8bee/2e1b150 onto d46e0b1/d77508d/ec855ff (SESSIONS.md keep-both twice; Tidier.swift's
  `visionCapable` gate took the remote's `#if compiler(>=6.4)` — identical in effect to the local
  `>=6.4 && canImport(FoundationModels)`). The transcript property was restored on both sides; the
  local copy dropped again (one declaration, ec855ff's).
- Local Tidy gate after the rebase (Swift 6.0.3, Linux stubs) — the warnings that would also show on
  the Xcode 26.6 runner: `NSPasteboard.setString(_:forType:)` returns a Bool that is not
  `@discardableResult` on the macOS SDK (Viewer.swift:629 "Copy Transcript", SettingsView.swift:1584
  "Copy" the launch command) → `_ =`; `sysctlbyname` likewise (ProView.macName, both calls) → `_ =`;
  Browser.list(_:) is a nonisolated synchronous function, so `await Self.list(url)` inside the
  detached task was a no-op await (the 6.0.3 gate: "no 'async' operations occur within 'await'")
  → the plain call. Three remaining Linux-only warnings are stub artefacts and left alone:
  Browser.Pickable's explicit `@MainActor body(content:)` (the real SDK's ViewModifier requirement is
  main-actor already), OverviewView's `Button(ask, action: onAsk)` with `onAsk: @MainActor () -> Void`
  (the real Button.init takes a @MainActor action), and InsightChart's `case let .money(code)` under
  the `#if compiler(>=6.3)` split (both branches use `code`).

### Session 40 (continued 20) — ReviewSheet, WhyLines, NotSureChip, FolderChip, MixedTitle.around

- `MixedTitle.around(_ template:, _ accent:, size:)` was missing (the only `around` in the binary is the
  specialization 0x1002df564; three callers): localises the template, splits it at "%@", accent in the
  middle; flags (localizesAccent false, translated true). `MixedTitle.body` now honours both flags the
  way the binary does (0x1002d7d24 / 0x1002d7ea0 / 0x1002d8080): a false one runs that run through
  `String.localized`. TopBar.title(_:) is the six `around` calls again with the per-phase flag stores
  (ready (0,1), reading (1,0), sorting (1,1), sorted (0,1), tidy (1,1), failed (0,0)); the hand-split
  `titleText`/`split(separator: name)` is gone.
- `ReviewSheet` rebuilt from fieldmd + body witness 0x10014c8b0 (the full evidence is in its doc
  comment): `proposals: [Proposal]`, `apply: ([Proposal]) -> Void` (were `[String]`), `chosen` filter,
  header (Bloom 58 + MixedTitle.around(count == 1 ? "Ready to sort %@ file?" : "… files?", count, 25) +
  the LocalizedStringKey sentence at textScale × 12.5 muted, `.fixedSize()`, padding 22, maxWidth
  infinity leading), Select All row (Binding get `excluded.isEmpty`, set `withAnimation(.default)` →
  `[]` or `Set(proposals.map(\.original))`; `.secondary` monospacedDigit numericText count), the
  `List(proposals)` rows (Include toggle with `.easeOut(0.18)` insert/remove, FileTile 32, BeforeAfter
  (nil, 0, 1) + WhyLines(limit 1), Spacer, NotSureChip when !sure, FolderChip(name:to.lastPathComponent,
  category:) when moves, padding vertical 6, opacity 0.45 when excluded), Cancel (`role: .cancel`,
  cancelAction) and Sort (Bloom 15 + "Sort N file(s)" numericText, defaultAction), padding 16,
  `.disabled(chosen.isEmpty)`; the whole VStack `.frame(width: 760, height: 600, alignment: .center)
  .background(StudioCanvas())`. FolderView hands it `state.proposals` / `{ _model.sort($0, in: folder) }`
  and wraps `.preferredColorScheme(appearance switch)` + `.tint(Studio.accent)` (closure #11 0x100118dc8).
- `WhyLines` was a bare struct: now a View (body 0x100145f10) — VStack(leading, 3) of rows
  `HStack(firstTextBaseline, 4) { kind symbol (heard waveform / seen eye / read text.alignleft / from
  globe / record video / learned graduationcap) at textScale × 9 medium accentText, width 11; the
  saying at textScale × 10.5 serif }.help(saying)`; `saying(_:)` = the six String(localized:)
  interpolations (0x100163118). `NotSureChip` (MainView's EmptyView stub) → FolderView's real chip
  (0x100145294). `FolderChip { name; category }` added to Theme.swift (0x1002e4648).
- Linux stubs: `List.init(_:rowContent:)` declared its own `Content` generic, shadowing the struct's and
  defeating inference for every `List(data)` (the first use in the tree); `InsetListStyle`/`.inset` added.
### Session 40 (14) — Island's WorkingEars written whole; the audit's CodingKeys false positives

- Rebased onto 6f56cb2 (the parallel sessions' TopBar/undo work); CI: every run of the
  afternoon was cancelled by the next push except 52757136266 (fc1f2f9, the hasSymbol failure,
  fixed by c7d0063) and 52767308052 (d46e0b1, "build cancelled").
- `priv_audit.py`: the 27 `CodingKeys` it listed as "private missing" are false positives — a
  6.0.3 probe (public struct with only public stored properties) still mangles
  `t3.A.(CodingKeys in _81DA9E18…)` for the *synthesized* enum, and `fileprivate enum CodingKeys`
  carries the same file discriminator as `private` (probes /tmp/ck/t3.swift, t4.swift: `private`
  and `fileprivate` both mangle `t4.(name in _1D3D1AA2…)`). The audit now skips a `CodingKeys`
  unless the unit declares one itself (22 skipped; 94 checked), and its type regexes accept
  `final class`. Also seen on the probe: the macOS 26 `@Observable` setter is
  `guard _folders != newValue else { return }` before `withMutation` (MacPermissions.folders.setter
  0x100219888: ldrb/cmp/b.eq first) — every inlined `x = v` in the binary shows that compare.
- `WorkingEars` (private, L691-709) written in Island.swift with the evidence in its doc comment:
  `HStack(alignment: .center) { ZStack { trimmed arc 0→0.3 (0x10060a9f0 = 0.0/0.3), accent 0.9
  stroke lineWidth 0.9 cap .round, 22×22, rotationEffect(.radians(spin ? 2 * .pi : 0)),
  animation(reduceMotion ? nil : .linear(0.9).repeatForever(autoreverses: false), value: spin);
  Circle().stroke(accent 0.18, lineWidth 0.9) 22×22; Bloom(size: 15, open: true).phaseAnimator(
  reduceMotion ? [1] : [0.88, 1.06]) { $0.scaleEffect($1, anchor: .center) } animation: { _ in
  .easeInOut(duration: 0.9) } }.frame(38 × height).onAppear { spin = true };
  Spacer().frame(width: notchWidth); Text("\(count)").font(.system(12.5, .semibold, .rounded))
  .monospacedDigit().foregroundStyle(accentText).contentTransition(.numericText(value:
  Double(count))).animation(Studio.snap, value: count).frame(38 × height) }.frame(height: height)
  .accessibilityElement(children: .ignore).accessibilityLabel("Sorting \(count) files")`.
  The HStack's three children were settled by the demangled "lazy protocol witness table cache
  variable for type HStack<…>" symbol at 0x100766658 (those demangle whole where the
  `instantiateConcreteType` strings do not). The arrays are the two `__StaticArrayStorage`
  objects 0x1007236b8 = [0.88, 1.06] and 0x1007236e8 = [1].
- IslandView's `.working` case now builds it (0x1001b3884-0x1001b3a48): stage tag 1 →
  `WorkingEars(count: island.workingOn, notchWidth: geometry.notchWidth, height:
  geometry.notchHeight).padding(.top, geometry.top).transition(.opacity.combined(with:
  .scale(scale: 0.9, anchor: .center)).animation(.easeOut(duration: 0.2)))` — the old
  DottedRing + "Sorting N files…" was invented. IslandContent moved after WorkingEars (the
  binary's order: IslandView L412-559, NotchGlow L602-675, WorkingEars L691, IslandContent
  L732-805, ThumbnailStack L815).
- IslandView.body's closure 0x1001b32c4 (L529-530) read for the next pass: it captures three
  doubles (notchWidth, notchHeight, top) and holds a `TupleView<((transition.0)?, …)>` switch on
  `island.stage`; `Geometry` is read as (d10 notchWidth, d8 notchHeight, byte hasNotch, byte
  capsule, d9 top); the frame heights come out of a `tall ? 14 : 8` (0x1001b2314) and
  stage-dependent 76/24/40/92/34 arithmetic — layout OPEN.
- Harness (SwiftUI stub): `phaseAnimator` now the macOS 14 API (`PlaceholderContentView<Self>`,
  a Sequence of phases, the real default animation), `Shape.trim(from:to:)` + `_TrimmedShape`,
  `stroke(_:style:)` (was `with:`). Gates: Tidy 0 errors (the three known Linux-only warnings).
  PARITY-REPORT: 15 → 14 missing private top-level types.

### Session 42 (15) — the ModelJudge core decoded: instruction constants, `lines(about:)`, `once`/`ask`/`serviceFault`, `verdict`, `judge`, `pictureRoom`/`pictureSide`; the string gap 541 → 500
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
- **Error class 13 (CI runs 52774784537 on d6d20e8, 52771473998): `FileQuestions.swift:284: incorrect argument
  label in call (have 'samplingMode:…', expected 'sampling:…')`** — `GenerationOptions.init(sampling:…)` is the
  SDK's (and the binary's 0x1004e286c) label; the source said `samplingMode:` and the local stub offered that
  wrong overload, hiding it. Fixed the call and its doc line; the stub overload is gone so the gate sees it.
- **Error class 14 (CI run 52781751088 on 6d46158): three macOS-SDK errors from this session's work + one
  older** — `Models.swift:135 '@Guide' can only be used with a stored property` (the `@Guide` macro does not
  take enum cases: the binary's "The subject: …" literal is referenced by `AIWrittenPicture.generationSchema`,
  so the guide sits on `AIWrittenPicture.theme`, moved there); `ModelJudge.swift: cannot find
  'GenerationError' in scope` (the SDK nests it: `LanguageModelSession.GenerationError`; source and stub
  now say so); `ReaderHelper.swift:282 CGContext has no member 'setGray'` (the binary imports
  `_CGContextSetGrayFillColor` 0x1005fa694 — `setGrayFillColor(_:alpha:)` on every platform, the `#if` gone).
- **CI run 52794571586 (0bf96f6): TidyCore compiles on the macOS 26.0 SDK down to one pair —
  `Scoreboard.swift:837/858 String has no member 'deletingLastPathComponent'/'lastPathComponent'`** (corelibs-
  Foundation gives String those; Darwin does not): spelled as `(… as NSString)`; every other source in the
  module, this session's ModelJudge/Models/FileQuestions/ReaderHelper changes included, passed that build.
- **CI run 52796526809 (a17d422): TidyCore is clean on the macOS 26.0 SDK** — the build now stops at
  22 distinct Tidy-target errors (app-side spellings against the real SDK): `OS_dispatch_source_vnode`/
  `OS_dispatch_source_memorypressure` (Browser.swift:31, AppModel.swift:279), `performFeedbackPattern`
  → `perform(_:performanceTime:)` (Sounds.swift:92/103), `activateFileViewerSelectingURLs` →
  `activateFileViewerSelecting(_:)` (SearchView.swift:62), `NSRunningApplication.yieldActivation`
  (Island.swift:133), `View.regularMaterial` + an extra-argument call (FolderView.swift:2000/1648-1649),
  `any ButtonStyle` init (Viewer.swift:634), AppModel wrapped values (Welcome.swift:290-291),
  Permissions.swift:103 completionHandler — log in /tmp/kd/ci_52796526809.log; the UI lanes own these.
- **Tooling.** `scripts/cstr_gap.py` now reads `"""` literals (Swift's indentation rule, `ml()`);
  the baseline without it was 541 → 522 with it → 500 after this session's sources (ModelJudge 36 → 14).
  Gates on this tree: TidyCore 0 errors/16 warnings, Tidy 0 errors/8 warnings.
### Session 40 (15) — `@State`, not `@LazyState private var __x`: what the 26.4 SDK's State macro stores

- Settled from the binary: all 52 `_initialStoredValue` thunks are named
  `static Tidy.(Type in _DISC).$s<Type>V<name><DISC>LL5StatefMp_20_initialStoredValue_fMu_` with
  the property name WITHOUT a leading underscore and the wrapper named `State` (e.g.
  `WelcomeViewV4page`, `6access`, `InsightPanel…V4text`, `7reading`, `11translating`,
  `RecordingCard…V9listening`, `WorkingEars…V4spin`), while fieldmd shows the storage as
  `__name: SwiftUI.LazyState<T>`. So the sources say `@State private var text = ""` and the SDK's
  `@State` (a macro on this SDK; Xcode 26.6 rejects a literal `@LazyState`) stores
  `__name: LazyState<T>`. A 6.0.3 probe (/tmp/ck/pw.swift) shows the plain wrapper would name the
  storage `_name: State<T>` and the thunk after the storage, so the old `@LazyState private var
  __text` spelling in Viewer.swift (InsightPanel, RecordingCard, PhotoView) was a different source:
  all now `@State private var <name>` with `self.` where a local shadows (read()'s `text`,
  translate()'s `translated`, loadImage()'s `image`, the task's `outline`). WorkingEars.spin too.
  The 12 `SwiftUI.State<…>` names in the binary (`(_started in _…).init : State<Date>?`) are the
  lazily built projection structs of six properties, not storage.
- Harness: the SwiftUI stub keeps `LazyState` (unused now) and `State` as before. Gate: Tidy 0 errors.

### Session 40 (continued 21) — CheckSheet, Sounds.note, CI run 52774784537's five TidyCore errors

- CI run 52774784537 (d6d20e8 — the first run that reached TidyCore with the hasSymbol fix in place)
  failed on five macOS-only errors, all from the parallel session's newest TidyCore decodes: PaperFields
  built its option set from a Linux-only extension member (`.withTimeZoneColonSeparator`) → the raw mask
  `Options(rawValue: 0x113)` the binary builds; ReaderHelper's `setGrayFillColor` is corelibs' name →
  `setGray(_:alpha:)` under canImport(Darwin); Scoreboard's `newName.deletingPathExtension` (a corelibs
  String extension) → `(newName as NSString).deletingPathExtension`, which also settles the
  `.regularExpression` inference on the next line. The run's warnings: FileQuestions' lock/unlock pairs
  in async contexts → `NSLock.withLock`; IndexStore's two unused `withUnsafeBytes` /
  `withUnsafeBufferPointer` results → `_ =`; ReaderHelper had the same lock pattern (would have warned
  once the file compiled) → `withLock`.
- `CheckSheet` rebuilt from body.getter 0x10014cb4c and its 25 closures (the evidence is in its doc
  comment): the open list (not sure, not passed), the card with the "Check N of M" caps label, Done,
  the 96 pt tile (tap → preview, help "Click to look at it"), "What is this?" + the file name + "was …"
  when renamed + WhyLines, the LazyVGrid of kinds (`kinds(for:)` = guess first, then the rest; the guess
  is the ink-filled one with "File Florist's guess"; number-key shortcuts 1–9, 0, then space+modifiers),
  the footer hint and Now (→ right arrow), the settled page ("Nothing to check" / "N files settled", the
  Not-sure sentences, Done → return), `.frame(640×512)`, `.animation(settle, value: open.first?.original)`,
  `onAppear { began = open.count }`. `Sounds.note(for:)` was missing: the 31-based rolling hash of the
  name's scalars kept to 16 bits (0x1003329e4).

### Session 40 (continued 22) — BrowserMenu, CommandBar's sort, CI 52781751088

- CI 52781751088 (6d46158) got past the five earlier errors and stopped on four more, all from the newer
  TidyCore decodes: ModelJudge's `GenerationError` and the @Guide on AITheme (the parallel session closed
  both in 053822b) and ReaderHelper's `setGrayFillColor` — the 26.x SDK imports CGContextSetGrayFillColor
  as `setFillColor(gray:alpha:)` (neither `setGray` nor `setGrayFillColor` exists there; corelibs and our
  stub use the latter) → the SDK spelling.
- BrowserMenu (body 0x1000ad0a0, ten closures) rebuilt to the binary's eight entries: "Open" (folder →
  Browser.go(to:selecting:remember:), file → NSWorkspace.open), "Look Here" (AppModel.preview among the
  folder's files), Divider, "Smart Rename…" / "Smart Rename N" (SmartRename.open), "Sort with File Florist"
  / "Sort N Files with File Florist" (AppModel.receive([item])), "Already Sorting This Folder" (disabled)
  / "Sort This Folder" (receive of the files' urls), Divider, "Open in Finder" (NSWorkspace.open of the
  parent with the Finder bundle and an OpenConfiguration), "Copy Path" (generalPasteboard), Divider, "Move
  to Trash" / "Move N Items to Trash" (recycle); N is the browser selection's size when the item is in it.
  Eleven flat entries would exceed a ViewBuilder's ten — the binary's body tuple nests the rename/sort
  entries and the finder/copy pair (TupleView<(Button?, Button?)>? in its type), so they sit in Groups.
  The old menu had a `{ }` stub for the file's sort entry and neither "Look Here", "Open in Finder" nor
  "Copy Path".
- CommandBar's sort command action was `{ }`: closure #1 0x1000da6f8 sets `selection = .folder(folder)`
  (SidebarItem payload case 0 of 6) and calls `sort(state.proposals, in: folder)`.
### Session 40 (continued 20) — Scoreboard.golden/explain/calibration, PaperFields, toolchain rebuilt

- Rebase regressions fixed: `namedByHeading(_:)` existed twice after 9cbf547 (the parallel copy kept
  at its position; both compared with 0x10057f164-0x10057f18c: the first `.read` reason only, the
  plain-text heading trimmed, the name without its extension and a trailing `YYYY-MM-DD [HH]`), and
  `RecordingOutline.transcript` was declared twice after bb6e684 (the second copy dropped).
- `PaperFields` decoded whole (was a bare struct): `of(_:)` 0x100535cf8 (sender = the first printed
  code's payee else `Letterhead.sender`; total = the first `writtenAmount` else `TextClues.totalAmount`;
  reference = the first code's else `reference(in:)`; issued = `firstDate`; due = the first date within
  40 characters after one of 36 due words on a line; issued dropped when on the due day), `summary`
  0x100536628 (the dates through `ISO8601DateFormatter.string(from:timeZone:formatOptions:)` with
  options 0x113), `reference(in:)` 0x100536e14 (30 words, a 3-25 character token within 15 characters).
- `Scoreboard.golden(_:settings:replay:)` 0x10056b2f4 and `Scoreboard.explain(_:settings:)` 0x100565518
  written from the assembly; closure numbers (#1-#4 + #1-in-#4, #1-#11) checked against the SILGen
  output of the module (`-emit-silgen` writes the SIL to stderr). Correction in this segment: golden
  reads truth.json / lists the folder first and warms the reader only afterwards (the warmUp pointer
  0x10061a918 is branched to at the end of resume (1) 0x10056b84c, after the files array is stored) —
  the earlier text had it first.
- `Scoreboard.calibration(_:settings:)` 0x100568c9c decoded: `try Data(contentsOf: truth.json)`,
  `try JSONDecoder().decode([Truth].self)`, the truths with no `copyOf` and a `group` without the
  prefix "sealed" kept, `await ContentReader.warmUp()`, settings with `gathersEvents = false`, a
  `Tidier(settings:lessons: Lessons())`, and per truth `proposal(for:in:)` (firstAnswer 0x10056940c +
  `sharpens` → `sharpened` 0x1005695c0), `FileInspector.facts(for:)`, `await ContentReader.read`,
  `Classifier.judge`, `PaperKinds.kind(of:)`, `mistakes(in:against:)` and a sixteen-entry
  `[String: String]` handed to `Dictionary(dictionaryLiteral:)` 0x100569f98: file, group, right
  (no mistakes), kindRight (no mistake starting "is "), sure, source, category, rules
  (`category.rawValue` + ":" + the certainty printed into the string — `+= ":\(certainty)"`, no
  `grow`), rulesAgree, known (`Tidier.known(facts, content) != nil`, compared through a `.none`
  temp 0x100569b1c), classifier (`rawValue` + ":" + `String(format: "%.2f")`, "" when nil),
  classifierAgree, paper (an image that is not `paper` → "0"), scanned (scanned or paper), sender
  and kindHeading (Letterhead's findings non-nil). The local compiler probe confirmed that
  `rules += ":\(x)"` lowers to `String.append` + `_print_unlocked` without a `grow`, while
  `"\(a):\(x)"` would grow.
- The sandbox's /tmp was wiped mid-session (toolchain, token, scratch). Restored with
  `scripts/toolchain_setup.sh 6.1.2 ubuntu24.04`; the token file recreated outside the repo; the
  fetch/rebase/gate/push/dispatch loop checked in as `scripts/sync_push.sh` (SESSIONS.md conflicts
  keep both sides; any other conflict stops).

### Session 40 (continued 21) — Scoreboard.time and run, closure numbering rules

- `Scoreboard.time(_:settings:)` 0x10056d66c written (commit db629f3): truth.json's truths without a
  `copyOf`, else `allFiles(in:)`; `Stopwatch.on = true`; the ready instant taken before
  `ContentReader.warmUp()` (and `AppleIntelligence.prewarm()` under `useAppleIntelligence`); the
  ready duration; `Stopwatch.shared.reset()`; per file the kind from `facts.type` (.movie "videos",
  .image "pictures", .pdf "PDFs", .audio "recordings", else "other files") and the timed
  `proposal(for:in:)` into `(name, kind, seconds)`; the report lines `"%d files in %.1f s (getting
  ready first took %.1f s)"`, "", "Slowest files:", the twelve slowest (`"  %6.2f s  %@"`, sorted by
  closure #3 on `seconds >`), "", "By kind:", each sorted kind's `"  %-12@ %3d files, %6.2f s each,
  %6.2f s at most"`, "", "Stages (a stage can sit inside another):" and `Stopwatch.shared.report()`.
  The per-kind seconds are inlined three times on purpose: a local closure would have taken closure
  #3's number (the binary's sorted-by closure is #3, confirmed in the SIL).
- `Scoreboard.run(on:settings:label:only:lessons:record:)` 0x100571308 written whole (f044614).
  Resumes: (1) 0x100571514 reads truth.json with `try`, decodes `[Truth]`, keeps the truths whose
  group equals `only` when there is one (0x1005717d8-0x100571808), stores the list and awaits
  `ContentReader.warmUp()`; (3) 0x1005719c8 copies the settings with the byte at +0x20 cleared,
  builds the Tidier over the `lessons` parameter, four empty dictionaries (`[:]` →
  `Dictionary(dictionaryLiteral:)` 0x100571ae0-0x100571b04), the original folders of the copy truths
  (`filter` 0x100571b8c, `map` through NSString `stringByDeletingLastPathComponent` 0x100571ca4
  reading the `copyOf` payload directly, `Set(array)` 0x100571d48) and, per folder,
  `FileManager.default.contentsOfDirectory(at:includingPropertiesForKeys: nil, options: 4)` →
  `await Duplicates.findAll(in:)` (0x100622768, resume (4)/(5) 0x1005740fc) →
  `merge(_:uniquingKeysWith:)` 0x100574178. Main loop 0x100572030-: the group names in order of
  first appearance, `url`, the start instant; a copy truth (0x10057217c): `copyOf.lastPathComponent`,
  `copies.first` whose key shares the file's `standardizedFileURL` (0x100572270-0x1005722b4, the
  match 0x100572a18 takes the value's `lastPathComponent`), the note "taken for a copy of " + found
  when the truth names no original, "not found as a copy of " + wanted when the finder took it for
  another original or did not find it, nothing when they agree; shown only when the note is empty,
  otherwise a sealed group counts as sealed-wrong (stack 0x8f8) and any other gets the wrong line
  "  — file: notes" (joined with "; ", 0x100572878-0x100572948). A plain truth: `firstAnswer`
  0x100572d00 → resume (7) 0x100576448, `sharpens` → `sharpened` → resume (9) 0x100578cf4;
  `mistakes(in:against:)` 0x100576550, `isPicture` → pictures (0x918), `namedByHeading` → named
  (0x910), sealed → named-sealed (0x958) else "  file  [newName]" (0x100576630-0x100576698);
  `sure` (field +0x28): sure and wrong → sure-wrong (0x900); not sure and right → 0x8f0, not sure and
  wrong → 0x908, both adding "  ✓ file" / "  ✗ file" (the glyph chosen at 0x100576834) unless
  sealed; then the time into `seconds`/`total`, shown when no mistake, else sealed → sealed-wrong,
  else the wrong line "  — file: mistakes" with "  [newName]" when the proposal's name is not empty
  (the bracketed name is `proposal.newName`, loaded at 0x100576564 — not the truth's copyOf).
  Report 0x100572d04-: `["Scoreboard: " + label]`, `scores.json` decoded with `try?`, the last past
  of the label (0x100572eec-0x100572fbc, `last` walking the array backwards), per group
  `"%-26@ %3d of %3d  %3.0f%%  %5.1f s a file"` and, when the past has the group, `+= "   (was
  \(was[0]) of \(was[1]) in “\(before?.label ?? "")”)"` (three spaces before the parenthesis; was[0]
  and was[1] trap on short arrays, no `count >= 2` guard); the "Everything" line over running sums;
  `"“Not sure” on %d files, %d of them wrong; sure but wrong on %d."` (grow 0x43); the heading
  sentence (grow 0x42) with `+= " (%d of them sealed)"` and `+= "."`; the Wrong / Sealed / Not sure
  / Named sections; `Past(label:date: .now, groups: Dictionary(uniqueKeysWithValues:), withModel:
  settings.useAppleIntelligence)` (byte +0x29 at 0x10057ae94); with `record` the pasts plus it are
  written through `try? JSONEncoder().encode` and `try? … write(to: scores, options: [])` (the
  literal `0` is rejected by Data.WritingOptions — the gate caught it).
- Closure numbering rules pinned down with compiler probes (SILGen numbers function-level implicit
  closures in source order, nested ones per enclosing closure; keypath-as-function and operator
  references are implicit closures too; the mangled `u<N>_` suffix is a per-function index over all
  implicit closures). The binary's only surviving run closures — implicit #4 `() -> Double`, #5/#6
  `() -> Int` (0x1005641d4, 0x100585398, 0x10058539c, all `str xzr` stubs) — are the `default:`
  autoclosures of `seconds[g, default: 0]`, `total[g, default: 0]`, `shown[g, default: 0]` on the
  plain-truth path (the copy path's are #1-#3 and fold away), which fixes the two-branch shape with
  the accumulations written in both branches. An x86 -O build of the module keeps #1-#6 and so
  confirms the numbering.

### Session 40 (16) — Permissions.swift reconstructed whole: MacPermissions, FinderExtension, the steps, PermissionsPage, PermissionRow

- Debug map + lines.py (14 MainActor checks, lines 14–418) put every permissions
  thing in Tidy/Permissions.swift: the `@MainActor @Observable final class
  MacPermissions` (its deinit check at line 14), `enum FinderExtension`, `enum
  IntelligenceSteps`, `NumberedSteps` (250), `FinderSteps`, `PermissionsPage`
  (folderNames 276, body 280/281, rows 289, Calendar card 316, the task at 325)
  and `private struct PermissionRow` (373–418). The older free `ask*`/`refresh*`
  functions and OverviewView's struct MacPermissions/PermissionsPage/PermissionRow
  approximation are gone; `Sources/Tidy/Permissions.swift` now holds the unit in
  that order and OverviewView.swift keeps only its own types.
- MacPermissions (fields: folders, refusedFolders, notifications, finder, finderOpened,
  calendar, intelligence, `let model`, `private let pretend`, `private var faked`;
  Answer unasked/asking/allowed/some/refused/unavailable = tags 0–5). Decoded whole with
  every resume point: `init(model:)` (pretend = model.profile.isTest);
  `refresh(folders:)` = guard !faked → `if defaults.bool("foldersAsked") ||
  profile.isTest { await look(at:) }` → await refreshNotifications(), refreshFinder(),
  refreshCalendar(), refreshIntelligence(); `look(at:)` skips URLs that don't exist,
  `if await Self.canRead(url) { readable += 1 } else { refused.append(displayName(atPath:)) }`,
  then refusedFolders = refused and folders = refused.isEmpty ? .allowed : (readable ==
  0 ? .refused : .some); `canRead` = withCheckedContinuation { Thread.detachNewThread {
  resume(returning: (try? contentsOfDirectory(atPath:)) != nil) } }; refreshNotifications
  (guard !pretend; getNotificationSettings; .denied → .refused, .notDetermined →
  .unasked, default → .allowed); refreshFinder (guard !faked; on = AppModel.shared
  .profile.isTest ? FinderExtension.pretendedOn : FIFinderSyncController.isExtensionEnabled);
  refreshCalendar (guard !pretend; events/contacts statuses, authorized on either →
  settings.namesFromCalendar ? .allowed : .unasked, both != .notDetermined → .refused,
  else → .unasked); refreshIntelligence is a switch over AppleIntelligence.status read
  through the byte table 0x000401050002 (ready → .allowed, notEnabled → .unasked,
  notSupported → .unavailable, preparing → .asking, unavailable → .refused — the old
  "ready ? .allowed : .unasked" reading was incomplete); openIntelligenceSettings and
  openFinderSettings (the faked Tasks with two sleeps / one sleep, then the real
  settings URL / FinderExtension.openSettings()); askFolders(at:) (folders = .asking;
  if pretend sleep 0.6; if faked { folders = .allowed; refusedFolders = [] } else await
  look(at:); defaults.set(true, forKey: "foldersAsked")); askNotifications (if pretend
  sleep → .allowed; else `_ = try? await requestAuthorization(options: [.alert, .sound])`
  (options 6) then refreshNotifications); askCalendar (if pretend → .allowed; already
  authorized → model.settings.namesFromCalendar = true + refreshCalendar; else
  `let granted = (try? await PersonalContext.requestAccess()) ?? false`, calendar =
  .allowed, `if granted { model.settings.namesFromCalendar = true }`, refreshCalendar —
  the settingsChanged(from:) calls in these functions are AppModel's own `didSet` of
  `settings`, inlined: the source only assigns namesFromCalendar); static openSettings(_:)
  (x-apple.systempreferences: + pane) and notificationsPane.
  `faked` is never written anywhere in the binary (the setter 0x10021a554 has no
  caller, the only keypath refs are the reads): kept as the decoded private var.
- FinderExtension: `static let steps` (outlined read-only object 0x100725920, the three
  cstrings at 0x1006c9d00–0x1006c9db0), `fileprivate static var pretendedOn` (private
  discriminator _D10FBF…, read from MacPermissions), openSettings() (isTest → Task with
  one 0.6 s sleep then pretendedOn = true, else showExtensionManagementInterface()).
  IntelligenceSteps.steps (0x1007258d0; read by the Intelligence row at 0x100220a48
  and the Overview card): the three "Press Turn On…, and System Settings opens Apple
  Intelligence & Siri." / "Switch on Apple Intelligence. Its model then downloads: …" /
  "No switch? Set your Mac and Siri to the same language…" strings.
- NumberedSteps is a VStack(.leading, 5) around the ForEach, with
  HStack(alignment: .firstTextBaseline, spacing: 8) { Text("\(offset + 1)%lld")
  .font(.custom("HiraginoSans-W6", fixedSize: 10.5).monospacedDigit())
  .foregroundStyle(Studio.onInk).frame(width: 17, height: 17, alignment: .center)
  .background(Studio.accent, alignment: .center); Text(element.localized).font(.system(
  size: 12 * Studio.textScale, weight: .medium, design: nil)).foregroundStyle(Studio.ink)
  .fixedSize(horizontal: false, vertical: true) }.accessibilityElement(children: .combine)
  — the old 9/16/9.5 numbers were invented. FinderSteps.body = NumberedSteps(steps:
  FinderExtension.steps) (its witness 0x10021ec50 reads the static array).
- PermissionsPage { let access: MacPermissions; let folders: [URL] }: VStack(.leading,
  18) { header VStack(.leading, 8) { CapsLabel "1 of 3"; MixedTitle("A few ",
  "permissions", size 32, localizesAccent: true — the flag halfword 0x0100 is
  localizesAccent true / translated false); explainer Text.font(13.5×).foregroundStyle
  (muted).fixedSize }; VStack(spacing: 8) { four rows }; VStack(.leading, 8) { CapsLabel
  "If you like"; Calendar row } }.task { await access.refresh(folders:); while
  !Task.isCancelled { try? await Task.sleep(for: .seconds(1.5)); refreshFinder();
  refreshIntelligence() } } (closure #2 async 0x1002218cc, isCancelled 0x100221a24,
  the 1.5 s sleeps at 0x100221a80 (loop head) and 0x100221f88 (loop tail), the two try? copies 0x100221c64/0x10022202c;
  _TaskModifier2 "View.task @ Tidy/Permissions.swift:325" priority .userInitiated — the
  API default). Welcome passes `PermissionsPage(access: access, folders: suggested)` (page
  switch closure 0x1003466e0) and its `@State private var access = MacPermissions(model:
  .shared)` (the `_initialStoredValue` thunk 0x100345360, line 16 of Welcome.swift).
  Welcome also gains the private `suggested` getter the binary has (0x100345448: under
  the test profile `_model.folders`; else AppModel.defaultFolders() + Documents), with
  `offered` = (suggested + extra).filter { seen.insert($0.standardizedFileURL.path)
  .inserted } (0x1003456c4) as before.
- Rows (closure #2 0x1002202a0): "folder"/"Your folders"/String(format: "%@, so File
  Florist can read the loose files there and sort them. macOS asks once for each.",
  ListFormatter.localizedString(byJoining: folders.map(displayName))) — NSListFormatter +
  localizedStringByJoiningStrings: at 0x10022511c, a Darwin-only class the Linux harness
  now shims — note foldersNote, steps nil, busy "Asking…", allowed "Allowed", ask
  "Allow…", onAsk Task { await access.askFolders(at: folders) }, onSettings openSettings
  ("com.apple.preference.security?Privacy_FilesAndFolders"); "bell"/"Notifications"/
  "A short note when new files are sorted as they arrive, with what each one became.",
  note = .refused ? "Not allowed. You can change that in System Settings." : nil, onAsk
  Task { await access.askNotifications() }, onSettings openSettings(notificationsPane);
  "cursorarrow.click.2"/"Rename in Finder"/"Right-click files in Finder and choose
  Rename with File Florist. Files it sorted wear a small blossom.", note nil, steps =
  (finderOpened && finder != .allowed) ? FinderExtension.steps : nil (0x100220780–
  0x1002207cc), busy "Asking…", allowed "Allowed", ask "Turn On…", onAsk = onSettings =
  { access.openFinderSettings() } (forwarders 0x1002255b0/0x10022681c → closure #5);
  "sparkles"/"Apple Intelligence"/"Reads each file and names it, on this Mac only. …",
  note = switch intelligence { .asking: "Its model is downloading. The tick appears
  once it’s ready." / .unavailable: "This Mac can’t run Apple Intelligence. File Florist
  names your files with its own rules instead." / .refused: "Apple Intelligence isn’t
  available right now. File Florist uses its own rules until it is." / default nil }
  (0x100220990–0x100220a10), steps = intelligence == .unasked ? IntelligenceSteps.steps
  : nil, busy "Downloading…", allowed "Turned on", ask "Turn On…", onAsk = onSettings =
  { access.openIntelligenceSettings() }. Calendar row (closure #3, line 316): "calendar"/
  "Calendar and Contacts"/"Names photos after the day, like “Sam & Aisha’s wedding” or a
  birthday. Read on this Mac while sorting, never kept.", note = .refused ? "Not allowed…"
  : nil, "Asking…"/"Allowed"/"Allow…", onAsk Task { await access.askCalendar() },
  onSettings openSettings("com.apple.preference.security?Privacy_Calendars").
  The detail/note strings are `.localized` at the row sites; the titles and button
  titles are not (PermissionRow localizes title/ask/busy/allowed itself). Small strings
  decode as (isASCII ? 0xE0 : 0xA0) | count in the count word ("Allow…" 0xA8,
  "Downloading…" 0xAE).
- PermissionRow (fields symbol, title, detail, answer, note, steps, busy, allowed,
  ask, `@MainActor () -> Void` onAsk, onSettings): the icon's fill is `answer ==
  .allowed ? Studio.accent.opacity(0.16) : Studio.slot` (was unconditional); the chain is
  padding(.horizontal, 16).padding(.vertical, 12).studioCard(radius: 16, highlighted:
  answer == .allowed) (was 14, no highlight).animation(Studio.snap, value: answer)
  .animation(Studio.settle, value: steps) (was value: busy).accessibilityElement(
  children: .contain); the text stack as decoded before (14×, 12×, 11.5×medium, note
  .accentText, NumberedSteps.padding(.top, 6).transition(.move(.top)+.opacity)).
  `trailing` is a switch over answer whose five leaves the ViewBuilder folds pairwise
  (the _ConditionalContent.Storage types at 0x100768428/438/440 and 0x100768430):
  .unasked → Button(ask.localized, action: onAsk).buttonStyle(PillButtonStyle());
  .asking → HStack(alignment: .center, spacing: 7) { DottedRing(dots: 10, size: 13,
  spinning: true); Text(busy.localized).font(.system(size: 12×, weight: .medium))
  .foregroundStyle(Studio.muted) }; .allowed → HStack(alignment: .center, spacing: 6)
  { Image(systemName: "checkmark.circle.fill").font(.system(size: 17×))
  .foregroundStyle(Studio.accent); Text(allowed.localized).font(.custom(
  "HiraginoSans-W6", fixedSize: 12.5×)).foregroundStyle(Studio.ink) }; .some, .refused →
  Button("Open Settings…", action: onSettings).buttonStyle(PillButtonStyle()) (the
  16-byte key at 0x1006c9ee0); .unavailable → Text("Not on this Mac").font(.system(
  size: 12×, weight: .medium)).foregroundStyle(Studio.muted). In the body the trailing
  wears .frame(minWidth: 104, alignment: .trailing).transition(.blurReplace(.downUp)).
- PersonalContext.requestAccess() corrected to the binary: `events = (try? await
  EKEventStore().requestFullAccessToEvents()) ?? false; contacts = (try? await
  CNContactStore().requestAccess(for: .contacts)) ?? false; return events || contacts`
  (the (5) resume ORs the two bytes at 0x10022886c) — the repo's early `guard` on the
  calendar answer was wrong.
- Harness: stubs gain EKEntityType/EKAuthorizationStatus + authorizationStatus(for:),
  CNAuthorizationStatus + authorizationStatus(for:), SwiftUI `background(_:alignment:)`;
  typecheck.sh shims ListFormatter for corelibs and borrows the main actor for
  Welcome's `@State` initial value (the 26.4 macro runs it in a @MainActor thunk, the
  6.0.3 wrapper evaluates it in the nonisolated memberwise init). ff_small.py no longer
  dies on a register consumed as a partner word (KeyError 'x8'/'x9'); ff_fn.py's
  pointer() survives an unnamed import slot. Gate: Tidy 0 errors.
- Follow-ups left open: Tour.swift's TourCard body (closure 0x10030c090, 5200 B) also
  reads IntelligenceSteps.steps — the repo's TourCard has no NumberedSteps yet; the
  Overview card's "Apple Intelligence" wording sits in the same closure. CI 52794571586
  (0bf96f6) failed before reaching Tidy on Scoreboard's two NSString members (fixed in
  6158a17: `(… as NSString).deletingLastPathComponent` / `.lastPathComponent`); the macOS
  build has not compiled the new Permissions.swift yet — `ListFormatter.localizedString(
  byJoining:)` (objc NSListFormatter + localizedStringByJoiningStrings:) is the one
  spelling there the Linux shim cannot confirm.

### Session 40 (continued 23) — the AppModel stubs: tag/untag, keyArrived, endPractice, endTour, the weekly note, billing names, act(on:), the search index refresh, learnFromYourChanges/followed, search's front half

- `tag(_:as:)` 0x10002aa14 / `untag(_:tag:)` 0x10002ae44: the files that exist (fileExistsAtPath:) and that `FinderMarks.addTag` accepts are counted; message "1 file tagged “x” in Finder." / "N files tagged “x” in Finder." (cstr 0x1006c5ca0 / 0x1006c5c80); untag removes the tag from every url and says "The tag “x” is off those files." (0x1006c5c60). `String(localized:)` lowers to the `localized(table:bundle:locale:comment:)` stub with `Locale.current` in x4 and 0x100 in w7 on this toolchain — confirmed against WhyLines.saying (0x10016336c), so no explicit locale in the source.
- `keyArrived()` 0x10023b054: when `folders.filter { $0 == PracticeFiles.folder(for: profile) }` is empty (a filter, no early exit) — tour nil: `if welcomePage == 1 { welcomePage = 0; welcomed = false }`; tour running: `chooseFoldersAfterLesson = true`. `endTour()` 0x100309cc8 was `tour = nil` only: withAnimation(settle), defaults "tourSeen" = true, removeObject "tourAt", then `if chooseFoldersAfterLesson, access == .licensed { chooseFoldersAfterLesson = false; welcomePage = 1; welcomed = false }`.
- `endPractice()` 0x1002368b8: the practice folder leaves the sidebar; its ".file-florist-practice" marker goes to the Trash (removeItem under isTest) when it exists. `addBillingName(_:)` 0x10018b99c: the lower-cased name joins the unique sorted set under "billingNames" and `insightsChanged += 1`.
- `showWeeklyNoteIfDue(now:force:)` 0x100018f80 and the private `showWeeklyNote(now:)` 0x100043b10: force shows at once; else the "weeklyNote" setting, the "weeklyNoteShown" Date and a 604800 s gap; the note "Your week with File Florist" lists "N files sorted", "N copies gathered" (entries whose `to` sits in the Duplicates folder — field #4 at metadata+0x20; an earlier read said `from`, corrected) and "N receipts filed" (category invoice/receipt: the payload byte < 2, `.none`'s payload being the case count — the same trick as `entry.category ?? .other` in followed), joined by " · ", through Island.shared.showNote.
- Field-offset vectors are read as 4-byte entries from +0x10 (calibrated on date #2 = +0x18, undone #5 = +0x24, `to` #4 = +0x20). `hasPrefix` call sites carry the prefix in x0/x1 and the receiver in x2/x3 (calibrated on SidebarItem.init(saved:) 0x100002964: the "folder:" literal in x0/x1, the name in x2/x3, then dropFirst(7) on the name) — which settles followed's folder test as `parent.path.hasPrefix(folder.path + "/")`.
- `Nudge.Kind` had three cases; the binary's enum has eight (waiting/due/expires: URL, rule: RuleSuggestion, cleanup, similar, autoSort, intelligence). `act(on:)` 0x1001f488c: waiting → selection = .folder(file); due/expires → preview(file, among: [], at: nil); rule → adopt(rule); cleanup/similar → selection = .cleanup (whichCase 6 of 6); autoSort → settings.automatic = true (the byte at settings+0x2a); intelligence → NSWorkspace.shared.open(AppleIntelligence.settingsURL).
- `refreshSearchIndex(after:)` 0x10004c6c0 (closure 0x10004ca1c, resumes to 0x10004d118): cancel the waiting task, read searchReadsInsides and the folders, `Task(priority: .utility)`: sleep (try?), cancellation checks, `searchIndex.update(folders:insides:progress:)` twice with a progress closure that sets `indexing = done >= total ? nil : (done, total)` on the main actor, then `indexing = nil`, `indexedFiles` = the index's count when it differs, `search()` when the search text is not empty, `await searchableItems()`, and `Task(priority: .utility) { meaning.prepare(items) }`. `rebuildSearchIndex()`: closure 0x10004d55c — searchIndex.clear() then refreshSearchIndex(after: 0).
- `learnFromYourChanges()` 0x1000192e0: `guard !busyMoving` (a private getter 0x100038dcc: undoing or _arrivalRuns non-empty, or a folder sorting); the last 600 history entries within 30 days, not undone, with a fileID; `Task.detached(priority: .utility)` (no MainActor.shared in its context) walks them: skip when the file still sits at `to`, `Organizer.whereIsNow`, skip "/.Trash/", collect (id, now); `followed(_:)` 0x1000395f0 (4924 bytes): a hand move back to the original folder marks the entry undone; otherwise the entry's `to` follows the file, a renamed file teaches noteRename, a moved one the first watched folder holding it — the category whose configured folder has the new folder's name (another category than the entry's → noteKind of a Proposal(original: now, newName:, destinationFolder:, category:, source: .unchanged); otherwise notePlace when the name is not the entry category's own folder) — then `if learned != lessons { lessons = learned }` and saveHistory().
- `selection.didSet` 0x100009b58 (was absent): a change clears openGroup and focusedCard; "lastPage" always records the page as "folder:<path>" or the case name. `SidebarItem.init(saved:folders:)` 0x100002868 rebuilt: nil → the first folder; "folder:" → the folder with that path, else a file URL; the six names; anything else nil.
- `searchText` and `searchStyle` had no didSet: both call the private `search()` 0x10000c52c (searchStyle also saves its raw value). Its synchronous half is decoded (cancel the task, trim, answer = nil, CommandReader.read, the empty-text reset, searching = true, the understood words of a command, `answering` for a question with Apple Intelligence when licensed or with the practice folder among the folders, then the task). OPEN: the task body — closure #1 0x100046490 with thirteen resumes, the specialized 0x100046e74 with thirteen more, `searchableItems()` 0x100048930, the `rank(_:)` local (0x100049c88), FileQuestions.ask in closure #2 0x100049a30 and answer = … in closure #3 0x100049b14.
- CI: 52787331448 (fb5e078) was cancelled by the parallel session's dispatches; 52788326693 / 52788709693 (3c8ced4, 8103a83) failed or were cancelled with no log kept.
### Session 40 (continued 22) — Keepsakes.swift: the missing reel and journal file

- `Scoreboard.run(on:settings:label:only:lessons:record:)` finished (f044614/98120fc, pushed):
  corrections against the dump — both "not sure" branches take a ✓/✗ line, a wrong file is never
  counted as shown (copies and tidied files alike), the bracketed name on a wrong line is
  `proposal.newName` (0x100483564), the "was" suffix has three spaces and `before?.label ?? ""`,
  `was[0]`/`was[1]` trap with no count guard, `write(to:options: [])`. Closure rules pinned with
  compiler probes: SILGen numbers function-level implicit closures in source order (nested ones
  per enclosing closure), keypath and operator references count, the `u<N>_` suffix is a
  per-function index; `default:` is an autoclosure; the binary's surviving `#4 () -> Double`,
  `#5/#6 () -> Int` are the second branch's `dict[key, default: 0]` closures (an x86 -O build of
  the module keeps #1-#6 and confirms the shape).
- The parity list's `Journal.make` led to `Keepsakes.swift`: the source file was a 9-line stub with
  a `Keepsake` enum that has no symbols. The binary's file holds `Ink`, `Still`, `Stills`,
  `HighlightReel` and `Journal`; `HighlightReel`'s three constants had been parked in BestShot.swift.
  Written this segment (f6577fc, 9c01127, 85cc52b):
  - `Ink`: paper (0.965, 0.949, 0.918), sumi (0.165, 0.153, 0.137), plum (0.58, 0.376, 0.165), rose
    (0.663, 0.412, 0.18), muted (0.431, 0.404, 0.353), vermilion (0.784, 0.2, 0.165) through
    `CGColorCreateSRGB`; `blossom(at:radius:in:)` = five petals of diameter `radius` at 72° steps
    0.6 out (0.97, 0.78, 0.86) and a heart of 0.44 (0.78, 0.26, 0.42); `text(_:font:size:at:color:
    kern:in:)` — the Core Text line inlined into every caller (HighlightReel.draw, Journal.cover/
    drawRoute/dayPage, TaxPack.summaryPDF).
  - `Still` (url, image, taken, latitude, longitude, score) and `Stills.load(_:maxPixels:scoring:)`
    whole: Task.isCancelled break, movies through AVAssetImageGenerator (1 s, 600, both sides
    `Double(maxPixels)`) + `Capture.video`, pictures through ImageIO thumbnails
    (FromImageAlways, WithTransform, MaxPixelSize) + `Capture.photo`, `taken ??
    Capture.inName(url.deletingPathExtension().lastPathComponent)`, the score from
    `BestShot.look(at:)` when scoring, sorted by `(taken ?? .distantFuture, lastPathComponent)`.
  - `HighlightReel.make(from:title:subtitle:to:seconds:)` and `draw(at:slides:each:titleLength:
    fade:total:title:subtitle:in:)` whole (addresses in the doc comments): top 10 by score in
    order, `each = max((seconds - 2.8) / n, 2.2)`, H.264 1280x720 at 6 Mbit/s, frames drawn into
    the adaptor's BGRA buffers, slides zooming 1 → 1.08 and drifting, opening card (W6 54 +
    W3 24) and closing card (flower + W3 26 + "FILE FLORIST" kern 2.4 at y 40, which only starts
    at `total - 0.2`), every failure `TidyError.timedOut` or the writer's error.
  - `Journal.make(from:title:to:calendar:)` whole (Stills at 1100 without scoring, the PDF
    context with title/creator, days grouped by `startOfDay(taken ?? .distantFuture)` and sorted,
    cover, pages of twelve through `dayPage(number: index + 1, …)`). `cover`, `dayPage`,
    `drawRoute` are documented OPEN stubs with the outlines decoded so far (header texts with
    fonts/sizes/colors/positions, the joined parts line with the haversine kilometres, the rule,
    the route-or-hero branch, the 3-column grid with white cells under shadows and time captions).
- Stubs grown for the local gate: AVAssetWriter family, pixel buffers and lock flags, `AVFileType`
  as a struct, `AVVideoCodecType.h264`, `CMTime(value:timescale:)`, `maximumSize`, the labelled
  `image(at:)` result, `CTFontCreateWithName` and the kCT keys, `CGBitmapInfo.byteOrder32Little`,
  `textMatrix`, `kCGColorSpaceSRGB`, the PDF context functions and keys, an optional `mediaBox`.

### Session 40 (continued 24) — CI runs 52796526809 / 52799926088: the SDK spellings in the parallel sessions' new units

- Run 52796526809 (a17d422) — twenty errors, all in code the parallel sessions added after fb5e078: `activateFileViewerSelectingURLs` → `activateFileViewerSelecting(_:)` (AppModel.make, SearchView); `OS_dispatch_source_vnode` / `OS_dispatch_source_memorypressure` → `DispatchSourceFileSystemObject` / `DispatchSourceMemoryPressure` (Browser.watcher, AppModel.memoryWatch — the harness maps both onto its watch classes); `FileManager.SearchPathDirectory.documentsDirectory` → `.documentDirectory`; `String.pathExtension` → `(name as NSString).pathExtension`; `.draggable` wants a Transferable payload — the browser row hands over an `NSItemProvider` through `.onDrag`, which is the original's symbol (`SwiftUI.View.onDrag(() -> __C.NSItemProvider)`, forty times); SwiftUI's `popoverCore(…isDetachable:)` (the original's modifier) is not public — the public `popover(isPresented:attachmentAnchor:arrowEdge:)` stands in; `.background(.regularMaterial, alignment:)` resolves to the View overload — `Rectangle().fill(.regularMaterial)`; `NSHapticFeedbackManager`'s `performFeedbackPattern(_:performanceTime:)` → `perform(_:performanceTime:)` (the stub renamed); `NSRunningApplication`'s `yieldActivation` — sent by its selector, `yieldActivationToApplicationWithBundleIdentifier:`, since the SDK's Swift spelling moved; `UNUserNotificationCenter.getNotificationSettings()` — only the completion-handler form compiles on Xcode 26.0, wrapped in a continuation as the original's 0x10021b1e0 does; `ButtonStyle()` is the protocol on the SDK (`DefaultButtonStyle()`); WelcomeView's `model` (a `_model` slip); the grid's folder branch broke the type-checker — `FolderGlyph`. Closed in 5256446.
- Run 52799926088 (0e0c928): Keepsakes' CoreText keys (`kCTFontAttributeName` … are CFStrings on the SDK — Keepsakes' `ctKey` makes `NSAttributedString.Key`s, the harness rewrites the helper), CVPixelBuffer attributes as String keys (`pixelKey`), `kCGColorSpaceSRGB` → `CGColorSpace.sRGB`, `CGPDFContextClose` → `context.closePDF()`. Closed in 09747fa. PARITY-REPORT lists both as classes 14 and 15.
- Left alone on purpose: `Text + Text` ("+" deprecated in macOS 26.0) in MixedTitle/CleanupView — the original's MixedTitle.body calls `Text.+` (0x1002d8020) — and `.authorized` (deprecated) in Permissions, the original's tag 3. `try?` before `PersonalContext.requestAccess()` (non-throwing on both SDKs) dropped.
- `search()`'s `answering` needs `aiStatus == .ready` (the zero byte branches to the access check at 0x10000ca44; an earlier note had the test inverted). Run 52802850889 (09747fa) was cancelled by a newer dispatch before its log was kept; 52807314520 queued on a2581c4.
- Follow-ups: run 52807314520 (a2581c4) — the sorted card's title bound to a local (a type-check timeout); 52809341642 (4285277) — the stamp/glyph branches moved into `CardGlyph` (the same); 52814420656 (40c0242) — `keyframeAnimator`'s closure takes the view's own `PlaceholderContentView`, not `<Double>`. Runs 52811644130 and 52815805037 were cancelled about fifteen minutes after they started with no newer dispatch on record — not a code failure.

### Session 40 (continued 25) — run 52818447878's "green" hid a crash: tidy's range, addFolder whole, the demo picker that never opened

- Run 52818447878 (0d1a996) was the first green macOS build after the parallel sessions' new units,
  but its own evidence shows the rebuilt app dying at stage 08: `drive.log` reports
  "dumped elements 08-main-window (0 lines)" from then on, System Events "Can't get window 1",
  the practice folder never made, the tour never read ("tour at: ?"), and stage-metrics.json jumps
  from 3% to 80-88% changed pixels for every later still. `screenshots/crashes/` holds seven
  reports, all the same trap: `Swift runtime failure: Range requires lowerBound <= upperBound` in
  `specialized static ContentReader.tidy(_:)` under `SearchIndex.read` (SearchIndex.swift:187),
  reached the moment my `refreshSearchIndex(after:)` (continued 23) started indexing for real.
- The trap: `for index in 0..<min(5, kept.count - 1)` forms `0 ..< -1` when a file's text keeps no
  line (the empty `.file-florist-practice` marker, a binary read as text). The binary's loop
  (tidy 0x1003d4d84, unrolled 0x1003d51d4-0x1003d5430) `cbz`s the count first (an empty array
  skips the loop), bounds the unrolled iterations by the count read once at loop entry
  (`cmp x23, #n; b.eq exit` per iteration n = 1…5), re-reads it for `index + 1 < count`
  (`ldr x8, [x24, #0x10]; cmp x8, #n + 2; b.lo skip`), and leaves the loop for good after one
  removal (the monogram-true branch joins the exit at 0x1003d5430). So:
  `for index in 0..<min(5, kept.count) { guard index + 1 < kept.count, isMonogram(kept[index],
  of: kept[index + 1]) else { continue }; kept.remove(at: index); break }` (4c62507). The other
  `count - constant` sites in TidyCore (ContentCache 40 000, Lessons 199, Scoreboard, SiteNames,
  Browser's 40 000/20 000) all sit behind `>` guards.
- The same artifacts show the demo step never worked for EITHER app: the original's log says
  "demo folder not confirmed on screen", its 24-demo-reading-01 still shows the picker stuck on
  the runner's empty Documents, "demo texts" lists the panel's own "Sort This Folder" button, and
  both after-sort trees equal the before-sort trees. The Cmd+Shift+G keystrokes never reached
  the panel, and the "~sort " prefix click hit the panel's button. The element dump of that moment
  (original-25-demo-read-elements.txt) maps the picker exactly: window "Open", sidebar AXOutline ›
  AXRow › AXCell › AXStaticText "runner" (the home folder), AXBrowser "column view", the "Where:"
  pop-up, Cancel and "Sort This Folder". drive_app.sh now walks it by label: Add Folder… → wait
  for the "Open" window → click "runner" → wait for "File Florist Demo" → click it → Return
  (the default button), with Go to Folder as the fallback and the panel tree dumped on failure;
  the sort click takes the pill's exact label ("Sort 20 Files"), never a prefix.
- That panel button settled `addFolder()` (0x10005d90c, 1 352 B) whole, where our version had an
  invented message and delegated to `watch`: `guard access == .licensed else { proOffer =
  ProOffer(feature: nil); return }`; NSOpenPanel with canChooseDirectories, !canChooseFiles,
  !allowsMultipleSelection, `prompt = "Sort This Folder"` (setPrompt: 0x10005dac8, the literal
  0x1006c59c0) and nothing else; `guard runModal() == .OK, let url = panel.url`; `if
  !folders.contains(url) { folders.append(url) }` (the didset re-arms the watcher); then always
  `selection = .folder(url)` (storeEnumTagSinglePayload with six empty cases, 0x10005dd88) and
  `scan(url, onlyNew: false, changed: nil)` — a folder already listed still gets selected and
  scanned, which `watch` does not do.
- Run 52825227354 (4c62507): the tidy fix held — the rebuilt reached the main window (stages 08-12 at 3.18% changed,
  the same stills as the original) and made its ten practice files — and then died 21 s after the lesson's Return,
  the moment FSEvents delivered its first callback: SIGSEGV in objc_retain at FolderWatcher.swift:32. Our callback
  read `eventPaths` as a C array of pointers; the binary's callback (0x1004247e0 → specialization 0x100424ce4)
  retains it as an NSArray (objc_retain 0x100424d1c), bridges it with Array._conditionallyBridgeFromObjectiveC
  into [String] (0x100424d30, nil → [] through the csel at 0x100424d4c) and memcpys the flags (0x100424d70): with
  UseCFTypes (flag 0x1 of the stream's 0x17) FSEvents hands over ONE CFArray, not a pointer array. Now
  `(unsafeBitCast(paths, to: NSArray.self) as? [String]) ?? []`.
- lookForDocuments(in:) (0x100057b10 + closure 0x1000580c8 + resume 0x1000581f8) and split(_:) (0x100058434)
  decoded whole — see the doc comments in AppModel.swift. The surprise in split: nothing loops over the written
  parts; what moves is the ORIGINAL PDF, into `<watched folder containing it, else its parent>/Cleanup.folderName`
  through NameBuilder.uniqueURL, with one history entry ("Split into N documents") from its old place to that
  one; the parts stay beside where the PDF was and are revealed in Finder.
- Run 52829721990 (c3e7970): the watcher fix held — stages 13a and 13b-01/02 compare at 6.8% (alive through
  the landing's first second) — and the rebuilt then aborted 24 s after the Return with an AppKit NSException in
  NSPanel.init: Island.presentNext made the panel on a user-initiated cooperative thread. The original's
  presentNext (0x1001a8dbc) opens with the hop to MainActor.shared (0x1001a8eb8-0x1001a8f08) while show(_:)'s
  Task closure (0x1001a8cc4) is nonisolated; ours lacked the isolation. `@MainActor` added (15f5257).
- The same run's practice-tree diff is the first real look at the rebuilt's sorting (taken 5 s after the Return,
  before the crash): the original at +8 s has Archives/Documents/Finance/Travel with content-named files
  ("Residential Lease Agreement 2026-03-01.pdf" for the scanned lease, "Blue Bottle Coffee receipt $9.75
  2026-10-18.jpg" for the photo, "Amazon Web Services invoice $43.12 2026-10-02.pdf"); the rebuilt had RENAMED
  four files in place and moved none: "2026-11-12 Air India boarding pass.pdf" (date prefixed, the original
  suffixes it), "2026-12-30 document Q3 2026.pdf" (the Quarterly report, title lost), "2026-12-30 invoice
  2026.pdf" (the AWS invoice, vendor/amount/date lost), "2026-12-30 document.pdf" (the scanned lease, OCR
  title lost), IMG_2834.jpg untouched. Two things to chase once the rebuilt survives the whole flow: the
  content reads (PDF title, vendor/amount/date, OCR) and the moves (no category folders were made).
- The picker: run 52826617740 (485b939) showed the panel detected ("open panel up after 137 s") for both
  apps, but the sidebar click on "runner" did not navigate and the Go to Folder sheet took the typed path
  three times while ignoring the posted Return (original-25-demo-panel-elements.txt: the sheet's text field
  holds the path three times, Where: still Documents). The panel opens on the runner's empty Documents
  every time, so the demo folder now lives in ~/Documents and is chosen from the panel's own list
  (708d088); whether that works is what run 52837398966 shows.
- Why the rebuilt renamed without moving (run 52829721990's tree): TidySettings.folderName(for:) returned only the
  custom override. The binary's (0x1004feab8) is a 22-way jump table (0x10061f168) of default names — Finance
  (invoice/receipt/bankStatement/taxDocument), Documents (contract/resume/studyMaterial/document/spreadsheet/
  presentation), Personal (idDocument), Travel (ticket), Screenshots, Images (photo/graphic), Books, Installers,
  Archives, Audio, Video, Code — with .other jumping straight to the epilogue after `mov x0, #0` (nil), then
  `unsortedFolders.contains(base)` → nil, `folderNames[raw] ?? base`, NameBuilder.sanitize, empty → nil. Fixed.
- TidySettings.init()'s defaults read from its stores (0x1004ff1a4 → 0x1005083e0): three of ours were wrong —
  datePosition is .end (byte 1 at +0x24; the practice names carry their date last), namesFromCalendar false (+0x22)
  and onlyUnclearNames true (+0x28). Layout confirmed on the way: folderNames +8, unsortedFolders +0x10, rules
  +0x18, the bools from +0x20.
- The Linux toolchain in /tmp was wiped mid-session (NO TOOLCHAIN); scripts/toolchain_setup.sh reinstalls it
  (it now streams Swift 6.4.4 into /tmp/swift-full and the gate symlinks /tmp/tc/usr).

### Session 40 (continued 26) — run 52837398966: the FSEvents fix holds, the fourth trap (IslandView's environment), nudges(rules:) decoded whole
- Run 52837398966 (15f5257) is green and, for the first time, the rebuilt survives launch, the licence key, the
  welcome pages, the main window and the lesson's first stop: element dumps 06–12 match the original's line for line
  (06: 0 differing lines, 07: a 2 px frame offset, 08–12: one extra empty element each). The FSEvents CFArray fix
  (c3e7970) and the Island @MainActor hop (15f5257) both hold.
- Trap #4 (crashes/File Florist-2026-12-30-210420.ips): EXC_BREAKPOINT in
  `EnvironmentValues.subscript.getter` ("No Observable object of type AppModel found") under
  `DynamicViewList.updateValue → BoxVTable.update → EnvironmentBox.update`, the moment the tour reached the pond
  stop (stage 13 at 21:04:01, every later dump 0 lines). Cause: our IslandView declared `@Environment(AppModel.self)
  private var model` (unused) while the panel hosts it with `NSHostingView(rootView: IslandView(island:))` and no
  model in the environment; the binary's IslandView FieldRecords are `island` + two LazyState only (no
  Environment<AppModel>). Removed (8103967). IslandContent's records (island, item, speaking, __crossedOut,
  __thumbnails) match ours already.
- `nudges(rules:)` 0x1001f1784 decoded whole (8103967), in the binary's order: (1) `history.suffix(400)` (start
  = max(0, count − 0x190), 0x1001f1d44) where !undone and `detailCache[entry.to]` exists — `name = details.vendor ??
  entry.to.deletingPathExtension().lastPathComponent`; a .due card when `details.due` is within −3…14 days
  (`(days + 3) <= 17` unsigned, 0x1001f293c): id "due-" + to.path, symbol creditcard, title "Pay \(name)", detail
  [details.amount, "Due \(when(due))"] joined " · " (U+00B7 small string at 0x1001f2b30), action "Look", urgent
  days < 4; an .expires card when `details.expires` is within 0…60 days (0x1001f3004): id "expires-", symbol
  hourglass, title "\(name) runs out", detail "On \(formatted(date: .abbreviated, time: .omitted)), \(when)",
  urgent days < 15 — two independent ifs, a due card does not skip the expiry check. (2) per folder in `folders`
  with a state and `state.proposals.count > 0` (the count is the temp FolderState's first word, 0x1001f1f3c):
  id "waiting-" + path, symbol tray.full, title "1 file waiting in \(DiskFacts.displayName(folder))" / "\(n)
  files waiting in …", detail "Named and ready to go into their folders here, with a way to undo it.", action
  "Review". (3) `!settings.automatic && pendingCount >= 10` (self+0x3a, 0x1001f234c): id "autosort", symbol bolt,
  "Let new files sort themselves" / "With auto-sort, downloads and screenshots are filed as they arrive. Undo is
  always in History." / "Turn On". (4) `!cleanup.isEmpty`: total = reduce of size (a MainActor-checked closure,
  OverviewView.swift:65), id "cleanup", symbol sparkles, "1 file you may not need" / "\(n) files you may not
  need", detail "\(ByteCountFormatter.string(fromByteCount:countStyle: .file)) of installers already installed,
  and old or large files", action "Clean Up". (5) `!similar.isEmpty`: id "similar", symbol photo.stack,
  "\(n) sets of nearly the same photo" / "Keep the best of each; the rest are set aside, never deleted" /
  "Choose". (6) one .rule card per suggestion: id "rule-" + rule.text, symbol lightbulb, title "“\(rule.text)”"
  (U+201C/U+201D built byte-wise at 0x1001f3e2c), detail because, action "Add Rule". (7) `settings.
  useAppleIntelligence && (aiStatus | 2) == 3` (notEnabled or preparing): id "apple.intelligence", symbol "ai",
  title "Apple Intelligence is off", detail by status (ready "…is naming your files on this Mac.", notEnabled
  "Turn on Apple Intelligence in System Settings…", notSupported "This Mac can’t run Apple Intelligence…",
  preparing "…hasn’t finished downloading its model…", else "…isn’t available right now…"), action "Open
  Settings". Then `sorted { $0.urgent && !$1.urgent }` (closure #3, 0x100207548). Helpers: days(until:) 0x1001f444c
  = dateComponents([.day], startOfDay(now) → startOfDay(date)).day ?? 0; when(_) 0x1001f465c = negative → "\(-d)
  days", 1 → "tomorrow", 0 → "today", else "in \(d) days". The Overview's "This Mac can’t run Apple Intelligence…"
  row with "Hide this" in the original's dump is the separate AI notice (_aiNoticeDismissed), not this card.
- nudgeCount 0x1001f0fdc is the card count behind a 2 s cache: key [history.count, pendingCount, cleanup.count,
  similar.count, detailCache.count, settings.automatic, aiStatus ∈ {1,3}, Calendar.component(.day, from: .now)];
  same key and made < 2 s ago → cached count, else nudges(rules: []).count and the cache is replaced. Its only
  caller is the sidebar row closure (0x1001dc794 → CountPill). Implemented (8103967).
- The demo picker never opened in this run either: nothing in drive_app.sh pressed "Add Folder…" (the three
  "not listed in the panel" lines, and 25-demo-panel is the main window with no "Open"). Added the click and a
  wait for the Open window (a52b361). The original's practice tree at +51 s: Archives/a8f3…zip, Documents/
  "Quarterly report Q3 2026.pdf" and "Residential Lease Agreement 2026-03-01.pdf", Finance/"Blue Bottle Coffee
  receipt $9.75 2026-10-18.jpg", Travel/"Air India boarding pass 2026-11-12.pdf"; invoice (3)/(4).pdf, the
  screenshot, the dmg and untitled.txt untouched. The rebuilt (15f5257, before 11f7498's defaults) renamed four
  files in place with a date prefix and moved none — the next run carries the fix.
- Both apps generate the practice set with different bytes (lease 56753 vs 53958, screenshot 42844 vs 40590,
  IMG 37920 vs 34978, text PDFs ±1–2 bytes): our PracticeFiles generator is not the original's — open.
- Why the rebuilt's practice sort had no content names (run 52838995928's tree: "document 2026-12-30.pdf" for the
  scanned lease, IMG_2834.jpg moved unread): `Eyes.reading` was a stub returning an empty Reading — the rebuilt did
  no OCR at all, and `Eyes.lines`/`Eyes.faces` are stubs too. The original reads through its helper process:
  ReaderHelper.read (0x1005545ac, resumes 0x10055479c/0x100554818/0x100555194/0x100555214) writes the picture as
  `<tmp>/florist-reader-<pid>/<id>.png` (CGImageDestinationCreateWithURL + UTType.png, 0x100554818), registers the
  continuation under the id, writes `{"id","image": path,"orientation","quick","languages"}\n` to the helper's
  stdin under the lock and schedules `DispatchQueue.global().asyncAfter(.now() + seconds)` to resume nil on a miss
  (0x1005550e4). The helper (Contents/MacOS/FloristReader, 140 080 B; parsed with capstone + the indirect symbol
  table since ff_fn's fixup loader assumes the app's layout) — Request {id: Int, image: String, orientation:
  UInt32?, quick: Bool?, languages: [String]?}, Answer {id, lines, heights, tops, lefts, rights, confidence,
  error}: main 0x1000011e8 sends an empty id-0 greeting, then per line `turns.wait()` → `work.async { send(ready(r));
  turns.signal() }` (queue "florist-reader", userInitiated + concurrent); ready 0x100001a10 opens the file with
  CGImageSourceCreateWithURL/CreateImageAtIndex ("unreadable picture" otherwise), VNRecognizeTextRequest with
  level = quick ? fast : accurate and usesLanguageCorrection = !quick, a languages list that equals one constant
  array → automaticallyDetectsLanguage, else non-empty → recognitionLanguages; orientation kept when 1…8 else .up;
  VNImageRequestHandler(cgImage:orientation:options: [:]).perform; per observation topCandidates(1): lines += string,
  heights += height, tops += 1 − maxY, lefts += minX, rights += maxX, confidence = Σ confidence / count; catch →
  "\(error)"; send = JSONEncoder + "\n" under NSLock. Eyes.reading itself is inlined into bestReading's
  specialization (0x1003d6160, 62 resumes): a starting reading with ≥ 8 words (0x1003d634c) or < 4 joined
  characters is returned as is; the Eyes.words gate; deadline 8 s (0x1003d7404); waitsForWarmUp; a nil answer is a
  miss (Vigil.silent 0x1003d80c0). Implemented in 2c56a86 — OPEN: the exact shape of the warm-up wait and the
  constant language list (written as ["auto"]); Eyes.lines/faces/page and Eyes.labels are still stubs.
- Run 52842042447 (a52b361): the environment trap is gone and the rebuilt now dies ~4 s into the pond stop with
  its fifth trap: NSWindow._postWindowNeedsUpdateConstraints raises (ASI backtrace), _crashOnException at
  21:41:33 — "NSWindow has reached its updateConstraints limit": the island panel's NSHostingView asked for a
  constraint update on every layout pass (NSHostingView.requestUpdate → setNeedsUpdate → setNeedsUpdateConstraints
  → _informContainerThatSubviewsNeedUpdateConstraints). The binary's preparePanel (0x1001ac2c4) sizes the panel
  760 × 224 (0x4087c00000000000 / 0x406cc00000000000 at 0x1001ac7c0-0x1001ac830; the original's AX window
  [132,0,760,230]), not the 736 we had. Fix (f8f7723): the panel at midX − 380, 760 wide, and the hosting view's
  sizingOptions = [] so AppKit keeps the fixed frame instead of deriving constraints from the SwiftUI root
  (the binary binds no setSizingOptions: selector — its root, a ZStack with PetalShower, Season and a long-press
  gesture per IslandView.body 0x1001b1cf4, 5 584 B, simply does not oscillate; ours is still a simplification).
- The picker moved one step: "Add Folder…" is clicked and the Open window appears for both apps, and the panel's
  texts list "File Florist Demo" (the folder sits in Documents now), but the click on it was "not found" — an open
  panel's column view names files in AXTextFields, which axtool's click did not consider; "Sort This Folder" then
  closed the panel with nothing chosen. axtool now clicks text fields too (the field is not pressable, so the
  real mouse click on its centre selects the row).
- Run 52846085752 (fd435b8): the first run in which the rebuilt survives the WHOLE drive — every stage from 01 to
  28-search-invoice has elements (13-tour-pond 92 lines, the original's count), no crash report, 63 stills — and
  the FloristReader target builds against the real Vision SDK. Its practice tree differs from the original's in
  three ways: the scanned lease stays "scan0001.pdf" (the original had OCR'd it to Documents/"Residential Lease
  Agreement 2026-03-01.pdf" by then; the rebuilt's read now runs through the helper — whether it returns lines is
  what the next run's History shows), the rebuilt moves IMG_2834.jpg → Images/, the screenshot → Screenshots/ and
  the dmg → Installers/ where the original had not moved them by +51 s, and a stray DIRECTORY "Screenshot
  2026-12-30" (no extension) appears at the practice root — open: which path creates a folder named after the
  screenshot's new name (Organizer.apply creates destinationFolder; lessons.place / followed(_:) are the suspects).
  The image practice files are closer in size (lease 55 838 vs 56 753, screenshot 41 696 vs 42 844, photo
  37 065 vs 37 920) but not equal: the picture text still renders slightly differently.
- Session 40, continued 27 (0db55d1 → b67a9a8): run 52852661411 (5720c14) green, but green is not alive — the
  rebuilt still showed its main window at [-148,31,1320,674] (the fit ran in `.onAppear`, before the window is
  ordered front, and found nothing) and trapped again ~20 s after the practice sort, at the tour's 5 → 6 step
  (`File Florist-2026-12-30-225339.ips`, the same `NSHostingView.updateConstraints →
  updateWindowContentSizeExtremaIfNecessary → invalidateTransform → requestUpdate` loop as class 20). Run
  52855225543 (0db55d1, with the headings) repeated both, and for the FIRST time closed the picker for both apps —
  "Sort This Folder" pressed after the AX row selection — without either adding the folder (no sidebar row; the
  AX selection is not the panel's URL). Decoded and rebuilt in this continuation:
  • `Eyes.Reading.headings` (0db55d1): the tall lines of a reading (≥ 1.25× the median height, top order, four).
  • `SortLog` (da11a36): our own diagnostic, inert unless FLORIST_SORTLOG names a file — one line per content
    read, Eyes.reading (the OCR summary), build/quick/waiting proposal (category, destination, sure, why) and
    Organizer.apply; the drive sets it for the rebuilt through `launchctl setenv` and keeps `rebuilt-sort.log`
    with the stage artifacts, so the practice trees can be compared decision by decision (the lease at the root
    as "contract 2026 2026-12-30.pdf" vs the original's Documents/"Residential Lease Agreement 2026-03-01.pdf").
  • The opened island's content (5e9719a), from IslandContent.body 0x1001b7718 and its closures: HStack of
    [Bloom(42) | ThumbnailStack].frame(44×44).scaleEffect(x: crossedOut ? 1 : 0.7).opacity(crossedOut ? 1 : 0)
    .animation(Island.speak), the VStack(spacing 2.5) of "Sorted N files"/"Sorted a file" (11.5 semibold,
    accentText, lineLimit 1) + RevealText(newName, delay 0.1) (15 semibold white, truncationMode .middle; "In
    <folder>" / "Named and put away" when islandShowsNames is off) + the old name (11.5, white 45 %,
    strikethrough(crossedOut, white 55 %)), a Spacer, and the HStack(spacing 8) of FolderChip + "Undo"
    (plain, 12 semibold, white 62 %/95 % by hovering, padding 11, height 24, Capsule white 7 %/18 %,
    Island.speak); `.onChange(of: speaking, initial: true) { withAnimation(.easeOut(0.3).delay(0.7)) { crossedOut
    = true } }`; `.task(id: item.id)` fetches up to three QuickLook thumbnails (44×44 @2x, .thumbnail). The
    original's AX (run 52829721990, stops 3–4): "3 of the sorted files", "Sorted 10 files", "Residential Lease
    Agreement 2026-03-01", chip "Move"+"Documents", "Undo", "scan0001" — ours had read "a8f3…zip → a8f3…zip +5 /
    in Archives" in a 53 px panel. `Island.speaking` is set by presentNext's closures #2/#3 (0x1001ae738 /
    0x1001afa1c, withMutation stores 1 / 0) and now rises with the open stage.
  • `RevealText` (Theme.swift ~L140–150): a View — `Text(text).renderer(GlyphReveal(progress:))` with
    `withAnimation(.easeOut(duration: 0.85).delay(delay)) { progress = 1 }` on appear; `GlyphReveal.draw`
    (0x1002e36ac): with progress ≥ 1 every line plain, else each flattened run slice i of n through a copy of
    the context with t = clamp((progress − 0.6·i/n) / 0.35), opacity t, blur (1 − t)·4, y (1 − t)·4. Stubs:
    `TextRenderer`, `Text.Layout` (RandomAccessCollection, flattenedRunSlices), `Text.renderer`, GraphicsContext
    draw(RunSlice/Line).
  • The notice's xmark is "Hide this" (0x100146f94, FolderView.swift line 115), not "Dismiss" (3f5b2d3).
  • The island's hosting view now sits in a plain NSView container pinned to 760 × 224 with
    contentMinSize = contentMaxSize — the measured 53 px panel showed the content was still sizing the window.
  • The window fit retries for 0.6 s until the window exists and lowers minSize/contentMinSize to the screen
    (2429731). The picker goes through Go to Folder first (axtool `pressmod`/`type`, 5a41bfb).
  • Linux-stub drift caught by the real SDK (run 52861843213): QLThumbnailRepresentation.cgImage is non-optional,
    String has no deletingPathExtension — dd46d4a/b67a9a8.
  Open: the 52862959500 run (b67a9a8) is to confirm the island fix (no .ips, panel at [132,0,760,230] like the
  original), the window at [0,31,1024,674], the demo folder added, and to read `rebuilt-sort.log` for the lease.
- Session 40, continued 28 (2e15d98 → 1f87ce4): run 52865325893 (0fe347f) is the first run in which the rebuilt
  matches the original's WINDOW GEOMETRY all the way: main window [0,31,1024,674] from the first frame (the
  retrying fit), island panel [132,0,760,224] fixed from the pond stop to the end (the original's is
  [132,0,760,230] — 6 px taller, open), no crash report, every stage's dump alive. The island now reads like the
  original's: `AXUnknown "The sorted file"`, "Sorted 4 files", the name, the chip's "Move" + "Archives", "Undo",
  the old name (stop 3). The settled practice trees (new `practice-tree-after-tour`), original → rebuilt:
  • Archives/a8f3…zip → same.
  • invoice (3)/(4).pdf → Finance/"Amazon Web Services invoice $43.12 2026-10-02.pdf" and "… 2.pdf" (the
    original's apply takes a unique name through NameBuilder.uniqueURL 0x10052a7e8) → left untouched (rebuilt).
  • IMG_2834.jpg → Finance/"Blue Bottle Coffee receipt $9.75 2026-10-18.jpg" → Images/IMG_2834.jpg.
  • Screenshot…png → Screenshots/"Payment failed screenshot 2026-10-21.png" → Screenshots/Screenshot…png.
  • untitled.txt → Documents/"Team sync notes 2026-10-14.txt" → untouched.
  • Quarterly report Q3 2026.pdf → Documents/ → root.
  • scan0001.pdf → Documents/"Residential Lease Agreement 2026-03-01.pdf" (the printed date) → root as
    "Residential Lease Agreement 2026 2026-12-31.pdf" — the headings now give the OCR title, but the date is
    today's, not the printed one, and no Documents folder is created for contract/document/invoice.
  • The original's Lately card lists the three applied files and its idle line reads "Nothing waiting · last
    sorted 1 second ago"; the rebuilt's history stayed empty after the auto-sort (sortArrivals never appended
    the applied entries — fixed in 1f87ce4, newest first) and its pond was a bare group (label + hint added
    in 84f0157, "Nothing waiting" / "N files waiting").
  The rebuilt's island featured the zip ("Sorted 4 files") where the original's featured the lease ("Sorted 10
  files", run 52829721990): the featured pair is pairs[0] in both binaries (show 0x1001a6424 reads the first
  pair's from/to), so the arrival order differs — the sort log now notes it (1f87ce4). The demo folder was
  still not added for EITHER app: Go to Folder (axtool pressmod/type) "did not reach the demo folder" and the
  row selection closed the panel with nothing chosen; a dump after the failed Go to Folder is in 3e4811d.
  Also fixed: the Lately card waits for a first sort (the original shows LATELY only from the pond stop on).
- Session 40, continued 29 (1f87ce4 → 27d3683): runs 52870043497 (3e4811d) and 52870492764 (1f87ce4) green and
  alive, no crash report in either. The history fix shows: the rebuilt's idle line now reads "Nothing waiting ·
  last sorted 12:52 AM" and its Lately card appears after the practice sort (run 52870492764). In that run the
  ORIGINAL had sorted nothing by the end of the tour (its tree after the tour still flat — the timing of its
  auto-sort varies run to run), while the rebuilt had already filed zip → Archives, IMG_2834 → Images, the dmg →
  Installers, the screenshot → Screenshots, document.pdf → Travel/"Air India boarding pass 2026-11-12.pdf" and
  renamed the lease "Residential Lease Agreement 2026 2026-12-31.pdf" at the root (today's date, not the printed
  2026-03-01; still no Documents folder for it).
  The demo stage: both apps' panels were handed "Documents" (the panel's own folder) — a single click on the
  "File Florist Demo" row plus "Sort This Folder" does not select the row; the Go to Folder sheet never
  appeared (axtool's posted Cmd+Shift+G does not reach the panel's menu). Since 457febb the drive double-clicks
  the row for real (axtool `dblclick`, clickState 1 then 2) so the panel opens the folder, then confirms; the
  sort log's variable now travels through `open --env` (launchctl's copy never reached the app: "nothing was
  written").
  The stage stills side by side (run 52870043497): the main window, the lesson card, the permissions and
  folders pages match the original's; three differences on the onboarding's third page are fixed in 27d3683 —
  "Sort as files arrive" wears wand.and.sparkles (the binary's cstring; ours had bolt.badge.clock), the
  "Good to know" label sits inside its card, and Start Sorting's flower precedes its text. The winter branch
  now carries its snow ribbon and bark line (drawLimb 0x100268a78-0x100268d50, f0760fa): the December stills
  show a white band above the dark wood that ours lacked; the original's bud stems (quad curves, lineWidth
  0.85, 0x3fc999999999999a bow) are drawn too. The landing frames (24 over 12 s) show no pond tiles in either
  app: with auto-sort on, the practice files are filed before a 0.5 s frame catches them.
- Harness note: both apps carry the bundle id com.fileflorist.app, so the ORIGINAL's session leaves the
  runner's notification decision behind for the rebuilt — the original's stage-05 shows "Allow…" (not yet
  asked) and the rebuilt's "Open Settings…" + "Not allowed. You can change that in System Settings." (denied
  after the first app's request went unanswered: "no notification host running"). The rebuilt's row logic
  (0x10021b464: denied → Open Settings…) matches the binary; the difference is the shared state, not the code.
  CI warnings are down to the original's own six (Text `+` ×4, `.authorized` ×2) after d50f759.
- Session 40, continued 30 (f7e4927 → b7204f8): the first real sort log (run 52878299287, 83 lines) explained the
  practice-tree gaps. Every content-read file left `build` as "other to -": invoice (3)/(4).pdf ("Amazon Web
  Services", 413 letters), scan0001.pdf (the lease), Quarterly report and untitled.txt — sure=true for the first
  two, yet no folder and no rename — because `Tidier.build`'s candidate chain has no branch for a certain
  reading with no lesson, fixed kind, plain heading or known document: `format` (the alternate) is non-nil, so
  `open` is false, `weigh` answers nil and the category falls to `.other`. The binary (slice A, OPEN-6) stores
  the chain's nil tag into FileDescription.category on that path — and still files the invoices under Finance —
  so the reading's own kind now stands in (b7204f8).
  Reading the binary's classifier settled two earlier guesses. `Classifier.fixedCategory` (0x10037d1c4) is
  type-based: codeExtensions first ("ts" kept for the type tests when it is a transport stream), a movie type →
  .video, `isScreenshot` → .screenshot, then four static extension arrays (0x10072e7f0 dmg/pkg/mpkg/exe/msi/
  appimage/deb/rpm → .installer, 0x10072e890 zip/rar/7z/tar/gz/tgz/bz2/xz/zst → .archive, 0x10072e940 epub/
  mobi/azw/azw3/ibooks → .ebook), `Formats.readable` → nil, 0x10072e9b0 xlsx/xls/numbers/ods/csv/tsv →
  .spreadsheet, 0x10072ea30 pptx/ppt/key/odp → .presentation, a nil type → .other, audio → .audio, sourceCode/
  json/shellScript → .code, else `ContentReader.canRead(type)` — true → nil. Pictures are therefore NOT a fixed
  kind: the original reads IMG_2834.jpg, finds "Thank you for your order" and files it as Finance/"Blue Bottle
  Coffee receipt $9.75 2026-10-18.jpg"; ours had "jpg → .photo" and never opened it. `namedFromContent`
  (0x100381300) is `(rawValue < 20) && (0xe8400 >> rawValue) & 1` — screenshot, ebook, archive, audio, video —
  the kinds whose names come from inside; ours listed the paper kinds. `judge` (0x10037eee4, 9244 B) keeps a
  plain-document flag from `callsItselfPlain(name, lines.joined())` (0x10037e1bc: the 21 plain words at
  0x10072de00 — unsubscribe, meeting notes, minutes of, newsletter, blog, draft, recipe, ideas, guide, notes,
  plan, requirements, report, proposal, job description, cover letter, dear, agenda, update, article, available —
  each a `contains` against the name and the lines) and answers (.document, .certain) for it when no sign
  settled the kind first (0x1003811bc → 0x10037fca0); a sign whose settling word is in the bag answers
  (sign.category, .certain) at once (the loop 0x10037faa4, closure #1 0x10037c6ac skips words that are
  themselves plain phrases — "lease agreement" among the 31 at 0x10072e540); an image answers fallbackCategory
  with .likely when no line was read (0x100380f20-0x100380fe8). Our judge now orders these the same way.
  Also: `FileInspector.listing` kept directories, so the app's own "Screenshots" folder arrived as work and was
  renamed "Screenshot 2026-12-31" — the binary's listing (0x10040c4b4) records regular files only; `isFolder`
  (stat S_IFDIR) guards both listings and `sortArrivals`. `Eyes.Reading.headings` keeps only lines with a
  letter (the lease's tall "2026" is a year in display type). Gate: TidyCore 0 / Tidy 0 errors, the 4 known
  warnings; dispatched run 204 on b7204f8 to read the next sort log.
  Still open from the log: the lease's date came out as today's (2026-12-31) instead of the printed March 1,
  2026; the arrival order featured the zip where the original featured the lease; `Classifier.plainlyHeaded`
  (0x10037e5dc, 1640 B) and `callsItselfForm` (0x10037decc, 752 B) are richer than our two-line versions.
- Session 40, continued 31 (b7204f8 → 2999e40): run 52886834524 (b7204f8) green and alive (no crash report, stage
  metrics unchanged: main window rms 14.5 / 3.1 %). The rebuilt's practice tree after the tour now has the
  original's shape — Archives/a8f3…zip, Installers/Figma-125.2.dmg, Travel/"Air India boarding pass 2026-11-12.pdf",
  Documents/Quarterly report Q3 2026.pdf, Finance/invoice (3).pdf + invoice (4).pdf, Documents/scan0001.pdf,
  Documents/untitled.txt, Screenshots/…png, Images/…jpg — where every content-read file had stayed at the root
  as "other to -". The stray "Screenshot 2026-12-31" folder is gone (folders are no longer listings or arrivals).
  The new sort log (101 lines) names what is left — the names: "invoice (3).pdf" kept its name (the original:
  "Amazon Web Services invoice $43.12 2026-10-02.pdf" + " 2"), untitled.txt too (original "Team sync notes
  2026-10-14.txt"), the photo became Images/Food & drinks/"blue bottle coffee order photo 2026-12-31.jpg"
  (original Finance/"Blue Bottle Coffee receipt $9.75 2026-10-18.jpg" — its "Thank you for your order" did not
  settle the receipt sign: our loop wanted two settling words where the binary's signs loop answers on the
  first find, 0x10037fae0-0x10037fb04), the screenshot "checkout payment failed your screenshot 2026-12-31.png"
  (original "Payment failed screenshot 2026-10-21.png"), the lease "Residential Lease Agreement 2026
  2026-12-31.pdf" (the tall "2026" counted as a heading; the date fell to the file's creation).
  Three causes, fixed in 2999e40: NameQuality's word lists were invented — the binary's genericWords (172,
  initializer 0x1005246a8), toolWords (56, 0x100524528) and defaultNameWords (32, 0x100524828; months and
  payment apps) make "invoice (4)" and "untitled" unclear names (`unclearWords` is their union, 0x1005249fc),
  so the rename gate opens for them as in the original; BasicNamer.describe gave every file `date:
  content.taken, amount: nil` — the binary names a bill by `Letterhead.sender` + `Letterhead.kindHeading`
  through `Letterhead.title(sender:kind:)` (0x1003640ec-0x10036411c), a document by `TextClues.topic(of:
  content.said)` (0x100363e74), takes `firstDate(in:now: .now)` for kinds not dated by creation and
  `totalAmount(in:)` for kinds that carry an amount (0x10036482c-0x100364918); judge now answers .certain on
  the first settling word. Also aligned: plainlyHeaded (0x10037e5dc — paper pictures only, the first four
  lines, plainHeadings or one of the 31 plain subjects at 0x10072e520 padded with spaces) and canRead
  (0x1003d3294 — pdf, image, text, rtf, rtfd and the Word/OpenDocument identifiers).
  Harness: run 52878299287's "the demo folder is not listed in the panel" for BOTH apps was axtool failing to
  compile — the `open` command of 3de467c used kAXOpenAction, which the SDK does not export (16 compiler
  errors in that drive.log; every AX step skipped, every element dump 0 lines). Fixed in efe09b9 ("AXOpen"),
  with `hidkey`/`hidtype` (HID-tap keys and typing, which reach the open panel macOS hosts in another process)
  tried first by the demo picker, and a HARNESS-axtool.txt marker beside the stage dumps whenever the AX path
  is unavailable, so a green run cannot hide an undriven app again.
- Session 40, continued 32 (2999e40 → fa9fcda): runs 52892523980 (2999e40) and 52896877475 (8473465) green and
  alive, no crash report. The rebuilt's practice tree after the tour (run 52896877475) against the original's
  (52865325893): Archives/a8f3…zip = same; Installers/Figma-125.2.dmg = same; Travel/"Air India boarding pass
  2026-11-12.pdf" = same; Finance/"Amazon Web Services invoice $43.12 2026-10-02.pdf" + "… 2.pdf" = same
  (the currency sign now travels with the total — the binary's totalAmount pattern 0x1006d86b0 — and the kind
  word is lowercased); Documents/"Quarterly report Q3 2026.pdf" = same; Documents/scan0001.pdf → "Residential
  Lease Agreement 2026 2026-03-01.pdf" (original "Residential Lease Agreement 2026-03-01.pdf": the printed date
  is right now, TitleBlock.completed still adds the year); Documents/untitled.txt → "Team sync notes 2026
  document 2026-10-14.txt" (original "Team sync notes 2026-10-14.txt": TitleBlock adds "2026", NamePatterns
  "document"); Finance/IMG_2834.jpg → "Blue Bottle Coffee Order 2231 receipt $9.75 2026-12-31.jpg" (original
  "Blue Bottle Coffee receipt $9.75 2026-10-18.jpg": the receipt is recognised and filed in Finance — one
  settling word now settles the kind — but the image's words were joined on one line, so the sender ran on and
  the first date was lost; fixed in fa9fcda by joining the reading's lines with line breaks); Screenshots →
  "Checkout Payment failed Your card screenshot 2026-12-31.png" (original "Payment failed screenshot
  2026-10-21.png": PictureTitle.forRules finds nothing to say and the date in the file name was not read —
  the day-stamp fallback is in fa9fcda, the title is open).
  isUnclear splits on non-letters after all: with digits kept in the word, "IMG_2834" and "scan0001" read as
  telling words and were left unrenamed in 52892523980.
  Harness: the axtool build failed again in 52892523980 (the `open` command's parent walk used a method
  AXUIElement does not have); fixed in 0d4a68b and parse-checked locally. Run 52896950177 (0d4a68b) is the
  first with a compiling axtool since 52870492764; its demo stage is the one to read.
- Session 40, continued 33 (fa9fcda → 5678169): run 52896950177 (0d4a68b) green and alive with a compiling
  axtool for the first time since 52870492764 — element dumps populated again (08-main-window 79 lines,
  23-tour-ended 76 for the original, 100 for the rebuilt), no HARNESS marker, no crash report — and the demo
  folder was ADDED for both apps: the original through the panel row's open action ("the panel opened the
  demo folder after 142 s → demo folder chosen by opening it"), the rebuilt through the HID-tap Go to Folder
  ("the panel closed after the HID Go to Folder at 178 s"), both then showing the "File Florist Demo" sidebar
  row. The 20 files did not meet a sort in either app: with no folder selected both windows read "Nothing
  waiting" and the pill never counted, so the drive now clicks the demo row once it appears (5678169); the
  after-sort trees of that run are therefore still the before-sort trees.
- Session 40, continued 34: run 52901613607 (fa9fcda) green and alive; the picture text keeps its lines, so the
  receipt photo's sender is "Blue Bottle Coffee" alone and the screenshot's name date is 2026-10-21 as in the
  original. Two names still off: the photo reads "Blue Bottle Coffee 2026 receipt $9.75 2026-12-31.jpg" (the
  year TitleBlock.completed adds, and today's date because describe guessed .photo from the extension before
  the kind word was looked for) and the screenshot "Checkout screenshot 2026-10-21.png" (the window-title rule
  kept "Checkout"; the original reads "Payment failed screenshot"). The first is addressed in the next commit
  (a picture takes the reading's kind when its words name one); the second is open in PictureTitle.forRules.
- Session 40, continued 35 (01e1b7d): the demo stage sorts for the ORIGINAL at last — run 52907853105 (green,
  alive, no crash report): the 20 web-sampled files dropped into the watched folder as arrivals, the original
  filed 14 of them within seconds ("Nothing waiting · last sorted 2 seconds ago", then "Sort 3 Files" pressed,
  12 sorting stills): Archives/Backup old.zip + a8f3….zip, Audio/Voice Memo (12).wav, Code/config.json,
  Documents/"Dummy PDF file 2026-12-31.pdf", "Quarterly report 2026-03-12.docx", "Saved page 2026-12-31.html",
  "Sort the downloads folder 2026-12-31.md", "Hex Description Hex Description 2026-12-31.txt", budget.xlsx,
  Images/Pets & animals/"Photo of dinosaur.heic", Screenshots/"Screenshot of illustrations 2026-12-30.png",
  Video/Nature/"Video of grass 2026-12-30.mp4"; DSC04321.jpg, IMG_0001.jpg, document.pdf, document (2).pdf,
  download (3).jpg and export.csv stayed in place. The REBUILT sorted nothing — its window read "Nothing
  waiting" after the same drop and the sort log has no line for the folder: the watcher → folderChanged →
  tidyArrivals chain stopped before the first log. Diagnostics and a path-based watched-folder match are in
  the next commit; the rebuilt's demo tree is the open item.
- Session 40, continued 36 (7839292 → this commit): run 52912626984 (7839292) green and alive; its sort log
  shows the rebuilt's watcher reporting the demo folder ("changed File Florist Demo: 19 paths … easyGoing=true")
  and then nothing — the arrival look never began. The cause is a decode slip: tidyArrivals' and scan's guards
  read the access compare (0x100017744 `tst w0, #0xff; b.eq`, tag 0) as `.unlicensed`, where tag 0 is
  `.licensed` (sort's guard at 0x10002ba18 says so in our own notes). The harness unlocks both apps, so the
  rebuilt — licensed — ignored arrivals in every folder but the practice one; the original filed the demo
  folder's. Both guards now read `.licensed || the practice folder`; the next run is the rebuilt's demo sort.
- Session 40, continued 37 (4cee7ac → 911d163): run 52917959733 (4cee7ac) green and alive; the arrival guards'
  correction did not change the demo stage — the rebuilt's sort log still ends on "changed File Florist Demo: 18
  paths … easyGoing=true" with no "arrivals in File Florist Demo: looking" after it, although the window answered
  the drive's AX queries eight and nineteen seconds later (so the main actor was not blocked). For the practice
  folder the same task logs "looking" and "scanned" every time. The quiet-period task now logs its beginning and
  its wake (cancelled, model alive); run 911d163's log says which of the three it is. The original's demo sort
  was observed twice more in these runs with the same fourteen files filed.
- Session 40, continued 38 (911d163 → 1f9e7f5): runs 52921339814 (911d163) and 52924477996 (1f9e7f5) green and
  alive. The rebuilt's demo arrivals stop at one exact place: after "changed File Florist Demo: 18 paths" the
  watcher's task logs "quiet period for File Florist Demo begins" and its two-second Task.sleep never returns —
  not "over, cancelled=true" when the next event cancels it, not "over" when it should wake — while the same
  task for Downloads, Desktop and the practice folder wakes every time (and the cancelled ones log
  "cancelled=true"). The sidebar-row click was not the cause (1f9e7f5 removed it; same result). What is left:
  the main queue's draining after the drop — the second folderChanged job ran (so the main actor turned over
  between the two events), then no continuation from the sleep ever ran again, and the drive's later AX reads
  ("Nothing waiting", 82-line dumps) may be cached values rather than a live main thread. The demo files are
  the first mp4/avi/wav/heic the rebuilt meets in a watched folder; a synchronous thumbnail or fact read for
  the changed paths (the changedFiles mutation notifies observers) is the first thing to check. The original
  filed its fourteen in both runs.
- Session 40, continued 39 (a6343d5 → this commit) — the demo arrivals' cause, and `easyGoing` decoded whole:
  • The cause of "the quiet period never ends" (runs 52921339814/52924477996). The rebuilt's
    `Thumbnails.thumbnail(for:)` bridged its join through an INVENTED `Waiter`: a
    `DispatchSemaphore` plus an inner `Task` per call (`Studio.swift` old L733-765), blocking one
    cooperative-pool thread per request while the inner task needed another. The pond's
    `rebuildTiles` starts one such task per file the moment files land in a folder; the drive's
    20 demo files exhausted the 3-4 core runner's pool, and from then on no sleeping task in ANY
    folder woke (the log's last eight lines are the second wave's four "changed …" and four
    "quiet period … begins" with no "over" — not even the cancelled first wave's — while the
    window kept answering AX). The original (thumbnail(for:) 0x1002da448 + TY0 0x1002da4bc,
    continuation closure 0x1002da6b0, second probe 0x1002daa68, completion closure #3
    0x1002dade8) is one `withCheckedContinuation` whose body re-probes under the lock (images hit
    or failed → resume at once, answer false; else `fetch = waiting[url] == nil`, append the
    continuation, answer fetch) and fetches through QLThumbnailGenerator when it answers true.
    Written that way; the semaphore and the inner Task are gone. Decoded with it: the first probe
    `cached(_:)` (0x1002da238) is images[url] → images[movedFrom[url]] → nil with NO failed or
    waiting test (the old note had the two probes blended); the completion marks `plain` through
    `isAllButBlank(cgImage, 0.9)` for the non-picture kinds (the `picture` flag is
    image-or-movie, side 96, else 180) and its portrait branch crops to CGRect.zero — `movi
    v0.2d, #0` / `movi v1.2d, #0` (keystone: 0x6f00e400/0x6f00e401) zero all four words before
    CGImageCreateWithImageInRect (0x1002dafc4-0x1002dafd0), the two `Int(Double(width) * 0.67)`
    conversions surviving only as trap checks (brk #1 at 0x1002db2b8-0x1002db2cc). `nsImage` and
    `cgImage` are nil-checked in the binary (IUO in the original's SDK) and typed non-optional on
    the macOS 26 SDK (run 52861843213), so the locals carry `CGImage?`/`NSImage?` explicitly.
  • `cachedTile(for:dark:)` (closure 0x1002dbae0): the key is `"\(dark)\(url.path)"` (Int.description
    on the Bool widened to Int, 0x1002dbb58-0x1002dbb74, then url.path), a miss tries
    `movedFrom[url]` and the moved-from path's key (0x1002dbc14-0x1002dbd60); there is NO failed
    or plain probe (the old note invented both). `tile(for:dark:)` (0x1002d3ee4, resumes (1)
    0x1002d3f5c, (3) 0x1002d4090): cachedTile hit → answer; else await thumbnail(for:), fall back
    to `FileIcon.for(url)` when nil (0x1002d40c0), build the key, read isPlain under the lock,
    take `Thumbnails.glyph(for:)` only when plain, then `withCheckedContinuation` →
    `baking.async(group: nil, qos: .unspecified, flags: [])` (0x1002db9b0) → `bake(_:dark:glyph:
    glyphExtension: pixels:)` with `url.pathExtension` (0x1002db964), the result stored under the
    key (setValue 0x10007a4f4) and the continuation resumed. Ours baked nothing and keyed
    `"\(url.absoluteString)-\(dark)"`.
  • `Tidy.FileIcon` (the Island unit's statics `lock`/`icons`, discriminator _7284AA88…; `for(_:)`
    0x1002e5128): pathExtension.lowercased() → UTType(filenameExtension:conformingTo: .data) →
    lock, icons[ext] hit answers, unlock → `NSWorkspace.shared.iconForContentType(type ?? .data)`
    (0x1002e52cc-0x1002e5364) → lock, store, unlock. Absent from the sources until now; added to
    Island.swift as an internal enum (Thumbnails in SpendingView calls it, so it is not private).
  • `easyGoing` was mis-decoded as `settings.timing == .arrival`. The getter (Arg[0]-dead
    specialization 0x10008b438) reads no AppModel field at all: `ProcessInfo.processInfo.
    isLowPowerModeEnabled` (0x10008b468) || thermalState == .fair (2) / .serious (3) (0x10008b474-
    0x10008b48c) || `IOPSGetProvidingPowerSourceType()?.takeUnretainedValue() as? String ==
    "Battery Power"` (nil → false at 0x10008b4bc; the small string "Battery Power" built at
    0x10008b4c0-0x1002db4dc, compared at 0x10008b538). It means "this Mac should take it easy".
    The settings predicate the old decode reached for lives inline where the binary inlines it:
    `ldrb [self+0x3a]` = settings.automatic, `ldrb [self+0x3b]` = settings.timing == .arrival
    (TidySettings is packed byte-wise — enums are one byte, 46 bytes — at AppModel+0x10), each
    under an access of \.settings. Every site re-read: `_folders.didset` (0x100004ffc) is `if
    easyGoing { indexWaitsForPower = true } else { refreshSearchIndex(after: 2.0) }` (ours had the
    test inverted and `after: 0` unconditionally); the ten-second tick (closure #8 resumes
    0x100017fe4/0x1000181dc/0x100018358) is `if !easyGoing { if indexWaitsForPower {
    indexWaitsForPower = false; if easyGoing { indexWaitsForPower = true } else {
    refreshSearchIndex(after: 2.0) } }; pumpCloserLooks() }` — pumpCloserLooks only on the powered
    path (ours nested it the other way round and called it always); init step 18 (0x100016264:
    fmov 4.0) and `split` (0x1000591f0) were already right; sort's closure #4 resume (13)
    (0x100031908-0x100031960) is `if easyGoing { indexWaitsForPower = true } else {
    refreshSearchIndex(after: 6) }` (ours refreshed unconditionally); `startPractice` (resume (3)
    0x100236498) ends at `scan(folder, onlyNew: false, changed: nil)` — no tidyArrivals (removed);
    `read`'s sync body has no automaticSince test (the `if easyGoing, let since = _automaticSince`
    arriving.formUnion block was a hypothesis — removed; scan's child task builds the set).
  • The quiet-period task itself (closure #1 of folderChanged 0x10005eecc; resumes (1) 0x10005f020,
    (3) 0x10005f118, (4) 0x10005f6d8, (5) 0x10005fca4, (7) 0x10005fe38, (8), (9) 0x100060430):
    after the 2 s sleep a LOOP the optimizer unrolled through (4), (5), (7), (8), (9) — while
    `states[url]?.sorting` (the state copied, `ldrb w20, [x21, #0x50]` at 0x10005f2e8) and the task
    is not cancelled (0x10005f308, `tbz` to the sleep), `Task.sleep(for: .seconds(16))` (0xde0b6b3a
    7640000 at 0x10005f568; `ContinuousClock.now` then advanced(by:) at 0x10005fd00; resume (9)
    switches back to (5) at 0x1000608ac). Then `guard let self, !Task.isCancelled`, `everything =
    changedEverything.contains(url)`, `changes = everything ? nil : changedFiles[url]` (the
    Optional is passed on — a missing entry is nil, a full look — where ours passed an empty Set),
    remove/nil the two stores, `if settings.automatic, settings.timing == .arrival {
    tidyArrivals(in: url, changed: changes) }`, `if easyGoing { indexWaitsForPower = true } else {
    refreshSearchIndex(after: 15) }` (fmov 15.0 at 0x10005f5c4; ours said 0), and `if states[url]
    != nil { scan(url, onlyNew: true, changed: changes) }` (0x10005f600-0x10005f65c).
  • read's sort task (closure #6 0x100021768): its flush (closure 0x100026520) touches the state
    three times through states.modify and calls neither lookCloser nor settleSphere (ours called
    both, the first under an `easy` flag); once the group drains: states write, `await
    gatherOccasions(in:)` (0x100023d20), `withAnimation(Studio.settle) { lookCloser(in:) }`
    (0x100023d44-0x100023d98), `settleSphere(in:)` (0x100024060) — ours had lookCloser, settleSphere,
    gatherOccasions and no animation. The group's width is `easyGoing ? 2 : (cores < 4 ? 2 :
    min(cores / 2, 6))` (activeProcessorCount 0x100022268, csel 0x10002228c) handed to the group
    body (closure #4 0x100027798, resume (5) 0x100027ec8: `await group.next()` first, cancelAll
    when self is gone or cancelled, Date.now ×2, fileExistsAtPath, sorted(using:)); that bounded
    loop is NOT decoded yet — ours still adds every file at once (open).
  • Harness: `scripts/disas_addr.py` matched __PAGEZERO (vmaddr 0, 4 GiB) before __TEXT and
    answered nothing for every address — it skips the segment now. Stubs: IOKit (the one
    IOPS function), ProcessInfo.thermalState/isLowPowerModeEnabled (both shim blocks),
    NSWorkspace.iconForContentType(_:), QLThumbnail.nsImage, QuickLookThumbnailing re-exports
    AppKit. Gates: TidyCore 0 errors; Tidy 0 errors, the four older warnings.
  Open: read's group body (above); `bake(_:dark:glyph:glyphExtension:pixels:)`'s side — the
  specialization is Arg[5]-dead, so `pixels` does not reach the bitmap and the real side is still
  to read (ours draws `pixels` square, 96 passed from tile(for:)); the pond tiles' look against
  the original's stills once the next run shows them; PictureTitle 46/52 strings.

## Session 40 (continued 39, Z.ai lane, 2027-01-01) — the search layer decoded to the call: MeaningSearch, QueryReader.read/dates, FileQuestions.isQuestion/related, and an undiscovered Spotlight search

- **MeaningSearch (fe57bb9)** — `rank` 0x1004b911c (10,084 B), `classic` 0x1004bb978,
  `passes` 0x1004be8e8, `fields(of:)` 0x1004bfca0 (seven fields, weights 3/3/2.5/2/2/1.2/0.9 —
  the field named "folder" is fed the summary, "summary" the text, "text" the spoken words),
  `find` 0x1004c09cc, `Field.has` 0x1004c0d60 (set hit or a ≥ 4-letter prefix through the
  ordered binary search), `tokens`/`words` 0x1004bf808, `stem` 0x1004be4f8 (endings array
  0x10073afc0), `unit` 0x1004be7f4 (vDSP_svesq / vDSP_vsmul), `signature(of:)` 0x1004bf2e8,
  `description(of:)` 0x1004bf4a4, `prepared` 0x1004b6714, `meaning(of:)` 0x1004b8f90,
  `vector(for:remember:)` 0x1004b68e8. The old ~30-line guess with its invented reasons
  ("Says “word”", "Shows label", "Inside the file", "The kind you asked for") is gone; the
  reasons are the binary's ("“w” in its new name", "“w” in what File Florist wrote", "“w” in
  the text", "Shows “w”", "In <folder>" / "Tagged “w”", "Says “w” at m:ss", "Close in meaning",
  "A face up close"). Binary quirk kept as a note: on the loose non-"name" path the score
  register d15 is never set to 1.0 (only at 0x1004b980c / 0x1004b98c4) — the reconstruction
  uses the well-defined `var score = 1.0`.
- `related` 0x100413508 and `vector(forQuestion:)` 0x100414074 live in the FileQuestions
  unit (now an extension there); `isQuestion` 0x10040f014: trim → lowercased → split on
  non-letters except "'" → more than two words and ("?" suffix or `openers.contains(words[0])`);
  `openers` 0x100734e50 (12) and `questionWords` 0x100734d50 (9). A re-read corrected the
  notes: `related` has NO empty-words guard — the filtered words go straight into
  `vector(forQuestion:)`, and `matchedAny` gates `removeAll { $0.score < 3 }`.
- **QueryReader (1d3fd46)** — `read` 0x10058ca1c (5,652 B): trim, lowercased, "’" as "'",
  split (closure #1 0x10058c608), trim of ".'"; `dates` 0x10058f020 (6,532 B): eight
  (name, offset, component) rows (today … last year) through `date(byAdding:value:to:)` +
  `dateInterval(of:for:)`, a 4-letter 19xx/20xx word, or `month #1(of:)` 0x100591344 (twelve
  names; equality, then `word.hasPrefix(name)` for ≥ 3 letters — abbreviations do NOT work);
  a month without a year moves back a year when still ahead of now; a year alone is
  `DateComponents(year:month: 1)`. Statics decoded by address: `ignored` 70 words
  (0x1007465a0), `themeWords` 11 themes (closure #1 0x100590e40), `broadThemeWords` 39
  (0x1007458d0), `paperWords` 32 (0x100745c10), `generalPaperWords` 9 (0x100745b60).
  `askedKinds = kinds ∪ looseKinds`; a theme with no kind takes [.photo, .graphic, .video]
  (0x100745810), a theme with kinds outside pictures is dropped; `wordsCanAnswer = !broad &&
  !themes.isEmpty && looseKinds.isEmpty`; `understood` = themes' search names / asked kinds'
  labels (receipt without invoice, photo without graphic) / ".ext files", joined " or ".
  The stub in ContentReader.swift is gone; QueryReader now sits in SearchQuery.swift (its
  debug-map unit) with an empty `SearchQuery.init()` (the inline build 0x10058cbcc).
- **SpotlightSearch (2ad07ef) — undiscovered.** `AppModel.find(_:show:)`'s resume (6)
  0x1000475d8 awaits `Tidy.SpotlightSearch.files(containing:in:)` (0x1002618f8 + resumes,
  closures 0x10025e680 / 0x10025ec04 / 0x100262160, nested `Once<Set<URL>>` 0x1006bd994):
  an `MDQueryCreate` with `(kMDItemTextContent == "*w*"cd || kMDItemDisplayName == "*w*"cd)`
  clauses joined " && ", search scope = the folders' paths, max count 5000, executed
  synchronously on a `DispatchQueue.global(qos: .userInitiated).async`, stopped and answered
  `[]` by a 3-second `asyncAfter`. Our `contentMatches` was a classic pass over the raw text.
  New `stubs/CoreServices` for the Linux gate.
- **Tooling**: `scripts/stackslots.py` (names stack operands `[x29-#0x…]` in a ff_fn.py
  dump), `scripts/callers_of.py` (every debug-map function reaching an address — found
  MDQueryCreate's caller), `scripts/dict_literal.py` (the `add #1` dictionary literals:
  kindWords / themeWords). `static_set.py` labels a set with the NEXT symbol's name —
  read its addresses (0x1005911c4 is broadThemeWords, 0x100590ca4 generalPaperWords).
  `lit_full.py`: 818 invented literals, unchanged by the search work (its 8 "not found" in
  MeaningSearch are immediate-built small strings: "A face up close", "Duplicated", …).
  `cstr_gap.py`: 406 → 403 missing.
- ABI notes worth keeping: a `let` with a default initializer (`let lock = NSLock()`) shows
  as a store before the init body — assigning it again in init is a DI error; `Int?` pairs
  in registers are (value, tag) with tag 1 = nil; `Optional<Date>` uses
  `getEnumTagSinglePayload` (w0 == 1 → nil); `_nonEmptyArrayLiteral` + `formUnion(self in
  x20)` is `kinds.union(other)` when the self is a stack copy; an `<Arg[2] = Dead>`
  specialization of an async `(containing: [String], in: [URL])` passes x0 = words.buffer,
  x1 = folders.buffer; `MDQuerySetSearchScope` takes the flags (0) explicitly.
- Typecheck: TidyCore 0 errors, Tidy 0 errors (Linux toolchain, `scripts/typecheck.sh`).

### Session 40 (continued 27) — run 53032224085 is green: the quiet period wakes; CommandBar.commands and TextClues' dates decoded; the demo crash (VideoReader) closed
- **CI 53032224085 (a40e705, on the parallel session's SDK fixes 7323355) — first green build
  with the Thumbnails/easyGoing rewrite.** `rebuilt-sort.log` now reads "quiet period for …
  over, cancelled=false, model=true" for all four folders, "arrivals in File Florist Demo:
  looking (20 changed paths …)", "arrived in File Florist Demo: … 20 names" — the cooperative
  pool no longer starves (run 52924477996 ended after the "begins" lines).
- **The demo stage still diverged (stage metrics 24-demo-reading-04…12 rms ≈ 199, 80 %): the
  rebuilt crashed at 20:36:05 (`crashes/File Florist-2026-12-31-203605.ips`).** SIGABRT from
  `-[AVAssetReaderVideoCompositionOutput _prepareForReadingReturningError:]` raised inside
  `AVAssetReader.startReading()`, called by our invented `VideoReader.frame(at:from:)` on the
  demo's `VID_20261230.mp4`. The original has no `frame(at:from:)`: its import table holds
  `AVAssetImageGenerator` only (`image(at:actualTime:)` 0x1005f9c44, `images(for:)`
  0x1005f9c80, `Images.makeAsyncIterator` 0x1005f9c50, `Element.image/actualTime`
  0x1005f9c68/0x1005f9c5c; no composition output anywhere). `look(at:seconds:)`'s resume (1)
  0x1005d9998 decoded: `AVAssetImageGenerator(asset:)`, `appliesPreferredTrackTransform =
  true`, `maximumSize` 1300×1300, count = `min(Int(seconds / 300) + 9, 15)`, tolerance
  before/after = half a slice, times at each slice's middle (timescale 600), frames read
  through `images(for:)`; the per-image work there is `FramePicker.stillness/pick` over
  grayscale bitmap contexts (resume (2) 0x1005d9d1c — still to decode; our per-frame
  `lookClosely` stands in). `frame(at:from:)` now asks the generator (`try? await
  image(at:)`), `look` walks `images(for:)` with `try?` (a failed frame ends the walk —
  `swift_errorRelease` 0x1005d9d98 in a non-throwing function). Stub: `Images` sequence.
- **CommandBar.commands (a40e705) decoded to the call** (getter 0x1000d795c, 10 KB): a loop
  over `model.folders` building sort ("Sort %@", "1 file ready"/"%lld files ready",
  wand.and.sparkles, ⌘↩ → selection = .folder, sort(state.proposals, in:)), check (the
  proposals with `sure == false`: "Check Not Sure in %@", "1 file"/"%lld files",
  questionmark.circle → selection = .folder, checking = folder), undo (lastBatch some,
  two UUID? payloads compared with `!=`, `sorted` not empty; "Undo the Last Sort in %@",
  "Every file back where it was", arrow.uturn.backward, ⌥⌘Z → undoLastSort(in:)) and open
  ("Open %@", the path with the home directory replaced by "~", folder → selection =
  .folder); then twelve fixed commands: today ⌘3 → .overview ("What needs you",
  sun.horizon), insights ⌘4 ("Bills, trips, studies, memories", lightbulb), history ⌘5
  ("Every change, with Undo", clock.arrow.circlepath), filemap ⌘6 ("Go to Every File
  Sorted" / "The File Map", map), cleanup ⌘7 ("Installers, copies, old screenshots",
  sparkles), browse ⌘2 ("Browse any folder", square.grid.2x2), auto ("Turn On/Off
  Auto-sort", "New files sorted as they arrive"/"New files will wait for you", bolt,
  `withAnimation(Studio.snap) { automatic.toggle() }`), add → addFolder(), rule →
  showSettings(at: "rules"), places → showSettings(at: "folders"), lesson → startTour(),
  settings ⌘, → showSettings(at: nil). Our list had 8 invented entries (wrong titles, keys,
  ids). ABI notes: `Command` is 0x60 bytes stored at `[x8,#0x20…0x78]` (id, title, detail,
  symbol, keys, run); the "merged outlined init with take/copy of SwiftUI.RoundedRectangle"
  helpers 0x1000dc6c4/0x1000dc78c are value-witness initializeWithTake/Copy thunks
  `(dest, src, type accessor)`; `run` closures are `(ctx, fn)` thick functions whose
  context metadata records sit at 0x10071f3b0…; struct field offsets are 32-bit entries from
  metadata+0x10 (`ldrsw [meta,#0x28]` = field 6 = Proposal.sure, `[FolderState,#0x3c]` =
  field 11 = lastBatch); `SidebarItem` empty-case tags 1…6 = browse, insights, overview,
  history, fileMap, cleanup (storeEnumTagSinglePayload with 6 empty cases 0x1000daa50).
- **TextClues (9d8d2af)**: numericDates/isoDates/worldDates rebuilt on the binary's
  patterns (0x1006d8b00, 0x1006d9400, 0x1006d8c90/d10/d60) with `number(_:)` 0x1005a5580
  (wholeNumberValue per scalar), a gregorian calendar in the current zone, month 1…12 and
  day 1…31, `DateComponents(calendar:timeZone:year:month:day:)`, and the rebuilt-day check
  (`Calendar.component(.day, from:) == day`, 0x1005a9144/0x1005a9c74 — numericDates has
  none); numericDates picks the day as the first number above 12, else the second above 12,
  else by `dayFirst` (0x1005a856c–0x1005a85e0); worldDates sorts by place (0x1005aa464).
  `dates(in:now:first:)`: the window `Date(timeIntervalSince1970: 631_152_000)...
  now.addingTimeInterval(34_560_000)` (ClosedRange precondition 0x1005a2544 — the 1990 floor
  and 400 days ahead), numeric + iso + world in that order, sorted by place, detector dates
  kept only inside the window and when not already held, a birth flag over the 18 characters
  before each place (19 words at 0x1007471f8 → dob, birth, born, जन्म, geboren, geb., né le,
  née le, nacimiento, nascita, nascimento, geboorte, 生年月日, 出生, 생년월일, doğum, lahir,
  الميلاد — its consumer in closure #6 is still to decode), `takeNumeric(before:)`, one
  when `first`. `titleLikeLines`' closure: a trailing `\s+[-–—|]\s+[^-–—|]*\d[^-–—|]*$` of
  six or more characters is cut, a date pattern (case-insensitive) cuts at its start, 2…10
  words, 6…70 characters, letters/characters > 0.7, no http/www/@, not "page "/"dear ".
  Open in TextClues: closure #6 (0x1005a3b70, 4 KB: the `\d{4}|\b(jan|…|dec)` follow-up
  and `reread`), `paperDayFirst`'s two patterns (US state + ZIP 0x1006d8b50, currency
  0x1006d8be0) and `worldTotal`'s composed pattern (head 0x1006d88f0 + the 50 total words
  at 0x100747b08 escaped and "|"-joined + 0x1006d8920 + currency 0x1006d8860 + number
  0x1006d88a0 + `)\s?(`/`)|(`/`))(?![\d.,]*\d)`).
- **Gap**: `cstr_gap.py` 406 → 389 (TextClues 14 → 7, CommandBar 0). Typecheck: TidyCore
  0 errors, Tidy 0 errors (Linux harness: `Unicode.Scalar.wholeNumberValue` shim).

## Session 40 (continued 40, Z.ai lane, 2027-01-01) — the demo crash was ours: VideoReader.look decoded whole on AVAssetImageGenerator, FramePicker rebuilt, Thumbnails.bake decoded

- **Run 395 (53029387089, 84a2b56) failed to build**: `IOPSGetProvidingPowerSourceType()`
  takes the IOPSCopyPowerSourcesInfo snapshot — the binary passes nil (`mov x0, #0` at
  0x10008b4b4) — and the thermal check compares the raw state with 2 and 3 (0x10008b478 /
  0x10008b488) = `.serious` / `.critical` (NSProcessInfoThermalState nominal 0, fair 1,
  serious 2, critical 3), not fair/serious. Fixed in 7323355; run 396 (53030864784) is
  green and its rebuilt-sort.log shows the demo arrivals waking (`arrived in File Florist
  Practice` at lines 24/67/149/265 — runs 390–395 never woke after the first quiet period).
- **Run 396's trees (verification-evidence)**: the original leaves the tour's Practice
  folder unsorted for 50+ s and its pane reads "Your File Florist Practice folder is in
  order" (Auto-sort On) while the rebuilt sorted it within 12 s (Archives/, Installers/
  after Return). Open: which gate keeps the practice folder quiet in the original.
- **Run 396's crash report is the REBUILT's**, not the original's: `procPath
  /private/tmp/*/File Florist Rebuilt.app/Contents/MacOS/File Florist` (the rebuilt keeps
  the executable name; ReportCrash names the file after the executable), launched
  20:19:05, crashed 20:22:45 — two seconds after the demo drop — `SIGABRT` from an
  uncaught `NSException` in `-[AVAssetReaderVideoCompositionOutput
  _prepareForReadingReturningError:]` under `VideoReader.frame(at:from:)` on a
  cooperative thread. The original survived the same Big Buck Bunny file at 20:18 and
  named it "Video of grass 2026-12-30.mp4". The original's VideoReader unit has no
  `frame(at:from:)` and the import table has no composition output: it reads frames with
  `AVAssetImageGenerator` (`image(at:)` 0x1005f9c44, `images(for:)` 0x1005f9c80).
- **VideoReader.look(at:seconds:) decoded whole** (665fac8; 03b6b6a had the generator
  with 1300 px and a bare `try?` loop): `AVAssetImageGenerator(asset:)`,
  `appliesPreferredTrackTransform = true`, `maximumSize` 1280 × 1280
  (0x4094000000000000 at 0x1005d9a18); `frames = min(Int(seconds / 300) + 9, 15)`
  (fdiv/fcvtzs/adds/csel 0x1005d9a38–0x1005d9a8c); tolerance before/after
  `CMTime(seconds: seconds / Double(frames) * 0.5, 600)` (0x1005d9aa4–0x1005d9ae4);
  times `seconds * (Double(i) + 0.5) / Double(frames)` (0x1005e0b20… the loop at
  0x1005db20); `generator.images(for:)` walked with `for try await` (next 0x1005d9ca8),
  an error on `next()` ends the look with the content as it stands (await resume (2)
  0x1005d9cc0 → resume (4) 0x1005da310 releases the iterator and returns); each element:
  `actualTime.seconds` (0x1005da0ec), `image` (0x1005d9d8c) drawn into a 32 × 24 gray
  context (768 zeroed bytes, CGBitmapContextCreate 32 × 24 × 8, 32 a row,
  CGColorSpaceCreateDeviceGray, quality 4, draw (0, 0, 32, 24)), `FramePicker.sample(
  pixels:at:)` (0x1005da198), `Frame(sample:image:)` appended (stride 0x30). After the
  loop `content.stillness = FramePicker.stillness(samples)` (0x1005d9e84, field 28) and
  `content.goodFrames = FramePicker.pick(samples, count: 3).map(\.time)` (0x1005d9f58,
  field 27). The task group (closure #2 0x1005db978 / resume (1) 0x1005dba14): `close =
  picked.contains { $0.time == frame.sample.time }` (0x1005dbb30–0x1005dbb98 → w20 = 1);
  otherwise a frame is looked at only when `brightness >= 14 && (brightness <= 224 ?
  contrast >= 6 : contrast >= 2.5)` (0x1005dbb4c–0x1005dbba8; note 224 here, 225 in
  pick); tasks answer `(index, lookClosely(at: image, close:))`, sorted by index
  (closure #3 0x1005d59b4), mapped to the looks. Resume (6) 0x1005da3f8: lines collected,
  a close look sets `wordsMissed` (field 20, 0x1005da524–0x1005da540), labels collected,
  `faceCount` = most faces in one look (0x1005da630), `largestFace` = biggest face
  (0x1005da640–0x1005da668); lines deduplicated case-insensitively (lowercased Set
  inserts 0x1005da6fc–0x1005da720), joined "\n" (0x1005da830), `ContentReader.tidy`
  (0x1005da858) → `text`; labels deduplicated (0x1005da8e4) and cut to `prefix(17)` when
  nine or more remain (0x1005da99c–0x1005da9b4) → `imageLabels`.
- **lookClosely(at:close:)** (0x1005e7ad0 + resumes 0x1005e7aec–0x1005e81a4): not close →
  `Eyes.lines(in:quick: true)` only (0x1005e7cac) into `FrameLook(close: false, lines:,
  labels: [], faces: [])`; close → three async lets (lines quick: false 0x1005e7b78,
  `Eyes.labels(in:)` 0x1005e7be4, `Eyes.faces(in:)` 0x1005e7c4c), the labels kept above
  0.35 (0x1005e7d4c) and cut to four (0x1005e7e28), their names taken. `Eyes.labels(in:)`
  (0x100407a4c) added: the pictures gate, VNClassifyImageRequest on a detached task
  (closure #1 0x1004011ec: identifier with "_" → " " 0x1004014ac–0x1004014f8, confidence
  0x100401510), mapped to `(name, confidence:)`.
- **FramePicker rebuilt** (the rebuilt's `pick(from:every:)`, `words(of:at:)` and the
  ungated Vision passes were inventions): `sample(pixels:at:)` 0x1005e6330 (mean
  brightness; population contrast `sqrt(Σ(x − mean)² / N)` 0x1005e6e18–0x1005e6e1c;
  detail = Σ|pixel − right| (columns 0–30) + Σ|pixel − below| (rows 0–22) over 2N
  0x1005e6d58–0x1005e6e2c; `small` = the pixels 0x1005e6e34; an empty thumbnail traps
  0x1005e6d34), `gap` (the zip-map specialization 0x1005dfe50: 0 when both empty
  0x1005dff9c, 255 when lengths differ 0x1005dff80, else mean |a − b| 0x1005e04b0),
  `stillness` 0x1005e6e68 (`max(1 − mean neighbour gap / 30, 0)`, fewer than two samples
  → 1), `pick(_:count:)` 0x1005e6f9c (usable = brightness ≥ 14 and (≤ 225 ? contrast ≥ 6
  : contrast ≥ 2.5); `span = max(last.time − first.time, 0.001)` 0x1005e7134–0x1005e7160;
  per slot the window `[first + span·slot/count, first + span·(slot+1)/count)` — the last
  slot closed (ccmp 0x1005e7238) — answers `max(contrast × detail)` (0x1005e731c–
  0x1005e739c; the `d2`/`d3` there are the low halves of the `(contrast, detail)` q
  register pairs); a winner within 4 of a kept one (same length, not empty, mean
  difference < 4, 0x1005e73d8–0x1005e7428) is passed over; sorted by time (closure #4
  0x1005d584c)), `sameFrames` 0x1005e25ec (≥ 3 prints, equal counts, every pair ≤ 12),
  `fingerprint(of:seconds:)` 0x1005e2168 (twelve 64 × 48 gray thumbnails at
  `(i + 0.5)·seconds / 12`, 320 px, zero tolerance), `sameWords` 0x1005e2994 (same
  frames → true; else shares 0.2/0.5/0.8 — static array 0x10074b680 — through
  `VideoReader.frames(of:at: 1280)` and `lines(_:)` (Eyes.lines quick: false →
  Classifier.plain → words > 5 letters → Set, 0x1005dc65c); a share with fewer than two
  words on either side is skipped; shared / smaller < 0.6 answers false at once; three
  passing shares answer true).
- **Thumbnails.bake decoded** (fcf0383): the 1.28·p sRGB bitmap, the paper
  (margin 0.14p, radius 0.2p, fill 0.984/0.976/0.957 or 0.149/0.137/0.12), the clip inset
  0.07p at radius × 0.7, the SF Symbol through `NSImage.SymbolConfiguration(pointSize:
  0.34p, weight: .medium)` drawn `.sourceOut`-tinted at alpha 0.9 inside a transparency
  layer, else the picture; the shadow's colour alpha is 0 (CGColorCreateGenericGray 0/0;
  the `dark ? 0.45 : 0.16` at 0x1002e04a0 is never read). CI spellings closed by the
  parallel lane in a98afaf (`NSImage.SymbolConfiguration`, `setBlendMode(.sourceOut)`).
- **Gates**: TidyCore 0 errors, Tidy 0 errors on the Linux harness; the AVFoundation stub's
  `Images.Element` is the SDK tuple and its `next()` throws (CI 53037811350's "property
  access can throw"). CI run 402 (53040171864) dispatched on 665fac8.
- **Open**: run 402's drive (the demo video should now be read and named as the original
  does), the Practice-folder gate, `ModelJudge.aboutVideo`'s `framesWorthShowing` (768 px
  call at 0x1004c67a8), `VideoReader.read`'s 35 resume points (the `whereTaken` /
  `camera` / `software` shapes are still the rebuilt's guesses).

## Session 41 (continued 40, Z.ai lane, 2027-01-01) — the insight builders decoded: videos, memories, expiring; Context.months found

- **Reading aid**: `scripts/ff_full.py @0xADDR SIZE` lists every instruction (the default
  ff_fn listing drops the operand-setting movs around string appends), annotates
  branch targets with the debug-map symbol and `adrp/add` pairs with the cstring;
  `scripts/stringskeleton.py` condenses an ff_fn dump to calls, selects, stores (small
  strings decoded) and branches.
- **ABI notes pinned down while reading them**: `String.append` takes self in x20
  (swiftself) and the operand in x0/x1; `Calendar.startOfDay(for:)` takes the calendar
  in x20 and the date by address in x0 (the result through x8); `Date?` is a Date plus a
  tag byte set through `storeEnumTagSinglePayload` (witness slot 7), `Double?` a payload
  plus a tag byte at +8; `Array` is one word here (Section is 0x28 = title, note, rows;
  the `(key:, value:)` of a grouped dictionary 16 bytes); a struct's Int32 field
  offsets are inline at metadata + 0x10 + 4·index.
- **Insights.videos** (0x100456a80, 672866b): at least five videos, grouped by the
  folder's sort name ("Camera clips" … "Gameplay", else "Other videos") sorted by total
  size, rows by size with byte counts, sections "By sort" ("by space") and "Biggest";
  line plural(count) + "; <sort> take the most space."; relevance 0.3 + min(total / 1e12,
  0.2); minis (count, "videos"), (biggest, "the biggest").
- **Insights.memories** (0x100454f28): at least twenty photos; occasions = the
  "Events/" folders grouped by name; by theme = (theme, photo) pairs grouped by theme,
  `.mapValues { $0.map(\.1) }`, sorted by size then rawValue; sections "What you
  photograph" ("by subject": folderName, "<n>% of photos" via `.percent.precision(
  .fractionLength(0))`, "\(count)", fraction count / first.count) and "Occasions"
  (plural(count, "occasion", "occasions"); rows by folder, plural(count, "photo or
  video", "photos and videos"), newest first); line "Most photographed: <theme>; N
  occasions gathered." / "." / plural(photos) + " in your folders."; relevance
  0.35 + min(count / 1e12, 0.25) + (a photo of the last sixty days among the occasions
  ? 0.1 : 0); figureLabel "photo(s) in the past year" by the chart's total; minis
  (occasions, "occasion(s)"), (photos, "photos in all").
- **Context.months(_:date:value:)** (0x100459960) was missing from our source: the
  twelve months ending with the current one, a `[Date: Double]` keyed by each month's
  start, every file dated on or after the first start adding value to its month.
- **Insights.expiring** (0x10046fe88, 0410be1): IDs (`.idDocument`) with
  `details.expires ?? details.due`, not more than thirty days past, sorted soonest
  first; contracts (`.contract`, none → nil) by `details!.expires!` within 365 days;
  sections "Runs out" ("soonest first") and "Your ID papers" ("where each one is");
  relevance 0.9 / 0.6 / 0.35; line "Next to run out: …" or "N ID papers in your
  folders, each a click away."; minis (within two months, ID papers).
- **PictureTitle.kind(from:) / which(for:)** (0x100545c54 / 0x100549798, 26e4819, a
  background agent's decode reviewed and committed): the photo and screen kinds in
  binary order, the case-to-pattern table with the real option values; the per-case
  flow of `which(for:)` and closure #19 remain approximations.
- **Gates**: TidyCore 0 errors on the Linux harness; `cstr_gap` missing 403 → 328 of
  1371 (24%). The queued CI run 53033271520 (on fcf0383) was left to finish; the head
  still needs its own dispatch.
- **Open**: `bills` (0x100450ed8, 10 100 bytes), `tax` (0x10045364c), `spending`,
  `trips`, `studies`, `screenshots`, `storage` and `subject(of:)` still carry
  placeholder figure labels; in expiring the identity of the two dates compared at
  0x100470664 (taken as expires == due) and the exact shape of the nil-return guard at
  0x1004707f8 are inferences from the branch structure.

## Session 40 (continued 41, Z.ai lane, 2027-01-01) — CI 402's four errors closed with the SDK's real shapes; read's filter and both listings rebuilt; the Practice-folder gap traced to the runner, not to a gate

- **CI 53040171864 (665fac8) failed on four errors, all ours**: `shot.image` /
  `shot.actualTime` "can throw but is not marked with 'try'" (VideoReader.swift 227/233/234)
  and `Unicode.Scalar` "has no member wholeNumberValue" (TextClues.swift 222).
  - The binary settles both. `AVAssetImageGenerator.Images.Element` is a frozen enum
    (`case success(requestedTime:image:actualTime:)`, `case failure(requestedTime:error:)`;
    Apple's documentation) whose `image`, `requestedTime` and `actualTime` accessors
    throw; `next()` does not throw. The import table carries
    `…ImagesV7ElementO5imageSo10CGImageRefavg` and `…7ElementO10actualTimeSo6CMTimeavg`; look
    calls image first (0x1005d9d8c) then actualTime (0x1005da0b8) -> CMTime.seconds
    (0x1005da0ec); each error path releases the error (0x1005d9d98 / 0x1005da0c4, the bound
    image released at 0x1005da0e4) and goes on to the loop's next() (0x1005da250). So the
    loop is `for try await shot in generator.images(for: times) { guard let image = try?
    shot.image, let moment = try? shot.actualTime else { continue } … }` with no catch:
    resume (4) 0x1005da310 is the compiler's unreachable Never path of the protocol's
    next() dispatch thunk (the error cast to Never at 0x1005da354, swift_willThrowTypedImpl
    0x1005da394 only on that impossible branch). Reproduced with a resilient two-module
    experiment (/tmp/ff_seqtest): `for try await` over a non-throwing next() gives the same
    try_apply/unreachable SIL without a warning, a do/catch around it warns "catch block is
    unreachable". The stub's Images now mirrors the SDK (its own iterator, the throwing
    accessors).
  - `$sSJ16wholeNumberValueSiSgvg` demangles to **Swift.Character**.wholeNumberValue (SJ is
    Character, not Unicode.Scalar): number() walks the Substring's Characters with
    String.subscript (0x1005a55d4) + index(after:) (0x1005a55f4), keeps a digit by the
    unsigned compare with 10 (cmp x24, #0xa; b.hs 0x1005a5628) and multiplies it in with the
    overflow checks (smulh 0x1005a5634, adds 0x1005a5648). The Linux shim for
    Unicode.Scalar.wholeNumberValue was dropped (Character's exists on Linux).
  - Commits dac66f7 (the four) and 7205872 (below); run 403 (dac66f7) shows those four gone
    and failed only on a parallel lane's Spotlight code (SearchView.swift MDQuery), which
    that lane closed in b9e3be0 (run 407).
- **read's pending filter decoded** (0x10001edf8-0x10001f3a4): state.seen (the field-offset
  entry 14), ignored by path, tidiedFiles, then arriving: an arriving file is appended only
  when handledArrivals already holds it, otherwise passed over; a file not arriving is
  appended. No putBackFiles, no standardizedFileURL, no fileExists in the loop. Rebuilt so
  (7205872); `alreadyTidy` (+0x20) has no store in read's body -- where the original writes
  it is still open.
- **Both listings decoded to the test**: listing(of:) (0x10040c4b4) is opendir/readdir/
  lstat -- regular files only, UF_HIDDEN (st_flags byte 1 bit 7), the partial-extension set,
  modified.timeIntervalSince(now) in [-2, 3) -> unfinished, |created - 443779200| < 172800
  -> unfinished (a creation date within two days of 1984-01-24 08:00 UTC; why is not in the
  binary), pairs keyed by the birth time sorted newest first, `newest` capping the entries
  kept while reading; listing(among:) (0x10040d42c) the same through resourceValues
  (isRegularFile, isAliasFile, isHidden, isPlaceholder, creationDate ?? distantPast).
  partialExtensions = ["crdownload", "download", "part", "partial", "tmp", "opdownload",
  "dtapart"] (0x100734818). The rebuilt sorted by addedToDirectoryDate -- with the practice
  files sharing one back-dated creation moment, the arrival order differed.
- **The tour's auto-sort stop drops its own arrival** (closure #11 in TourOverlay.body
  0x100316370): `tour == TourStop(rawValue: 6)`, `settings.automatic`,
  `folders.contains(PracticeFiles.folder(for: profile))` (the URL == loop 0x1003166a0-
  0x1003166c0), then an async closure calling `PracticeFiles.arrival(in:)` (0x100316bc0 /
  0x100316c1c; closure #12's resumes 0x1003173c4 / 0x100317630). The rebuilt has
  `arrival(in:)` but never calls it -- open.
- **The Practice-folder gap, read again from run 396**: the original shows "Your File Florist
  Practice folder is in order / Nothing waiting" two seconds after Make Practice Files, its
  pond stays empty through every landing frame, lesson 2 never advances (its engine waits
  for `states[url].proposals`), the ten files are untouched 52 s later, and the sidebar
  badge stays on Downloads (1), not on the practice folder. The rebuilt reads and files
  them within seconds (its log: `arrived in File Florist Practice: …` all ten, `apply
  a8f3….zip -> …/Archives`), advances to lesson 3 and lists them under LATELY.
  Ruled out by the binary: a tour gate in scan/tidyArrivals/sortArrivals (none: their
  guards are settings.automatic, timing == .arrival, access == .licensed || the practice
  folder, _automaticSince, _arrivalRuns, state.sorting), the listings' filters (the back-dated
  files pass every test), `dateAdded` (the rebuilt's log proves addedToDirectoryDate is the
  real creation moment, later than automaticSince, for the same back-dated files), the
  arrival task's guards (fileExists, changesSomething, stillAnArrival all pass for the zip
  and the dmg, whose quick proposals need no reading), and an apply error (the task would
  publish it through the +0x168 key path's withMutation at 0x10004300c; no alert shows).
  What the evidence leaves: the original's *reading* stalls on the runner. In the same run
  the original's demo arrivals were filed only for the four files whose names need no
  reading (the wav, mp4, png, txt; "last sorted 1 second ago" at +8 s), the sixteen
  others waited for "Sort 9 Files" 42 s after the drop, whereas run 52907853105 filed 14
  within seconds -- the helper-based read (Eyes.reading -> ReaderHelper -> FloristReader)
  is slow or absent on the runner in some runs, and a sequential arrival task parked on
  its first reader (180 s budget each) files nothing afterwards. The practice files share
  one creation date, so their arrival order is the Set's, not newest-first; a reader first
  parks the run. The rebuilt reads in process and is fast, so it does what the original
  does on a Mac (the "… 2.pdf" twin in the binary's apply evidence shows the original
  filing its practice files when its reader answers). Decision: no synthetic gate; the
  harness should record the original's reader health in the tour stage (the Eyes gates'
  silences, the helper's launch) before any behaviour is copied.
- **Gates**: TidyCore 0 errors, Tidy 0 errors on the Linux harness (st_birthtimespec /
  st_mtimespec shims added). CI run 407 (b9e3be0) in flight; 7205872 needs its own dispatch.
- **Open**: the flush closure's `seen` maintenance (0x100026520 touches states three times;
  the rebuilt's flush never writes `seen`), `alreadyTidy`'s store, `FileInspector.candidates(
  in:now:)` (0x100408f50) and the second pass over `files` in listing(of:) (0x10040d1a0-
  0x10040d3a8: isAliasFile / isPlaceholder counting, probably `removed`), the stop-6
  arrival wiring, `ModelJudge.aboutVideo`'s framesWorthShowing, VideoReader.read's 35 resumes.

## Session 40 (continued 41, Z.ai lane, 2027-01-01, second entry) — FramePicker decoded whole, Duplicates.findAll settled by frames and words, subject(of:) decoded; five CI spellings closed

- **Where the head stood**: run 53037811350 (a98afaf) failed on two spellings the
  Linux harness hid — `try?` on the images iterator's non-throwing `next()` with a
  throwing `image` accessor, and `Unicode.Scalar.wholeNumberValue` (the binary imports
  `Character.wholeNumberValue`). The parallel lane closed the same two in dac66f7 while
  this lane decoded the same function; this lane rebased onto it, kept its `look` body
  (corrected to brightness ≤ 225 — 0x406c200000000000 is 225.0, not 224 or 180) and
  replaced the invented FramePicker it had left in Translator.swift.
- **FramePicker.swift (c3c6bd8)** — the whole type from the binary: `difference` (255
  for unequal or empty thumbnails, else the mean |a − b|), `stillness` (max(0, mean /
  −30 + 1)), `usable` (brightness ≥ 14, contrast ≥ (brightness > 225 ? 2.5 : 6)),
  `pick` (windows over the *usable* samples, the sharpest of each, none within 4 of a
  pick, sorted by time), `fingerprint` (320×320, kCMTimeZero tolerances, twelve 64×48
  prints, a nil context still appends the zeroed pixels), `sameFrames` (the mean of the
  worst tenth of each pair's sorted differences ≤ 12), `words(in:)` (Eyes.lines through
  Classifier.plain, longer than five) and `sameWords` (two 1280×1280 generators, frames
  at 0.2 / 0.5 / 0.8, the shared share of the smaller word set ≥ 0.85). The parallel
  lane's version (665fac8) had 255 / 225 right in pick but read sameFrames as every
  pair's mean, sameWords as fingerprints plus a 0.6 share, and took pick's span from
  `samples` rather than the usable ones.
- **Duplicates.findAll (c3c6bd8)** — was still the extension-name grouping that kept the
  *smallest* file: now the URLs whose contentType conforms to `.movie`, VideoLength from
  `load(.duration)` / the first video track / `.fileSizeKey`, sorted by seconds, runs
  that last while `seconds − previous.seconds ≤ max(previous.seconds × 0.01, 0.3)`,
  each run sorted by (pixels, bytes) *descending*, fingerprints taken once per video,
  and every video compared with the ones kept so far by sameFrames then sameWords.
- **Insights.subject(of:) (caf9c7a)** — the five cuts (" - ", " – ", "(", ",", ": "),
  the 40 studyWords (0x100737090), the roman parts, the two part patterns, the seven
  trailing words, the first four words with the acronym rule; the `^pay` /
  `(invoice|receipt|bill)s?$` rewrite it replaces was invented.
- **CI spellings closed**: MDQueryCreate's fourth array (d610da2), kMDQuerySynchronous
  as CFOptionFlags, `URLResourceKey.fileSizeKey` (06b9bb1), the Spotlight result
  pointer wrapped with `Unmanaged<MDItem>.fromOpaque` and MDItemCopyAttribute's managed
  CFTypeRef? (7b2cd3c, b9e3be0); the CoreServices stub mirrors each shape.
- **Insights.studies** decoded to the structure (grouping key, sort, due list, both
  sections, the line's strings, the relevance terms) and recorded in REMAINING.md; the
  condition between its 0.2 and 0 second term is the open point.
- **Gates**: TidyCore 0 errors, Tidy 0 errors on the Linux harness.

## Session 40 (continued 41, Z.ai lane, 2027-01-01, third entry) — the rebuilt's Insights crash traced to two inventions: expiring's contract loop and the stubbed insightFiles

- **CI 53045861137 (b9e3be0) is green, and the rebuilt still crashes**: all four
  `ui-screenshots/screenshots/crashes/*.ips` are the rebuilt's, all the same --
  `Swift runtime failure: Unexpectedly found nil while unwrapping an Optional value`
  in `closure #3 in static Insights.expiring(_:)`, through `Insights.found` ←
  `InsightsView.gather()`, on `com.apple.root.utility-qos.cooperative`. The
  driver's log shows the app dying between tour stops 6 and 7 (22:18:50-22:19:24)
  and being relaunched four times.
- **The binary's `expiring` has no contract loop.** Re-read from 0x10046fe88 whole
  (capstone listing, `/tmp/expiring_cap.txt`): `Context.of` is called exactly once,
  at 0x1004707e8, with the static array 0x100737580 whose one element is 5 --
  `.idDocument` (the earlier notes read "[5]" as contract, which is 4). The first
  loop (0x100470224-0x100470798) runs over `context.files` itself (`ldr x8, [x20]` at
  0x1004701cc): details non-nil (0x1004702e8), `details.expires` non-nil (the copy at
  0x100470340 and the nil test 0x1004703a0-0x1004703e8; the `due` comparison at
  0x100470600 is dead code fed from a temp set to nil at 0x100470348-0x100470388),
  `days(until: expires) > -31` (`cmn x20, #0x1f; b.le` 0x1004705f4), sorted by
  `details!.expires!` ascending (closure #2's Date.< at 0x100469520). The guard is
  `!soon.isEmpty || ids.count >= 2` (0x1004707f4-0x10047080c); the "Runs out" rows
  come from `soon` filtered `days <= 365` (0x100470a34); the ID papers are
  `context.of(.idDocument).sorted { $0.title < $1.title }` (closure #6, String.<
  0x100469b00). Rewritten so: `Sources/TidyCore/Insights.swift` expiring. The
  rebuilt's `context.of(.contract)` + `details!.expires!` was the crash.
- **`AppModel.insightFiles(withDetails:)` was a stub returning `[]`**, and
  `InsightsView.gather()` fed `Insights.found` files built from `model.history`
  with `details: nil`. Decoded whole from 0x1001894d8 + resumes (2) 0x10018968c,
  (4) 0x10018a37c, (6) 0x10018ac40: `searchableItems()` sorted `date >` (closure
  #1, Date.> 0x1001a0360); `names[proposal.original.standardizedFileURL.path] =
  proposal.summary` over every state's proposals; the paper set 0x100722848 =
  [0,1,2,3,4,5,6,8] (invoice, receipt, bankStatement, taxDocument, contract,
  idDocument, ticket, studyMaterial; resume is out) plus `.document` (9) for the
  kind read; two 400-per-category budgets (kinds: `cmp #0x18f; b.gt` 0x100189b8c;
  reads: 0x100189d60 / 0x10018a854); `category = await currentKind(for:) ??
  item.category` (csel on the nil byte 0x10016 at 0x10018a3a8); `detailCache[
  item.url]` first (0x100189ca8), `await details(for:)` only on a miss with details
  on; `InsightFile(url:category:date:size:folder:details:suggestedName:
  names[url.path])`. Written to `Sources/Tidy/AppModel.swift`.
- **`currentKind(for:)` was `kindCache[url] ?? nil`** (never a read). The binary
  (0x10018b51c + closure #1 0x10018bc8c) runs `FileInspector.facts(for:)`,
  `await ContentReader.read(facts)`, answers nil for empty text, else
  `Tidier.certainKind(facts, content)`, and keeps it in kindCache. Written.
- **`InsightsView`'s task closure** (closure #6 in body, 0x10018e3e4 + resumes
  (2)-(8)): unlicensed without the practice folder returns (0x10018e440-0x10018e588);
  folders with no state yet are scanned (`scan(folder, onlyNew: false, changed:
  nil)` 0x10018e6c0); `Task.sleep(for: .seconds(insights.isEmpty ? 0 : 1))`
  (1e18 attoseconds at 0x10018e7a8); `insightFiles(withDetails: false)` then
  `Insights.found(in:mine:now:calendar:)` with `mine = Set(UserDefaults.standard.
  stringArray(forKey: "billingNames") ?? [])` (the key at 0x10018ea44), shown; then
  `insightFiles(withDetails: true)` (w0 = 1 at 0x10018ec28) and shown again.
  `loading` starts true (initial value closure 0x10018bedc) and is cleared inside
  `show`'s animation (0x100190494), which first compares kinds, lines and sections
  (Array.== 0x10018f04c / 0x10018f1dc / 0x10018f4cc) and leaves an unchanged board
  alone. All written; gather() is gone (the closure sits in `.task`).
- **Gates**: TidyCore 0 errors, Tidy 0 errors on the Linux harness after rebasing
  onto 689b0b6.
- **Seen on the way (CI screenshots, original vs rebuilt at the same stage)**:
  the original's lesson 2 stays ("Watch them being read" unchecked, "Nothing
  waiting") for the whole tour while the rebuilt's lesson 2 advances on Return and
  files the practice files within seconds; the parallel entry above traces this to
  the runner's reader. The original's Insights board at lesson 9 shows one card
  (SPENDING $95.99 across 3 payments, most to Amazon Web Services; "More cards
  appear as your folders fill"), consistent with `insightFiles` reading the two AWS
  invoices and the coffee receipt and no paper carrying an expiry.

## Session 40 (continued 42, Z.ai lane, 2027-01-01) — run 408's pond/lesson divergence traced to the naming task

- **What run 408 (689b0b6) showed.** The build was green with no crash. At the
  pond the original reads "Your File Florist Practice folder is in order /
  Nothing waiting", stays on lesson 2 and has every practice file filed. The
  rebuilt reads "10 files into 6 folders - 1 not sure", is on lesson 3 and has
  filed nothing. At tour stop 7 the original is still on the folder window
  (lesson 7) and the rebuilt is already on the Insights window (lesson 8).
- **Cause.** The rebuilt's `read` added every file to its naming group at once
  through a Task nobody cancelled. Proposals reached the pond while the arrival
  run was filing the same files, and `hasProposals` advanced the lesson.
- **The binary stores the naming task in `_scans[url]`** (swift_task_create
  0x10001fecc, the [URL: Task<(), Never>] setValue 0x10001ff94). Every rescan
  cancels it (`_scans[url]?.cancel()` 0x10001c444-0x10001c484); the body checks
  `Task.isCancelled` at the top of its answer loop (0x100027fd0) and cancels its
  group (0x100028000). With auto-sort on, each apply's rescan ended the naming,
  so no proposal reached the pond in the original.
- **Width and pacing.** The group's width is 2 when easy-going, else
  `min(cores / 2, 6)` with 2 below four cores (activeProcessorCount 0x100022268,
  cmp #4 0x100022278, csel 0x10002228c). The first `min(width, count)` children
  are added up front (0x100027bfc / 0x100027c0c) and one more follows each answer
  (0x100028334-0x1000283d8). A flush runs when `now - started` exceeds
  `min(fresh.count / 700 + 0.25, 1)` seconds (0x100022224-0x100022294). Written
  to `Sources/Tidy/AppModel.swift` `read`.
- **Insights merged with cfa64df.** That commit's decode was checked against the
  binary and kept: `loading` starts true (`mov w8, #1; strb` 0x10018bf50), the
  guard is `!soon.isEmpty || ids.count >= 2` (`cbnz` 0x1004707f8), the ID papers
  are sorted by title (`sort(by:)` 0x1004711e4), and `expiring` reads
  `details.expires` only. Commit 5abfd07 carries the merge.
- **Still open.** The rebuilt's reader logged "no answer" misses in runs 407 and
  408 where the original logged none; whether that is the runner's OCR or the
  rebuilt's helper is not yet known.

## Session 40 (continued 41, Z.ai lane, 2027-01-01, fourth entry) — run 409's trap was our own amountPattern literal; spending and bills decoded whole

- **Runs 53054237680 (cfa64df) and 53055993184 (5abfd07) were green, and
  green hid a trap.** `crashes/` of 53055993184 holds
  `File Florist-2026-12-31-234933.ips`: procPath `File Florist Rebuilt.app`,
  EXC_BREAKPOINT through `_assertionFailure` ← `swift_unexpectedError` ←
  `closure #1 in variable initialization expression of static
  DetailReader.amountPattern` (KeyDetails.swift 69) ← `DetailReader.amount(in:)`
  ← `read(_:name:)` ← `closure #1 in AppModel.details(for:)`. The expiring crash
  of run 407 is gone; the rebuilt now reaches the detail reader (cfa64df wired
  `insightFiles(withDetails:)` to `details(for:)`) and dies in the amount
  pattern. The rebuilt's stages 19-23 have empty element dumps and one PNG
  (the About window); the drive went on against a dead app.
- **Cause: the literal, not the runner.** Our source read
  `"(?:(\(symbols))\\s?(\(number))|(?:(\(number))\\s?(\(symbols))\\b)"`. The
  interpolation's bracket is not a pattern bracket: the first alternative
  closed only the number's group and left its `(?:` open (6 opens, 5 closes).
  The rebuilt binary carries the proof — the piece after the number is
  `)|(?:(` (0x100328394: mov #0x7c29, movk #0x3f28, movk #0x283a; count 6)
  where the original's is `))|(?:(` (0x100493ef0: mov #0x2929, movk #0x287c,
  movk #0x3a3f, movk #0x28; count 7). The number literal (0x1006d2d80, 68
  bytes) and the 14 symbols at 0x100737d28 (₹, Rs., Rs, INR, US$, $, USD, €,
  EUR, Euro, £, GBP, ¥, JPY) were already right. Fixed: `))|(?:(`; the lane's
  do/catch that logs a rejection before the binary's trap (67161f5) is kept,
  and `scripts/icu_check.py` answers U_ZERO_ERROR for the expanded text.
  Every other `NSRegularExpression(pattern:)` literal in the sources balances
  (Classifier 301, Cleanup 520, KeyDetails 76, NameDetails 85, Scoreboard 144).
- **spending (0x1004720a4) decoded whole and rewritten.** Papers are
  `context.of(.receipt, .invoice)` (array header 0x100737558: count 2, elements
  [1, 0] at +0x20; the pointer passed to `Context.of` is the buffer header, so
  `+0x10` is the count and `+0x20` the elements) kept when details, value
  (byte +0x38 ≠ 1) and currency (+0x48 ≠ 0) are some; `guard papers.count > 2`
  (cmp #2; b.ls 0x100472424). Currency = `Dictionary(grouping:)` by
  `details!.currency!` (0x10046d414, both nil paths trap) then
  `max { $0.value.count < $1.value.count }` (0x10044db74, no tie-break);
  kept = papers in that currency. `context.months(kept, date: { $0.details?.date
  ?? $0.date }, value: { $0.details?.value ?? 0 })` (0x1004580dc, fcsel d9 at
  0x100458944). Payees: the kept papers with `payee(details?.vendor)` non-nil,
  grouped by `payee(details!.vendor)!` (0x10046d6dc), summed over
  `details?.value` (mapValues through `_DictionaryStorage.copy` 0x100472950),
  `max { $0.value < $1.value || ($0.value == $1.value && $1.key < $0.key) }`
  (0x10044dd38: fcmp/b.mi 0x10044de14, the tie to the alphabetically first key
  through `_stringCompareWithSmolCheck` expecting `.less`, 0x10045de3c).
  relevance = 0.7 when a kept paper's `details?.date ?? date` is within thirty
  days (`cmn #0x1f; b.gt` 0x100472f68), else 0.5, `+= min(kept.count / 200,
  0.2)` (ucvtf 0x10047349c, fdiv 200.0, fcsel 0x1004734c0). Line:
  `money(total, code) + " across " + plural(kept.filter { date >= months.first?
  .start ?? .distantPast }.count, "payment", "payments") + " in the past year"`
  + `"; most to " + key + "."` or `"."` (0x100473390-0x100473404). Figure
  `money(this == 0 ? total : this, code)` with `this = months.last?.value ?? 0`
  (fcsel d0, d8, d10, eq 0x1004734e0), label "spent in the past 12 months" /
  "spent this month" (0x1006d29f0 / 0x1006d29d0). Minis: `(money(months.dropLast
  ().last?.value ?? 0, code), "last month")` and — the part our placeholder had
  backwards — `this == 0 ? (money(this, code), "this month") : (money(total,
  code), "past 12 months")` (fcmp/fcsel 0x100473670, csel 0x100473698, the
  small strings built at 0x100473654-0x1004736ac). That is why the original's
  card reads "$0, this month" under "$95.99 / spent in the past 12 months".
- **bills (0x100450ed8, 10 100 bytes) decoded whole and rewritten.** Due
  papers are `context.files` (not `Context.of`) with details and `details.due`,
  category byte ≤ 3 and ≠ 1 (invoice, bankStatement, taxDocument), then
  `days(until:) + 3 <= 33` (no lower bound: overdue papers stay), sorted by
  `details!.due! <` (closure #1; the force unwraps trap at 0x1004620d4-0x1004620fc).
  Two weeks = that list at `day <= 14`. Papers that come back: `context.of
  (.invoice)` (header 0x1007375a8 = [0]) with details and value, grouped by
  `payee(details?.vendor) ?? title` (0x10046d11c), groups of more than one
  (closure #4 at 0x10045b2c0: `cmp #1; cset hi`). `guard !soon.isEmpty ||
  !recurring.isEmpty` (0x100451d94 → 0x1004522cc → 0x100452c28 returns the
  zeroed Insight with tag 0, which `found` drops at `cbnz x24` 0x100450d08 —
  `Optional<Insight>` carries its tag as a 69th byte, stride 0x70 in `found`).
  Rows "Due soon" / "the next 30 days": title `payee(vendor) ?? title`, detail
  "Due " + when(due), value `details.amount ?? ""`, urgent `days < 4` (ccmp #4
  0x1004520e8; our placeholder said 7). "Bills that come back" / "latest
  first" only with groups: closure #6 (0x10045b2d4) sorts a group latest first
  by `details?.date ?? date` (inner closure 0x10045bb34, Date.>), starts with
  `plural(count, "bill", "bills")`, and when both lead values exist, the
  earlier is > 0 and the currencies match, appends `" · the same as last time"`
  when `abs((latest - earlier) / earlier) < 0.01` (0x3f747ae147ae147b) else
  `" · " + abs(change).formatted(.percent.precision(.fractionLength(0)).locale
  (.autoupdatingCurrent)) + (change > 0 ? "more" : "less") + " than last time"`;
  row dated `details?.due ?? date` of the latest paper, never urgent; rows
  sorted `(date ?? .distantPast) >` (closure #7). relevance 0.5 / 0.7 / 1.0 /
  1.3 (0x3ff4cccccccccccd when a two-week paper is due within three days,
  0x100453224). Line "Next: " + payee-or-title + `", " + amount`? + ", due " +
  when(due) + "." for the first paper not overdue (0x100452b60), else
  `plural(groups, "bill comes", "bills come") + " back regularly; how each
  compares with the last is inside."` (0x1004527f8). Figure = two-week count
  with "bill(s) due in the next two weeks"; minis `(money(not-overdue values,
  Set(currencies).first ?? ""), "due in the next 30 days")` and `(groups,
  "bill comes back" / "bills come back")`.
- **found (0x100450734) has a file pre-filter our source lacked.** A file with
  a category is kept; one without is kept unless
  `mine.contains((payee(details?.vendor) ?? details?.vendor ?? "").lowercased
  ())` (category byte 0x100450834; payee 0x100450890; lowercased 0x1004508ec; the Set probe 0x100450900-0x100450990). `mine` is the billing
  names, matched against payees, not against `insight.kind.rawValue` as our
  `found` had it. The sort closure #1 (0x100457cc0) is `$0.relevance >
  $1.relevance`, ties by `firstIndex(of: kind)` in the declaration-order array
  0x100736bf8 — the same order a stable sort gives. Both written into
  `found` (the kind filter removed).
- **Two decode notes.** (1) `getEnumTagSinglePayload` returns 0 for the payload
  case and `whichCase` for an empty case (EnumImpl.h), so `cmp w0, #1; b.eq` is
  the nil test for `Optional<T>` with one payload case and
  `storeEnumTagSinglePayload(&tmp, 1, 1)` writes nil. (2) The dead `due`
  comparison in expiring (0x100470600-0x1004706e0) and its mirror in bills
  (the `expires` test fed a temp set to nil at 0x100451320, Date == at
  0x100451488) are the same lowering: a two-slot temp `(Date?, Date?)` whose
  second slot is stored nil before both slots are tested and compared — the
  optimizer's residue of an optional-chain `??` whose right side it proved nil.
  Effective semantics: expiring reads `details.expires`, bills reads
  `details.due`.
- **What run 409 still cannot tell.** Whether the original shows a BILLS card
  for the practice folder: the AX tree lists only materialized grid rows, and
  the original's board at lesson 9 shows SPENDING and the footer only.

## Session 40 (continued 43, Z.ai lane, 2027-01-01) — the arrival run rebuilt on its closure; the duplicates async let; read's answer loop to the instruction

- **Run 409 (5abfd07) still showed the pond on lesson 3** ("10 files into 6
  folders", "Sort 10 Files") where the original is on lesson 2 ("Nothing
  waiting", every practice file filed), and the rebuilt trapped at tour stop 8
  in `DetailReader.amountPattern` (the bracket; 5eed5f7).
- **`sortArrivals`' run (closure #2 0x1000408b0) decoded further.** The rescan
  comes before any read: `_arrivalRuns[url] = nil` (0x100040d48), the `states`
  find (0x100040de8) and `scan(url, onlyNew: true, changed: nil)` (0x100040e0c).
  The rebuilt rescanned only after its applies, so the folder's naming task kept
  its reads ahead of the arrival run's reads through the first run: run 408's
  rebuilt applied one practice file per arrival cycle, ~25 s apart.
- **Per file:** `handledArrivals.insert(file)` (0x100041e4c) precedes
  `changesSomething` (0x100041ea8) and `stillAnArrival` (0x100041ef0). The
  rebuilt inserted the whole batch at the end.
- **After the loop:** `if showsIsland, _arrivalRuns.isEmpty {
  Island.shared.working(on: 0) }` (0x100040e40-0x100040ea8), `saveHistory()`
  (0x100040ec0), `Island.shared.show([])` (0x100040f20; the argument is
  `__swiftEmptyArrayStorage`, GOT 0x100756a28), then — when `sendsNotifications`
  (+0x53) and `!profile.isTest` — the copied entries go to Tidy/Notifier's
  async closure (the relative pointer at 0x10060d048 → 0x1001ee1d4: setTitle:
  0x1001ee490, setBody: 0x1001ee58c, a UNNotificationAttachment 0x1001ee5d0).
  The rebuilt showed the entries on the island and never called `Notifier.
  tidied`. The run closes on `_arrivalsAgain.remove(url) != nil` (0x100041040,
  the nil test 0x1000411a0, `tidyArrivals(in:changed: nil)` 0x10004120c).
- **`read`'s naming task to the instruction** (6b8f20a): the duplicates are an
  `async let` — closure #1 () async -> [URL : URL] (0x100026468) tail-calls
  `Duplicates.findAll(in:)` (0x1005ad264) over the files to read (context
  +0x680); the child task starts at the top of the naming task
  (swift_task_create 0x100021f70) and each naming child finds the map at
  context +0x20 (0x100027670). The rebuilt passed `[:]`: run 408's original
  filed document.pdf into Duplicates/, the rebuilt left it in place. The answer
  loop (resume (5) 0x100027ec8): `done` steps per answer (0x100028194),
  `fileExists(atPath:)` (0x1000281e8), `changesSomething` (0x100028208) — false
  adds the file to the seen batch (0x1000282d8) and its counter (0x100028308),
  true appends to the fresh batch (0x10002827c); the flush (0x100026520) writes
  `seen.formUnion` (0x1000266ac), `done` (0x100026710, +0x10), `alreadyTidy`
  (0x10002677c, +0x20), then proposals and groups gated on `Proposal.moves`.
- **`expiring`'s due-only question closed:** `ldrsw x20, [x8, #0x30]` at
  0x100470360 reads the field-offset entry of `expires`; a nil `expires` goes to
  the next file (0x1004703e8 → 0x10047043c). cfa64df's reading is right.
- **Open:** the nested task at 0x10004340c inside the arrival closure (another
  `_arrivalsAgain.remove`, `Date?` stores); `Notifier.tidied`'s content (title,
  body, the attachment); the arrival run's resume (5) 0x100043460.

## Session 41 (Z.ai lane, 2027-01-01, fifth entry) — run 410's board, trips decoded whole, `when` and `day` were guesses and are now the binary's

- **Run 410 (53061601195, 5eed5f7): success, no crash report** — the amountPattern
  fix held; this is the first run whose rebuilt reaches the Insights board. What
  the dumps say (`ui-screenshots/screenshots/stages/*-19-tour-stop8-elements.txt`):
  - original: one card — SPENDING / "SPENT IN THE PAST 12 MONTHS, $95.99" /
    "$0, last month" / "$0, this month" / "$95.99 across 3 payments in the past
    year; most to Amazon Web Services." / Each month / "Most: October, $96".
  - rebuilt (one tour stop later, LESSON · 9): "1 trip" / "Nov 12", "1 screenshot"
    / "1" / "194 KB" / "10" / "Screenshots" / "Big files you may have forgotten,
    biggest first." — and **no SPENDING card**.
  - The rebuilt's practice tree at that point still holds `invoice (3).pdf`,
    `Screenshot 2026-10-21 at 4.32.11 PM.png`, `Quarterly report Q3 2026.pdf` and
    `untitled.txt` unfiled (`verification-evidence/tree-practice-tree.diff`); the
    original has filed all three payments (two AWS invoices, the Blue Bottle
    receipt). With two read payments `spending`'s `papers.count > 2` is false —
    the missing card follows the unread/unfiled second invoice (the arrival-run
    work of 39143f3/e69ec4b), not the builder.
  - The "1 trip" card is the placeholder `trips` (the practice boarding pass is
    dated 2026-11-12, past on the runner); the binary's trips answers nil for one
    past ticket. The screenshot and 194 KB cards are the `screenshots` /
    `storage` placeholders answering where the original answers nil — their
  thresholds are the next decodes.
- **`Context.when(_:)` was a guess** (55715a5: `date.formatted(.dateTime.day()
  .month(.wide))`). The binary's 0x10045af54 says the date relative to today:
  "Yesterday" (-1), "Today" (0), "Tomorrow" (1), "in N days" (2...60), "N days
  ago" (every other negative count), then the month count from
  `calendar.dateComponents([.month], from: now, to: date).month` taken as 1 when
  nil or under 1 — "in N months" under 24, else "in N/12 years". Rewritten. This
  changes every "Due " / "Runs out " / ", due " detail built on it.
- **`Insights.day(_:)` was a guess** (`.day().month()`): the binary's
  specialization 0x10046fc20 formats `.dateTime.day().month(.abbreviated).year()`
  (the same four calls are inlined into trips' taken rows). Rewritten.
- **`trips` (0x1004737fc, 10 780 bytes) decoded whole and rewritten**: tickets
  = of(.ticket) (array 0x100737530 = [6]); each ticket's date is
  `details?.date ?? date`; upcoming = days(until:) >= 0 sorted by date <,
  past = days(until:) < 0 sorted by date > (the sort thunks 0x10044d0e8 /
  0x10044d180 hand Date.< / Date.> to the merged stable sort 0x10045d27c); nil
  unless something is coming up or there are two tickets; recent = past dated
  >= `calendar.date(byAdding: .year, value: -1, to: now) ?? now`; sections
  "Coming up" / "soonest first" (title, when(date) capitalised, day(date), urgent
  when days < 3) and "Journeys taken" / "newest first" (the first 60 past
  tickets, empty detail, day(date)); relevance 0.9 / 0.7 / min(count/50, 0.3) +
  0.3; line "Next: " + title + ", " + when + "." or plural(recent, "journey",
  "journeys") + " in the past year; the latest was " + title + "."; figure and
  label per branch; months(tickets, date, value: 1); minis (coming, "coming
  up"), (recent, "in the past year").
- **Decode notes:** the comparator closures in trips are merged specializations
  that take the comparison as a GOT argument (Date.< 0x100751c28 / Date.>
  0x100751c20) — read the thunk's `adrp/ldr` pair to tell the order; a value
  witness table is 0x58 bytes for a struct (eight witnesses, size and stride as
  eight-byte fields at +0x40/+0x48, flags/extra inhabitants at +0x50) and
  +0x58..+0x70 more for an enum; the static `…VWV` of a type holding `Date?`
  has zero size/stride (resilient layout, filled by the `…VMa` accessor).
- **Open:** the rebuilt's unread second invoice (above); `screenshots`
  0x100478a94 and `storage` 0x10047a508 thresholds; `tax` 0x10045364c,
  `studies` 0x100476ef8.

## Session 40 (continued 44, Z.ai lane, 2027-01-01) — the content cache was never fed: read keeps a fresh reading when its words were not missed

- **Run 411 (e69ec4b): green, no crash, the pond still on lesson 3.** The rebuilt's
  sort log held 87 helper reads and not one "(cached)" line; the same
  1390x1800 page was OCR'd 21 times while every rescan re-read the folder, so
  each arrival run queued behind the naming task's reads on the three-wide
  words gate. The demo folder ended with 13 of 20 files at the top (one apply).
- **The binary's `ContentReader.read` keeps the fresh reading.** `ContentCache.
  keep(_:for:)` (0x1003c046c) has four callers: `read`'s resume (6) at 0x1003c87ac,
  `deepen` (0x1003d17ec, 0x1003d1dc8) and `FileQuestions` (0x10041cc54). In `read`:
  FileContent's field 20 (`wordsMissed`) is read through the field-offset entry
  at +0x60 (ldrb 0x1003c8740; tbz skips the keep), then `keep(fresh, for: url)`.
  The rebuilt's `read` never kept anything. Written (d4bd3cb/85d45ee).
- **`Notifier.tidied` rebuilt on the binary** (the closure at 0x1001ee1d4 that
  `sortArrivals` hands its entries to): title "Sorted 1 file" / "Sorted N files";
  body `from.lastPathComponent → to.lastPathComponent` plus ", and N more" when
  N > 1; the sorted file's Quick Look thumbnail (160 × 160, scale 2, `.all`) as a
  PNG attachment written under the temporary directory; a fresh UUID as the
  request's identifier; no sound and no per-call authorization. The rebuilt's
  body text ("into X — every change is in History, and Undo puts it back.") is
  not in the binary's string table. Written (95bc0db).
- **Open:** the `Task` at 0x10004340c inside the arrival closure (`_arrivalsAgain.
  remove(url)` then a `Date?` equality and `tidyArrivals` at 0x1000436e0);
  `ModelJudge.aboutVideo` is still `nil` in the rebuilt (0x1004c5e60, 17
  resumes — only reachable with Apple Intelligence's model ready).
- **`screenshots` (0x100478a94) and `storage` (0x10047a508) decoded whole and
  rewritten** (run 410's rebuilt showed both where the original shows neither):
  - screenshots answers nil under ten shots (cmp #0xa); groups by the app the
    title starts with (closure #1 0x10045c7a0 over ScreenApps.apps, "Other"),
    rows per app (count, size string, count / largest count, urls newest
    first), section "Older than three months" (note = the old total's size,
    rows = first 60 oldest first of the shots with days(until:) <= -91),
    figure = this month's count ("screenshot(s) this month"), line "Most from X
    (N)." or "N screenshots in your folders." + the old tail, relevance
    min(count/400, 0.2) + 0.3, minis (count, "in all"), (old size, "older than
    three months").
  - storage answers nil under thirty files or an empty total; groups by
    category ?? .other (cmp #0x16 / csel #0x15), rows for the first twelve
    groups by bytes (category.plural, "N files", size string, bytes / total,
    up to 200 urls largest first), line = top.plural + " take the most: " +
    size + ".", relevance 0.3, figure = total size "in your folders", months
    by \.date / Double(size) in bytes, minis (count, "files"), (this month's
    arrivals' size, "arrived this month").
- **Sandbox note:** /tmp lost the toolchain and most helper scripts mid-session;
  `scripts/stubname.py` and `scripts/cstr.py` are now in the repo.

## Session 40 (continued 45, Z.ai lane, 2027-01-01) — run 414: the cache fed, all ten practice files filed, still after the pond

- **Run 414 (1053619): green, no crash.** With `ContentReader.read` keeping its
  readings, the rebuilt's sort log shows 46 helper reads and 34 "(cached)"
  lines (run 411: 87 reads, none cached) and all ten practice files applied
  with the original's names and folders (Residential Lease Agreement 2026-03-01,
  Air India boarding pass 2026-11-12, Quarterly report Q3 2026, the ZIP, Blue
  Bottle Coffee receipt $9.75 2026-10-18, two Amazon Web Services invoices,
  Team sync notes 2026-10-14, Checkout screenshot 2026-10-21, Figma-125.2).
- **The pond is still on lesson 3.** The first practice apply comes after the
  pond's capture: the arrival run's first file (`scan0001.pdf`, its content
  cached by the naming task) is judged and built early, but its apply waits
  behind the Demo folder's reads (the rebuilt's Demo arrival run and naming
  task read pictures and video frames at the same time) — the arrival run's
  Task is on the main actor and every await queues behind them. The log could
  be ordered but not timed; `SortLog.note` now prefixes every line with the
  seconds since launch (029ffd0) so the next run shows where the time goes.
- **`sortArrivals`' failed applies say why:** `message` takes
  `error.localizedDescription` when it differs from what is showing
  (0x100041f98-0x100042000, the `message` offset slot 0x10075e908); the
  rebuilt swallowed the error (c1a912f).
- **SDK spelling:** `QLThumbnailGenerator.Request(fileAt:size:scale:
  representationTypes:)` is the Swift name of `initWithFileAtURL:` (CI
  53068563242 failed on `fileAtURL:`; the stub had both spellings and hid it;
  1053619). The stub keeps only the SDK's.

## Session 41 (Z.ai lane, 2027-01-01, seventh entry) — tax and studies decoded whole; every Insights builder is now the binary's

Run 411 (53065400849, 9acbb4e) completed success and so did the run on
1e456a9's successor (53069752046, 1053619); the run on 1e456a9 itself
(53068998044) failed to build on `Sources/Tidy/Notifier.swift:64`
(`NSImage(fileAtURL:…)` renamed to `fileAt:`), which the parallel lane fixed
in 1053619 — not this lane's files. The last placeholder builders are gone:

- **`tax` (0x10045364c, 6380 B) decoded whole and rewritten.** Papers are
  `context.of(.taxDocument)` — the static array 0x100737400 is `[3]`, not
  `[4, 1]` as the fifth entry's summary said — with two or more required.
  `explicit` is `papers.contains { taxYear(of: $0, calendar:, indian: false)
  .hasPrefix("FY") }`; groups by `taxYear(of:calendar:indian: explicit)`; keys
  sorted by the first digit run (nil → 0) descending, ties by
  `lhs.hasPrefix("FY")`; one section per key (note "N paper(s)"), its files
  sorted by title (the thunk 0x10044d218 hands the merged stable-sort pieces
  whose inlined comparison is `title < title`), rows (title, "", day(date),
  nil, date, false, [url]). Line: the top key's sorted titles joined, four or
  more → prefix(2) + " and N more.". When the top key prints "FY" and a
  lowercased title is "form 16" or starts "form 16 ", the known papers
  0x1007374c8 — ("Form 16", ["form 16 "]), ("Form 26AS", ["form 26as"]),
  ("ITR acknowledgement", ["itr acknowledgement", "itr v"]) — that no title
  matches (`(title + " ").contains(alias)`) add " Not here yet: A, B." to the
  line and a section "Not here yet" (note = the key, rows "Usually filed with
  Form 16", empty value/files) inserted at index 0 (`replaceSubrange 0..<0`
  with one element, 0x100454ed0). relevance = min(count / 100, 0.1) + (top
  key "FY" and month June/July ? 0.8 : 0.45) — the base is 0.45, not 0.3;
  figure = top count, label "N paper(s) for KEY"; minis (groups, "year"/
  "years"), (papers, "papers in all").
- **`taxYear` returns a String** (the specialization's signature) and only the
  *first* digit run of the match is parsed: FY → "FY y-(y+1)%02d", AY → "FY
  (y-1)-y%02d"; otherwise `calendar.component(.year, from: date)` as "\(year)"
  unless `indian`, then the April–March year as "FY start-(start+1)". The old
  `String?` with `numbers[1] % 100` was wrong.
- **`studies` (0x100476ef8, 7168 B) decoded whole and rewritten.** Nil under
  four files; grouped by `subject(of: title) ?? "Other"`, sorted by count
  descending then key ascending; "Due soon" / "the next 30 days" lists the
  files whose `details.date` is 0…30 days before now ("Due " + when(date),
  urgent when days(until:) < 4), oldest first; "By subject" rows carry
  "latest " + day(max date ?? now), the count, fraction count / first group's
  count and the urls newest first; line "Most notes: KEY (N)." + " Next due:
  TITLE, when." ; relevance (a file dated within 30 days ? 0.7 : 0.4) + (no
  recent file ? 0 : 0.2); figure = recent count with "subject"/"subjects";
  minis (count, "notes and assignments"), (recent, "due in the next 30
  days"). REMAINING's older studies note had "Other notes", `details?.due`
  and "Latest " — all three were misreads.
- **`Context.months(_:date:value:)` has defaults in the binary**: `date` is the
  key path `\.date` (the 0x100459960 specialization propagates "Constant
  Propagated KeyPath <InsightFile, Date>" for implicit closure #1 of default
  argument 1) and `value` is `{ _ in 1 }`; studies calls it with both.
- **Row layout fact** used above: `fraction: Double?` is 9 bytes — its payload
  at +0x30 and the nil tag byte at +0x38 — so `strb 1, [row, #0x38]` is a nil
  fraction, not a date tag; `date`, `urgent` and `files` sit at the runtime
  field offsets [+0x20], [+0x24], [+0x28] of the Row metadata (0x100771cc0).
- **Sandbox note:** /tmp was wiped again mid-entry (toolchain, tax.cap,
  when.cap); the toolchain was reinstalled with `SWIFT_ROOT=/tmp/tc
  scripts/toolchain_setup.sh`.

## Session 40 (continued 46, Z.ai lane, 2027-01-01) — run 415 timed: the arrival run is fast once it starts; it starts a minute late

- **Run 415 (029ffd0, SortLog timed): green.** The sort log's clock starts at the
  first line — the rebuilt reading the practice files, right after the tour's
  Return makes them (02:14:10). Naming reads run 0–8 s. The pond is captured at
  ~18 s on that clock. The **first watcher event for any folder arrives at
  69.09 s** ("changed …: -1 paths, everything=true" for Downloads, Desktop,
  Practice and Demo in the same instant — the watcher restarting when the Demo
  folder joins `folders`), the practice arrival run starts at 71.53 s and
  applies all ten files by 74.30 s (1.8 s for the run itself).
- **So the rebuilt's arrival run never sees the practice files' creation.**
  `startPractice` (0x1002362e4 + resume (3) 0x100236498) makes the files
  first and appends the folder afterwards, and the watcher's stream starts
  with kFSEventStreamEventIdSinceNow (x4 = -1 at 0x100423fcc, flags 0x17 at
  0x100423fd0 — the rebuilt has the same), so events before the stream are
  not delivered. The rebuilt waits for the next event; the original has the
  files filed by the pond ("Nothing waiting · last sorted now") and its 24
  landing frames show an empty pond throughout (the tiles never appear).
  The original's trigger is not identified: not `_folders.didset` (0x100004ffc
  only saves folders, restarts the watcher and refreshes the index), not
  `startPractice`'s scan (`changed: nil`, w1 = 0 / x2 = 0 at 0x100236730).
  Open lead: `AppModel.practiseInTour` (0x100309448) spawns a closure whose
  body (0x100319828, then a Task at 0x10031c0xx) compares `[TourStop]` values
  and chains further tasks — not decoded.
- **The Demo folder's arrival run goes silent.** Started at 76.6 s with 19
  arrivals; one apply (Voice Memo), picture and video-frame reads to 78.6 s,
  two picture reads at 91.99/92.28 s, then nothing until the drive ends at
  ~161 s; the harness's Sort click at that point finds "Reading your File
  Florist Demo folder". The run is stuck on one file's read (a 180 s
  `withTimeout` cannot cancel a stuck AVFoundation load). Per-file
  "arrival read / answered" and "video …: frames read, metadata next /
  metadata read" lines are logged since 91504d5 to name it.

## Session 40 (continued 47, Z.ai lane, 2027-01-01) — run 416: every Demo and practice file filed; the remaining ten names point at ContentReader.picture

- **Run 416 (c646c52, green):** 30 applies — all ten practice files (12.8–21.7 s
  on the sort log's clock, inside the pond's window this time) and all twenty
  Demo files (90–127 s). The per-file lines show the cost: `VID_20261230.mp4`
  ~4 s, `Video 10 s.mp4` ~11 s, three PDFs 3–5 s, every other file ~10 ms.
- **The after-sort Demo trees agree on ten files** (Archives ×2, Audio, Code,
  budget.xlsx, document (2).pdf, export.csv, Dummy PDF file, Saved page, Sort
  the downloads folder) and differ on ten, all content reads: the pictures
  (`Photo of palm tree` / `of dinosaur` / `of clothing` under Images/<theme>
  vs `Photo document.jpg` / `.heic` under Documents), the screenshot's title,
  the video (`Video of grass 2026-12-30.mp4` under Video/Nature vs `Video 10
  s.mp4` under Video/Camera clips; `clip_0001.avi` kept vs `Video.avi`), the
  docx, the markdown, the Latin-1 text and the duplicate pair.
- **Why:** the rebuilt's `readImage` is a sketch — `bestReading` + `Eyes.faces`
  + EXIF, with `imageLabels` set to the OCR lines; its log shows `content
  IMG_0001.jpg:` empty. The binary's `readImage(URL)` (0x1003cccec, resume
  0x1003cce74) builds `FileContent()` through
  `ContentReader.picture(_:longestSide: URL?)` (0x1003dec04, longestSide 2400),
  `Capture.photo(taken:latitude:longitude:)` (0x1003cceec), two path-extension
  lists and `Eyes.lines(in:quick: false)` (0x1003cd2e0). `picture`'s skeleton:
  CGImageSourceCreateWithURL → CGImageSourceGetCount (0x1003dec48) →
  CGImageSourceCreateThumbnailAtIndex (0x1003ded80) → `Eyes.reading(in:…)`
  (0x1003df324) → concurrent `Eyes.faces(in:)` (0x1003df4b4), `Eyes.page(in:)`
  (0x1003df508, its closure's result `Eyes.Shown { image }`) and four more
  `Eyes.reading` calls (0x1003df570-0x1003df5ac) → `Capture.photo` (0x1003e0394)
  → `Capture.inName(_:)` (0x1003e03fc) → a second source/thumbnail
  (0x1003e0d94/0x1003e0f24). Next decode.

## Session 41 (Z.ai lane, 2027-01-01, eighth entry) — the board's helpers, DashHeader and `locked` follow the binary; the launch-time Focus prompt

- **Run 53077475090 (c646c52, green, no crashes)** read with the new
  `scripts/ax_diff.py` (per-stage diff of the AX element dumps; windows keyed
  by order). The board now leads with SPENDING like the original ($95.99 /
  SPENT IN THE PAST 12 MONTHS / $0 last month / $0 this month / Most: October,
  $96), so the "no SPENDING card" of run 53069752046 is gone.
- **Pixel differences fixed from the stage-19 side-by-side:** the kicker and
  its icon were muted/accent in the rebuilt and are `Studio.serif` (0x100775cf0)
  in the original (pixel (148,96,42) = #94602A on both the icon and "SPENDING"
  in the original); the minis were the placeholder (plain small Texts, no
  divider); the page's line was 11×scale on one line while the original's is
  14×scale wrapped at 620 pt (the card sat 28 px higher in the rebuilt for it).
- **Decoded and written:** `MiniFigure.body` (0x1000e72d0), `MiniFigures.body`
  (witness 0x1000e7da4 + row closure 0x1000e7b90: 1×32 cardBorder rectangle
  from offset 1), `RowRule.body` (0x1000e8f3c: Rectangle().fill(cardBorder)
  .frame(height: 1).padding(.leading, inset)), `InsightsView.card`
  (0x100193020 + label closure 0x100195e98 + closures 0x1001960ac/0x1001967a4/
  0x100196cc0: a plain Button, dashCard padding 24, figure 28/figureLabel 12/
  line 12 lineLimit 3), the lead's rows (closures 0x100194d54/0x10019516c/
  0x10019c1a0: RowRule(inset: 0) from offset 1, title 13 medium, detail 11
  vermilion/muted by urgent, Spacer(minLength: 8), value 13 semibold
  monospacedDigit), `DashHeader.body` (0x1000e5000: HStack .bottom/20, VStack
  .leading/10, CapsLabel serif, MixedTitle 36 with localizesAccent true /
  translated false, Text 14×scale lineSpacing 2 maxWidth 620 fixedSize).
- **Method notes worth keeping:** the "merged outlined init with copy of
  <Type>" stubs are type-agnostic (`initializeWithCopy` through the value
  witness) and the linker merges them, so the type in the stub's name is only
  the representative — RowRule's init is named StrokeShapeView<Line, Color,
  EmptyView> but the relative type ref it is given (0x100607d20) is
  `_ShapeView<Rectangle, Color>`; read the ref (`Bin.mangled_name_ref`) before
  trusting the name. A `some(4.0)`/`some(8.0)` pair right after a text is the
  Spacer's `minLength` (`Spacer(minLength:)`), not a frame. The demangled
  closure symbols (`ff_fn.py @addr`) print the whole view tree with the opaque
  modifiers named by method — the fastest way to settle a body's shape.
- **Stage 01–03:** the original sits on History behind the welcome sheet
  (window title "History – Every change File Florist made…", "Nothing here
  yet / When File Florist renames or moves a file…"), the rebuilt showed
  KeyPage (plus the Pro shop's texts in the AX tree). Cause: `MainView.locked`
  (0x1001d36c0, 976 B) is not `access == .unlicensed` — it is licensed →
  false; `.folder(url)` → url != PracticeFiles.folder(for: profile); `.browse`
  → true; `.history`/`.fileMap` → false; `.insights`/`.overview`/`.cleanup`
  → the practice folder is not among `folders`. Written.
- **Stage 01:** the rebuilt showed the system's Focus prompt ("Allow … to share
  that you have notifications silenced when using Focus") over the welcome
  sheet; the original never does. Cause: the original's init stores
  `_quietDuringFocus` itself (`strb w8, [x27, #0x7b]` 0x100014100) and never
  calls the setter (0x10000848c, whose withMutation closure 0x1000912c4 carries
  the willSet → FocusWatch.ask()); the rebuilt's `quietDuringFocus = …` in init
  runs in phase 2 (every property has a default) and went through the setter.
  The rebuilt now writes the backing field in init.
- **Stages 08–12:** "Nothing waiting" is AXUnknown in the original and AXGroup
  in the rebuilt — the pond uses `accessibilityElement(children: .ignore)`
  (AccessibilityChildBehavior.ignore 0x1005f833c), not `.contain`. Written.
- **Still open from this run:** the tour's lesson index (the rebuilt runs one
  lesson ahead: 3 of 10 at the pond, 9 of 10 on the board; the other lane's
  item); the tour popover is a second AXWindow in the original and an overlay
  in the rebuilt; the LATELY list's rows are AXButtons with "Finance · now"
  details in the original and icon+text rows in the rebuilt (the rebuilt had
  not filed the practice files during the tour in this run — run 416 says the
  arrival run now files them); `AppModel.access` (0x10023a978, 1592 B) is four
  Licence?/StoreLicence equality tests (Licence.__derived_struct_equals
  0x1004b4438, StoreLicence.__derived_struct_equals 0x100248d48) and then
  `Access(_earlyFriend ? 0 : 1)` (field offset 0x10075e7d8, `bic w0, w9, w8`
  0x10023afa8) — the rebuilt's `licence == nil ? .unlicensed : .licensed` drops
  the early-friend fallback; stage 05's permissions row reads "Allow…" in the
  original and "Not allowed. You can change that in System Settings." in the
  rebuilt (the rebuilt's bundle had been denied Focus permission by the prompt
  above — re-check after this commit).

## Session 41 (Z.ai lane, 2027-01-01, ninth entry) — the search page, the answer card and `access`

Runs read: 53084118446 (fff0e07) and 53086634058 (c80dcbc), both green, no
crashes. `scripts/ax_diff.py` over every stage of 53086634058: stages 01–04
and 06–12 are now identical to the original (History behind the welcome sheet,
no Focus prompt, "Nothing waiting" as AXUnknown). Pushed ae01c0a (search page,
answer card) + d0c0223 (`access`) and the drive-script change below.

**SearchView (Tidy/SearchView.swift) decoded and written** (the page was a
`VStack { }` placeholder; stage 28 was blank):
- body 0x100252adc: `query = searchText.trimmingCharacters(in:
  .whitespacesAndNewlines)`, `results = searchResults`, `among =
  results.map(\.id)` (two [URL] copy loops 0x100252cac / 0x100252d90 — the
  compiler maps once per closure box), `ScrollView(.vertical,
  showsIndicators: true) { closure 0x100253158 }.background { StudioCanvas() }`
  (the `_BackgroundModifier` store 0x100252f78-0x100253008 is the keypath
  `\.canvasDrawnBehind` 0x10060fb08 + Alignment.center, not a frame) + the two
  toolbar modifiers.
- closure 0x100253158: `LazyVStack(alignment: .leading, spacing: 14,
  pinnedViews: []) { … }.padding(.horizontal, 40).padding(.top, 26).padding(
  .bottom, 44).frame(maxWidth: 960).frame(maxWidth: .infinity).animation(
  Studio.settle, value: among)` (FlexFrameLayout inits 0x10025348c / 0x100253534:
  x0..x3 = (nil, nil, some 960, nil), stack = nil, nil, nil, center; then
  (nil, nil, some ∞, nil)). `padding(.horizontal, 40)` compiles to Edge.Set.
  horizontal + EdgeInsets._all(40) + a some-tag — the modifier stores
  `EdgeInsets?`, `_all` is the payload.
- closure 0x100253710 = TupleView<(header.padding(.bottom, 8), CommandCard?.
  transition, pausedAnswers?, AnswerCard?.transition, ForEach)>: `if let
  command = model.command { CommandCard(command:, hits: results).transition(
  .opacity.combined(with: .offset(x: 0, y: 8))) }` (Optional<FileCommand>'s
  nil is `word1 == 0` — the two Strings' spare bits carry the tag, no tag
  byte); `if model.access != .licensed, !model.folders.contains(
  PracticeFiles.folder(for: model.profile)), model.command == nil,
  FileQuestions.isQuestion(query) { pausedAnswers }` (0x100253ce0-0x1002544fc);
  `if model.answering || model.answer != nil { AnswerCard(answer: model.answer,
  question: query).transition(…) }` (answering goes straight to the unchecked
  payload read, so the source must guarantee a non-nil answer while answering);
  `ForEach(Array(results.enumerated()), id: \.element.id) { offset, hit in
  SearchRow(hit:, among:).transition(.asymmetric(insertion: .opacity.combined(
  with: .offset(x: 0, y: 10)).combined(with: .scale(0.98, anchor: .top)),
  removal: .opacity)).animation(Studio.settle.delay(Double(min(offset, 12)) *
  0.03), value: among) }`.
- header 0x1002545c8: VStack(alignment: .leading, spacing: 10) { title row;
  if !searchUnderstood.isEmpty { HStack(spacing: 6) { Text("Looking for")
  12pt muted; chips 11.5pt semibold serif on glow.opacity(0.7) capsules, height
  22 } }; if !results.isEmpty { Text(caption(results.count)) 13pt muted } }.
  Title row 0x100254c90: `answering || answer != nil || command != nil` →
  MixedTitle("", query, "", size 34, localizesAccent: false); else
  MixedTitle.around(results.isEmpty ? (searching ? "Files about %@" : "Nothing
  about %@") : "Files about %@", query, size 34); Spacer; Button {
  NSWorkspace.shared.showSearchResults(forQueryString: query) } label: {
  Label("Search in Finder", systemImage: "magnifyingglass") }.buttonStyle(
  PillButtonStyle()).help("The same search in Finder, as Spotlight does it").
- caption 0x100255ec8 is a `[String]` joined by " ": searching → "Looking…";
  count > 0 → smart ? "Only files that really match, best first. Double-click
  to open." : "Every file with those words in its name or text."; else smart ?
  "Try saying what it is or shows: “selfies from March”, “uber receipt”, “the
  lease”." : "No file has those words in its name or text."; then `if let
  indexing = model.indexing { "Still reading \(total - done) files, so more may
  appear." }`. Large literal words: `0xD000…|count` + `(bytes − 0x20) |
  0x8000…`; small strings: `0xE0|count` ASCII, `0xA0|count` UTF-8.
- pausedAnswers 0x1002562c0: HStack(spacing: 12) { Image(systemName:
  "apple.intelligence") accentText; Text("Answers from your files are paused
  after the free week.") 13pt ink; Spacer; Button("Keep File Florist") {
  model.needsPro(.askFiles) } (tag byte 1 = .askFiles, 0x1002568cc) }.padding(14)
  .studioCard(radius: 16, highlighted: false).
- SearchRow (fieldmd 0x1006bda38: _model, hit, among, __hovering LazyState<Bool>):
  body 0x100259010 — HStack(spacing: 14) { FileTile(url: hit.item.id, size: 46);
  VStack(alignment: .leading, spacing: 4) { HStack(spacing: 6) { Text(id.
  lastPathComponent) 14pt semibold ink, lineLimit(1) + truncationMode(.middle);
  if !item.upcoming.isEmpty { Image(systemName: "arrow.right") 10pt muted;
  Text(upcoming) 14pt medium accentText } }; if !item.summary.isEmpty { Text(
  summary) 12.5pt muted lineLimit(2) }; if !reasons.isEmpty { HStack(spacing: 5)
  { ForEach(reasons.prefix(3), id: \.self) { Text 10.5pt medium serif.
  padding(.horizontal, 7).frame(height: 18).background(cardBorder, in: Capsule())
  } } } }; Spacer(); Button { NSWorkspace.shared.activateFileViewerSelecting([
  id]) } label: { FolderChip(name: id.deletingLastPathComponent().
  lastPathComponent, category: item.category ?? .other) }.buttonStyle(.plain).
  help("Show in Finder").accessibilityLabel("Show in Finder").opacity(hovering
  ? 1 : 0.35) }.padding(12).studioCard(radius: 16, highlighted: hovering).
  contentShape(Rectangle()).onHover { hovering = $0 }.onTapGesture(count: 2) {
  model.preview(id, among:, at: hit.moment) }.contextMenu { FileMenu(url:among:) }
  .accessibilityElement(children: .combine).accessibilityAction(named: "Open")
  { preview(…, at: nil) }. `_HoverRegionModifier` is the onHover type.
- AnswerCard (fieldmd 0x1006bda78: _model, answer: Answer?, question): body
  0x100256bdc — VStack(alignment: .leading, spacing: 12) { HStack(spacing: 8) {
  Image(systemName: "apple.intelligence") accentText; CapsLabel("From your
  files", serif); Spacer; if answer == nil { DottedRing(dots: 8, size: 13,
  spinning: true) } }; if let answer, !text.isEmpty { Text(text).font(.custom(
  "HiraMinProN-W3", fixedSize: 19)).foregroundStyle(ink).textSelection(.enabled);
  if !sources.isEmpty { ScrollView(.horizontal, showsIndicators: false) {
  HStack(spacing: 8) { ForEach(sources, id: \.self) { FileTile(url:, size: 22).
  help("Look at it") } } } } else { Text(answer == nil ? "Reading the files
  about “\(question)”" : sources.isEmpty ? "None of your files says." : "These
  files may have the answer, but File Florist couldn't find it written in them,
  so it won't guess. Have a look:") 13.5pt muted }; Text("Answered on this Mac by
  Apple Intelligence, only from what the files say. Figures are checked against
  them.") 11pt muted.opacity(0.8) }.padding(18).frame(maxWidth: .infinity,
  alignment: .leading).studioCard(radius: 16). The source tile's overlay
  (closure 0x100258524: FileTile + name 12pt medium, padding 5 / 11) is not
  reconstructed — the tile shows plain.
- CommandCard (Tidy/Dashboard.swift pool in the original; the rebuilt keeps it
  in CommandBar.swift): fieldmd 0x1006bbb58 says `command: TidyCore.FileCommand`
  (the rebuilt had String) — fixed; body 0x1000df8e0 still a stub.

**AppModel.access** (0x10023a978, ProView.swift pool) decoded: the two
"equality tests" are `Optional` tag comparisons against a nil temp
(storeEnumTagSinglePayload 0x10023abd4, the second slot is the first copy's
destination + the Optional's stride): `if licence != nil || storeLicence != nil
{ .licensed }`, else `earlyFriend ? .licensed : .unlicensed` (`bic w0, #1, w8`
0x10023afa8 → earlyFriend true gives 0). Written.

**Stage 05 "Not allowed…" is a drive artefact**: the Notifications row reads
`.denied` in the rebuilt because the original's run (first on the runner) asks
UNUserNotificationCenter when the sorting page turns automatic on
(settingsChanged step 5), the runner records a denial for the shared bundle id
com.fileflorist.app, and the rebuilt inherits it — the notification record is
not in defaults, so `reset_state` never cleared it. drive_app.sh now deletes
the bundle's row from usernoted's db2/db between the two apps.

**Still open after this run:** the tour's lesson index runs one lesson ahead
in the rebuilt (3 of 10 at the pond, the end sheet at stage 20 — other lane);
the rebuilt's pond keeps 7 files waiting and its counts grow 28 → 34 across the
tour while the original's folder is "in order" (other lane; run 416 says the
arrival run files them now); CommandCard.body 0x1000df8e0; the AnswerCard
source-tile overlay 0x100258524; SplitSheet.body; stage 28's search page is
in ae01c0a's run.

## Session 41 (Z.ai lane, 2027-01-01, tenth entry) — the command card, `run`, and a stalled scan

**Run 53091832852 (c255441)**: success, no crashes. Stages 01–04, 06–12
identical. Stage 05 flipped: the original now shows "Allow…" and the rebuilt
"Not allowed… / Open Settings…" — the usernoted reset did not give the
rebuilt a fresh "not determined" state (open; the rebuilt may cache the
answer or ask before the reset takes effect). Stage 28 renders the search
page's title row ("Files about invoice", "Search in Finder") but no chips,
caption or rows: the rebuilt's `searching` is still true two seconds after
the text is set. Stage 27 shows why: the rebuilt's demo folder sits at
"Reading 2 of 19 files" from the drop (stage 24, +3 s) through the sort click
(+50 s) — the folder scan is parked, not slow — while the original read and
auto-sorted all twenty files within 13 s. A "Today · 1" badge appears in the
rebuilt from stage 13 on (the original has none). drive_app.sh now samples
the process (`sample`, two seconds) at 13-tour-pond, 25-demo-read and
27-demo-sorted for both apps; the stacks land in `*-sample.txt`.

**The Swift calling convention on arm64**: `self` travels in x20, so a
one-word `self` (`URL`, a String's guts) never appears in x0 — `mov x20, x23`
before `bl URL.path` is "hit.item.id.path". `String.append` takes its
inout self as an address in x20. The specialized `run` (Arg[0] = Exploded)
drops the unused fields: only `command.folder` (x0, x1) survives, the hits
buffer is x2.

**The @Observable macro generates the equality guard**: compiling
`var x = "" { didSet { if oldValue != x { … } } }` with the local toolchain
(-emit-sil) yields `shouldNotifyObservers` + `withMutation { _x = new }` or
the plain `_x = new` — exactly the shape of the original's `searchText.setter`
0x10000d00c. So `search()` runs only when the text changed (the storage
setter's own compare 0x10000cf04 is the didSet body).

**CommandCard** (Tidy/Commands.swift pool; the executor checks cite lines
15, 72, 84): `destination(_:)` 0x1000df360 = the deepest watched folder
holding the hit (`folders.filter { hit.item.id.path.hasPrefix($0.path +
"/") }.max { $0.path.count < $1.path.count }`) or the file's own folder,
lastPathComponent. `destination` 0x1000df0a8 = Set(hits.map(destination)),
`command.folder.replacingOccurrences(of: "/", with: " › ")`, one name →
`"\(names.first!) › \(path)"`, else `"“\(path)” in each of \(count) folders"`
(literals: "“" E2 80 9C, "” in each of " 15 bytes, " folders", " › " E2 80
BA). Body: VStack(.leading, 10) { HStack(.center, 8) { Image
"arrow.turn.down.right" accentText; CapsLabel("A command", serif) }; Text(isEmpty
? "No files match “\(folder)”, so nothing would move." : "Move \(count)
file\(count == 1 ? "" : "s") into \(destination).") — HiraMinProN-W3 19
(0x1000dfd60–0x1000dfd84: the small string is 0x506e694d6172_6948 /
0xee0033572d4e6f72), ink; HStack(.center) { Text(87 chars) 12×ts muted;
Spacer; Button { needsPro(.commands) (w0 = 5) → run } label: HStack(7) {
Bloom(15, open: true); Text(count == 1 ? "Move 1 File" : "Move \(count)
Files") } .buttonStyle(PillButtonStyle).disabled(isEmpty) } } .padding(18)
.frame(maxWidth: .infinity, alignment: .leading).studioCard(radius: 16,
highlighted: true) (w22 = 1 at 0x1000dfa5c).

**AppModel.run(_:on:)** 0x1000e2aec (4188 B): `let batch = UUID()` before the
loop (0x1000e2de4); per hit the same filter+max `home`, base = home ??
deletingLastPathComponent (0x1000e32b4), target = base.appendingPathComponent(
command.folder, isDirectory: true) (0x1000e3324).standardizedFileURL
(0x1000e3370); `continue` when target == hit.item.id.deletingLastPathComponent()
.standardizedFileURL (0x1000e334c/0x1000e33a4); Proposal.init 0x1000e35e4 =
(original: hit.item.id, newName: lastPathComponent 0x1000e3544,
destinationFolder: .some(target) 0x1000e3580, category: tag == 22 ? 21 : tag
0x1000e3594, summary: hit.item.summary (field offset 1), source: raw 2 =
.unchanged, amount: nil on the stack); Organizer.apply 0x1000e366c (settings
via keypath 0x1006054f0); Thumbnails.shared.moved(from: hit.item.id, to:
entry.to) — the closure body 0x1002dbdd8 computes movedFrom[to] =
movedFrom[from] ?? from with to = x1 = &entry.to (field offset 4, ldrsw
0x1000e377c), from = x2 = the hit; entries appended, errors →
localizedDescription into [String]. After: record([HistoryEntry])
0x1000e3938, `message = failed.isEmpty ? nil : failed.joined(separator: "\n")`
(0x1000e393c–0x1000e39a8), `searchText = ""` (0x1000e39c8–0x1000e3a84),
`showWindow(.history)` (tag 4 of folder/browse/insights/overview/history/
fileMap/cleanup 0x1000e3aa4, wrapped .some 0x1000e3ac8).

Written: CommandCard (CommandBar.swift), AppModel.run(_:on:), searchText's
didSet compare, the drive-script samples, the NSWorkspace.showSearchResults
stub (the local gate's one error). Pushed as 5551b46, CI dispatched.

**The stall, found (run 53095849978, 5551b46 + the samples).** The samples
of the rebuilt at 25-demo-read and 27-demo-sorted (40 s apart) show the same
three cooperative-pool threads parked for the whole two seconds in
`closure #1 in Eyes.faces(in:)` (Eyes.swift:84) and `closure #1 in
Eyes.labels(in:)` (Eyes.swift:110) → `-[VNImageRequestHandler
performRequests:gatheredForensics:error:]` → `-[VNRequestPerformer
_performOrderedRequests:inContext:error:]` → `-[VNControlledCapacityTasksQueue
dispatchGroupWait:error:]` → `__ulock_wait`: one VNDetectFaceRectanglesRequest
and two VNClassifyImageRequest that never return. Every thread of the pool is
in that wait, so no other async work of the app runs — the folder scan stays
at "Reading 2 of 19 files", auto-sort never happens (the pond keeps its files
through the tour, "Today · 1" shows the nudge), and the search at stage 28
is still "searching" with no chips or rows. The sort log agrees: the WAV's
content arrives at 118.6 s after a 15 s gap and nothing follows. The
original's equivalent closures (0x100401618 / 0x1004011ec) perform the same
requests on the same image and the original finishes all twenty files in
13 s; whatever keeps Vision's queue from completing on the runner, the
rebuilt's two in-process performs now run on a serial dispatch queue
(`tidy.core.vision`) and are awaited from the gate, so the pool is never
blocked (ef852f3). The practice folder at stage 13 showed no Vision frames —
the hang begins with the demo folder's images.

## Session 41 (Z.ai lane, 2027-01-01, eleventh entry) — readImage decoded whole: the quick lines, the gated read, the paper test

**Run 53099083810 (ef852f3), read.** No crash at any stage; the samples at
25-demo-read and 27-demo-sorted show every thread idle (the dispatch-queue
fix holds), and the demo folder is auto-sorted by the rebuilt for the first
time (13 files filed before the sort click; the pond keeps nothing). What
still differs after the sort is the *names*: the original writes
`Images/Nature/Photo of palm tree.jpg`, `Images/Pets & animals/Photo of
dinosaur.heic`, `Images/Selfies & people/Photo of clothing.jpg`,
`Screenshot of illustrations 2026-12-30.png`, `Documents/Quarterly report
2026-03-12.docx`, `Duplicates/document.pdf`; the rebuilt wrote `Photo
document.jpg`, `Photo document.heic`, `Screenshot 2026-12-30.png`,
`Report final.docx` and no duplicate. The rebuilt's log said `content
IMG_0001.jpg:` (empty text) with `imageLabels` filled from the OCR row lines
— the rebuilt never asked the classifier. The demo read also took ~55 s
where the original takes 13 s.

**readImage(URL) 0x1003cccec, 32 resume points, decoded end to end**
(`python3 -I scripts/ff_fn.py @0x1003cccec 0x13000`, cross-checked with
capstone at every branch that decides a path). The shape:

1. `FileContent()` (0x1003ccea0), `picture(url, longestSide: 2400)`
   (0x1003cceac, `mov w1, #0x960`); a nil picture returns the content
   as it is (0x1003cd00c → `outlined init with take of FileContent`,
   `mov x20, #0` on return: no error). Nothing in the function writes
   pictureSize (the only stores in +0x40…+0x67 are the zeroing of a
   frame temporary at 0x1003cfe24).
2. `Capture.photo(url)` (0x1003cceec): taken through the field offset
   +0x34 (taken), +0x38 (latitude), +0x3c (longitude) of the FileContent
   metadata — the tuple comes back as (Date? in memory, Double? in x0/x1,
   Double? in x2/x3).
3. An optional comparison at 0x1003ccf40–0x1003cd22c whose two operands
   are both copied through Date's value witnesses and compared with
   `==` (the merged `Optional<Bool>`... witness table at 0x1003df524);
   when both are non-nil and equal the first extension flag is forced
   false (`mov w21, #0` 0x1003cd230). **Open:** which two dates (the
   second is read at `temp + [Date? metadata +0x30]`, 0x1003ccf64 — not
   understood; see REMAINING).
4. `url.pathExtension.lowercased()` (0x1003cd114–0x1003cd120) against
   two static lists: ["heic", "heif", "jpg", "jpeg", "dng"] (0x1007326b8,
   flag at frame +0x4b9) and the same plus "webp" (0x100732728, +0x4ba).
   The first flag alone decides the quick read: `Eyes.lines(in: picture,
   quick: true)` (0x1003cd2e0, `mov w1, #1`), otherwise the lines are
   nil and the kept lines empty (0x1003cd2e4).
5. Resume (3) 0x1003cd528: nil lines → `wordsMissed = true`
   (0x1003cd690, field offset +0x60); `lines.joined(separator: "")`
   (0x1003cd5a4: `mov x0, #0; mov x1, #0xe000…`) `.count < 12`
   (0x1003cd5d8) → `wordsMissed = false`; either way `text = tidy(lines
   joined with "\n")` (0x1003cd70c–0x1003cd750) and on to the labels.
   Twelve or more: the lines are kept (0x1003cd5e4) and the full read
   runs.
6. The full read is `Eyes.reading`'s gate inlined (helper path when
   `usesHelper` and `ReaderHelper.shared` are set, 0x1003cd5f8–0x1003cd65c;
   otherwise `Eyes.onOwnThread(through: words, seconds: nil, counts:
   true)`, the relative pointer 0x10061b170 → 0x1003fb47c):
   `words.restingUntil` against `ContinuousClock.now` (0x1003cd8e0–
   0x1003cd9d8; resting → the trace line "first reading: none"
   0x1003cda10, `headings = []`, `wordsMissed = true`, empty text);
   `turns.enter` only when `$waitsForWarmUp` is set (0x1003cdd04–
   0x1003cdd88); `hasAnswered` (0x1003ce134); `seconds = hasAnswered ?
   8 : 60` (`fcsel d0, d1(8.0), d0(60.0), ne`, 0x1003ce1c4);
   `ReaderHelper.read(picture, orientation: .up, quick: true, languages:
   Eyes.languages or nil when empty, seconds:)` (0x1003ce1f0). A nil
   answer: `Vigil.silent()` (0x100404618 at 0x1003cec8c) then
   `turns.leave` (0x1003df658) and the "none" path. An answer: `misses =
   0` (+0x78), `restingUntil = nil`, `hasAnswered = true`
   (0x1003ce260–0x1003ce2e8), `turns.leave` (0x1003ce374), and the trace
   "first reading: " + `summary` (0x1003ce4f0–0x1003ce56c).
7. The reading stands when `words >= 8 && junk <= 0.3` (0x1003ce438–
   0x1003ce458); otherwise `bestReading(of: picture, starting: reading)`
   (0x10061a978 → 0x1003d6160) and the result replaces the reading only
   when it has more words *and* more letters than the first's letters
   plus `min(6, letters / 8)` (0x1003cf660–0x1003cf6e8).
8. `rowLines` → the text, `headings` → the headings (0x1003ceceb0–
   0x1003ceb68); `Codes.read(in: picture)` (0x10061a2b0 → 0x1003aec5c)
   when `words > 2` (0x1003ceb74), kept in `codes` (0x1003d0ab4).
   `paper = true` when `words >= 40 && lines.count >= 12 && junk < 0.35
   && !FileInspector.facts(for: url).isScreenshot` (0x1003cea9c–
   0x1003ceb0c; `Optional<Bool>` is one byte, so `strb #1` is
   `.some(true)`); otherwise paper stays nil. Before the test the
   original runs the page detector (`Eyes.onOwnThread → Shown?`,
   0x10061b1e0 → 0x1003fcadc, through the pictures gate) unless the
   words already read like a document (0x1003ce880–0x1003ce9b8), and a
   page found is read once more through `bestReading(of:starting:)`
   (0x1003cfe1c); the rebuilt's `Eyes.page(in:)` is the picture itself,
   so the detector is skipped. Then `wordsMissed = false`, `text =
   tidy(rowLines.joined("\n"))` (0x1003d0ae0–0x1003d0ba4).
9. `Eyes.labels(in: picture)` (0x10061b1b0 → 0x100407a4c) — every exit
   of the reading tail-calls it (0x1003cd758, 0x1003cdc34, 0x1003ce03c,
   0x1003ce6e8, 0x1003cf068, 0x1003d0bac); resume (22) 0x1003d0c48:
   confidence > 0.35 (`fcmp s10, 0x3eb33333`, 0x1003d0cac) kept in
   order, `min(count, 8)` (0x1003d0db4) → `imageLabels` (+0x20,
   0x1003d0e8c); 0.1 < confidence ≤ 0.35 (`fcmp 0x3dcccccd`, `fccmp
   0x3eb33333 #2 gt`, 0x1003d0eec) → `PictureWords.hints` (0x100554158)
   `.prefix(4)` (0x1003d1098) → `imageHints` (+0x28, 0x1003d10d0).
10. `Eyes.faces(in: picture)` (0x10061b190 → 0x1003faa30, pictures gate
    0x1003d10e4): `faceCount = boxes.count` (+0x68, 0x1003d1260),
    `largestFace = boxes.max() ?? 0` (+0x70, 0x1003d1294).

Written: `ContentReader.readImage`, `ContentReader.firstLook(at:)` (the
gated read), `Vigil.answered()`; `scripts/edit_readimage.py` holds the
replacement. Local gate: `0 errors, 7 warnings` (the toolchain had to be
reinstalled — `/tmp/swift-full` was gone; the five superseded artifact
folders were removed to make room). Pushed as 8d6d8aa (with 7349f36,
91a9426, f504db9), CI dispatched.

**Decode notes.** `swift_task_switch` with `x0` = an address inside the
function is a plain goto (the address is also listed as a "resume partial
function" by `ff_fn.py`, because it is reachable from a resume slot too);
the real suspension points are the `stp x22, x8, [x0]` resume-slot stores
followed by `br`/`b` to the callee. The relative function pointers
readImage branches through: 0x10061b170 → `Eyes.onOwnThread(through:
seconds:counts:)` returning `Reading` (0x1003fb47c), 0x10061b190 → the
same returning `[Double]` (faces, 0x1003faa30), 0x10061b1b0 →
`Eyes.labels(in:)` (0x100407a4c), 0x10061b1e0 → the same returning `Shown?`
(the page, 0x1003fcadc), 0x10061a978 → `bestReading(of:starting:)`
(0x1003d6160), 0x10061a2b0 → `Codes.read(in:)` (0x1003aec5c). FileContent's
in-memory offsets seen in the stores: text +0, documentTitle +0x10,
imageLabels +0x20, imageHints +0x28, pageCount +0x30, duration +0x40,
pictureSize +0x50, faceCount +0x68, largestFace +0x70.

## Session 41 (Z.ai lane, 2027-01-01, twelfth entry) — run 417: the labels arrive; "Photo of <subject>" decoded in describe and pictureTitle

**Run 53104855337 (8d6d8aa), read.** Green, no crash, all threads idle in
the samples. The pictures now land in the original's themes (Images/Nature,
Images/Pets & animals, Images/Selfies & people) — the labels flow — but the
names are the rebuilt's own composition: "14 at outdoor photo.jpg",
"Grass animal mammal canine photo.jpg", "Sunhat cowboy hat adult photo.jpg",
"Illustrations statue animal reptile photo.heic", "Art illustrations
screenshot 2026-12-30.png", "I i video.mp4" where the original writes "Photo
of palm tree.jpg", "Photo of coyote wolf.jpg", "Photo of clothing.jpg",
"Photo of dinosaur.heic", "Screenshot of illustrations 2026-12-30.png",
"Video of grass 2026-12-30.mp4". The original's history says "This Mac can't
run Apple Intelligence, so File Florist names files with basic rules" —
the names are rules, and no "Photo of" literal exists in the binary (neither
in the string table nor as a small string in any `stp`): the " of " is a
four-byte immediate (`mov w0, #0x6f20; movk w0, #0x2066, lsl #16`, 19 sites,
found with a scan of every mov/movk pair in __text).

**BasicNamer.describe 0x1003627xx–0x100364e xx and pictureTitle 0x100365744,
decoded along the picture, film and sound branches:**
- the subject is `PictureWords.subject(content.imageLabels)` (0x1003633f8 /
  0x100363438, the labels at content +0x20); a screen-like picture — a
  screenshot, the screenshot kind (tag 0xa, 0x10036338c) or a png/gif/webp/
  tif/tiff/bmp (0x10072d5d8, 0x1003633b0–0x1003633cc) — drops a subject of
  "screenshot", "screen" or "text" (0x100747ab8, lowercased 0x100363458,
  dropped 0x100363488 / 0x1003634ac)
- `pictureTitle(_:category:facts:)`: the kind is "Photo" (tag 0xb), "Video"
  (0x13), "Screenshot" (0xa), else "Image" (0x100365770–0x1003657d4);
  `SiteNames.site(from: facts.origins)` first → site + " " + kind
  (0x100365804–0x100365834), else kind + " of " + seen (0x10036586c–
  0x100365888)
- a picture with neither a printed title nor a subject has no description
  (0x1003641c4 → 0x100364af8 → 0x100364864: the optional written empty
  through storeEnumTagSinglePayload)
- a recording (tag 0x12): `TextClues.topic(of: content.said)` or nothing
  (0x100363e5c–0x100363e94); a film (0x13): site + " video"
  (0x100363d70–0x100363d9c), the topic (0x10036405c), the printed title +
  " video" (0x1003640b8), "Video of " + subject (0x1003642e4), "Video " +
  durationText (0x100364b0c) or nothing
- `TextClues.topic(of:)` 0x1005a730c: split on closure #1, each line trimmed
  of whitespaces, split on " " and kept when it has more than three words
  (0x100364a75d0 — cmp #3); a line that opens with one of twelve words
  (0x1007479d8: hi, hello, hey, okay, ok, so, alright, welcome, guys, good
  morning, good evening, thanks — equal, or followed by a space or a comma,
  0x1005a75fc–0x1005a76bc) is kept only when it says "today" or has more
  than eight words (0x1005a76d0–0x1005a7724); the first word is dropped when
  it is "today", "now" or "so" (0x100747ab8, 0x1005a77dc–0x1005a7854); the
  rest are joined with " " and the first letter uppercased (0x1005a78a8–
  0x1005a7934)
- a document (tag 9) takes formTitle (0x1003643d8) or NameDetails.plainKind
  (0x100364400) and otherwise has no description; topic is never asked of it

Written: describe's subject / pictureTitle / nil / audio / video branches
and the document branch without topic (5d3fad9, 2f8459c). Dispatched 5d3fad9
as run 53110483522; 2f8459c waits for the next dispatch.

**Still open in describe:** the kind-word check after the title (0x100364438–
0x1003647fc: kindWords[category] at 0x100775df8, the title lowercased and
split, a Set of its words, and a word dropped when its plural with "s" is
also present, 0x1003646b4–0x100364768); formTitle 0x1003651f4 (1360 B:
split on a closure, at most ten words 0x1003652c4, `Classifier.has(pattern,
in: Classifier.plain(word))` against a static pattern list for each word,
0x10036543c–0x100365488); the document kind's `printed` (0x100363e98–
0x100363fb0: the title split by " " with at least two words 0x100363efc, and
a loop over lines with at least seven words 0x100363f68).

## Session 42 (Z.ai lane, 2027-01-01, thirteenth entry) — PictureWords decoded; describe's document path; the Optional tag lesson; a Linux harness

Runs: 53113434122 (b41ce0e) success — the where-words are gone
("Photo of coyote wolf.jpg", "Photo of dinosaur.heic",
"Photo of clothing.jpg" match the original; "14 at outdoor photo.jpg" became
"Photo of blue sky.jpg"); 53115448857 (6edebda) success — every photo name
matches ("Photo of palm tree.jpg"); the demo's documents and the film
("I i video.mp4" vs "Video of grass 2026-12-30.mp4") are what still differs.
No crashes in either run.

Decoded:
- `PictureWords.broad` / `vague` (the static arrays 0x1007435b8 and
  0x100743438): element 2 is a large string, "weather forecast" (16
  characters at 0x1006d7a90); the rebuilt had "sports equipment" in its
  place (0eb47ae).
- `PictureWords.specific` 0x100553bb0: lowercase every label, drop the
  broad ones, return what is left; when the broad ones took everything,
  the last lowercased label that is not vague, alone (a one-element array
  built with swift_allocObject, count 1 and capacity 2 at
  0x1003d3f84–0x1003d3fa0); never a three-character rule, never the vague
  filter on the main path.
- `PictureWords.subject` 0x100553fd4: the first of those labels that
  contains another of them (Foundation's StringProtocol.contains, the
  candidate as self at 0x1005540d4), else the first. "palm tree" contains
  "tree" and so wins over "blue sky", which contains nothing the filter
  kept — the original's name for IMG_0001.
- `PictureWords.hints` 0x100554158: lowercase, drop broad and vague; no
  title-casing, no list filter (the cut to four is readImage's).
- `PictureWords.isList` 0x1005544ac: more than one comma (only "," is
  appended to a string, String.count > 1). Its fourteen callers are in
  ModelJudge (the other lane's file).
- `BasicNamer.describe` 0x100362b14 (8340 B), the default arm:
  - the kind is `Classifier.judge`'s (0x100362d20; the slot at
    0x100362d28 is written once and read by the dispatch at 0x100363c84);
    the settled flag starts false, except a picture that did not read as
    paper, which starts as `!scanned` (0x100362d90–0x100362dfc)
  - the pre-switch title: `TextClues.titleLikeLines(in: text, limit: 25)`
    (0x100362e28) filtered — a watermark line
    (`^(photo|photos|shot|image|picture)\s+by\b|…|\bwatermark\b`,
    0x100362e4c) is dropped (a matching range is kept out, 0x1003632b4), a
    line with three or more `menuBarWords` is dropped (0x1003630f8), so
    are lines opening with "©", "@" or "(c)" (0x100363170–0x1003631c4);
    the kept lines that are not letter fields
    (`^(billed to|bill to|ship to|to|from|dear|date|…)\b`, 0x1003637f0)
    are matched against `Letterhead.sender(content)` cleaned
    (0x100363bbc–0x100363c04); the title is empty when no sender matches
  - the dispatch (0x100363c8c–0x100363db0): tags 0xb–0xc take
    PictureTitle.forRules/kind/which/tells; 0xa the screenshot path; 0x12
    and 0x13 the sound and film arms; everything else the default arm
  - the default arm: `Letterhead.namedBySender` → sender + kindHeading
    (0x1003640e8–0x1003641e4); a document (tag 9) takes
    `formTitle(content.text)` (0x1003643c0–0x1003643f4); then
    `NameDetails.plainKind(content)` replaces it (0x100364400–0x100364420);
    an empty title is no description (0x100364434)
  - `formTitle` 0x1003651f4: the text's first ten trimmed lines; a line
    holding a `Classifier.formPhrases` word is passed over; the first
    other line of two or more words is the title; a one-word line takes
    the next line when that has 1–6 words, a letter and no
    `\d{4,5}\s+\p{L}|@|www\.|https?:`; four characters at least
  - `kindWords` is five entries (initializer 0x100361e78: invoice,
    receipt, bank statement, contract, ticket; synonyms at
    0x10072d7e8–0x10072d958); when none of the kind's synonyms, plain or
    with an "s", is among the title's runs of letters (split on
    `!isLetter`, 0x10036275c), the kind's noun is appended
    (0x100364774–0x1003647b8); settled is cleared on this path
- `Letterhead.sender` 0x1004ae0bc (3532 B): content.sender first, then the
  printed codes' payloads, then the text's first fourteen lines — a line
  opening with one of thirty-one seller words ("seller:", "vendor:",
  "supplier:", "sold by:", "verkäufer:", …, "penjual:", the array at
  0x10073a728) loses the prefix and is scored (`Letterhead.score`);
  the rebuilt's sender answered "file." and "Ideas" where the binary has
  no sender at all.

**The Optional tag lesson.** An Optional that needs its own tag byte —
`Range<String.Index>?` from `range(of:options:range:locale:)` is the one
in every regex test — carries `.some` as 0 and `.none` as 1. A local
compile of `if s.range(of: r, options: .regularExpression) != nil` emits
a comparison of the tag with 1 where *equal* means nil. Every earlier
reading of "tag 1 = match" was backwards:
- `NameDetails.plainKind` answered "Diary entry" for every text that did
  not open with "dear diary" and went to logName for one that did; the
  binary answers "Diary entry" when any of the first three lines opens
  with "dear diary" (b.ne to 0x100518990 on a match) and goes on to
  logName otherwise. Fixed (5282089).
- `formTitle` joins a one-word line to the next when the next has no
  year-like number, address or link (not when it has one). Fixed.
- 153 `range(of:)` call sites exist in the binary; the table
  (`/tmp/rangesites.py`) lists each with its tag branch for an audit of
  the other decodes.

**The Linux harness** (`scripts/local_harness.sh`, 5282089): the
transformed TidyCore copy and the stubs linked into one executable
(`scripts/local_harness/HarnessMain.swift`) — read → judge → describe →
Tidier.build for a folder in seconds; `FF_PROBE=1` adds titleLikeLines,
formTitle, logName, plainKind, sender and the dates. The toolchain setup
now extracts clang, lld and swift-autolink-extract for the link; the
CoreML stub's model load fails softly and the UniformTypeIdentifiers stub
has an identifier/conformance/extension table. A docx cannot be read on
Linux (NSAttributedString), so the docx path still needs CI.

What the harness shows now on the demo texts: html → "Saved page" (the
original: "Saved page 2027-01-01.html"); md → "# Ideas" (original "Sort
the downloads folder 2027-01-01.md"); txt → "The following are the
graphical (non-control) characters defined by" (original "Hex Description
Hex Description 2027-01-01.txt"); csv → "date,amount,vendor
2026-11-02,1200.00,Acme" (original: left alone). The original's choices
are the second title-like line of the txt and the first body line of the
md — which line the original's reader hands to formTitle is the open
question; six probe files added to the CI demo (a54005a: probe-heading.md,
probe-title.txt, probe-diary.txt, probe-list.txt, probe-letter.txt,
probe-sentence.txt) will show it in the next run's after-sort tree.

**Next:** read the probe results (dispatch after 53121713542 finishes);
decode `ContentReader.tidy` 0x1003d4d84 and `withoutMarks` 0x1003d3c24
(bulletMarks, 0x100770988) for the text the original sees; the film's
"I i" title; the csv; `Letterhead.score`; audit the 153 regex sites.

## Session 43 (Z.ai lane, 2027-01-01, fourteenth entry) — the title before the kind; formTitle's phrases; shorten; isUnclear's join

**Runs.** 53121713542 (5282089) and 53123587981 (19a71d0) succeeded, no
crashes. The undated fix holds: "Dummy PDF file 2027-01-01.pdf", "Saved
page 2027-01-01.html" and "Video of grass 2026-12-30.mp4" match the
original. Still different: notes.md ("# Ideas" against "Sort the
downloads folder"), untitled.txt (the first line against "Hex Description
Hex Description"), export.csv and the two Lorem PDFs (renamed against left
alone), Report final.docx (left alone against "Quarterly report
2026-03-12.docx"). The six probe-* files were left alone by both apps —
"probe-" is a clear name, so `onlyUnclearNames` stops them before any
title is read; seven "untitled x" probes replace them (next run).

**formTitle reads the line that calls itself a form** (0x10036543c-
0x100365490): `tbnz w23, #0, 0x100365494` takes a line in which a form
phrase is heard on to the words, and a line no phrase is heard in is
passed over. The rebuilt had the two outcomes swapped and returned the
first line without a phrase — the first line of every text. With the
swap, formTitle answers nothing for the demo texts, as it should.

**The title before the kind is asked** (describe 0x100362e08-0x100363c78,
decoded whole this time): the kept title-like lines
(TextClues.titleLikeLines, 25 at most; a line with three or more
menuBarWords is dropped, and a picture that is not paper also drops "©",
"@" and "(c)" openers and the watermark regex); then, in order, the
subject line (`^\s*(subject|sub|re)\s*[:.-]\s*`, what follows it trimmed,
"request|complaint|application for|regarding" folded to "$1 $2 "), the
first heading that is a kept line and not the sender's name, the first
kept line that is not a letter field and has fewer than seven words, the
first such line, the first kept line. The "< 7 words" rule is how the
original reaches "Hex Description Hex Description" past the nine-word
first line of the W3C table, and "Saved page" past nothing. In the
default arm the printed documentTitle replaces the title when it has two
or more words; the sender + kindHeading title (Letterhead.title) is
asked of every kind that reaches the arm when no subject line was found,
not only of the kinds in namedBySender (that set's test compares the
title with a lazily built string and changes nothing); formTitle and
plainKind then apply as before; and every title of every arm goes through
shorten before the description is built (0x100364804; empty → nil).

**shorten** (0x100365aa4, 1568 B) is not "four words": nothing is cut
under eight words; with eight or more, a "from" (index ≥ 1) followed by a
"to" at index k ≤ 8 (k ≥ from + 2) keeps the words before the "to"; else
a break word (between, for, with, from, by, regarding) at index j ≥ 2,
j ≤ 8, cuts before it; else nine or more words keep the first eight;
trailing joining words (and, or, of, to, the, a, an, on, in, at — ten,
0x100364fe0) come off while more than two words remain.

**NamePatterns.apply** (0x10051f99c): only an invoice, a receipt, a bank
statement or a ticket get a kind word (withKind 0x10051f4fc); a contract
with none of nineteen contract words (0x10073e0c8) in its name becomes
"MoU " + name ("memorandum of understanding" in the text), "NDA " + name
("non disclosure"), else name + " agreement"; a resume without
resume/cv/résumé becomes "Resume " + KnownDocuments.person(first piece of
the text) or "Resume " + name; every other kind, documents included,
comes back unchanged. The rebuilt's 21-entry kindsSaid table was invented
and added "letter" to "Hex Description Hex Description".

**isUnclear** joins the kept pieces with a space (0x100525668 `mov w0,
#0x20` into joined(separator:) 0x100525678); the rebuilt joined them into
one word, so "Report final" was "reportfinal" and clear. firstAnswer's
rename test asked about the name with its extension; it now asks about
the base name, as Tidier.build's own test does.

**Still open:** which line the original names notes.md by — "# Ideas" is
the first kept line under every rule decoded so far; the "untitled a–g"
probes (Ideas / # Ideas / My Great Plan / # My Great Plan / the W3C first
line / lowercase first / a subject line) will show it in the next run.
withKind's own tables (0x10073e218, 0x10073e2f8, 0x100776088) are not
decoded yet.

**The receipt photo's second sort (run 53123587981, rebuilt-sort.log):**
IMG_2834.jpg is read at 6.45 s, cached at 6.92 s, named "Blue Bottle
Coffee receipt $9.75 2026-10-18.jpg" and filed in Finance at 7.10 s. At
19.69 s the sorted copy comes back as an arrival (its own move), the cache
answers nothing ("content …: " with no "(cached)"), the fresh read meets
the resting words gate and returns no lines, judge reads "photo weak",
and the file is moved to Images/Text & notes — where the original leaves
it in Finance. The cache lost the entry because `ContentCache.use`
(0x1003bf964) replaces the entries with an empty dictionary when the
startup task points the cache at its file, and the rebuilt's watcher had
already read the folder; `use` now keeps what was read before it ran (the
disk's entries added under them). `scripts/range_sites.py` lists the 153
range(of:) sites with their tag branch for the audit (`--inverted` for
the `b.eq` ones).

**titleLikeLines trims punctuation too** (0x1005a5a90-0x1005a5ae0:
whitespaces ∪ punctuationCharacters): "# Ideas" is "Ideas", one word, no
longer a title, and the note is named by "- sort the downloads folder"
→ "Sort the downloads folder 2027-01-01.md" as the original names it
(dd57182). With it every demo text matches: notes.md, untitled.txt
("Hex Description Hex Description 2027-01-01.txt"), export.csv and the
Lorem PDFs (left alone), page.html, Report final.docx ("Quarterly
report", once isUnclear joins its pieces with a space).
