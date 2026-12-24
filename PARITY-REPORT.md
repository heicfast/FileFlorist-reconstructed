# Parity Report — Reconstructed vs Original (File Florist 1.0.0)

## Current metrics (evidence-based)
| Metric | Result |
|---|---|
| Source-file structure parity | **100%** — 46 Tidy + 75 TidyCore + FloristWidgetFace + FloristWidgets + FloristBadges + FloristReader, names match the original .o lists |
| Type coverage (named app types) | 338/338 = **100%** |
| Field-level parity (names + types) | exact for all types decoded from __swift5_fieldmd (FF_FIELDS.json) |
| Public API parity | method signatures follow demangled symbols (ffmain_demangled.txt, 50k symbols) |
| Byte-parity resources | **100%** — Info.plist, AppIcon.icns, Assets.car, 4 mlmodelc, Metadata.appintents, Localizable.strings ×5, Sparkle.framework, DMG furniture (.DS_Store/.VolumeIcon/background.tiff) committed byte-identical |
| Behavioural parity clusters | Licence flow (Dodo licenses/activate\|validate\|deactivate + hw.model mac identification + status mapping), FinderMarks xattr protocol (getxattr probe/read, setxattr/removexattr), SpeechReader confidence reading, PhotoLooks Codable print, flight-card animation architecture — all from disassembly |
| Exact values recovered from binary | Pro prices ($19.99/$9.99/$54.99/₹1,499/₹999), Edition seats (2/5), xattr keys, licence API paths, error-status mapping, widget palette hexes, HiraMinProN-W3 font stack |
| Build status | CI on macos-26/Xcode 26.6: last real run left 2 error classes (both fixed locally: withTimeout @escaping, ContentCache.Entry defaults); merged tree queued. Local: 6/6 modules 0 errors; WMO gate clean for TidyCore + FloristWidgetFace + all session-10 code |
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
- Build not yet green on CI (last real run: 2 error classes, both now fixed; awaiting runner)
- Method bodies: ~65% real logic (licence, xattr, speech, photo cache, flight deck now evidence-driven); the rest are declaration-level stubs
- MainView.swift still holds restructure leftovers that belong in sibling files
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
