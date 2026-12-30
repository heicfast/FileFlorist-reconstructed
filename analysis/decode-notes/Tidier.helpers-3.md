# helpers_3 — decoded functions of the original File Florist binary (read-only decode)

Tooling: `scripts/ff_fn.py` (annotated dump), `scripts/outlined_array.py`, `scripts/xref.py`,
`/tmp/kd/tools/*.py` (list_fns, dumpfn, dis, lit, stubcallers), `swift-demangle` from `/tmp/tc/usr/bin`.
Double constants checked with `ff_fn.dbl`. The result tuple of `kind` is returned packed in **w0**:
low byte = `VideoKind` tag (camera 0, screenRecording 1, meeting 2, social 3, music 4, film 5,
tutorial 6, gameplay 7, other 8), byte 1 (0x100) = `certain` (`orr w0, w8, w9` at 0x1005e14ac).

Calling-convention facts used below (verified in this session):
- `storeEnumTagSinglePayload(x0=&v, w1, w2=numEmpty, x3=meta)`: **w1 = 0 → `.some`, w1 = 1 → `.none`**
  (printedDate 0x1005c4ee8 stores `.some` with w1 = 0 after copying a non-nil payload; `waiting`
  0x1005bdbe8 stores the nil `Moment?` with w1 = 1). `getEnumTagSinglePayload`: 0 = some, 1 = nil
  (`certainKind` 0x1005c61d0: tag 1 → destroy, tag ≠ 1 → take payload).
- `StringProtocol.range(of:options:range:locale:)` (Foundation reabstraction thunk
  `_$sSy10FoundationE5range2of7optionsAB6locale...`) returns `Range<String.Index>?` as
  (x0, x1 = lower/upper index, **w2 = tag, 1 = nil**) — verified in `KnownDocuments.labelledDate`
  0x10049d498 (tag ≠ 1 → the "found" path that slices the text). Arguments: x20 = `self` (indirect),
  x0 = `&of` (indirect), w1 = options, (x2, x3, w4) = `range:` payload+tag, x5 = `&Locale?`,
  [sp] = two `StringProtocol` witness tables, x6 = x7 = `_$sSSN`.
- `CompareOptions` raw: 0x400 = `.regularExpression`, 0x1 = `.caseInsensitive`, 0x401 = both.

---

## 1. `static TidyCore.Tidier.printedSum(_: Swift.String?, _: Swift.String) -> Swift.String?`

Specialization `<Arg[2] = Dead>` at **0x1005ca600**, 1264 bytes, file TidyCore/Tidier.o.
Args: (x0, x1) = `amount: String?`, (x2, x3) = `text: String`, x4 = dead metadata. Result in (x0, x1).
No closures of this function exist in the debug map.

### (b) Reconstructed Swift

```swift
static func printedSum(_ amount: String?, _ text: String) -> String? {
    guard let amount else { return nil }
    let digits = amount.filter { $0.isNumber || $0 == "." || $0 == "," }
    guard let model = TextClues.amount(digits) else { return nil }
    guard let re = try? NSRegularExpression(pattern: "\\d[\\d.,]*\\d|\\d", options: []) else { return amount }
    var values: [Double] = []
    for m in re.matches(in: text) {
        guard let r = m.range(in: text) else { continue }
        if let v = TextClues.amount(String(text[r])) { values.append(v) }
    }
    if values.contains(where: { abs($0 - model) < 0.005 }) { return amount }
    return nil
}
```

### (c) Evidence

| Statement | Address / instruction | Detail |
|---|---|---|
| `guard let amount else { return nil }` | 0x1005ca620 `cbz x1, 0x1005ca714` | String? nil ⟺ object == 0; 0x1005ca714 `mov x0, #0; b 0x1005ca7b0` → returns (0, x1 = 0) |
| two owned copies of `amount` | 0x1005ca64c `retain_n(x1, 2)`, 0x1005ca640 `stp x0,x1,[sp+0x18]` (returned later), 0x1005ca644 `[sp+0x40]` (iterator base) | the returned string is the *original* model amount, not `digits` |
| `digits` starts as `""` | 0x1005ca628-0x1005ca62c `stp xzr, x25(0xFE00000000000000), [sp+0x60]` | empty large string |
| iterate `amount` | 0x1005ca65c `bl String.Iterator.next() -> Character?` (0x1005f9650), end 0x1005ca660 `cbz x1` | `for c in amount` / inlined `filter` |
| `$0.isNumber` | 0x1005ca678 `bl Character.isNumber` (0x1005f9380), 0x1005ca67c `tbnz w0,#0` → append | first operand |
| `== "."` | fast 0x1005ca680/0x1005ca688 (`cmp x24,#0x2e`, `cmp x21, 0xFE10000000000000`), slow 0x1005ca6d4 `_stringCompareWithSmolCheck(c, ".", equal)`, 0x1005ca6e4 `tbnz` → append | second operand |
| `== ","` | fast 0x1005ca6d8-0x1005ca6e0 (`cmp x24,#0x2c`, ccmp), slow 0x1005ca700 compare with "," (0x2c), 0x1005ca704 `tbnz` → append; else 0x1005ca708 release + next | third operand; `\|\|` short-circuit |
| `digits.append(c)` | 0x1005ca69c `bl String.append(_: Character)` (0x1005f962c), x20 = sp+0x60 | |
| `TextClues.amount(digits)` | 0x1005ca730 `bl <Arg[1]=Dead> of static TidyCore.TextClues.amount(Swift.String) -> Swift.Double?` (0x1005aaa68); result x0 = Double, w1 = tag; 0x1005ca744 `cmp w19,#1`, tag 1 → 0x1005ca750 release + return (0,0) | `guard let model … else { return nil }` |
| `try? NSRegularExpression(pattern:options:)` | 0x1005ca768 `NSRegularExpression` class, 0x1005ca76c `objc_allocWithZone`, 0x1005ca774-0x1005ca790 small string: x0 = 0x5D2C2E645C5B645C ("\d[\d.,]"), x1 = 0xEE00645C7C645C2A ("*\d\|\d" + count 14) → `"\\d[\\d.,]*\\d|\\d"` (14 chars); x2 = 0 (options `[]`); 0x1005ca79c `@nonobjc NSRegularExpression.init(pattern:options:) throws` | |
| error path | 0x1005ca7a0 `cbz x21` else 0x1005ca7a4 `swift_errorRelease`, 0x1005ca7ac `ldp x0,x1,[sp+0x18]` → return `amount` | `guard let re = try? … else { return amount }` (also the nil-object case 0x1005ca7d4) |
| `re.matches(in: text)` | 0x1005ca7e4 `String._bridgeToObjectiveC()`; 0x1005ca860 `NSRange.init(_: Range<String.Index>?, in: String)` (x1 = &text, range = nil: [sp+0x60] = 15, w-tag); 0x1005ca878 `objc_msgSend$matchesInString:options:range:` with options 0; 0x1005ca8a0 `_unconditionallyBridgeFromObjectiveC([NSTextCheckingResult])` | inlinable Foundation body; options default `[]` |
| loop over matches | 0x1005ca8bc `ldr x26,[x25+0x10]` / 0x1005caa50 `_CocoaArrayWrapper.endIndex` | `for m in …` |
| `m.range(in: text)` | 0x1005ca928 `objc_msgSend$range`, 0x1005ca934 `Range.init(_: NSRange, in: String) -> Range<String.Index>?` (0x1005f99c8), 0x1005ca93c `and w8,w2,#0xff; cmp w8,#1; b.eq 0x1005ca8e8` (release m, next) | `guard let r = … else { continue }` |
| `String(text[r])` | 0x1005ca94c `String.subscript(Range<String.Index>) -> Substring` (0x1005f9710), 0x1005ca954 `String._fromSubstring` (0x1005f9554) | |
| `TextClues.amount(piece)` nil → next | 0x1005ca970 call, 0x1005ca990 `cmp w24,#1; b.eq 0x1005ca8f0` | |
| `values.append(v)` | 0x1005ca9b0-0x1005ca9ec `isUniquelyReferenced` fast path, 0x1005caa14 / 0x1005caa34 `_ArrayBuffer._consumeAndCreateNew(bufferIsUnique:minimumCapacity:growForAppend:)` | values starts `__swiftEmptyArrayStorage` 0x1005ca8d4 |
| tolerance loop | 0x1005caa90 x9 = 0x20 (element base), 0x1005caa94-0x1005caaa4 d1 = **0x3F747AE147AE147B = 0.005**, 0x1005caaac `fabd d2, d2, d0`, 0x1005caab0 `fcmp d2, d1`, 0x1005caab4 `b.mi 0x1005caadc` | `abs(v - model) < 0.005` (d0 = model from [sp+8]) |
| found → `return amount` | 0x1005caadc release values, 0x1005cae8 release re, 0x1005ca7ac returns [sp+0x18] | |
| not found / empty → `return nil` | 0x1005caac4-0x1005caad8 releases, 0x1005ca758 `mov x0,#0; mov x1,#0` | `cbz x8` at 0x1005caa88 is the zero-trip guard of the loop (no separate `isEmpty`) |

### (d) OPEN
Compile-identical spellings: `amount.filter { … }` vs an explicit `var digits = ""; for c in amount { if c.isNumber || c == "." || c == "," { digits.append(c) } }` (same inlined code); `guard let re = try? … else { return amount }` vs `if let re = try? … { … return … }; return amount` (same CFG); `NSRegularExpression(pattern:options: [])` vs dropping the default `options:` (x2 = 0 both ways); `m.range(in: text)` vs `Range(m.range, in: text)` (the former inlines to the latter); `for … { if let v = … { values.append(v) } }` vs `compactMap { m in m.range(in: text).flatMap { TextClues.amount(String(text[$0])) } }`; `"\\d[\\d.,]*\\d|\\d"` vs raw string `#"\d[\d.,]*\d|\d"#`; `if values.contains(where:) { return amount }; return nil` vs `return values.contains(where: { … }) ? amount : nil`.
Real unknowns: none for the body. Helper not decoded here: `TextClues.amount(_:)` (0x1005aaa68, exists in repo).

### Summary
1. A nil model amount returns nil immediately.
2. The model's string is filtered to digits, "." and "," only; the result is parsed by `TextClues.amount`.
3. If that parse fails (nil), the function returns nil.
4. A regex `\d[\d.,]*\d|\d` is built with `try?`; if it fails, the original amount string is returned unchanged.
5. All matches in the text are converted to ranges and substrings, each parsed by `TextClues.amount`; unparsable ones are skipped.
6. If any parsed value is within 0.005 of the model's value, the original amount string is returned.
7. Otherwise (including no matches at all) the result is nil.
8. The returned string is always the *unmodified* model amount, never a normalised one.
9. Options are plain `[]`; no locale; ranges are computed over the whole text.

---

## 2. `static TidyCore.Tidier.billLike(TidyCore.FileContent) -> Swift.Bool`

Specialization `<Arg[1] = Dead>` at **0x1005ca350**, 688 bytes. x0 = `content` (FileContent *). Result in w0. No closures.

### (b) Reconstructed Swift

```swift
static func billLike(_ content: FileContent) -> Bool {
    if let heading = Letterhead.kindHeading(content), heading == "prescription" { return false }
    let amount = content.text.range(of: "([$€£₹¥]|\\b(rs|inr|usd|eur)\\.?)\\s?\\d|\\d[\\d,]*\\.\\d{2}\\b|\\b\\d{1,3}(,\\d{2,3})+\\b",
                                    options: [.regularExpression, .caseInsensitive], range: nil, locale: nil)
    if amount != nil { return true }
    _ = content.text.range(of: "\\b(form|itr|pan|tds|gst|assessment year)\\b",
                           options: [.regularExpression, .caseInsensitive], range: amount, locale: nil)
    return content.text.range(of: "\\b(total|subtotal|amount|paid|payment|cash|change|balance|due|bill|invoice|receipt|gst|vat|tax|upi|rs|inr)\\b|कुल|राशि|रसीद|बिल",
                              options: [.regularExpression, .caseInsensitive], range: nil, locale: nil) != nil
}
```

### (c) Evidence

| Statement | Address / instruction | Detail |
|---|---|---|
| `Letterhead.kindHeading(content)` | 0x1005ca3b4 `bl <Arg[1]=Dead> of static TidyCore.Letterhead.kindHeading(TidyCore.FileContent) -> Swift.String?` (0x1004aee88) | (x0, x1) |
| nil → skip | 0x1005ca3b8 `cbz x1, 0x1005ca418` | |
| `== "prescription"` | 0x1005ca3bc-0x1005ca3d4 small string x3 = 0xEC006E6F6974 ("tion", count 12), x2 = 0x7069726373657270 ("prescrip"); fast `cmp/b.ne` 0x1005ca3d8-0x1005ca3e4 → 0x1005ca3e8 release, `w24 = 0`, return; slow path 0x1005ca400 `_stringCompareWithSmolCheck(heading, "prescription", 0 = equal)`, 0x1005ca414 `tbnz w22,#0` → return false | `return false` |
| amount regex literal | 0x1005ca418/41c countAndFlags = 0x1000000000000053 (count 83); 0x1005ca428 object = (0x1006d9a30-0x20)\|0x8000000000000000; bytes at 0x1006d9a30 (83): `([$€£₹¥]|\b(rs|inr|usd|eur)\.?)\s?\d|\d[\d,]*\.\d{2}\b|\b\d{1,3}(,\d{2,3})+\b` | hex `28 5b 24 e2 82 ac c2 a3 e2 82 b9 c2 a5 5d 7c 5c 62 28 72 73 7c 69 6e 72 7c 75 73 64 7c 65 75 72 29 5c 2e 3f 29 5c 73 3f 5c 64 7c 5c 64 5b 5c 64 2c 5d 2a 5c 2e 5c 64 7b 32 7d 5c 62 7c 5c 62 5c 64 7b 31 2c 33 7d 28 2c 5c 64 7b 32 2c 33 7d 29 2b 5c 62` |
| receiver | 0x1005ca420 `ldp x27, x25, [x19]` = `content.text` (field 0); copy 0x1005ca434 / 0x1005ca4e0 / 0x1005ca578 | three separate reads of `content.text` |
| options | 0x1005ca484 / 0x1005ca518 / 0x1005ca598 `mov w1, #0x401` | `[.regularExpression, .caseInsensitive]` |
| `range: nil` | calls 1 and 3: x2 = x3 = 0, w4 = 1 (tag nil) | |
| `locale: nil` | 0x1005ca43c-0x1005ca464: `Locale?` metadata, `storeEnumTagSinglePayload(x21, w1 = 1, w2 = 1, meta)` → `.none`; same at 0x1005ca4f0 and 0x1005ca57c | `Locale?` allocas 0x1005ca36c-0x1005ca3a8 |
| `range(of:)` call 1 | 0x1005ca49c `bl StringProtocol.range(of:options:range:locale:)` (0x1005f9ea8); result (x0, x1) kept [sp-0x78]/x26, tag `and w20, w2, #0xff` | |
| `if amount != nil { return true }` | 0x1005ca4c8 `cmp w20, #1; b.ne 0x1005ca5dc` with `w24 = 1` (0x1005ca450) | tag ≠ 1 = non-nil → true |
| tax-form regex literal | 0x1005ca4e4/0x1005ca4e8 count 0x2a (42); object (0x1006d9a90-0x20)\|0x8000…; bytes at 0x1006d9a90: `\b(form|itr|pan|tds|gst|assessment year)\b` | |
| `range: amount` | 0x1005ca51c `ldur x2, [x29,#-0x78]`, 0x1005ca523 `mov x3, x26` (copied from call 1), `w4 = 1` (tag known = nil on this path) | the whole Optional is passed; its result is never read (0x1005ca538-0x1005ca54c destroy the Locale? only) |
| bill-words regex literal | 0x1005ca56c-0x1005ca574 count 0x53 + 0x47 = 0x9a (154); object (0x1006d9ac0-0x20)\|0x8000…; bytes at 0x1006d9ac0: `\b(total|subtotal|amount|paid|payment|cash|change|balance|due|bill|invoice|receipt|gst|vat|tax|upi|rs|inr)\b|कुल|राशि|रसीद|बिल` | hex `…7c e0 a4 95 e0 a5 81 e0 a4 b2 7c e0 a4 b0 e0 a4 be e0 a4 b6 e0 a4 bf 7c e0 a4 b0 e0 a4 b8 e0 a5 80 e0 a4 a6 7c e0 a4 ac e0 a4 bf e0 a4 b2` |
| result | 0x1005ca5c0 `and w19, w2, #0xff`, 0x1005ca5d4 `cmp w19, #1; cset w24, ne` | `!= nil` |

### (d) OPEN
Compile-identical: `if let heading = Letterhead.kindHeading(content), heading == "prescription"` vs `if Letterhead.kindHeading(content) == "prescription"` vs `if case "prescription"? = Letterhead.kindHeading(content)` (all: nil → continue); raw-string spelling of the three regexes; `[.regularExpression, .caseInsensitive]` vs `.init(rawValue: 0x401)` etc.; `if amount != nil { return true }` vs `if let amount = … { return true }` **provided** the Optional value is still passed to call 2 (a bound `if let` would copy the payload, not the tag byte — this code copies (x0, x1) and keeps the tag constant, so the source passes the Optional itself).
Real unknowns: (1) the second `range(of:)` call's result is discarded with no test at all — the source must have been `_ = …`, an unused `let`, or a value whose only use was optimised away (no branch on it exists); (2) because the second call receives `amount` after `amount == nil` was established, its `range:` is always nil at run time — it is semantically dead. Helper not decoded: `Letterhead.kindHeading(_:)` (0x1004aee88; exists in repo).

### Summary
1. A "prescription" letterhead makes the answer false.
2. A currency/amount regex (83 bytes, symbols €£₹¥, rs/inr/usd/eur, two-decimal amounts, thousands groups) is run case-insensitively over `content.text`.
3. If an amount is found, the file is bill-like (true).
4. Otherwise a tax-form word regex (form/itr/pan/tds/gst/assessment year) is evaluated but its result is discarded.
5. The final answer is whether bill words (total/subtotal/amount/paid/…/inr, plus four Hindi words) appear in the text.
6. All three searches use `.regularExpression | .caseInsensitive`, no locale.
7. The second search is limited to the (nil) first range, i.e. the whole text, and changes nothing.

---

## 3. `static TidyCore.Tidier.excerpt(_: Swift.String, length: Swift.Int) -> Swift.String`

Specialization `<Arg[2] = Dead>` at **0x1005caaf0**, 436 bytes. (x0, x1) = text, x2 = length. Result (x0, x1). Called from `Tidier.reasons` twice with `length: 90` (0x5a, 0x1005cad58 / 0x1005cb020). No closures.

### (b) Reconstructed Swift

```swift
static func excerpt(_ text: String, length: Int) -> String {
    if text.count <= length { return text }
    let head = text.prefix(length)
    var cut = head.endIndex
    while cut != head.startIndex {
        cut = head.index(before: cut)
        if head[cut] == " " { return String(head[head.startIndex..<cut]) + "…" }
    }
    return String(head) + "…"
}
```

### (c) Evidence

| Statement | Address / instruction | Detail |
|---|---|---|
| `text.count` | 0x1005cab1c `bl String.count` (0x1005f95e4); copy of text 0x1005cab28 `retain` | |
| `length >= count → return text` | 0x1005cab2c `cmp x20, x21; b.ge 0x1005cac78` → 0x1005cac78 `mov x0, x19; mov x1, x23; ret` | `text.count <= length` |
| `text.prefix(length)` | 0x1005cab40 `bl <Arg[1]=Owned To Guaranteed> generic specialization <String> of Collection.prefix(Int) -> Substring` (0x100373028) | Substring (x22 start, x21 end, x20/x19 base) |
| `cut = head.endIndex` | 0x1005cab64 `mov x23, x21`; loop head 0x1005cab90 `cmp x26, x23, lsr #14; b.eq 0x1005cac28` | `while cut != head.startIndex` (equality, not ordering) |
| `cut = head.index(before: cut)` | 0x1005cabac `bl Substring.index(before: String.Index) -> String.Index` (0x1005f9dd0) | |
| `head[cut]` | 0x1005cabc4 `bl Substring.subscript(String.Index) -> Character` (0x1005f9e0c) | |
| `== " "` | fast 0x1005cabcc `cmp x0, #0x20` / 0x1005cabd4 `cmp x24, x27(0xFE10000000000000)`; slow 0x1005cab7c `_stringCompareWithSmolCheck(c, " ", equal)`; 0x1005cabdc release → 0x1005cabe4 | |
| not a space → loop | 0x1005cab6c-0x1005cab8c, `tbnz` not taken → 0x1005cab90 | |
| break at a space | 0x1005cabe4 `cmp x26, x23, lsr #14; b.hi 0x1005caca0 brk` (Range lower ≤ upper precondition), 0x1005cac04 `bl Substring.subscript(Range<String.Index>) -> Substring` (0x1005f9e24), 0x1005cac0c `String._fromSubstring` | `String(head[head.startIndex..<cut])` |
| loop exhausted | 0x1005cac28 `_fromSubstring(x22, x21(= original endIndex), x20, x19)` | `String(head)` (whole prefix) |
| `+ "…"` | 0x1005cac4c `stp x20,x21,[sp]` (var), 0x1005cac54 `retain` (copy for `+`), 0x1005cac5c-0x1005cac64 "…": x0 = 0x00A680E2 (bytes E2 80 A6 = U+2026), x1 = 0xEA30000000000000, 0x1005cac68 `String.append(_: String)` (0x1005f9638), 0x1005cac70 release of the original | `x + "…"` (not `+=`: the copy+release pattern is the inlined `+`) |

### (d) OPEN
Compile-identical: `return … + "…"` twice vs a `break` followed by `let kept = (cut == head.startIndex && no space found) ? … : …` — the binary keeps two distinct exits (0x1005cac28 whole prefix, 0x1005cac08 sliced) that share the `+ "…"` tail, so an early `return` in the loop is the closest form; `String(head)` vs `String.init(head)`; `head[head.startIndex..<cut]` vs `head[..<cut]` (`PartialRangeUpTo` produces the same `startIndex..<cut` range after `relative(to:)`).
Real unknowns: none. A cut that lands exactly on `startIndex` with a space there yields `"" + "…"` = "…" (0x1005cabe4 equality passes the `b.hi`).

### Summary
1. Text no longer than `length` is returned unchanged.
2. Otherwise the first `length` characters are taken as a `Substring`.
3. The code walks backwards from the end of that prefix one character at a time.
4. The first space found ends the walk; the text before the space plus "…" is returned.
5. If no space is found, the whole prefix plus "…" is returned.
6. The walk stops at the prefix's start index (equality test), so it never under-runs.
7. A space at the very first character gives just "…".
8. The ellipsis is the single character U+2026; the concatenation is `+`, not `+=`.
9. `reasons` always calls it with length 90.

---

## 4. `static TidyCore.VideoReader.kind(name: Swift.String, origins: [Swift.String], content: TidyCore.FileContent, screenCapture: Swift.Bool) -> (kind: TidyCore.VideoKind, certain: Swift.Bool)`

Specialization `<Arg[4] = Dead>` at **0x1005e0f9c**, 4556 bytes, ends exactly at the next function (0x1005e2168): **no closures** of this function exist in the debug map.
Args: (x0, x1) = name, x2 = origins, x3 = &content, w4 = screenCapture. Result packed in w0.

### Tables the function reads (all decoded with `scripts/outlined_array.py`)

Static lets of VideoReader (STSYM "outlined read-only object #0 of one-time initialization function for X" — read without the once-guard):

| name | header addr | count | elements |
|---|---|---|---|
| `gameWords` | 0x10074b6b8 | 20 | gameplay, let's play, lets play, speedrun, playthrough, minecraft, fortnite, valorant, pubg, bgmi, free fire, call of duty, warzone, gta v, gta 5, fifa, ea fc, apex legends, league of legends, roblox |
| `screenWords` | 0x10074b818 | 14 | screen recording, screenrecording, screen record, screencast, screen capture, screen rec, cleanshot, bettershot, rpreplay, screenflow, loom, quicktime player, obs studio, replaykit |
| `meetingWords` | 0x10074b918 | 15 | zoom, meeting, webinar, lecture, lesson, class, seminar, keynote, standup, stand up, interview, gmt20, teams, google meet, webex |
| `socialSites` | 0x10074ba38 | 26 | instagram.com, cdninstagram.com, tiktok.com, tiktokcdn.com, youtube.com, youtu.be, googlevideo.com, facebook.com, fbcdn.net, x.com, twitter.com, twimg.com, snapchat.com, pinterest.com, pinimg.com, reddit.com, redd.it, linkedin.com, licdn.com, whatsapp.com, whatsapp.net, telegram.org, t.me, snaptik.app, ssstik.io, savefrom.net |

Static Strings (STSYM), read through `range(of:options: .regularExpression)`:

| name | addr | bytes | value (byte-exact) |
|---|---|---|---|
| `filmPattern` | 0x10074ba28 | 0x7a = 122 @ 0x1006da210 | `(?i)\b(s\d{1,2}e\d{1,3}|720p|1080p|2160p|4k|x264|x265|h\.?264|h\.?265|hevc|webrip|web-dl|bluray|brrip|hdrip|dvdrip|hdtv)\b` |
| `cameraNamePattern` | 0x10074bbf8 | 0x3e = 62 @ 0x1006da290 | `(?i)^(vid|img|mov|pxl|mvi|dji|gopr|gh\d|dsc|mah|c\d{4})[_-]?\d` |
| `socialNamePattern` | 0x10074bc08 | 0x8d = 141 @ 0x1006da2d0 | `(?i)^(video-\d{4}-\d{2}-\d{2}-|video_\d{4}-\d{2}-\d{2}_|igexport|fb_video|snapchat-|vid-\d{8}-wa\d{4})|-video-\d{3,4}x\d{3,4}$|-\d{15,}-video` |

**Note:** the repo's current `VideoReader.swift` carries different values for these three statics
(`cameraNamePattern = "^(?:Apple )?iPhone|…"`, `filmPattern = "iMovie|Final Cut|…"`,
`socialNamePattern = "Instagram|TikTok|…"`) — the binary's values are the ones above. The four word
lists do not exist in the repo yet.

FileContent field-offset entries used (`ldrsw [meta, #0x10+4*i]`): +0x34 taken(9), +0x38 latitude(10),
+0x78 sounds(26), +0x80 stillness(28), +0x90 artist(32), +0x94 camera(33), +0x98 software(34); fixed
offsets: +0x40/+0x48 duration payload/tag, +0x20 imageLabels, +0x50/+0x60 pictureSize payload/tag,
+0x68 faceCount. Soundscape: +0 speech, +8 music, +0x10 quiet, +0x18 others.

### (b) Reconstructed Swift

```swift
static func kind(name: String, origins: [String], content: FileContent, screenCapture: Bool) -> (kind: VideoKind, certain: Bool) {
    let lowered = name.lowercased()
        .replacingOccurrences(of: "_", with: " ")
        .replacingOccurrences(of: "-", with: " ")
    let software = (content.software ?? "").lowercased()
    let duration = content.duration ?? 0
    let speech = content.sounds?.speech ?? 0
    let music = content.sounds?.music ?? 0

    if gameWords.contains(where: { lowered.contains($0) }) { return (.gameplay, true) }
    if lowered.contains("tutorial") || lowered.contains("how to") || lowered.contains("howto")
        || lowered.contains("walkthrough") || lowered.contains("step by step")
        || lowered.contains("masterclass") || lowered.contains("crash course") {
        return (.tutorial, true)
    }

    if screenCapture
        || screenWords.contains(where: { lowered.contains($0) })
        || screenWords.contains(where: { software.contains($0) }) {
        if meetingWords.contains(where: { lowered.contains($0) }), speech < 0.2 || duration >= 300 {
            return (.meeting, true)
        }
        if speech >= 0.35 { return (.tutorial, false) }
        return (.screenRecording, true)
    }

    if name.range(of: filmPattern, options: .regularExpression) != nil,
       duration >= 900 || content.duration == nil {
        return (.film, true)
    }
    if content.camera != nil { return (.camera, true) }

    let social = origins.map { $0.lowercased() }.contains { origin in
        socialSites.contains { origin == $0 || origin.hasSuffix("." + $0) }
    } || lowered.hasPrefix("whatsapp video") || lowered.contains("snaptik") || lowered.contains("ssstik")
      || name.range(of: socialNamePattern, options: .regularExpression) != nil

    if lowered.contains("official video") || lowered.contains("official music") || lowered.contains("music video")
        || lowered.contains("lyric video") || lowered.contains("lyrics") || lowered.contains("official audio")
        || lowered.contains("remix") {
        return (.music, true)
    }
    if content.artist != nil, music >= 0.3 { return (.music, true) }
    if social { return (.social, true) }
    if meetingWords.contains(where: { lowered.contains($0) }), speech >= 0.2 || duration >= 300 {
        return (.meeting, true)
    }
    if name.range(of: cameraNamePattern, options: .regularExpression) != nil { return (.camera, false) }
    if content.taken != .none, content.latitude != nil { return (.camera, false) }

    if duration >= 2400, speech < 0.4 || content.stillness < 0.7 { return (.film, false) }
    if speech >= 0.35, content.stillness >= 0.8 { return (.meeting, false) }
    if speech >= 0.8, content.faceCount == 0, content.imageLabels.isEmpty { return (.meeting, true) }
    if music >= 0.7, speech < 0.1 {
        if let size = content.pictureSize {
            if size.height < size.width { return (.music, false) }
        } else {
            return (.other, false)
        }
    } else if content.pictureSize == nil {
        return (.other, false)
    }
    if let size = content.pictureSize, size.width < size.height, duration <= 180 { return (.social, false) }
    return (.other, false)
}
```

### (c) Evidence (address — what it shows)

| Statement | Addresses | Detail |
|---|---|---|
| `lowered` | 0x1005e111c `lowercased`; 0x1005e1128 `_` (0x5f) / ` ` (0x20) as Characters→Strings; 0x1005e117c `StringProtocol.replacingOccurrences(of:with:options:range:)` (x2..x4 = 0 options/range nil, w5 = 1); 0x1005e1198 `-` (0x2d) / ` `; 0x1005e11d4 second call | |
| `software` | 0x1005e11f8 `ldrsw [meta+0x98]` (field 34), 0x1005e1200/0x1005e1204 nil → `""` (0, 0xFE00000000000000) else 0x1005e120c `lowercased()` | |
| `duration` | 0x1005e1224 `ldr d0,[x19,#0x40]`, 0x1005e1228 `ldrb w27,[x19,#0x48]`, 0x1005e122c/0x1005e1234 `fcsel d8, 0, d0, eq` | `?? 0`; w27 = nil tag |
| `speech`, `music` | 0x1005e123c `ldrsw [meta+0x78]`, 0x1005e1244 `ldp d0, d2, [x8]` (speech, music), 0x1005e1248 `ldr x0,[x8,#0x18]`, 0x1005e1254-0x1005e1264 `cmp x0,#0; fcsel d9/d10` | `sounds?.speech ?? 0`, `sounds?.music ?? 0` (nil ⟺ others pointer 0) |
| gameWords loop | 0x1005e1274 base 0x10074b6e0, 0x1005e127c count 0x14, 0x1005e12a8 `StringProtocol.contains(_:)` (0x1005f9ec0), 0x1005e12ac `tbnz` → 0x1005e1480 `w8 = 0x100, w9 = 7` | `(.gameplay, true)` |
| tutorial chain | 0x1005e12dc "tutorial", 0x1005e1310 "how to", 0x1005e1344 "howto", 0x1005e1384 "walkthrough", 0x1005e13c4 "step by step", 0x1005e1404 "masterclass", 0x1005e1444 "crash course"; each `tbnz → 0x1005e1468` (`w8 = 0x100, w9 = 6`) | literals built with mov/movk ⇒ inline `\|\|` operands, not an array |
| `screenCapture` | 0x1005e14d8 `ldur w8,[x29-0xc8]; tbz w8,#0 → 0x1005e14ec`; true → 0x1005e166c | skips the three blocks below |
| screenWords over `lowered` / `software` | 0x1005e14f0 base 0x10074b840, count 0xe, 0x1005e1524 contains → 0x1005e164c; 0x1005e1540 same array on `software` (0x1005e1538), 0x1005e1574 → 0x1005e1660; both → 0x1005e166c | found ⇒ skip film/camera |
| filmPattern | 0x1005e15c4 `x0 = 0x10074ba28` (static), w1 = 0x400, x2 = x3 = 0, w4 = 1, Locale? `.none` 0x1005e15b0-0x1005e15c0, call 0x1005e15f0, receiver x20 = &name (0x1005e1594) | `name.range(of: filmPattern, options: .regularExpression)` |
| `duration >= 900 \|\| duration == nil` | 0x1005e1614 `cmp w20,#1; b.ne 0x1005e1734` (found); 0x1005e1734 d0 = 0x408C200000000000 = 900, `b.ge 0x1005e1750`; 0x1005e1748 `cmp w27,#1; b.ne 0x1005e1624` | nil → falls to 0x1005e1750 (`w9 = 5`, 0x100) |
| `content.camera != nil` | 0x1005e1624 `ldrsw [meta+0x94]`, 0x1005e162c/0x1005e1630 `cbz → 0x1005e1768`; else 0x1005e1640 `w9 = 0, w8 = 0x100` | `(.camera, true)` |
| `origins.map { $0.lowercased() }` | 0x1005e177c count, 0x1005e1798 `_createNewBuffer(bufferIsUnique: 0, minimumCapacity: count, growForAppend: 0)`, 0x1005e17a8 `lowercased`, 0x1005e17cc store, 0x1005e1800 grow | |
| socialSites scan | 0x1005e1840-0x1005e1938 outer loop; inner 0x1005e1870 count 0x1a, base 0x10074ba60; equality: fast `cmp/ccmp` 0x1005e1880, slow 0x1005e18a0 `_stringCompareWithSmolCheck`; `hasSuffix`: 0x1005e18a8 "." (0x2e) + site (`String.append` 0x1005e18cc), 0x1005e18e8 `String.hasSuffix` (0x1005f96c8), 0x1005e1904 `tbnz → 0x1005e1a94` (releases the mapped array) → 0x1005e1aa4 `w21 = 1` | `socialSites.contains { origin == $0 \|\| origin.hasSuffix("." + $0) }` |
| exhausted | 0x1005e193c release array; 0x1005e1944-0x1005e1964 "whatsapp video", 0x1005e196c `String.hasPrefix` (0x1005f96bc) → 0x1005e1aa4 | |
| "snaptik"/"ssstik" | 0x1005e1994 / 0x1005e19d8, `contains` → 0x1005e1aa4 | |
| socialNamePattern | 0x1005e1a04 name restored; 0x1005e1a1c Locale? nil; 0x1005e1a2c `x0 = 0x10074bc08`, 0x1005e1a3c w1 = 0x400, call 0x1005e1a54, 0x1005e1a7c `cset w21, ne` | |
| music words | 0x1005e1ad4 "official video", 0x1005e1b0c "official music", 0x1005e1b4c "music video", 0x1005e1b80 "lyric video", 0x1005e1bb4 "lyrics", 0x1005e1be8 "official audio", 0x1005e1c1c "remix"; each → 0x1005e1c40 (`w9 = 4`, 0x100) | `(.music, true)` |
| artist + music ≥ 0.3 | 0x1005e1c5c `ldrsw [meta+0x90]`, 0x1005e1c6c `cbz → skip`, 0x1005e1c70 d0 = 0x3FD3333333333333 = 0.3, `b.lt → skip` else 0x1005e1c84 → 0x1005e1c4c (`w9 = 4`) | |
| `social` | 0x1005e1c94 `cbz w21 → 0x1005e1cb4`; else 0x1005e1ca8 `w9 = 3, w8 = 0x100` | `(.social, true)` |
| meetingWords (second) | 0x1005e1cc0 base 0x10074b940, count 0xf; found → 0x1005e1d1c: `fcmp d9, 0.2 (0x3FC9…); b.ge 0x1005e1e94`, else `fcmp d8, 300 (0x4072C0…); b.ge 0x1005e1e94`; 0x1005e1e94 → 0x1005e1704 (`w9 = 2, 0x100`) | `speech >= 0.2 \|\| duration >= 300 → (.meeting, true)` |
| cameraNamePattern | 0x1005e1d74 `x0 = 0x10074bbf8`, w1 = 0x400, call 0x1005e1da0, 0x1005e1dc4 `b.ne 0x1005e1f08` (`w9 = 0, w8 = 0`) | `(.camera, false)` |
| `taken != .none`, `latitude != nil` | 0x1005e1dd0 `ldrsw [meta+0x34]`, copy 0x1005e1e18 (`outlined init with copy of Foundation.Date?`), rhs nil Date? 0x1005e1dec-0x1005e1dfc (`storeEnumTagSinglePayload` w1 = 1) + 0x1005e1e24, `(Date?, Date?)` metadata 0x1005e1044; tags 0x1005e1e2c-0x1005e1e40 and 0x1005e1e60-0x1005e1e74; both nil → 0x1005e1fec; taken non-nil → 0x1005e1ed8 destroy; latitude 0x1005e1ef4 `ldrsw [meta+0x38]`, 0x1005e1efc `ldrb`, `cmp #1; b.eq 0x1005e1fec`, else 0x1005e1f08 (`w9 = 0, w8 = 0`) | the generic `Optional<Date>.==` on the tuple `(taken, nil)` — the rhs nil is materialised, so the source compares against a `Date?`-typed nil (`.none`), not the `_OptionalNilComparisonType` `nil` |
| `duration >= 2400` | 0x1005e1fec d0 = 0x40A2C00000000000 = 2400, `b.ge 0x1005e20b0`; there `fcmp d9, 0.4 (0x3FD9…); b.mi 0x1005e20e8`, `stillness` 0x1005e20cc (`ldrsw [meta+0x80]`), `fcmp 0.7 (0x3FE6…); b.pl 0x1005e2000` (continue), else 0x1005e20e8 (`w9 = 5, w8 = 0`) | `(.film, false)` |
| `speech >= 0.35, stillness >= 0.8` | 0x1005e2000 `fcmp d9, 0.35; b.lt 0x1005e2038`; 0x1005e2014 stillness, `fcmp 0.8 (0x3FE999…); b.ge 0x1005e213c` (`w9 = 2, w8 = 0`) | `(.meeting, false)` |
| `speech >= 0.8, faceCount == 0, imageLabels.isEmpty` | 0x1005e2038 `fcmp d9, 0.8; b.lt 0x1005e2058`; 0x1005e2050 `ldr x8,[x19,#0x68]; cbz → 0x1005e2150`; faceCount ≠ 0 → 0x1005e2058; 0x1005e2150 `ldr x8,[x19,#0x20]; ldr x20,[x8,#0x10]; cbnz → 0x1005e2060`; empty → 0x1005e1704 (`w9 = 2, 0x100`) | `(.meeting, true)` |
| shape block entry | 0x1005e2060 `ldrb w8,[x19,#0x60]` (pictureSize tag) | reached when speech < 0.8, or speech ≥ 0.8 with a face or labels |
| `music >= 0.7, speech < 0.1` | 0x1005e206c `fcmp d10, 0.7; b.lt 0x1005e20fc`; 0x1005e2078 `fcmp d9, 0.1 (0x3FB9…); b.pl 0x1005e20fc` | |
| nil size → other | 0x1005e2090 `cmp w8,#1; b.eq 0x1005e2130` (`w9 = 8, w8 = 0`); also 0x1005e20fc from 0x1005e20fc `cmp w8,#1; b.eq 0x1005e2130` | `(.other, false)` |
| landscape → music | 0x1005e2098 `ldp d1, d0, [x19,#0x50]` (width, height), `fcmp d0, d1; b.pl 0x1005e2104`; else 0x1005e20a4 `w9 = 4, w8 = 0` | `size.height < size.width → (.music, false)` |
| portrait + short → social | 0x1005e2104 `ldp d1, d0`, `fcmp d1, d0; b.pl 0x1005e2130`; `fcmp d8, 180 (0x40668…); b.hi 0x1005e2130`; else 0x1005e2124 `w9 = 3, w8 = 0` | `(.social, false)`; 0x1005e2130 `(.other, false)` |
| result packing | 0x1005e14ac `orr w0, w8, w9` | bit 8 = certain |

### (d) OPEN
Compile-identical spellings: `gameWords/screenWords/meetingWords.contains(where: { lowered.contains($0) })` vs `for word in … { if lowered.contains(word) { return … } }`; the seven tutorial words and seven music words as `\|\|` chains (the literals are built in registers, so they are *not* an array); `duration >= 900 || content.duration == nil` vs `content.duration.map { $0 >= 900 } ?? true` vs an `if let seconds = content.duration { … } else { return (.film, true) }` nesting; `content.taken != .none` vs `content.taken != (nil as Date?)` (both keep the generic `Optional.==`); `origins.map { $0.lowercased() }` vs `origins.map(\.lowercased)`; `if let size = content.pictureSize { … } else { return (.other, false) }` vs `guard let size … else { return (.other, false) }`.
Real unknowns: (1) the shape block (`music >= 0.7, speech < 0.1` … `duration <= 180`) reads like an inlined helper, but no such helper symbol exists in VideoReader.o, so its original name/spelling is lost; (2) the literal `"…"`-style single-ASCII *String* literals (`"_"`, `" "`, `"-"`, `"."`) show object word 0xFE10000000000000 — the same word as a single-ASCII *Character*, so the exact generic argument types of `replacingOccurrences` (`String`, confirmed by the thunk's `String` metadata in x6/x7) cannot be told from `Character` by the word alone; (3) `socialSites` is a `static let` array (outlined read-only object, linear scan) — a `Set<String>` would have hashed, so `[String]` is certain, but its declared name is `socialSites` only via the one-time-init symbol.

### Summary
1. The name is lowercased and `_`/`-` become spaces; `content.software` (or "") is lowercased; duration (0 if nil), speech and music (0 if no soundscape) are read once.
2. A game word in the name → gameplay, certain. A tutorial word → tutorial, certain (seven inline words).
3. If the file is a screen capture, or the name or software has a screen-recording word, the result is screen recording (certain) unless the name has a meeting word with little speech (< 0.2) or length ≥ 300 s (meeting, certain), or speech ≥ 0.35 (tutorial, uncertain).
4. Otherwise a TV/film pattern on the original name with duration ≥ 900 s or no duration → film, certain; a camera maker string → camera, certain.
5. Remaining files: `social` is true when any lowered origin is a social site or a subdomain of one, the name starts with "whatsapp video", contains snaptik/ssstik, or matches `socialNamePattern`.
6. Music words or an artist with music ≥ 0.3 → music, certain; then `social` → social, certain.
7. A meeting word with speech ≥ 0.2 or length ≥ 300 s → meeting, certain; a camera-name pattern → camera, uncertain; a location with a taken date → camera, uncertain.
8. Long (≥ 2400 s) with little speech or low stillness → film, uncertain; speech ≥ 0.35 with stillness ≥ 0.8 → meeting, uncertain; speech ≥ 0.8 with no face and no labels → meeting, certain.
9. A music-dominated, quiet-speech clip in landscape → music, uncertain; no picture size → other, uncertain.
10. A portrait clip ≤ 180 s → social, uncertain; everything else → other, uncertain.

---

## 5. `static TidyCore.PaperKinds.kind(of: Swift.String) -> (category: TidyCore.FileCategory, probability: Swift.Double)?`

**0x100537d44, 4 bytes** — the whole function is a single instruction:

```
0x100537d44: b   #0x10053a35c   ; unconditional branch (tail call)
```

It does **not** return nil unconditionally: it is the unspecialised entry thunk that jumps to
`function signature specialization <Arg[1] = Dead> of static TidyCore.PaperKinds.kind(of: Swift.String) -> (category: TidyCore.FileCategory, probability: Swift.Double)?` at **0x10053a35c** (2296 bytes), with every argument register untouched (x0, x1 = the String). The thunk has 0 direct callers in the binary; the specialization at 0x10053a35c has 7 (Confidence.signals @0x1003b7e54, Scoreboard.calibration @0x1005697a8, Tidier.build closure #1 @0x1005c4bc0, Tidier.weigh @0x1005c9590, Tidier.doubts @0x1005cbcf0, Tidier.settledWithoutModel @0x1005ce740, and this thunk). The specialization's head (0x10053a380-0x10053a3a4) keeps both x0 and x1 (`mov x21, x0; mov x20, x1`) and calls `hypotheses(_:)`; "Arg[1] = Dead" therefore does not discard the String. Body of 0x10053a35c: not decoded (out of scope).

Other `PaperKinds` symbols in debug_map (TidyCore/PaperKinds.o) — FUN entries:

| addr | size | name |
|---|---|---|
| 0x100537358 | 568 | merged function signature specialization <Arg[0] = [Closure Propagated : closure #3 ((key: String, value: Double)) -> (String, Double) in static TidyCore.PaperKinds.hypotheses(String) -> [(label: String, probability: Double)]]> of reabstraction thunk helper … |
| 0x100537590 | 644 | function signature specialization <Arg[0] = [Closure Propagated : closure #1 ((key: String, value: String)) -> String in closure #1 (inout Dictionary<String, String>) -> String in static TidyCore.PaperKinds.whereLoaded.getter : String, Argument Types : []> of generic specialization <[String : String], String, N… |
| 0x100537814 | 952 | merged function signature specialization <Arg[2] = [Closure Propagated : closure #1 (Character) -> Bool in static TidyCore.PaperKinds.otherLanguage(String) -> NLLanguage?, Argument Types : []> of generic specialization <String> of Collection.split(maxSplits:omittingEmptySubsequences:whereSeparator:) |
| 0x100537bcc | 368 | merged function signature specialization <Arg[0] = [Closure Propagated : closure #4 ((label: String, probability: Double), (label: String, probability: Double)) -> Bool in … hypotheses(String) …]> of generic specialization <ContiguousArray<(label: String, …)> … |
| **0x100537d44** | **4** | static TidyCore.PaperKinds.kind(of: String) -> (category: FileCategory, probability: Double)? |
| 0x100537d48 | 36 | TidyCore.PaperKinds.(Held in _CBAE27A59F36202E47411A75EEC2ECDF).__deallocating_deinit |
| 0x100537ea4 | 424 | static TidyCore.PaperKinds.whereLoaded.getter : String |
| 0x1005380e8 | 72 | static TidyCore.PaperKinds.available.getter : Bool |
| 0x100538268 | 196 | static TidyCore.PaperKinds.fineKind(of: String) -> (label: String, probability: Double)? |
| 0x10053832c | 784 | merged function signature specialization <Arg[3] = [Closure Propagated : closure #8 … hypotheses …]> … |
| 0x10053863c | 312 | merged function signature specialization <Arg[2] = [Closure Propagated : closure #8 … hypotheses …]> … |
| 0x100538774 | 628 | merged function signature specialization <Arg[2] = [Closure Propagated : closure #8 … hypotheses …]> … |
| 0x1005389e8 | 592 | merged function signature specialization <Arg[4] = [Closure Propagated : closure #8 … hypotheses …]> … |
| 0x100538c38 | 2180 | function signature specialization <Arg[1] = Dead> of static TidyCore.PaperKinds.(load in _CBAE27A59F36202E47411A75EEC2ECDF)(String) -> Held? |
| 0x1005394bc | 1960 | function signature specialization <Arg[1] = Dead> of static TidyCore.PaperKinds.otherLanguage(String) -> NLLanguage? |
| 0x100539c64 | 1784 | function signature specialization <Arg[1] = Dead> of static TidyCore.PaperKinds.hypotheses(String) -> [(label: String, probability: Double)] |
| 0x10053a35c | 2296 | function signature specialization <Arg[1] = Dead> of static TidyCore.PaperKinds.kind(of: String) -> (category: FileCategory, probability: Double)? |
| 0x10053ac54 | 16 | type metadata accessor for TidyCore.PaperKinds |
| 0x10053ac64 | 32 | type metadata accessor for TidyCore.PaperKinds.(Held in _CBAE…) |
| 0x10053ad20 / 0x10053ad24 / 0x10053ad28 | 4 each | reabstraction thunk helpers for implicit closures #3/#2 (hypotheses) and #2 (kind(of:)) |

Non-FUN: property descriptors for `available: Bool`, `whereLoaded: String` (GSYM); `Held.model: NLModel` direct field offset 0x100620ea0; nominal / anonymous descriptors 0x100629e34, 0x100629e3c; symbolic refs 0x1006b0084, 0x1006b008a; field descriptors 0x1006c1ef8, 0x1006c1f08; metadata 0x100741268, 0x100773e98, 0x100773eb0; metaclass 0x10075b7c0, ivars/data 0x10075b808/0x10075b830; statics `(held in …)` 0x100773e60, `(worldReader in …)` 0x100773f20, `(lock in …)` 0x100773f30, `(wordReader in …)` 0x100773f38, `loadedPaths: Mutex<[String : String]>` 0x1007760c8, `fineKinds: [String : FileCategory]` 0x1007760d8.

### Summary
1. `kind(of:)` at 0x100537d44 is four bytes: one `b` to 0x10053a35c.
2. It is a tail-call thunk, not a stub returning nil.
3. All arguments pass through unchanged.
4. The real body is the `<Arg[1] = Dead>` specialization (2296 bytes), which uses both String words.
5. Nothing in the binary calls the thunk directly; seven sites call the specialization.
6. Decoding that body was out of scope; it was not decoded here.
7. The `kind(of:)` source can therefore be written as the plain static func; the compiler emits the thunk plus a specialised clone.
8. PaperKinds also holds `available`, `whereLoaded`, `fineKind(of:)`, `hypotheses(_:)`, `otherLanguage(_:)`, `load(_:)` and private statics (held/worldReader/lock/wordReader/loadedPaths/fineKinds).
9. The repo's `PaperKinds` is an empty stub; every member above is missing there.
