# Parity Report — Reconstructed vs Original (File Florist 1.0.0)

## Current metrics (evidence-based)
| Metric | Result |
|---|---|
| Source-file structure parity | **100%** — 46 Tidy + 75 TidyCore + FloristWidgetFace + FloristWidgets + FloristBadges + FloristReader, names match the original .o lists |
| Type coverage (named app types) | 338/338 = **100%** |
| Field-level parity (names + types) | exact for all types decoded from __swift5_fieldmd (FF_FIELDS.json) |
| Field mutability parity (let/var) | **99.8%** — 1231/1233 stored properties carry the keyword their FieldRecord flags give (bit 1 = isVar, `scripts/var_parity.py`, session 35); the 2 exceptions (`PermissionsPage.access`, `PondView.koi`) are documented stubs in code |
| Public API parity | method signatures follow demangled symbols (ffmain_demangled.txt, 50k symbols) |
| Byte-parity resources | **100%** — Info.plist, AppIcon.icns, Assets.car, 4 mlmodelc, Metadata.appintents, Localizable.strings ×5, Sparkle.framework, DMG furniture (.DS_Store/.VolumeIcon/background.tiff) committed byte-identical |
| Behavioural parity clusters | Licence flow **end-to-end crypto**: FF1- key format ("FF1-" + b64url(payload) + "." + b64url(Ed25519 signature)), embedded pubkey constant, Licence.read(_:publicKey:) gate, offline founder-key activation path (defaults key "licenceKey"), Info.plist-driven server (FFLicenceServer), Dodo licenses/activate\|validate\|deactivate + hw.model mac identification + status mapping; FinderMarks xattr protocol; SpeechReader confidence reading; PhotoLooks Codable print; flight-card animation architecture — all from disassembly |
| Exact values recovered from binary | Pro prices ($19.99/$9.99/$54.99/₹1,499/₹999), Edition seats (2/5), xattr keys, licence API paths, error-status mapping, widget palette hexes, HiraMinProN-W3 font stack |
| Build status | **GREEN end-to-end (session 11)**: 6/6 targets compile with ZERO warnings on macos-26/Xcode 26; File Florist.app assembled (canonical Sparkle Versions/B layout), DMG built with original furniture, installed, launched — SMOKE TEST PASS (app alive >20s), WindowGroup window live (CGWindowList: 1040x712 @ (0,31)), menu-bar pond + app menus + dock icon render |
| Installer window parity | **99.96% pixel-identical** (rms 1.15, 0.04% changed) rebuilt-DMG vs original-DMG window |
| Resource byte-parity (final app) | 104/113 — the ONLY differences are our 4 compiled binaries + code-signature manifests; every vendored resource byte-identical |
| Commands placement parity | locked by stub-call-order disassembly: after:.appInfo (updates), replacing:.help (links), after:.undoRedo (put-back) |
| AppModel.shared | singleton present (original symbol confirmed), used by Commands; MenuBarExtra scene restored in original TupleScene order |
| Remaining fidelity gap | View bodies (MainView/sidebar/browser/…) are still skeleton placeholders — the window renders transparent; next phase: fill in the UI from the original's View field metadata + screenshots |
| Byte-level binary parity | Not achievable on Linux x86_64 host; symbol-level parity is the proxy (CI dumps per-module .o symbols) |

## Method
1. Mach-O __swift5_fieldmd/__swift5_types/__constg_swiftt decoded (scripts/parse_swift5.py)
   — symbolic refs (0x01 direct / 0x02 GOT) fully resolved via a self-contained
   chained-fixups decoder (scripts/parse_fixups.py)
2. swift-demangle (Swift 6.4.4) for all 50,241 symbols → API reference
3. __swift5_reflstr link-order analysis (scripts/reflstr_groups.py) → exact type→file map
4. Deterministic restructure (scripts/restructure.py) to the original file layout
5. Parallel evidence-driven reconstruction of stub files (agents, API packs in analysis/api/)
6. CI loop on GitHub Actions macos-26 (Xcode 26.6 = same toolchain major as the original build)
7. NEW (session 10): call-site disassembly with GOT-aware stub resolution
   (scripts/resolve_stubs.py) → named API calls; whole-module local gate
   (scripts/wmo_check.sh) mirrors CI's compile mode
8. NEW: byte-parity bundle furniture committed (Resources/, DmgFurniture/, Bundled/) +
   bundle_app.sh/bundle_dmg.sh assemble the .app and DMG from SwiftPM products

## Known residual gaps
- CI: macos-26 runner-pool evictions are the current blocker (3 dispatches claimed-then-cancelled with zero steps run; keep dispatching). Last REAL build failures were fixed in 72ca94e + 117848a; session-14 licence changes validated locally (TidyCore 0 errors, Tidy clean modulo known Linux stub gaps)
- Method bodies: ~65% real logic (licence, xattr, speech, photo cache, flight deck now evidence-driven); the rest are declaration-level stubs
- MainView.swift still holds restructure leftovers that belong in sibling files
- Session 14: the licence group (StoreLicence/LicenceServer/LicenceProblem/Access/ProOffer/ProSheet/KeyPage/BuyChoices/LicenceField/ProPane) moved to ProView.swift per #file-string evidence; KeyPage (the licence activation screen) fully reconstructed; MainView.page locked-first branch restored
- Remaining local WMO noise is stub-gap only (NSPanel etc. exist on real macOS)

## Session 10 delta (Z.ai)
- All 10 CI error classes from run 51572675464 decoded at the disassembly level and fixed
- Licence/payment pipeline reconstructed end-to-end from binary evidence
- Flying-card animation (Vortex) reconstructed as AppKit NSView + observable flight deck
- Resources + DMG furniture committed byte-identical; app/DMG bundlers added
- Local typecheck: 6/6 modules 0 errors; WMO gate introduced and clean for all new code

## Session 10 close
- Every real CI error class from runs 51596382446 → db424b07 → bfbf176 closed:
  @Generable enum AIRuleAction; AnswerBook.answer + withTimeout work params @escaping
  (mangling 't' marker proof); SpeechReader: AttributeScopes.SpeechAttributes.ConfidenceAttribute.self
  subscript, await installedLocales, plain SpeechTranscriber inits; PhotoLooks Entry Codable
  via Vision's own FeaturePrintObservation Codable; FinderMarks over raw getxattr/setxattr/
  removexattr; PrintedCode/ContentCache.Entry property defaults; Sparkle vendored (binaryTarget
  from the original's own framework) + evidence-written Updates.swift.
- Resources byte-parity (parallel merge): Assets.car md5 identical; Info.plist, icns, 4 mlmodelc,
  5-language Localizable.strings, DmgFurniture, Sparkle.framework byte-identical.
- Local typecheck: Tidy 0e/15w (warnings are Linux-harness artifacts), TidyCore 0/0,
  FloristWidgetFace/FloristWidgets/FloristBadges/FloristReader 0/0.
- Repo state: e4cc3cd on main, all work pushed. Next session: watch the CI run on e4cc3cd
  (Tidy UI views compile on the real macOS SDK — the final large surface), then release-build
  + symbol-diff parity vs the original's 83,105 symbols.

## Session 35 delta (Z.ai, this side)
- **macOS CI green on three heads this stretch**: 52516777378 (68ecf7c —
  EventCover.icon decode), 52519690623 (c9235a7 — Capture.video + bare regex
  literals + `-enable-bare-slash-regex`), plus the parallel 52505776825
  (79123d8) and 52510813498 (cfcbe89): every one of the 29 steps (build,
  release, bundle, DMG, both licence-simulated app drives, screenshot compare,
  resource audit). 52522776858 (568b66a — sum(in:) + closeMenu) queued at the
  time of writing.
- Decoded to the instruction this stretch: `EventCover.icon(from:side:)`
  (0x1003e0d18; `.high` = kCGInterpolationHigh raw 3), `Capture.video`
  (0x1003e7b1c, resumes 1-13), `KnownDocuments.sum(in:)` (0x1004a1db8),
  `MenuBarPond.closeMenu` (0x1003069e0 — `MainActor.assumeIsolated` per
  window, line 441), `MenuBarPond.find()` (0x1002fc37c), the
  `AppModel.coverOccasions` chain, `EventCover.note(for:)`/`apply`/`remove`.
- **Regex literals**: all ten regex strings in the original are bare `/…/`
  literals; Swift 5 mode needs `-enable-bare-slash-regex`, so TidyCore now
  passes it and the three `#/…/#` spellings were corrected — a strings-table
  difference removed.
- **Field mutability**: 1231/1233 (see the table row; `scripts/var_parity.py`).
- Gates: Linux TidyCore 0 errors / 0 DI, Tidy 0 errors / 0 DI / 9 warnings
  (down from 15); macOS warnings inventory green.
- **Newly found residual gaps** (not yet closed): `Sources/Tidy/HistoryView.swift`
  carries 34 string literals that are not in the original bundle (labels
  invented around a correct structural frame — SESSIONS 35 (19));
  `AppModel.(read in _8EE52FBD…)` is a partial decode of a 10 KB function
  plus ~20 KB of closure resumes (SESSIONS 35 (18)); PondView.rebuildTiles
  structure; the remaining `_model` files.

## Session 39 delta (Z.ai, this side) — 2026-12-30
- **KnownDocuments.swift rebuilt from the binary in __text order**: the ten
  helpers decoded to the call (addresses in every doc comment). The invented
  `join` separator `" · "` is `" "`; `isGST` is a word loop, not a regex;
  `company`/`person`/`trainName`/`route`/`match`/`value(in:after:)`/
  `labelledDate` carry the real strings (German/French deadline markers,
  "train no./name", `(?i)\s+(pvt\.?|private)?\s*(ltd\.?|limited|llp)$`).
  `recognized(_:name:)` (11.5 KB Indian-document recognizer) is the next unit;
  its full string map is in the file.
- **Line splitting is `split(omittingEmptySubsequences: true, whereSeparator:
  \.isNewline)`** wherever the original calls the merged keypath specialization
  (15 isNewline + 3 isWhitespace specializations; `scripts/split_audit.py` →
  `analysis/SPLIT_AUDIT.txt`). 10 more sites converted (Classifier ×5, Letterhead
  ×2, PictureTitle ×3, TextClues ×1); 13 functions still lack a split the original
  makes (list in SESSIONS 39).
- **Invented function names found** (not in the binary's static inventory):
  `ContentReader.readPDF`/`pdftkHeadings`, `PDFSplitter.name`,
  `PDFSplitter.startsNewDocument(_:)` (binary takes `_:after:`),
  `Formats.displayName`, `KeyDetails.clean`/`vendor`, `MoveJournal.unsaved`.
- Tools: `scripts/litdump.py` (array literals; large strings' bytes at bridge
  ptr + 32), `scripts/callers.py`, `scripts/split_audit.py`; codegen probe
  `codegen/kd39_verbatim.swift` dispatched on macos-26 for the instruction-stream
  diff. Gate: TidyCore 0 errors / 1 warning (Linux artifact). Junk `.env`,
  `--out.*` untracked.
