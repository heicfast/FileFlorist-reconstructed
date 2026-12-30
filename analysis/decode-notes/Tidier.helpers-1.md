# TidyCore helpers, batch 1 — `Lessons.kind(for:)`, `Lessons.place(for:)`, `Tidier.weigh(...)`

Whole-function decodes of the original arm64 binary (`analysis/original-bundle/.../File Florist`), address by address.
All Swift below is a reconstruction that matches the binary's evaluation order, short-circuit structure, call arguments
and literal strings; nothing under the repo was modified. Helper scripts used: `/tmp/kd/tools/{kd_list,kd_dump,ss2,ss_scan}.py`.

---

## 0. Facts established here that the three decodes rely on

**0.1 Parameter registers — `self` is the LAST SIL parameter and only the *used* fields of an exploded self survive.**
`<Arg[2] = Exploded>` (kind) / `<Arg[3] = Exploded>` (place) name `self`: Arg[0] = facts, Arg[1] = content, …, self last.
The specialized functions receive only the one array of `self` that they read, in the register right after the declared
arguments (dead-field elimination at LLVM level):

| function | x0 | x1 | x2 | x3 | x4 | x5 |
|---|---|---|---|---|---|---|
| `kind(for:_:)` 0x1004a8438 | `FileFacts*` | `FileContent*` | `self.taught` storage | – | – | – |
| `place(for:_:category:)` 0x1004a7268 | `FileFacts*` | `FileContent*` | `category` tag (`and w8, w2, #0xff` 0x1004a72a4) | `self.placed` storage | – | – |
| `weigh(...)` 0x1005c9404 | `FileFacts*` | `FileContent*` | `reading.category` | `reading.certainty` | `judged` (tag, 0x16 = nil) | `open` |

Callers confirm: `build` 0x1005be7f4 `ldp x2, x8, [x20, #0x38]` (= Tidier+0x38 = `lessons.taught`) before 0x1005be808;
`build` 0x1005c0ef0 `ldr x3, [x19, #0x188]` (saved 0x1005be7f8 from Tidier+0x40 = `lessons.placed`) before 0x1005c0ef4;
`build` 0x1005befd4–0x1005beff8 sets x0..x5 (x5 = `[x19+0x174] & 0xff == 0x16`) before 0x1005beff8.

**0.2 Small-string immediates (mov/movk):** `-0x1f00000000000000` = 0xE100… (count 1, " ");
`-0x5c00000000000000` = 0xA400… (UTF-8 small, count 4, bytes D8 A7 D9 84 = "ال");
`-0x5b00000000000000` = 0xA500… (count 5, 20 D8 A7 D9 84 = " ال"); `-0x1c00000000000000` = 0xE400… ("%.2f", "none").
Cross-checked against `duplicate` ("Same as “" 0x1005c700c: raw1 = E2 80 9C + 0xAB count 11; "”" 0x1005c7048: E2 80 9D + 0xA3 count 3).

**0.3 `String.hasPrefix` operand order:** prefix in x0/x1, self in x2/x3 (repo-verified toolchain fact, SESSIONS.md
line 6386: "the original isGST 0x10049f6e0 and the CI candidate agree"). The literal sits in x0/x1 in all four sites below,
so the source is `word.hasPrefix("ال")`, never `"ال".hasPrefix(word)`.
`UTType.conforms(to:)`: `to:` in x0 (pointer, indirect), self in x20 (`swiftself`) — same pattern as the decoded
`Tidier.known` (0x1005b8e40 / 0x1005b8e44).

**0.4 The binary's `Tidier.Weights` is EIGHT `Double`s, not the five `Int`s in the current `Sources/TidyCore/Tidier.swift`.**
`one-time initialization token for current` (0x1007753d8) → `swift_once` 0x1005ca244 → 0x1005c5738 → closure
0x1005c5770 (2224 B): `ProcessInfo.processInfo.environment["FLORIST_WEIGHTS"]`, split on "," then "=", each
`name=value` with `Double(value)` (`_$sSdySdSgSscfC` 0x1005c5b0c) matched by name through `_stringCompareInternal`.
Names (compare chain 0x1005c5b98–0x1005c5f40) and default values (0x1005c5fa0–0x1005c5fd4, stored `stp` pairs):

| slot | name | default | who reads it in `weigh` |
|---|---|---|---|
| +0x00 | `certain` | 2.5 | d13, weight of `reading.category` when certainty == .certain |
| +0x08 | `likely` | 0.5 | d14, when certainty == .likely |
| +0x10 | `weak` | 0.25 | d15, when certainty == .weak |
| +0x18 | `s9` | 2.0 | d11, second-opinion weight at probability ≥ 0.9 |
| +0x20 | `s7` | 1.0 | d12, second-opinion weight at probability ≥ 0.7 |
| +0x28 | `model` | 1.0 | d8, weight of the model's `judged` category |
| +0x30 | `margin` | 1.25 | d10, the doubt threshold |
| +0x38 | `always` | 1.0 | d9 on the no-second-opinion path: `<= 0 → (nil, false)` |

Field names are the env names (no field descriptor for `Weights` is reflected); `FLORIST_WEIGHTS` is the key (0x1005c57f8:
0x544F_5349_524F_4C46 "FLORIST_" / 0xEF53_5448_4749_4557 "WEIGHTS"+0xEF count 15).

**0.5 `Lessons.identity(_:)` — helper called by both Lessons functions; NOT in the sources.** Exact name:
`static TidyCore.Lessons.identity(TidyCore.FileContent) -> Swift.String`, used as
`function signature specialization <Arg[1] = Dead> of …` 0x1004a705c (524 B). The `<Arg[1] = Dead>` does NOT mean the
`FileContent` is unused — x0 IS the content pointer (`mov x19, x0`, `ldp x20, x21, [x0]` = text). Decoded body (bonus, see
Appendix A): `Classifier.plain(<first two text lines joined " "> + " " + (content.sender ?? "") + " " + (Letterhead.sender(content) ?? ""))`.

**0.6 Unspaced-script probe (same idiom as KnownDocuments.isPaid/isDue/isGST, already in the repo with macOS-verified
codegen):** `word.unicodeScalars.first` (specialized `Collection.first.getter` 0x1004c3600 over `String.UnicodeScalarView`),
tag byte (bits 32–39) == 1 → nil. The SIMD constants 0x100617b20/b30 decode to six closed ranges (SLP-vectorized four +
two masked compares): U+3040…30FF (Hiragana/Katakana), U+3400…9FFF (ideographs), U+F900…FAFF (CJK compatibility),
U+AC00…D7AF (Hangul syllables), then `& 0xffffff00 == 0x1100` (U+1100…11FF Hangul Jamo), `& 0xffffff80 == 0xE00`
(U+0E00…E7F Thai). Arabics: `sub w8, w0, #0x620; cmp w8, #0x2a; b.hi` = U+0620…064A.

**0.7 The trace helper:** `Self.trace` = `@TaskLocal static var trace: Trace?` (token 0x1007750e0), `note(_:)` =
`Trace.note` (lock, append to `noted`, unlock) — matches `Trace` in the repo's Tidier.swift.

---

## 1. `TidyCore.Lessons.kind(for: FileFacts, _: FileContent) -> (category: FileCategory, because: String)?`

**(a) Signature as the binary names it** — `function signature specialization <Arg[2] = Exploded> of TidyCore.Lessons.kind(for: TidyCore.FileFacts, _: TidyCore.FileContent) -> (category: TidyCore.FileCategory, because: Swift.String)?`, 0x1004a8438, 1592 B, file TidyCore/Lessons. No unspecialized copy exists in the debug map (the only entries with "Lessons.kind(for" are this one and its two call sites). No closures.

**(b) Reconstructed body** (local names are placeholders — the binary gives none: `name`, `identity`, `i`, `entry`, `word`, `surrounded`, `arabic`):

```swift
extension Lessons {
    func kind(for facts: FileFacts, _ content: FileContent) -> (category: FileCategory, because: String)? {
        guard !taught.isEmpty else { return nil }                                   // 0x1004a8458-0x1004a8460 → 0x1004a8a3c
        let name = Classifier.plain(facts.baseName + " "                            // 0x1004a8470-0x1004a849c, plain 0x1004a85e4
            + facts.origins.map(SiteNames.name(ofHost:)).joined(separator: " "))   // 0x1004a84a4-0x1004a85c8
        let identity = Lessons.identity(content)                                    // 0x1004a85f8-0x1004a8604
        for i in stride(from: taught.count - 1, through: 0, by: -1) {               // 0x1004a8608-0x1004a8688: last entry first
            let entry = taught[i]                                                   // 0x1004a8698-0x1004a86a0 (40-byte Taught)
            let word = entry.word
            // --- probe #1, against `name` (0x1004a86a4-0x1004a8878) ---
            if let first = word.unicodeScalars.first,                              // 0x1004a86ac; nil → surrounded form
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if name.contains(word) { return (entry.category, word) }            // 0x1004a87c0-0x1004a87fc → hit 0x1004a8a10
            } else {                                                                 // 0x1004a86f4
                var surrounded = " "                                                 // 0x1004a86fc-0x1004a8714
                surrounded += word                                                   // 0x1004a8724
                surrounded += " "                                                   // 0x1004a8734
                if name.contains(surrounded) { return (entry.category, word) }      // 0x1004a8760-0x1004a8770 → hit 0x1004a8a00
                if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value,   // 0x1004a877c, 0x1004a878c-0x1004a8794
                   !word.hasPrefix("ال") {                                           // 0x1004a87ac
                    var arabic = " ال"                                              // 0x1004a8808-0x1004a881c
                    arabic += word                                                  // 0x1004a882c
                    arabic += " "                                                   // 0x1004a883c
                    if name.contains(arabic) { return (entry.category, word) }      // 0x1004a8860-0x1004a8878 → hit 0x1004a8a10
                }
            }
            // --- probe #2: the same three tests against `identity` (0x1004a887c-0x1004a89fc) ---
            if let first = word.unicodeScalars.first,                              // 0x1004a8884
               ("\u{3040}"..."\u{30FF}").contains(first) || ("\u{3400}"..."\u{9FFF}").contains(first)
               || ("\u{F900}"..."\u{FAFF}").contains(first) || ("\u{AC00}"..."\u{D7AF}").contains(first)
               || ("\u{1100}"..."\u{11FF}").contains(first) || ("\u{0E00}"..."\u{0E7F}").contains(first) {
                if identity.contains(word) { return (entry.category, word) }        // 0x1004a8640-0x1004a8670 → hit 0x1004a8a10
            } else {                                                                 // 0x1004a88cc
                var surrounded = " "                                                 // 0x1004a88d8-0x1004a88e8
                surrounded += word                                                   // 0x1004a88f4
                surrounded += " "                                                   // 0x1004a8904
                if identity.contains(surrounded) { return (entry.category, word) }  // 0x1004a8930-0x1004a8940 → hit
                if let first = word.unicodeScalars.first, case 0x620..<0x64B = first.value,   // 0x1004a894c, 0x1004a895c-0x1004a8964
                   !word.hasPrefix("ال") {                                           // 0x1004a897c
                    var arabic = " ال"                                              // 0x1004a8990-0x1004a89a4
                    arabic += word                                                  // 0x1004a89b4
                    arabic += " "                                                   // 0x1004a89c4
                    if identity.contains(arabic) { return (entry.category, word) }  // 0x1004a89e8-0x1004a89f8 → hit
                }
            }
        }                                                                           // next i: 0x1004a8674-0x1004a8688; i == -1 → 0x1004a8a2c
        return nil                                                                   // 0x1004a8a2c-0x1004a8a6c: (0, (0, 0))
    }
}
```

In terms closer to a source that would inline to exactly this (two inlined copies, first `name`, then `identity`,
joined by `||`): `if appears(word, in: name) || appears(word, in: identity) { return (entry.category, word) }`, where
`appears` is the KnownDocuments "unspaced / surrounded / Arabic-article" probe. `because` is the Taught entry's own
`word` string itself (returned by value from `ldp x23, x24, [x21, #-8]`, no composition).

**(c) Evidence**

| statement | addresses / instructions |
|---|---|
| empty `taught` → nil | `ldr x8, [x2, #0x10]` 0x1004a8458 (count), `cbz x8, #0x1004a8a3c` 0x1004a8460; 0x1004a8a3c `mov x0, #0; mov x23/x24, #0` → 0x1004a8a48 `mov x1, x23; mov x2, x24; ret` (nil ⟺ object word 0; caller `cbz x2` 0x1005be81c) |
| `facts.baseName` | FileFacts metadata 0x1004a8474; `ldrsw x8, [x24, #0x18]` = field 2 = `baseName` (fields: +0x10 url, +0x14 name, +0x18 baseName); copy 0x1004a8484, retain 0x1004a848c |
| `+ " "` | `mov w0, #0x20; mov x1, #-0x1f00000000000000` then `String.append` 0x1004a849c |
| `facts.origins.map(SiteNames.name(ofHost:))` | `ldrsw x8, [x24, #0x30]` = field 8 `origins: [String]` 0x1004a84a4; count 0x1004a84ac; empty→`__swiftEmptyArrayStorage` 0x1004a84b4/0x1004a84b8; `_createNewBuffer(bufferIsUnique: 0, minimumCapacity: count, grow: 0)` 0x1004a84d0 / 0x1004a8534 (Array.map); per element `ldp x0, x1, [x27, #-8]` 0x1004a84dc then direct `bl` (no closure context) 0x1004a84e0 → `<Arg[1] = Dead> of SiteNames.name(ofHost: String) -> String` 0x100593400 |
| `.joined(separator: " ")` | metadata [String] 0x1004a8564, witness [String]:BidirectionalCollection 0x1004a8584, `mov w0, #0x20 / 0xE100…` + `joined` 0x1004a859c |
| `(baseName + " ") + joined` | restore 0x1004a85b0, retain 0x1004a85b8, `String.append` 0x1004a85c8, releases 0x1004a85cc/0x1004a85d8 |
| `Classifier.plain(...)` | `ldp x0, x20, [sp, #0x60]` 0x1004a85dc, `<Arg[1] = Dead> of Classifier.plain(String)` 0x1004a85e4 → result (x0, x19) = `name` |
| `Lessons.identity(content)` | `mov x0, x21` 0x1004a85f8, call 0x1004a85fc → [sp,#0x38]/[sp,#0x48] |
| reverse iteration, 40-byte stride | `ldr x9, [sp, #0x30]` (count), `sub x26, x9, #1` (i = count−1), `mov w8, #0x28; madd x21, x9, x8, x23` (end = storage + 40·count) 0x1004a8608–0x1004a8614; element = `[x21, #-8]` (= storage+0x20+40·(count−1)); per turn `sub x26, x26, #1; sub x21, x21, #0x28` 0x1004a867c/0x1004a8680; exit `cmn x26, #1; b.eq 0x1004a8a2c` (i == −1) 0x1004a8684; bounds `cmp x26, x8; b.ge 0x1004a8a28 brk #1` 0x1004a8690 |
| entry fields | `ldp x23, x24, [x21, #-8]` = word (String, +0); `ldrb w8, [x21, #8]` = element+0x10 = `category`; `[sp, #0x28]` 0x1004a8698–0x1004a86a0 (Taught: word 16 B, category at +16, `times` +24 = 40 B) |
| `word.unicodeScalars.first` | `Collection.first.getter` 0x1004a86ac (0x1004c3600); nil ⟺ `(x0 & 0xFF00000000) == 0x100000000` 0x1004a86b0–0x1004a86b8 (x22 = 0x100000000 set 0x1004a8618) |
| unspaced scripts → `name.contains(word)` | SIMD 0x1004a86bc–0x1004a86d4 (`dup v0.4s, w0; ldp q1, q2, [sp]; add v0, v0, v2; cmhi v0, v1, v0; umaxv`), constants from 0x100617b20 (`q2` = bounds FFFFCFC0/FFFFCC00/FFFF0700/FFFF5400) and 0x100617b30 (`q1` = sizes C0/6C00/200/2BB0) loaded 0x1004a8624–0x1004a8638; `and w8, w0, #0xffffff00; cmp w8, #0x1100` 0x1004a86d8–0x1004a86e4; `and w8, w0, #0xffffff80; cmp w8, #0xe00` 0x1004a86e8–0x1004a86f0; → block A 0x1004a87c0: `StringProtocol.contains` 0x1004a87f4 (String metadata 0x1007561e0 in x1/x2, witness 0x10036039c) → `tbnz → 0x1004a8a10` (return) else fall to probe #2 |
| surrounded form | block B 0x1004a86f4: `" "` stored 0x1004a86fc–0x1004a8708, `_swift_bridgeObjectRetain_n(x24, 2)` 0x1004a8714, `append` 0x1004a8724 and 0x1004a8734, `contains` 0x1004a8760, `tbnz w20 → 0x1004a8a00` → 0x1004a8a10 return |
| Arabic range + article | block C' 0x1004a8774: `first.getter` 0x1004a877c, `sub w8, w0, #0x620; cmp w8, #0x2a; b.hi 0x1004a87b4` 0x1004a878c–0x1004a8794; `hasPrefix` 0x1004a87ac with literal `0x84d9a7d8 / -0x5c00000000000000` (="ال") in x0/x1, `(x23, x24)` = word in x2/x3; `tbz w0, #0 → block D` (true → skip) |
| Arabic probe | block D 0x1004a8800: literal `0x84d9a7d820 / -0x5b00000000000000` (" ال") 0x1004a8808–0x1004a881c, appends 0x1004a882c/0x1004a883c, `contains` 0x1004a8860, `tbnz → 0x1004a8a10` |
| probe #2 = same against `identity` | entry 0x1004a887c (reached from A-miss 0x1004a87f8, C'-skip 0x1004a87b4, D-miss 0x1004a8878): `first.getter` 0x1004a8884; unspaced → 0x1004a8640 (`identity` = [sp,#0x38]/[sp,#0x48] → [sp,#0x60] 0x1004a8640, `contains` 0x1004a866c, `tbnz → 0x1004a8a10`); surrounded 0x1004a88cc (`contains` 0x1004a8930); Arabic 0x1004a8944 (`hasPrefix` 0x1004a897c, `contains` 0x1004a89e8, hit `b 0x1004a8a10` 0x1004a89fc); every miss → 0x1004a8674 (release word, next i) |
| hit returns `(entry.category, word)` | 0x1004a8a10: release `name.object` (x19) and `identity.object` ([sp,#0x48]); 0x1004a8a20 `ldr x0, [sp, #0x28]` (category), `mov x1, x23; mov x2, x24` 0x1004a8a48–0x1004a8a4c — the element's `word`, unchanged |
| exhausted → nil | 0x1004a8a2c: release identity, `mov x0, #0; mov x23/x24, #0` 0x1004a8a3c |

The literal in `hasPrefix` is `"ال"` (count 4) and the composed one `" ال" + word + " "` — both as in KnownDocuments.

**(d) OPEN**

Real unknowns:
1. **Loop spelling.** The code tracks both an index (x26, bounds-checked against `count`) and a pointer that steps −40 —
   consistent with `taught[i]` under `for i in stride(from: taught.count - 1, through: 0, by: -1)`, `taught.indices.reversed()`,
   or `taught.reversed()` (whose `IndexingIterator` also leaves a subscript bounds check). Semantics (last taught first) are fixed.
2. **Explicit empty guard vs. compiler-hoisted first-iteration check.** `cbz` on `taught.count` precedes every other instruction
   including the `name`/`identity` setup; a source `guard !taught.isEmpty else { return nil }` gives exactly this; without it
   LLVM would have to sink the (pure) setup after the hoisted loop guard. Unobservable either way (no side effects before the loop).
3. **Whether `identity` is computed once before the loop (as the binary does) in the source** — it must be: `identity(content)`
   is called once at 0x1004a85fc and the result register/slot is reused by both probes.

Spelling variants that compile identically (not unknowns):
- The Arabic range: this function emits `cmp w8, #0x2a; b.hi` (42), i.e. one of the SESSIONS "E–H" spellings
  (`(0x620...0x64A) ~=`, `>= && <=`, `case 0x620..<0x64B`, inner `switch`), NOT the `cmp #0x2b; b.hs` form isGST has.
- `"\u{3040}"..."\u{30FF}"` closed ranges over `Unicode.Scalar` (`contains(first)`) vs `first.value` integers — same SIMD.
- `" " + word + " "` vs two `append`s on a `var` — the binary is two appends with no `String.+` call.
- `Classifier.plain(a + " " + b)` vs `var s = a; s += " "; s += b` — binary is two `append`s.

---

## 2. `TidyCore.Lessons.place(for: FileFacts, _: FileContent, category: FileCategory) -> Lessons.Placed?`

**(a) Signature** — `function signature specialization <Arg[3] = Exploded> of TidyCore.Lessons.place(for: TidyCore.FileFacts, _: TidyCore.FileContent, category: TidyCore.FileCategory) -> TidyCore.Lessons.Placed?`, 0x1004a7268, 860 B, TidyCore/Lessons. No unspecialized copy, no closures. Result returned indirectly through x8 (40-byte `Placed`, zero-filled = nil; the caller tests `word.object == 0`: `cbz x9, 0x1005c0f40` after `ldp x10, x9, [x29, #-0xb8]`).

**(b) Reconstructed body** (placeholders: `name`, `identity`, `i`, `entry`):

```swift
extension Lessons {
    func place(for facts: FileFacts, _ content: FileContent, category: FileCategory) -> Placed? {
        guard !placed.isEmpty else { return nil }                                   // 0x1004a7288-0x1004a7290 → 0x1004a752c
        let name = Classifier.plain(facts.baseName + " "                            // 0x1004a72ac-0x1004a72d8, plain 0x1004a7420
            + facts.origins.map(SiteNames.name(ofHost:)).joined(separator: " "))   // 0x1004a72e0-0x1004a7404
        let identity = Lessons.identity(content)                                    // 0x1004a7434-0x1004a7440
        for i in stride(from: placed.count - 1, through: 0, by: -1) {               // 0x1004a7444-0x1004a7488: last placed first
            let entry = placed[i]                                                  // 0x1004a7498-0x1004a74a0
            if entry.category == category,                                         // 0x1004a74bc-0x1004a74c4
               Classifier.has(entry.word, in: name)                                 // 0x1004a74dc
               || Classifier.has(entry.word, in: identity) {                        // 0x1004a74f4
                return entry                                                        // 0x1004a7544-0x1004a7574 (word, category, folder copied)
            }
        }
        return nil                                                                  // 0x1004a759c-0x1004a75c0 (zero-filled Placed)
    }
}
```

**(c) Evidence**

| statement | addresses / instructions |
|---|---|
| empty `placed` → nil | `ldr x9, [x3, #0x10]` 0x1004a7288, `cbz x9, #0x1004a752c` 0x1004a7290; 0x1004a752c `mov x21/x20/x27/x28/x25, #0` → 0x1004a7568 stores zeros to [x8] |
| arguments saved | `str x8, [sp]` 0x1004a72a0 (indirect result pointer); `and w8, w2, #0xff; str w8, [sp, #0x14]` 0x1004a72a4–0x1004a72a8 (category) |
| `name` built exactly as in kind(for:) | baseName field (+0x18) 0x1004a72b8, `append " "` 0x1004a72d8, origins field (+0x30) 0x1004a72e0, map with `SiteNames.name(ofHost:)` 0x1004a731c (buffer 0x1004a730c / 0x1004a7370), `joined` 0x1004a73d8 (" " 0x1004a73cc), `append` 0x1004a7404, `plain` 0x1004a7420 → (x24, x23) |
| `identity` | 0x1004a7438 → `x26` / `[sp, #8]` |
| reverse loop | `sub x19, x9, #1` (i), `mov w8, #0x28; madd x8, x9, x8, x21; add x22, x8, #8` (x22 = &element.category: storage+40·count+8 = element+0x10 of the last one) 0x1004a7444–0x1004a7454; per turn `sub x19, x19, #1; sub x22, x22, #0x28` 0x1004a747c/0x1004a7480; exit `cmn x19, #1; b.eq 0x1004a759c` 0x1004a7484; bounds `cmp x19, x8; b.ge 0x1004a7598 brk #1` 0x1004a7490 |
| entry fields | `ldp x21, x20, [x22, #-0x10]` = word (+0), `ldrb w27, [x22]` = category (+0x10), `ldp x28, x25, [x22, #8]` = folder (+0x18) 0x1004a7498–0x1004a74a0; owned copies `retain_n` ×2 each 0x1004a74a4–0x1004a74b8 |
| category filter | `ldr w8, [sp, #0x14]; cmp w27, w8; b.ne 0x1004a745c` (next) 0x1004a74bc–0x1004a74c4 |
| `Classifier.has(word, in: name)` | `mov x0, x21; mov x1, x20 (word); mov x2, x24; mov x3, x23 (name)` 0x1004a74cc–0x1004a74d8, `<Arg[2] = Dead> of Classifier.has(_:in:)` 0x1004a74dc, `tbnz w0 → 0x1004a7544` 0x1004a74e0 |
| `|| Classifier.has(word, in: identity)` | `(x21, x20, x26, [sp,#8])` 0x1004a74e4–0x1004a74f0, call 0x1004a74f4, releases 0x1004a7500/0x1004a7508, `tbz w27 → 0x1004a746c` (next) 0x1004a750c, `tbnz → 0x1004a7544` otherwise |
| miss → next / exhausted | 0x1004a745c (`release_n x25, 2; x25 = x20; release x25; release x20`); 0x1004a746c (same for the second `has`); i == −1 → 0x1004a759c releases name/identity and zero-fills |
| hit returns the entry itself | 0x1004a7544: releases x25, x20 (one retain pair left = the moved copy), x23 (name), [sp,#8] (identity); `ldp x8, [sp]; ldr w27, [sp,#0x14]`; 0x1004a7568 `stp x21, x20, [x8]` (word), `stp w9, x28, [x8, #0x10]` (category, folder.countAndFlags), `str x25, [x8, #0x20]` (folder.object) |

**(d) OPEN**
1. Loop spelling (same three candidates as 1(d).1); semantics = last `placed` first.
2. Explicit `guard !placed.isEmpty` vs hoisted check (same reasoning as 1(d).2).
3. Source spelling of `entry.category == category` vs `category == entry.category` — the compare is `cmp w27(entry), w8(arg)`,
   order irrelevant to codegen (single byte compare).
No case-insensitive option is passed to `has` beyond what `Classifier.has` does itself (`range(of:options: .caseInsensitive)`).

---

## 3. `static TidyCore.Tidier.weigh(_: FileFacts, _: FileContent, reading: (category: FileCategory, certainty: Classifier.Certainty), judged: FileCategory?, open: Bool) -> (category: FileCategory?, doubt: Bool)`

**(a) Signature** — `function signature specialization <Arg[6] = Dead> of static TidyCore.Tidier.weigh(_: TidyCore.FileFacts, _: TidyCore.FileContent, reading: (category: TidyCore.FileCategory, certainty: TidyCore.Classifier.Certainty), judged: TidyCore.FileCategory?, open: Swift.Bool) -> (category: TidyCore.FileCategory?, doubt: Swift.Bool)`, 0x1005c9404, 3916 B, TidyCore/Tidier. Caller: only `Tidier.build` 0x1005beff8.
The result is packed in w0: `category tag | doubt << 8` (`orr w0, w9, w8` 0x1005c9fe4; `str w0, [x19, #0x1b0]` in build).
`Arg[6]` is dead: the caller sets x0–x5 only; the seventh lowered argument is not received and not used (OPEN what it was).

**All closures of `weigh` (complete list from the debug map — every entry whose name contains "in static TidyCore.Tidier.weigh"):**
1. `closure #5 (TidyCore.FileCategory) -> (Swift.Int, Swift.String) in …weigh` — partial apply forwarder 0x1005cec68 (80 B) which IS the body (no separate entry): the rank function used as a value and captured by closure #6.
2. `closure #6 ((key: TidyCore.FileCategory, value: Swift.Double), (key: TidyCore.FileCategory, value: Swift.Double)) -> Swift.Bool in …weigh` — partial apply forwarder 0x1005cecc0 (28 B: `ldp x2, x3, [x20, #0x10]; bl 0x1005c6020`), body 0x1005c6020 (252 B): the `sorted(by:)` comparator.
There are no others (no implicit closures: the `plausible` / `identity` calls use their own). The string-compare and keypath
closures that appear in the walk (0x1005b7934 etc.) belong to `plausible`, not to `weigh`.

**(b) Reconstructed body** (placeholders: `weights`, `pageKind`, `pageProbability`, `shape`, `probability`, `second`,
`secondProbability`, `scores`, `order`, `ranked`, `top`, `runnerUp`, `margin`, `first`, `lhs`, `rhs`, `vote`):

```swift
extension Tidier {
    static func weigh(_ facts: FileFacts, _ content: FileContent,
                     reading: (category: FileCategory, certainty: Classifier.Certainty),
                     judged: FileCategory?, open: Bool) -> (category: FileCategory?, doubt: Bool) {
        guard open else { return (nil, false) }                                        // 0x1005c9484 → 0x1005c9fd8
        if let type = facts.type, type.conforms(to: .image), content.paper != true {   // 0x1005c948c-0x1005c94ec
            return (nil, false)                                                         //   → 0x1005c9fd8
        }
        let weights = Tidier.Weights.current                                            // 0x1005c94f0-0x1005c9514: d13..d9 = the 8 Doubles

        var pageKind: FileCategory? = nil                                              // x19/w20 = 0.0 / 0x16
        var pageProbability: Double = 0
        if let page = content.pageKind, let kind = FileCategory(rawValue: page) {      // 0x1005c951c-0x1005c9554
            pageKind = kind                                                             //   nil pageKind → (nil, 0.0) 0x1005c955c csel
            pageProbability = content.pageKindProbability ?? 0                          // 0x1005c9568-0x1005c9580 (tag 1 → 0)
        }

        var shape: FileCategory? = nil                                                 // x22 / x19
        var probability: Double = 0
        if let (paperKind, paperProbability) = PaperKinds.kind(of: content.text) {     // 0x1005c9584-0x1005c9590
            shape = paperKind                                                          //   x8 = paperKind tag, x1 = probability bits
            probability = paperProbability
        } else if pageProbability >= 0.7 {                                             // 0x1005c95a0-0x1005c95c0 (0.7 = 0x3FEB333333333333)
            shape = pageKind
            probability = pageProbability                                               //   else (nil, 0.0)
        }

        if let trace = Self.trace {                                                    // 0x1005c95d4-0x1005c960c ($trace TaskLocal, _swift_task_localValueGet)
            if let shape = shape {                                                    // 0x1005c964c-0x1005c9664 (tag != 0x16)
                trace.note("second opinion: \(shape.rawValue) \(String(format: "%.2f", probability))"
                           + (Self.plausible(shape, content.text) ? "" : " (not borne out)"))   // 0x1005c9694-0x1005c9754
            } else {
                trace.note("second opinion: none")                                     // 0x1005c9668-0x1005c9758
            }
        }

        if let shape = shape, Self.plausible(shape, content.text) {                   // 0x1005c97f8-0x1005c9814
            if judged == nil {                                                         // 0x1005c981c-0x1005c9828 (0x16 → block below)
            switch reading.certainty {                                                 // 0x1005c982c-0x1005c9838: 0 → A, 1 → B, else → C
            case .weak:                                                                // A 0x1005ca1cc
                if probability >= 0.9 { return (shape, false) }                       //   → 0x1005ca228: w9 = 0, x8 = shape
                if probability >= 0.7 { return (shape, true) }                        //   → 0x1005ca1bc: w9 = 0x100
                return (nil, false)                                                    //   → 0x1005c9fd8
            case .likely:                                                              // B 0x1005c983c
                if reading.category == shape { return (nil, false) }                  //   `and w8, w23, #0xff; cmp w8, w22, uxtb; b.eq`
                return (probability >= 0.9 ? shape : nil, true)                       //   `csel w8, w22, w8, ge` → 0x1005ca1bc
            case .certain:                                                             // C 0x1005ca1fc
                if reading.category == shape { return (nil, false) }                   //   `cmp w10, w22, uxtb; b.eq 0x1005c9fe0`
                return (nil, probability >= 0.9)                                       //   ≥ 0.9 → 0x1005ca1bc (doubt), else (nil, false)
            }
            }
        } else if weights.always <= 0 || judged == nil {                               // 0x1005c9868-0x1005c9884
            return (nil, false)                                                        //   `fcmp d9, #0.0; b.le`; `cmp w8, #0x16; b.eq`
        }
        // here judged != nil on every path (the switch returns on all of its paths; the else-branch returned when nil).
        // x22 / d9 are the two values the two incoming paths agree on: "shapeIsPlausible" below means the gate at
        // 0x1005c97f8-0x1005c9814 (shape non-nil && plausible) was passed.
        let second: FileCategory = shapeIsPlausible ? shape! : reading.category         // x22 = shape (0x1005c97e0) / = x23 = reading.category (0x1005c987c)
        let secondProbability: Double = shapeIsPlausible ? probability : 0              // d9 = probability (fmov 0x1005c9818) / 0.0 (movi 0x1005c9874)

        var scores: [FileCategory: Double] = [:]                                       // 0x1005c9888-0x1005c9894 (dictionaryLiteral with 0 pairs)
        scores[reading.category, default: 0] += reading.certainty == .certain ? weights.certain
                                             : reading.certainty == .likely ? weights.likely : weights.weak   // 0x1005c9898-0x1005c9940
        scores[second, default: 0] += secondProbability >= 0.9 ? weights.s9
                                          : secondProbability >= 0.7 ? weights.s7 : 0                      // 0x1005c9944-0x1005c9a0c
        scores[judged!, default: 0] += weights.model                                   // 0x1005c9a10-0x1005c9ab8 (x26 = judged)

        let order: (FileCategory) -> (Int, String) = { category in                     // closure #5, ctx 0x1005c9abc-0x1005c9adc: (judged, reading.category, certainty)
            (category == judged ? 0 : category != reading.category ? 2 : 1, category.rawValue)   // 0x1005cec74-0x1005cecb4
        }
        let ranked = Array(scores).sorted { lhs, rhs in                                // 0x1005c9abc-0x1005c9b88 (Array(dict) 0x1005c9b00/0x1005c9b18, _stableSortImpl 0x1005c9b88)
            lhs.value != rhs.value ? lhs.value > rhs.value : order(lhs.key) < order(rhs.key)   // closure #6 0x1005c6020
        }
        guard let top = ranked.first else { return (nil, false) }                      // 0x1005c9b8c-0x1005c9b90 → 0x1005c9fc0
        let runnerUp = ranked.count > 1 ? ranked[1].value : 0                            // 0x1005c9b94-0x1005c9ba0 (d8)
        let margin = top.value - runnerUp                                               // 0x1005c9ba4-0x1005c9bd0 `fsub d8, d11, d8`
        if let trace = Self.trace {                                                     // 0x1005c9bb4-0x1005c9bc4
            trace.note("paper model: \(top.key.rawValue) \(String(format: "%.2f", probability)) | votes: \(ranked.map { "\($0.key.rawValue) \($0.value)" }.joined(separator: ", "))| margin \(margin)")   // 0x1005c9bd8-0x1005ca17c; the "%.2f" arg is d9 = the second-opinion probability (shape probability, else 0.0), NOT top.value
        }
        return (top.key == judged ? nil : top.key, margin < weights.margin)             // 0x1005ca184-0x1005ca1c8
    }
}
```

Notes on the body above:
- `shapeIsPlausible` is an explanatory placeholder (the binary has no such variable): when the shape is nil or not
  plausible the binary sets x22 = x23 = `reading.category` (0x1005c987c `mov x22, x23`) and d9 = 0.0
  (0x1005c9874 `movi v9.2d, #0`), i.e. the second `+=` adds 0 to a key that already exists — a no-op. A source reading is:
  `let second = (shape plausible) ? shape! : reading.category` is unnatural; more likely the source is
  `scores[shape ?? reading.category, default: 0] += (plausible ? probability : 0) >= 0.9 ? … : …` — OPEN (1c below).
- `scores[judged!, default: 0]`: the compiler knows `judged` is non-nil here (the `.some` path returns in the switch; the
  no-shape path returns at 0x1005c9884 when nil) so no trap is emitted for the unwrap; the source may be `judged!` or an
  `if let judged` folded by the optimizer — OPEN (1d below).
- The exact wording of the trace lines (every literal byte): `"second opinion: "` (16 chars, large literal at 0x1006d9dc0),
  `" (not borne out)"` (16 chars, 0x1006d9de0), `"none"` (0x1005c966c: 0x6F6E/0x656E, 0xE4), `"%.2f"` (0x1005c96f8: 0x2E25/0x6633, 0xE4),
  `"paper model: "` (0x1005c9bf8: 0x6D6F_7220_6570_6170 "paper mo" + 0xED00_0020_3A6C_6564 "del: ", count 13),
  `" | votes: "` (0x1005c9ca8: 0x7365_746F_7620_7C20 " | votes" + 0xEA00_0000_0000_203A ": ", count 10),
  `", "` (0x1005ca09c: 0x202C, 0xE2), `"| margin "` (0x1005ca0d4: 0x7C20_6D20_7261_6967 "| margin" + 0xEA00_206E "n ", count 10).
  The "second opinion" note: `""` + `grow(0x12)` (18) 0x1005c9628; note call 0x1005c978c (`_swift_beginAccess` 0x1005c978c, append 0x1005c97c0).
  The "paper model" note: `grow(0x2a)` (42) 0x1005c9bec.

**(c) Evidence** (all addresses are inside 0x1005c9404–0x1005ca35c unless stated; raw forms quoted from the dump)

| statement | addresses / instructions |
|---|---|
| `open` false → `(nil, false)` | `mov x25, x5` 0x1005c9434 (also x26=x4, x28=x3, x27=x2, x22=x1, x20=x0 0x1005c9438–0x1005c9448); `tbz w25, #0, 0x1005c9fd8` 0x1005c9484 |
| common nil return | 0x1005c9fd8: `mov w9, #0; mov w8, #0x16; and w8, w8, #0xff; orr w0, w9, w8; …ret` 0x1005c9fe0–0x1005ca014 |
| alloca for a `UTType` | UTType metadata 0x1005c9450, VWT size `[x21,#0x40]` 0x1005c945c, `___chkstk_darwin` 0x1005c946c, x24 = buffer |
| `facts.type != nil` | FileFacts field 4 (+0x20) 0x1005c9490; `getEnumTagSinglePayload(x0=&type, w1=1, x2=UTType meta)` 0x1005c94a4 (`blr [VWT+0x30]`), `cmp w0, #1; b.eq 0x1005c94f0` 0x1005c94a8 |
| `type.conforms(to: .image)` | `mov x8, x24; bl UTType.image` 0x1005c94b4 (indirect return), `add x20, x20, x23` (self in x20 = &facts.type) 0x1005c94b8, `mov x0, x24; bl conforms(to:)` 0x1005c94c0, destroy image `blr [VWT+8]` 0x1005c94d4, `tbz w20, #0, 0x1005c94f0` 0x1005c94d8 |
| `content.paper != true` | FileContent field 16 (+0x50) 0x1005c94e4, `ldrb w8, [x22, x8]; tbz w8, #0, 0x1005c9fd8` 0x1005c94e8–0x1005c94ec (bit 0 clear = false or nil) |
| `Weights.current` | token 0x1007753d8 `cmn x8, #1; b.ne 0x1005ca234` (`_swift_once` 0x1005ca244 → 0x1005c5738); `ldp d13, d14, [x8]` 0x1005c9514 (`d13` = +0 certain, `d14` = +8 likely); `ldp d15, d11, [x8, #0x10]` 0x1005c950c (`d15` +0x10 weak, `d11` +0x18 s9); `ldp d12, d8, [x8, #0x20]` 0x1005c9510 (`d12` +0x20 s7, `d8` +0x28 model); `ldp d10, d9, [x8, #0x30]` 0x1005c9514 (`d10` +0x30 margin, `d9` +0x38 always) |
| `pageKind` / `pageProbability` | FileContent field 17 (+0x54) 0x1005c9520; `ldr x20, [x8, #8]` (object) 0x1005c9528, `stur w26, [x29, #-0xe4]` 0x1005c952c (judged saved); nil → `mov x19, #0; mov w20, #0x16` 0x1005c955c–0x1005c9560; else `FileCategory.init(rawValue:)` 0x1005c954c (`and w8, w0, #0xff; cmp w8, #0x16; b.ne 0x1005c9568` 0x1005c9550–0x1005c9558), field 18 (+0x58) `pageKindProbability` 0x1005c9568–0x1005c9570, `and x20, x0, #0xff` 0x1005c9578, `csel x19, xzr, x9, eq` 0x1005c9580 (tag 1 → 0.0) |
| `PaperKinds.kind(of:)` | `ldp x21, x26, [x22]` 0x1005c9584 (text), `<Arg[1] = Dead> of PaperKinds.kind(of: String) -> (category: FileCategory, probability: Double)?` 0x1005c9590 → x0 tag / x1 Double bits |
| second-opinion selection | `mov w9, #0x16` 0x1005c9598, `fmov d0, x19` 0x1005c959c, `0.7` 0x1005c95a0–0x1005c95a8, `csel x10, x20, x10, ge` 0x1005c95b4, `csel x11, x19, xzr, ge` 0x1005c95c0, `csel x9, x9, x10, eq` 0x1005c95c0, `csel x10, x19, x11, eq` 0x1005c95c4, `csel x22, x0, x9, ne` 0x1005c95cc (paper wins), `csel x19, x1, x10, ne` 0x1005c95d0 |
| trace #1 read | token 0x1007750e0 (`$trace`) 0x1005c95d8, `_swift_task_localValueGet` 0x1005c95f0, `ldr x27, [x0]` + `_swift_retain` 0x1005c95fc–0x1005c9604; nil → skip 0x1005c968c (`cbz x0 → TaskLocal.get` 0x1005c9678) |
| "second opinion" line | `mov x28, 0x1000000000000010; mov x25, 0xE000…` 0x1005c9614–0x1005c9620; `grow(0x12)` 0x1005c962c; `"second opinion: "` = `(0x1006d9dc0-0x20) \| 0x8000…` 0x1005c9638–0x1005c9648; `[x29-0x108]=x21, [x29-0x110]=x19` 0x1005c9658–0x1005c9660; nil → `"none"` 0x1005c9668 → 0x1005c9758 |
| `rawValue` + `" "` + `"%.2f"` | `rawValue.getter` 0x1005c9694 → [x29-0xd0], `append " "` 0x1005c96ac, CVarArg array (alloc 0x1005c96cc, `[x0+0x20] = x19`) 0x1005c96f4, `String(format:)` 0x1005c9704, `append` 0x1005c970c, `release` 0x1005c9714 |
| `plausible` + suffix | `mov x0, x22; mov x1, x21; mov x2, x26` 0x1005c9718–0x1005c9720, `plausible` 0x1005c9724, `" (not borne out)"` 0x1005c972c–0x1005c9734, `tst w0, #1; csel` 0x1005c9738–0x1005c9740, `append` 0x1005c9748 |
| note #1 | `ldp x0, x19, [x29, -0xd0]; append` 0x1005c9754–0x1005c9760, `ldp x25, x21, [x29, -0xc0]` 0x1005c976c, `_objc_msgSend$lock` 0x1005c9778, `beginAccess` 0x1005c978c, append 0x1005c97c0, `endAccess` 0x1005c97cc, `unlock` 0x1005c97d4, `_swift_release` 0x1005c97dc |
| save for the decision | `mov x22, x24` (shape) 0x1005c97a0 / 0x1005c97e0; `ldur w28, [x29, #-0x100]` (certainty) 0x1005c97e4; `ldur x21, [x8, #-0x100]` / `ldur x19` 0x1005c97ec–0x1005c97f4 |
| plausible gate | `cmp w23, #0x16; b.eq 0x1005c9868` 0x1005c97f8–0x1005c9800; `plausible` 0x1005c9810, `tbz w0, #0, 0x1005c9868` 0x1005c9814 |
| `judged == nil` → decision block | `ldur w26, [x29, #-0xe4]; and w8, w26, #0xff; cmp w8, #0x16; b.ne 0x1005c9888` 0x1005c981c–0x1005c9828 (non-nil → dictionary) |
| certainty dispatch | `ands w8, w28, #0xff; b.eq 0x1005ca1cc` (0 = weak) 0x1005c982c–0x1005c9830, `cmp w8, #1; b.ne 0x1005ca1fc` (≠1 → certain block) 0x1005c9834–0x1005c9838 |
| `.weak` thresholds | 0x1005ca1cc: `0.7` 0x1005ca1cc–0x1005ca1d4, `b.lt 0x1005c9fd8` 0x1005ca1dc; `0.9` 0x1005ca1e0–0x1005ca1ec, `b.pl 0x1005ca228` 0x1005ca1f0; `x8 = x22` 0x1005ca1f4 |
| `.likely` | 0x1005c983c: `and w8, w23, #0xff; cmp w8, w22, uxtb; b.eq 0x1005c9fd8` 0x1005c983c–0x1005c9844; `0.9` 0x1005c984c–0x1005c9858, `mov w8, #0x16; csel w8, w22, w8, ge` 0x1005c985c–0x1005c9860, `b 0x1005ca1bc` 0x1005c9864 |
| `.certain` | 0x1005ca1fc: `mov w9, #0; and w10, w23, #0xff; mov w8, #0x16` 0x1005ca1fc–0x1005ca204; `cmp w10, w22, uxtb; b.eq 0x1005c9fe0` 0x1005ca208–0x1005ca20c; `0.9` 0x1005ca210–0x1005ca21c; `b.ge 0x1005ca1bc` (→ doubt) 0x1005ca220; `b 0x1005c9fe0` (nil, no doubt) 0x1005ca224 |
| no-shape path | `fcmp d9, #0.0; ldur w26, [x29, #-0xe4]; b.le 0x1005c9fd8` 0x1005c9868–0x1005c9870 (`d9` here is still `Weights.current.always`); `movi v9.2d, #0` 0x1005c9874; `and w8, w26, #0xff; mov x22, x23; cmp w8, #0x16; b.eq 0x1005c9fd8` 0x1005c9878–0x1005c9884 |
| dictionary literal `[:]` | `mov x0, __swiftEmptyArrayStorage; bl _DictionaryStorage…dictionaryLiteral…FileCategory, Double` 0x1005c9888–0x1005c9890; `mov x20, x0` 0x1005c9894 |
| certainty weight (first `+=`) | `and w8, w28, #0xff; cmp w8, #1; fcsel d0, d14, d15, eq; cmp w8, #2; fcsel d13, d13, d0, eq` 0x1005c9898–0x1005c98a8 |
| `_modify`-style subscript | `isUniquelyReferenced` 0x1005c98ac, `__RawDictionaryStorage.find` 0x1005c98bc (key x23), `_insert(at:key:value:)` with value 0.0 (`movi v0.2d, #0` 0x1005c991c) 0x1005c992c, then `ldr d0, [values+8·bucket]; fadd d0, d13, d0; str d0` 0x1005c9934–0x1005c9940 |
| second-opinion weight (second `+=`) | `0.7` 0x1005c9944–0x1005c9950, `fcsel d0, d12, d0, ge` 0x1005c9958 (≥0.7 → d12 = s7), `0.9` 0x1005c995c–0x1005c9968, `fcsel d11, d11, d0, ge` 0x1005c9970 (≥0.9 → d11 = s9, overwriting d11); key x22 0x1005c9984; insert/fadd d11 0x1005c99e8–0x1005c9a0c |
| model weight (third `+=`) | `isUniquelyReferenced` 0x1005c9a10, key x26 (judged) 0x1005c9a20, insert 0x1005c9a94, `fadd d0, d8, d0` 0x1005c9ab4 |
| closure #5 context | `allocObject` (0x13 B) 0x1005c9acc, `strb w26, [x0, #0x10]` (judged) / `strb w23, [x0, #0x11]` (reading.category) / `strb w28, [x0, #0x12]` (certainty) 0x1005c9ad0–0x1005c9adc |
| `Array(scores)` | count 0x1005c9ae0, `_uninitializedCount(count, minimumCapacity: 0)` 0x1005c9b00, `_copySequenceContents` 0x1005c9b18 (x3 = dict), `cmp x20, x19; b.eq …; brk` 0x1005c9b30–0x1005c9b38 |
| sort | `add x8, #0x5cec68` 0x1005c9b44 (closure #5 fn), `stp x8, x19, [x29, #-0xb0]` 0x1005c9b4c (thick ref captured by #6), `isUniquelyReferenced` 0x1005c9b50, `_consumeAndCreateNew` 0x1005c9b60, buffer `(base: +0x20, count)` 0x1005c9b68–0x1005c9b70, `mov x0, #0x1005cecc0; mov x1, x29-0xc0; mov x20, x29-0xd0` 0x1005c9b74–0x1005c9b80, `_stableSortImpl` 0x1005c9b88 |
| top / runner-up / margin | count `ldr x8, [x23, #0x10]` 0x1005c9b8c, `cbz → 0x1005c9fc0` 0x1005c9b90, `movi v8.2d, #0; cmp x8, #1; b.eq` 0x1005c9b94–0x1005c9b9c, `ldr d8, [x23, #0x38]` = ranked[1].value 0x1005c9ba0, `ldr d11, [x23, #0x28]` = top.value 0x1005c9ba4, `ldrb w8, [x23, #0x20]; stur w8, [x9, #-0x100]` = top.key 0x1005c9ba8–0x1005c9bb0 |
| trace #2 read | 0x1005c9bb4–0x1005c9bd8 (same pattern; nil trace → 0x1005ca03c skips the note) |
| "paper model" line | `""` + `grow(0x2a)` 0x1005c9bec, `"paper model: "` 0x1005c9bf8–0x1005c9c18, `rawValue` getter 0x1005c9c20 + `append " "` 0x1005c9c3c, CVarArg `str d9, [x0, #0x20]` 0x1005c9c84 (d9 = second-opinion probability: `fmov d9, x19` 0x1005c9818 / `movi v9, 0` 0x1005c9874, no write in between) + `"%.2f"` 0x1005c9c88–0x1005c9c94, `" | votes: "` 0x1005c9ca8–0x1005c9cc0 |
| votes loop (per ranked element) | `ldr x25, [x23, #0x10]` (count) 0x1005c9cc4, buffer 0x1005c9ce0, `x24 = x23+0x28` 0x1005c9ce4, jump table 0x100622a30 (22 bytes → 0x1005c9d20–0x1005c9f34; tag 20 → the fall-through 0x1005c9f34 with `"code"`) 0x1005c9cec–0x1005c9d1c, each arm: `append(word)` 0x1005c9f3c, `append " "` 0x1005c9f50, `Double.write(to:)` 0x1005c9f6c (interpolation of the value), array append 0x1005c9f90 |
| joined + tail | empty array → 0x1005ca044 (`_swift_release` 0x1005ca048, `__swiftEmptyArrayStorage` 0x1005ca050); 0x1005ca054: type instantiation 0x1005ca070, merged witness accessor 0x1005ca090 (0x1005cecdc, shared — its label is unreliable), `_$sSKsSS7ElementRtzrlE6joined9separatorS2S_tF` 0x1005ca0a8 over the `[String]` vote array |
| joined + tail (cont.) | separator `", "` 0x1005ca09c, `joined` 0x1005ca0a8, `append` 0x1005ca0c8, `"| margin "` 0x1005ca0d4–0x1005ca0ec, `Double.write(to:)` with d8 0x1005ca10c, note 0x1005ca11c–0x1005ca180 |
| final return | releases 0x1005ca184–0x1005ca19c; `mov w8, #0x16; ldur w9, [x9, #-0x100]` (top.key) 0x1005ca1a0–0x1005ca1a8, `cmp w9, w26, uxtb; csel w8, w8, w9, eq` (== judged → nil) 0x1005ca1ac–0x1005ca1b0, `fcmp d8, d10; b.pl 0x1005ca1c4` (margin ≥ `weights.margin` → no doubt) 0x1005ca1b4–0x1005ca1b8, `mov w9, #0x100` (doubt) 0x1005ca1bc / `mov w9, #0` 0x1005ca1c4 |

**Closure #5 body** (forwarder 0x1005cec68): `and w8, w0, #0xff` (category); `ldrb w9, [x20, #0x10]` (judged);
`ldrb w10, [x20, #0x11]` (reading.category); `cmp w8, w10; mov w10, #1; cinc x10, x10, ne` → 2 if ≠ reading, else 1;
`cmp w8, w9; csel x19, xzr, x10, eq` → 0 if == judged; `FileCategory.rawValue.getter` 0x1005cec94; returns `(x0 = Int, x1/x2 = String)`.

**Closure #6 body** (0x1005c6020): `ldr d0, [x0, #8]; ldr d1, [x1, #8]; fcmp d0, d1; b.ne 0x1005c60c0` → `fcmp d1, d0; cset w0, mi` = `b.value < a.value` (LLVM's canonical form of `a.value > b.value`); equal values → `ldrb w0, [x0]; ldrb w25, [x1]; blr x2` (closure #5 on a.key, ctx in x20 = x3) → `mov x23, x0` (rank_a), `mov x24, x1` (name_a.count), `mov x22, x2` (name_a.object); `mov x0, x25; blr x26` (on b.key) → `mov x20, x2` (name_b.object); `cmp x23, x0; b.ne 0x1005c60cc` (ranks differ → `cset lt`) → `rank_a < rank_b`; `cmp x24, x1; ccmp x22, x20, #0, eq; b.eq 0x1005c60ec` (equal → false); else `_stringCompareWithSmolCheck(a.rawValue, b.rawValue, expecting .orderedAscending)` 0x1005c60a0 → `a.rawValue < b.rawValue`.

---

**Appendix A — `Lessons.identity(_:)` (bonus decode, 0x1004a705c, 524 B)**

```swift
extension Lessons {
    /// What a document calls itself: its first two lines, its sender, and the letterhead's sender, flattened.
    static func identity(_ content: FileContent) -> String {
        Classifier.plain(content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)   // 0x1004a709c (maxSplits Int.max 0x1004a7088, omitting 1, keypath closure 0x1004a3134)
            .prefix(2).joined(separator: " ")                                                              // min(count, 2) 0x1004a70a8-0x1004a70b0, ArraySlice 0x1004a70b4-0x1004a70c0, joined 0x1004a7120
            + " "                                                                                          // append " " 0x1004a714c
            + (content.sender ?? "")                                                                       // field 14 (+0x48) 0x1004a7164-0x1004a7184, append 0x1004a71a8
            + " "                                                                                          // append 0x1004a71d8
            + (Letterhead.sender(content) ?? ""))                                                          // 0x1004a71ec, `?? ""` 0x1004a71f0–0x1004a71fc
    }
}
```
Evidence: FileContent metadata 0x1004a715c, field 14 `sender: String?` (`ldrsw x8, [x0, #0x48]`), nil → `(0, 0xE000…)` empty
0x1004a7180–0x1004a7184; `Letterhead.sender` `<Arg[1] = Dead>` 0x1004ae0bc via 0x1004a71ec; `cmp x1, #0; csel x19, xzr, x0, eq`
0x1004a71f0–0x1004a71f4, `mov x8, #-0x2000000000000000; csel x22, x8, x1, eq` 0x1004a71f8–0x1004a71fc;
`Classifier.plain` 0x1004a7234. The `""` is `0xE000…` (count 0).

---

**Appendix B — helpers not in the sources, with what the callers reveal**

| helper | exact demangled name | address / size | what the callers show |
|---|---|---| specialization |
| `Lessons.identity` | `static TidyCore.Lessons.identity(TidyCore.FileContent) -> Swift.String` | 0x1004a705c / 524 B, `<Arg[1] = Dead>` | uses x0 (content) for text, `sender`, and `Letterhead.sender`; decoded in Appendix A |
| `Tidier.plausible` | `static TidyCore.Tidier.plausible(TidyCore.FileCategory, Swift.String) -> Swift.Bool` | 0x1005c9010 / 1012 B, `<Arg[2] = Dead>` | per-category word lists checked with `range(of:options:locale:)` with `Locale.current`-style metadata (3× `Locale` metadata 0x1005c90b4/0x1005c921c/0x1005c9364, `StringProtocol.range(of:options:locale:)` ×4 at 0x1005c9110/0x1005c91a4/0x1005c9278/0x1005c93b4, a `split(whereSeparator:)` 0x1005c9324) — body OPEN |
| `PaperKinds.kind(of:)` | `static TidyCore.PaperKinds.kind(of: Swift.String) -> (category: TidyCore.FileCategory, probability: Swift.Double)?` | 0x10053a35c / 2296 B, `<Arg[1] = Dead>` | returns x0 = tag (0x16 = nil), x1 = probability bits; stub in repo |
| `Tidier.Weights` (type) | `TidyCore.Tidier.Weights` (struct, 8 `Double`) | init closure 0x1005c5770 / 2224 B | see §0.4 |
| `Tidier.build` (caller) | `TidyCore.Tidier.build(_:FileFacts, _:FileContent, judged: Judgement?, folder: URL) -> Proposal` | 0x1005bdf78 / 19808 B | sole caller of `weigh` (0x1005beff8), second caller of `kind(for:)` (0x1005c1fa0), sole caller of `place(for:)` (0x1005c0ef4) |

`// OPEN: body not decoded (0x1005c9010)` — `Tidier.plausible`; `// OPEN: body not decoded (0x10053a35c)` — `PaperKinds.kind(of:)`;
`// OPEN: body not decoded (0x1004ae0bc)` — `Letterhead.sender` (exists in the repo, listed for completeness).
`// OPEN: body not decoded (0x1004a705c)` — `Lessons.identity` (Appendix A has a full decode).

In the reconstructed bodies above, the helper calls are written as plain calls with these comments in mind:
`Lessons.identity(content)  // OPEN: body not decoded (0x1004a705c) — see Appendix A`.

---

## Summary in plain words (10 lines each)

**`Lessons.kind(for:_:)` — which taught word this file carries**
1. Looks only at the user's *taught* entries (`self.taught`), never `renamed` or `placed`; nothing taught → nil.
2. Flattens the file's base name, a space, and the site names of its origins (`SiteNames.name(ofHost:` for each), joined with spaces, through `Classifier.plain` (lowercased, non-letters to spaces, collapsed).
3. Computes `Lessons.identity(content)` once: the first two text lines joined with " ", then the sender, then the letterhead sender — all flattened with `Classifier.plain`.
4. Walks `taught` from the newest entry to the oldest.
5. For each entry's `word`: if its first script is one of the spaceless scripts (Japanese kana, CJK ideographs, Hangul, Thai), a bare `contains` match on `name` counts; otherwise the word must appear with spaces around it (`" word " `).
6. If the word starts with an Arabic letter and does not itself begin with the article "ال", also try `" ال" + word + " "` (the word as written with the article attached).
7. Every one of those tests is tried against `name` first and, if all miss, against `identity`.
8. The first hit returns `(entry.category, word)` — `because` is the taught word itself, not a sentence.
9. No case-folding here beyond what `plain` does; the `contains` calls are plain (case-sensitive) `StringProtocol.contains`.
10. Exhausted → nil.

**`Lessons.place(for:_:category:)` — where a kind went before**
1. Looks only at `self.placed`; empty → nil.
2. Builds the same `name` string as `kind(for:)` (plain base name + origins' site names) and the same `identity(content)`.
3. Walks `placed` from the newest entry to the oldest.
4. An entry counts only if its `category` equals the requested one.
5. Then the entry's `word` must be found in `name` or in `identity` via `Classifier.has(_:in:)` (case-insensitive `range(of:options: .caseInsensitive)`), with no surrounding-space or script rules.
6. Returns the matching `Placed` entry itself (word, category, folder), not a new struct.
7. No scores, probabilities or dates are involved.
8. A placed entry whose category differs is skipped even if the word matches.
9. The `identity` match is second: a word matching both costs the same as one.
10. Exhausted → nil.

**`Tidier.weigh(...) — the "paper model" second opinion**
1. Does nothing (`(nil, false)`) unless `open`; an image-type file must have `content.paper == true` to be weighed at all.
2. Finds a *shape*: `PaperKinds.kind(of: text)` if it has one, else the content's `pageKind` when its probability is ≥ 0.7, else nil.
3. Notes `"second opinion: <name> <p=.2f>"` plus `" (not borne out)"` when `Tidier.plausible(shape, text)` is false, or `"second opinion: none"`, on the trace.
4. With a plausible shape and NO model answer (`judged == nil`) it decides on its own:
   `.weak` reading → nil below 0.7, the shape with doubt from 0.7, the shape without doubt from 0.9;
   `.likely` → nil if the reading already says the shape, else the shape with doubt at ≥ 0.9, otherwise `(nil, true)`;
   `.certain` → nil if the reading says the shape, otherwise only doubt at ≥ 0.9, never a category.
5. Without a plausible shape it only goes on if `Weights.current.always > 0` and the model said something; otherwise `(nil, false)`.
6. Scores: `reading.category` gains `certain` 2.5 / `likely` 0.5 / `weak` 0.25 by certainty; the plausible shape gains `s9` 2.0 at ≥ 0.9 or `s7` 1.0 at ≥ 0.7 (no shape → +0 to the reading); `judged` gains `model` 1.0.
7. The dictionary becomes an array and is sorted by value, descending; ties are broken by `order(key)` = (0 if key == judged, else 1 if key == reading.category, else 2, `rawValue`).
8. `margin` = top value − runner-up value (0 if only one); notes `"paper model: <top> <second-opinion p, .2f> | votes: <name value, …>| margin <m>"` on the trace (the formatted number is the second opinion's own probability, not the top score).
9. Returns `(nil, doubt)` when the top key is the model's own category, else that category; `doubt` is `margin < Weights.current.margin` (1.25).
10. `doubt` therefore means: the strongest competing category is close enough behind (or the second opinion was strong but did not beat the reading) that the proposal should be marked unsure.

---

## Real OPEN items (consolidated)
1. Loop spelling in kind/place (`stride` vs `reversed()`); explicit vs hoisted empty-guard.
2. `Tidier.plausible`, `PaperKinds.kind(of:)` bodies (not in sources, not decoded here).
3. Exact spelling of the no-shape `second` key / the `judged!` in the third dictionary update.
4. `Arg[6] = Dead` of `weigh` — which parameter is dead (x6 is neither set by the caller nor read).
5. `Weights` field identifiers (env names vs Swift property names — the environment names are all we have).
6. Whether `content.paper != true` was spelled with `!= true`, `== false || == nil`, or `!(… ?? false)`.
7. `hasPrefix` operand order: resolved as `word.hasPrefix("ال")` by the repo's verified toolchain fact (§0.3); a probe compile would settle it beyond doubt.
7b. Spelling of the Arabic range (any of the E–H forms that emit `cmp #42; b.hi`).
