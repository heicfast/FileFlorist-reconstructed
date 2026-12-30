# File Florist — Source Reconstruction

Byte-accurate reconstruction of **File Florist 1.0.0** (macOS, Swift/SwiftUI, arm64)
from its shipped build only — the original source is private and is never fetched,
guessed or contacted. Everything here is derived from the binary: reflection
metadata (`__swift5_fieldmd` / `__swift5_types`), the export trie, the debug map,
disassembly of every function, the vendored resources, and the CI-driven
build/screenshot loop.

**Read this first if you are a new agent on this project.** Current numbers live in
[PARITY-REPORT.md](PARITY-REPORT.md); the open work map lives in
[REMAINING.md](REMAINING.md); the full history is in
[SESSIONS.md](SESSIONS.md) (sessions are numbered; the latest is at the bottom) and
[PROGRESS.md](PROGRESS.md).

## Layout

| Path | What it is |
|---|---|
| `Sources/` | The reconstruction: 6 SwiftPM targets — `Tidy` (45 files), `TidyCore` (69), `FloristWidgetFace`, `FloristWidgets`, `FloristBadges`, `FloristReader`. File names and units mirror the original `.o` unit lists from the binary's debug map. |
| `Resources/` | The original's bundle resources, committed byte-identical (Info.plist, Assets.car, icns, 4 mlmodelc, 5× Localizable.strings, Metadata.appintents). |
| `Bundled/` | Vendored Sparkle.xcframework (the original's own copy) + appex Info.plists. |
| `DmgFurniture/` | DMG volume furniture (.DS_Store, .VolumeIcon, background.tiff) — byte-identical. |
| `upload/FileFlorist-1.0.0.dmg` | The original build artifact (the ONLY input; never modify). |
| `analysis/original-bundle/` | Extracted original `.app` — the Mach-O binaries all tooling reads. |
| `analysis/` | Decoded evidence: `EXPORTS.tsv` (export trie → ground-truth public API), `FF_FIELDS.json` (field metadata), `FF_FILE_MAP.json` (type→file map), `API_PARITY.txt`, `CSTR_GAP.txt`, `FN_PARITY.json`, `LIT_AUDIT.txt` (fresh audit snapshots), per-function decode notes in `analysis/api/`. |
| `scripts/` | All tooling: Mach-O parsers (`parse_swift5.py`, `parse_fixups.py`, `export_trie.py`), disassembly helpers (`ff_fn.py`, `api_decode.py`, `enum_switch.py`, `outlined_array.py`), audits (`api_parity.py`, `lit_audit.py`, `cstr_gap.py`, `fn_parity.py`, `var_parity.py`, `split_audit.py`), bundlers (`bundle_app.sh`, `bundle_dmg.sh`), the Linux typecheck gate (`typecheck.sh`). |
| `stubs/` | Linux typecheck-harness SDK shapes (AppKit/SwiftUI/PDFKit/…). Never shipped, never part of the reconstruction — they only let `swiftc` run on Linux. |
| `codegen/` | CI codegen probes (instruction-stream diffs of candidate decodings against the original function). |
| `.github/workflows/mac-build.yml` | The real gate: manual-dispatch macOS 26 build → release → bundle app + DMG → licence-simulated drive of BOTH apps → stage screenshots → resource audit. |

## The loop

1. **Decode** a unit from the binary (`FF_REPO=$PWD python3 -I scripts/ff_fn.py @0xADDR`,
   `api_decode.py`, the `analysis/api/*.txt` notes) down to the call.
2. **Reconstruct** it in `Sources/…` with the evidence addresses in doc comments.
3. **Gate locally**: `scripts/typecheck.sh TidyCore` / `… Tidy` (needs the Linux
   toolchain; see the header of that script), plus the Python audits — they need
   `FF_REPO=$PWD` and `capstone` only.
4. **Dispatch CI** (manual `workflow_dispatch`; pushes never auto-trigger) and read
   the run: it is the only real-SDK oracle. Watch for runner-pool cancellations —
   redispatch, they are not failures.
5. **Compare**: resource byte-audit, per-stage screenshot metrics, symbol dumps
   (`parity/*.symbols.txt` artifacts).

## Hard rules

- The GitHub token goes in the environment or git credential config **only** —
  never in a file, a commit, or a command that echoes. It is rotated after sessions.
- `upload/` is read-only input. Never modify or delete the DMG.
- Never attempt to access the private original repository or its source.
- The original's resources are byte-identical in this repo — do not regenerate or
  "clean" them; the app/DMG bundlers copy them verbatim.
- Commit messages cite the binary evidence (addresses, symbols) — they are the
  audit trail for every claim.
