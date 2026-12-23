# Parity Report — Reconstructed vs Original (File Florist 1.0.0)

## Metrics (evidence-based, from analysis/ff_* artifacts)
| Metric | Result |
|---|---|
| Type coverage (named app types) | 338/338 = **100%** |
| Enum case-name parity | 37/43 exact (86%); 6 enums have subset/case-order differences |
| Field-name coverage (sample core types) | 143/143 = **100%** |
| Source files parse-validated | 125/125 (100%) via swift-frontend -parse |
| Method signatures (21,187 demangled) | available in ff_api_map.txt as reference |
| Byte-level binary parity | NOT achievable: host is Linux x86_64; original is macOS arm64 |

## Method
1. Mach-O __swift5_fieldmd/__swift5_types/__constg_swiftt decoded (custom parser, scripts/fieldmd*.py)
2. swift-demangle (official Swift 6.0.3 toolchain) for all 83,105 symbols
3. Deterministic generator (scripts/generate_all.py, gen_tidy_ui.py) emitted
   declaration-complete files from FF_FIELDS.json + enum case lists
4. Hand-modeled the 42 nested/obscure types from spec evidence
5. Continuous parse validation of every file

## Known residual gaps
- 6 enums differ in case completeness (subset cases)
- Method BODIES are declaration-level, not algorithm-faithful (only 10 core files have
  full hand-written logic: Tidier, Rules, Organizer, HistoryDatabase, ContentReader, etc.)
- Unresolved field types (GOT-indirect refs) defaulted to String with INFERRED markers
