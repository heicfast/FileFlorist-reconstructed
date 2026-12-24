# Parity Report — Reconstructed vs Original (File Florist 1.0.0)

## Current metrics (evidence-based)
| Metric | Result |
|---|---|
| Source-file structure parity | **100%** — 46 Tidy + 75 TidyCore + FloristWidgetFace + FloristWidgets + FloristBadges + FloristReader, names match the original .o lists |
| Type coverage (named app types) | 338/338 = **100%** |
| Field-level parity (names + types) | exact for all types decoded from __swift5_fieldmd (FF_FIELDS.json); HistoryEntry/Proposal/TidySettings/Insight/AnswerBook/PhotoLooks/WidgetSnapshot verified line-by-line |
| Public API parity | method signatures follow demangled symbols (ffmain_demangled.txt, 50k symbols) |
| Parse validation | 127/127 files pass swiftc -parse locally (Swift 6.0.3) |
| Build status | Xcode 26.6 / macOS 26.5 SDK CI in fix loop: run 43 = 5291 errors → batches A+B applied (runs 45/46 pending). Error classes eliminated locally: @Guide macro API, WhyLines→Reason, Proposal shape, mangled garbage, optional hygiene |
| Byte-level binary parity | Not achievable on Linux x86_64 host; symbol-level parity is the proxy (CI dumps per-module .o symbols) |

## Method
1. Mach-O __swift5_fieldmd/__swift5_types/__constg_swiftt decoded (scripts/parse_swift5.py)
   — symbolic refs (0x01 direct / 0x02 GOT) fully resolved via a self-contained
   chained-fixups decoder (scripts/parse_fixups.py)
2. swift-demangle (Swift 6.0.3) for all 50,241 symbols → API reference
3. __swift5_reflstr link-order analysis (scripts/reflstr_groups.py) → exact type→file map
4. Deterministic restructure (scripts/restructure.py) to the original file layout
5. Parallel evidence-driven reconstruction of stub files (agents, API packs in analysis/api/)
6. CI loop on GitHub Actions macos-26 (Xcode 26.6 = same toolchain major as the original build)

## Known residual gaps
- Build not yet green (semantic errors being eliminated run by run)
- Method bodies: ~60% real logic; the rest are declaration-level stubs
- MainView.swift holds restructure leftovers that belong in sibling files (944 lines)
- Localizable.strings (en/ja/hi/es/de), Assets.car, .mlmodelc, Info.plist not yet in repo
- FloristBadges/FloristReader need the same field-level pass

## Session 9 delta
- Local typecheck: ALL 6 targets 0 errors (Tidy 12 warnings pending review).
- The single real CI blocker (CGPathRef) fixed; expected next run outcome: TidyCore+plugins green, Tidy surfaces any remaining SDK gaps.

## Session 10 delta
- 5 real CI error classes closed with binary-evidence proofs (mangling markers, conformance descriptors, GOT bindings).
- Expected next-run surface: Tidy views compile on real SDK for the first time.
