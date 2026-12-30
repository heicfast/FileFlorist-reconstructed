# helpers_2 — Tidier.reasons / doubts / weakName decoded from the original binary

Binary: `analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist`, unit `TidyCore/Tidier` (debug map).
Dumps: `/tmp/kd/dumps/{reasons,doubts,weakName,h_*}.txt` (ff_fn.dump). Nothing under ff-repo was modified.

Closures: the debug map has NO entry named `in static TidyCore.Tidier.reasons`, `…doubts`, `…weakName` (nor `in TidyCore.Tidier.reasons`). Every predicate of these three functions was inlined or is a direct stdlib call, so there is no closure body to decode. Related statics: `outlined read-only object #0/#1 of static TidyCore.Tidier.doubts(…)` at 0x100749e48 / 0x100749e78 = the empty `[String]` storage behind `return []`.

Notation: Reason.Kind tags heard 0, seen 1, read 2, from 3, record 4, learned 5 (field descriptor `TidyCore.Reason.Kind` order); `Reason` = {kind byte @0, text String @8}, stride 0x18, array elements at storage+0x20. Field-offset vector entries `[meta+0x10+4*i]`: FileContent i = 0 text, 2 imageLabels, 15 locked, 16 paper, 17 pageKind, 18 pageKindProbability, 23 spoken, 33 camera; FileFacts i = 4 type, 8 origins; FileDescription 0 title; Judgement 4 summary, 7 saw. `Optional<Double>` is 9 bytes with a tag byte (byte @+8 == 1 = nil). `(FileCategory, String)?` arrives as x5 category, x6 countAndFlags, x7 object; nil ⟺ object == 0. `<Arg[N] = Dead>` is a call-site ownership flag only.

---

## 1. `reasons`

### (a) Signature as the binary names it
`function signature specialization <Arg[4] = Dead> of TidyCore.Tidier.reasons(_: TidyCore.FileFacts, _: TidyCore.FileContent, judged: TidyCore.Judgement?, taught: Swift.String?) -> [TidyCore.Reason]` — 0x1005caca4, 1332 bytes (no unspecialized copy survives). Registers: x0 facts→x21, x1 content→x20, x2 judged→x23, x3/x4 `taught` (countAndFlags, object; nil ⟺ x4 == 0).

### (b) Reconstructed Swift
```swift
static func reasons(_ facts: FileFacts, _ content: FileContent,
                    judged: Judgement?, taught: String?) -> [Reason] {
    var why: [Reason] = []
    if let taught {
        why.append(Reason(kind: .learned, text: taught))
    }
    if !content.spoken.isEmpty {
        why.append(Reason(kind: .heard, text: excerpt(content.said, length: 90)))
    }
    if let judged, judged.saw, !judged.summary.isEmpty {
        why.append(Reason(kind: .seen, text: judged.summary))
    } else if let subject = PictureWords.subject(content.imageLabels) {
        why.append(Reason(kind: .seen, text: subject))
    }
    if content.spoken.isEmpty, !content.text.isEmpty {
        if let line = TextClues.titleLikeLines(in: content.text, limit: 25).first {
            why.append(Reason(kind: .read, text: excerpt(line, length: 90)))
        }
    }
    if let camera = content.camera {
        why.append(Reason(kind: .record, text: camera))
    }
    if !facts.origins.isEmpty {
        for origin in facts.origins where !"/".contains(origin) && ".".contains(origin) {
            why.append(Reason(kind: .from, text: SiteNames.name(ofHost: origin)))
            break
        }
    }
    return why
}

/// Missing from the repo; decoded (0x1005caaf0, <Arg[2] = Dead>, 436 B):
/// `s` cut to `length` characters, stepped back to the last space inside the cut, + U+2026.
static func excerpt(_ s: String, length: Int) -> String {
    if length >= s.count { return s }
    let head = s.prefix(length)
    if let cut = head.lastIndex(of: " ") { return head[..<cut] + "…" }
    return head + "…"
}
```
Append order: learned (taught) → heard (spoken) → seen (model summary, else picture subject) → read (title line) → record (camera) → from (download host). Exactly one `learned` entry exists in the function: `Reason(kind: .learned, text: taught)`, always the FIRST element, added for any non-nil `taught` (an empty `""` still yields it; only nil is skipped).

### (c) Evidence
| Statement | Addresses / instructions |
|---|---|
| register moves | 0x1005caccc `mov x23,x2` (judged), 0x1005cacc8 `mov x20,x1` (content), 0x1005caccc `mov x21,x0` (facts) |
| `var why: [Reason] = []` | 0x1005cad2c-30 `x28 = __swiftEmptyArrayStorage` [0x100756a28] |
| `if let taught` | 0x1005cacd0 `cbz x4, 0x1005cad2c` (nil → empty array) |
| `.learned`, text `taught` | 0x1005cace0 `_swift_bridgeObjectRetain`(x4); 0x1005cacec-f4 w0=0,w1=1,w2=1 → 0x1005cacf8 `_consumeAndCreateNew<Reason>` (0x10036e2ec); 0x1005cad14 `w8=0x18` (stride); 0x1005cad1c `mov w9,#5` → `strb [x8,#0x20]` (kind 5); 0x1005cad24 `stp x24,x22,[x8,#0x28]` |
| `content.spoken` | 0x1005cad38 FileContent metadata (0x100500e28); 0x1005cad40 `ldrsw x8,[x0,#0x6c]` (field 23) → x27 |
| `!spoken.isEmpty` | 0x1005cad48 `ldr x8,[x27,#0x10]; cbz → 0x1005cada0` |
| `.heard` = `excerpt(content.said, 90)` | 0x1005cad50 `FileContent.said.getter` 0x1004f6cfc; 0x1005cad58 `mov w2,#0x5a`; 0x1005cad5c `excerpt` 0x1005caaf0; 0x1005cad6c release said; 0x1005cad98 `strb wzr` (kind 0); 0x1005cad9c `stp x24,x25` |
| `if let judged, judged.saw, !judged.summary.isEmpty` | 0x1005cada4 Judgement metadata 0x1004c3d64; 0x1005cadb0 `ldr x8,[x8,#0x30]` getEnumTagSinglePayload; 0x1005cadc0 `blr` (w1=1); `cmp w0,#1; b.eq → 0x1005cae08`; 0x1005cadcc `ldrsw [x24,#0x2c]` (field 7 saw) `ldrb; cmp #1; b.ne → 0x1005cae08`; 0x1005caddc `ldrsw [x24,#0x20]` (field 4 summary) `ldp x23,x24`; 0x1005cade8-f4 String count (`and #0xffffffffffff` / `ubfx #0x38,#4` / `tst #0x2000000000000000` / `csel`); `cbz x8 → 0x1005cae08` |
| `.seen` = judged.summary | 0x1005cae00 retain → 0x1005cae1c append; 0x1005cae44 `mov w9,#1` → `strb` (kind 1); 0x1005cae4c `stp x23,x24` |
| `else if let subject = PictureWords.subject(content.imageLabels)` | 0x1005cae08 `ldr x0,[x20,#0x20]` (imageLabels, fixed offset); 0x1005cae0c call 0x100553fd4; 0x1005cae10 `cbz x1` (nil → 0x1005cae50, no append); else x23,x24 = subject → same `.seen` append |
| read gate `content.spoken.isEmpty` | 0x1005cae50-54 `ldr x8,[x27,#0x10]; cbz x8 → 0x1005cafd8` (empty → read block; non-empty → camera block 0x1005cae58, read block skipped) |
| `!content.text.isEmpty` | 0x1005cafd8 `ldp x0,x1,[x20]`; 0x1005cafdc-ec count; `cbz x8 → 0x1005cae58` |
| `titleLikeLines(in:limit: 25).first` | 0x1005caff0 `mov w2,#0x19`; 0x1005caff4 call 0x1005a71ac; 0x1005caff8 `ldr x8,[x0,#0x10]; cbz → 0x1005cb070` (empty: release, no append); 0x1005cb000 `ldp x23,x25,[x0,#0x20]` (element 0); retain 0x1005cb00c; release array 0x1005cb014 |
| `.read` = `excerpt(line, 90)` | 0x1005cb020 `mov w2,#0x5a`; 0x1005cb024 `excerpt`; 0x1005cb060 `mov w9,#2` → `strb` (kind 2); 0x1005cb068 `stp x23,x24`; 0x1005cb06c `b 0x1005cae58` (on to camera) |
| `if let camera = content.camera` → `.record` | 0x1005cae58 `ldrsw [x22,#0x94]` (field 33); 0x1005cae60 `ldr x20,[x8,#8]; cbz x20 → 0x1005caea8`; 0x1005cae68 `ldr x19,[x8]`; retain 0x1005cae70; 0x1005cae9c `mov w9,#4` → `strb` (kind 4); 0x1005caea4 `stp x19,x20` |
| `!facts.origins.isEmpty` | 0x1005caea8 FileFacts metadata 0x100506e00; 0x1005caeb0 `ldrsw [x0,#0x30]` (field 8) → x19; 0x1005caeb8 `ldr x25,[x19,#0x10]; cbz → 0x1005cafb4` |
| `"/".contains(origin)` | 0x1005caed0 `mov w27,#0x2f`, 0x1005caed4 `mov x28,#-0x1f00000000000000` ("/" small); 0x1005caf28 `_$sSy10FoundationE8containsySbqd__SyRd__lF` (x0 = "/", x20 = origin; String metadata 0x1007561e0, StringProtocol witness 0x10036039c); 0x1005caf2c `tbnz w0,#0 → next` (true → skip origin) |
| `".".contains(origin)` | 0x1005caee0 `mov w19,#0x2e` ("." small); 0x1005caf50 contains; 0x1005caf54 `tbz w0,#0 → next` (false → skip) |
| `.from` = `SiteNames.name(ofHost: origin)` | 0x1005caf60 call 0x100593400; 0x1005cafa0 `mov w9,#3` → `strb` (kind 3); 0x1005cafa8 `stp x20,x21`; 0x1005cafac `b 0x1005cafb4` (break → return) |
| loop | 0x1005caefc `ldp x24,x23,[x26,#-8]`; 0x1005caee8-f8 x26 += 0x10, release object, `subs x25,#1; b.eq → return` |
| `return why` | 0x1005cafb4 `mov x0,x28`; epilogue 0x1005cafb8-d4 |
| excerpt body | 0x1005cab1c `String.count`; 0x1005cab2c `cmp x20,x21; b.ge → 0x1005cac78` (fits → return s); 0x1005cab40 `prefix(Int)` 0x100373028; backward walk 0x1005cab90-c4 (`Substring.index(before:)` 0x1005f9dd0, `Substring[i]` 0x1005f9e0c); char vs " " via `cmp x0,#0x20`/`_stringCompareWithSmolCheck` 0x1005fa2d4 → hit → 0x1005cabe4: `Substring.subscript(Range)` 0x1005f9e24 with bounds (start, i) → `head[..<i]`; 0x1005cac0c `String.init(_fromSubstring)`; start reached → 0x1005cac28 `String(head)`; 0x1005cac5c `mov w0,#0x80e2; movk #0xa6,lsl16`, x1 = 0xE300000000000000 ("…" U+2026, 3 bytes) → `String.append` 0x1005f9638 |

### (d) OPEN
Spelling variants that compile identically (not unknowns):
- `if let judged, judged.saw, !judged.summary.isEmpty {…} else if let subject = …` vs a `let seen = … ?? …`-style expression with the same CFG.
- `lines.first` vs `if !lines.isEmpty { lines[0] }` (explicit `cbz`, element 0, no bounds trap).
- `for origin in facts.origins where … { append; break }` vs `origins.first(where:) { … }` (closure fully inlined).
- `if content.spoken.isEmpty, !content.text.isEmpty {…}` vs `if !spoken.isEmpty {…} else if !text.isEmpty {…}`; the camera `if let` is a separate statement after it (both paths reach it).
- `excerpt` as `Self.excerpt`/`Tidier.excerpt`; `lastIndex(of: " ")` vs `lastIndex(where: { $0 == " " })` inside excerpt.
- `"/".contains(origin)`: the LITERAL is the receiver (generic StringProtocol overload); `origin.contains("/")` would select the Character overload, so the literal-first spelling is the faithful one.
Real unknowns: none in the body.

---

## 2. `doubts`

### (a) Signature as the binary names it
`function signature specialization <Arg[6] = Dead> of static TidyCore.Tidier.doubts(_: TidyCore.FileFacts, _: TidyCore.FileContent, reading: (category: TidyCore.FileCategory, certainty: TidyCore.Classifier.Certainty), judged: TidyCore.FileCategory?, lessonDoubt: (category: TidyCore.FileCategory, because: Swift.String)?) -> [Swift.String]` — 0x1005cba48, 2140 bytes. Registers: x0 facts→x20, x1 content→x24, x2 reading.category→x23, x3 reading.certainty→x19, x4 judged→[x29-0x8c] (0x16 = nil), x5 lessonDoubt.category→x22/[x29-0xa8], x6/x7 lessonDoubt.because→[x29-0x98]/x28.

### (b) Reconstructed Swift
```swift
static func doubts(_ facts: FileFacts, _ content: FileContent,
                   reading: (category: FileCategory, certainty: Classifier.Certainty),
                   judged: FileCategory?,
                   lessonDoubt: (category: FileCategory, because: String)?) -> [String] {
    if content.locked == true { return [] }
    let onPaper = facts.type?.conforms(to: .image) != true || content.paper == true
    if onPaper, content.text.split(whereSeparator: \.isWhitespace, omittingEmptySubsequences: true).count < 6 {
        return []
    }
    var doubts: [String] = []
    switch reading.certainty {
    case .weak:
        doubts.append("Its words don't say much about what it is.")
    case .likely:
        doubts.append("Its words point to \(reading.category.label.lowercased()).")
    default:
        doubts.append("Its words say \(reading.category.label.lowercased()).")
    }
    if onPaper, let lean = PaperKinds.kind(of: content.text) {
        doubts.append("The paper-kind reader leans to \(lean.category.label.lowercased()) (\(Int((lean.probability * 100).rounded())))%.")
    }
    if let judged {
        doubts.append("Apple Intelligence read it as \(judged.label.lowercased()).")
    }
    if let pageKind = content.pageKind, let kind = FileCategory(rawValue: pageKind),
       let probability = content.pageKindProbability, probability >= 0.85 {
        switch kind {
        case .idDocument:
            doubts.append("It's shaped like an ID card.")
        case .receipt:
            doubts.append("It's shaped like a till receipt.")
        default:
            doubts.append("It looks like \(kind.label.lowercased()).")
        }
    }
    if let lessonDoubt {
        doubts.append("You said “\(lessonDoubt.because)”files are \(lessonDoubt.category.plural.lowercased()), but this one reads as something else.")
    }
    return doubts
}
```
Doubt strings, verbatim (straight apostrophes; curly “ ” only in the lesson string):
1. `Its words don't say much about what it is.` — 42 bytes @0x1006d9610 (certainty weak)
2. `Its words point to <label lowercased>.` — literal 19 B @0x1006d9700 (likely)
3. `Its words say <label lowercased>.` — small 14 B (certain / any other tag)
4. `The paper-kind reader leans to <label lowercased> (<Int>%).` — 31 B @0x1006d96e0, then " (" and "%)." (onPaper ∧ PaperKinds hit)
5. `Apple Intelligence read it as <judged label lowercased>.` — 30 B @0x1006d96c0 (judged non-nil; NOT compared with the reading)
6. `It's shaped like an ID card.` (28 B @0x1006d9670) / `It's shaped like a till receipt.` (32 B @0x1006d9690) / `It looks like <label lowercased>.` (pageKind ≥ 0.85)
7. `You said “<because>”files are <plural lowercased>, but this one reads as something else.` — "You said “" 12 B (x0 = 0x6469617320756f59, x1 = 0xAC009C80E220, disc 0xAC = 12 bytes non-ASCII), "”files are " 14 B (x0 = 0x656C6966209D80E2, x1 = 0xAE00206572612073, disc 0xAE), literal 39 B @0x1006d9640. The missing space after `”` is in the bytes. Plural = inlined `FileCategory.plural`: mask 0x34_0100 (tags 8 studyMaterial, 18 audio, 20 code, 21 other → label), tag 6 ticket → `Tickets and bookings` (@0x1006c9420, 20 B), default `label + "s"`.

### (c) Evidence
| Statement | Addresses / instructions |
|---|---|
| register moves | 0x1005cba6c-88 (x28=x7, [x29-0x98]=x6, x22=x5, [x29-0x8c]=w4, x19=x3, x23=x2, x24=x1, x20=x0); 0x1005cbae8 `stp x28,x22,[x29,#-0xa8]` |
| UTType temp | 0x1005cba90 UTType metadata 0x1005f70ac → x21; VWT x26; `[x26,#0x40]` size; `___chkstk_darwin` 0x1005cbaa8-ac; alloca x27 0x1005cbab0-c0 |
| `if content.locked == true { return [] }` | 0x1005cbac8 FileContent metadata → x25; 0x1005cbacc `ldrsw [x0,#0x4c]` (field 15); `ldrb`; 0x1005cbad4 `tbz w8,#0 → 0x1005cbae4`; else x21 = `_StaticArrayStorage` 0x100749e78 → 0x1005cc150 return |
| `facts.type?` | 0x1005cbaf0 FileFacts metadata 0x100506e00; `ldrsw [x0,#0x20]` (field 4) → x28; 0x1005cbaf8 VWT+0x30; 0x1005cbafc `mov w22,#1` (X = true by default); 0x1005cbb0c `blr` (w1=1); `cmp w0,#1; b.eq → 0x1005cbb4c` |
| `.conforms(to: .image)` | 0x1005cbb1c `UTType.image.getter` 0x1005f7040; 0x1005cbb28 `UTType.conforms(to:)` 0x1005f7088 (self = temp copy of `facts.type`, same pattern as `known` 0x1005b8e38-44); 0x1005cbb40 `tbz w20,#0 → 0x1005cbb4c` (false keeps X = true); temp destroyed 0x1005cbb30-3c (UTType VWT+8) |
| `content.paper == true` | 0x1005cbb44 `ldrsw [x25,#0x50]` (field 16); 0x1005cbb48 `ldrb w22,[x24,x8]` (X = paper byte; only 1 has bit 0) |
| split | 0x1005cbb4c `ldp x27,x28,[x24]` (text); retain; x0 = 0x7fffffffffffffff, w1 = 1, x21 = 0; 0x1005cbb6c → 0x1005b7934 (merged `<Arg[2] = [Closure Propagated : … [Constant Propagated KeyPath : _51d8dc14…<Swift.Character,Swift.Bool>]…`, which calls `Character.isWhitespace` getter 0x1005f9338 at 0x1005b79dc / 0x1005b7a24); 0x1005cbb70 `ldr x20,[x0,#0x10]` (count); release text |
| `if onPaper, …count < 6 { return [] }` | 0x1005cbb78 `tbz w22,#0 → 0x1005cbb90`; 0x1005cbb7c `cmp x20,#6; b.hs → 0x1005cbb90`; x21 = `_StaticArrayStorage` 0x100749e48 → 0x1005cc150 |
| `var doubts` + switch | 0x1005cbb90 `ands w8,w19,#0xff; b.eq → 0x1005cbbdc` (weak); 0x1005cbb98 `cmp w8,#1; b.ne → 0x1005cbc28` (certain/other); each arm builds a new buffer from `__swiftEmptyArrayStorage` via `_consumeAndCreateNew<String>` 0x10036c1a8 (w0=0, w1=1, w2=1): likely 0x1005cbba0-0x1005cbbd8, weak 0x1005cbbdc-0x1005cbc24, default 0x1005cbc28-0x1005cbc64 |
| weak literal | 0x1005cbc0c `add x8,#0x610` → data 0x1006d9610 `sub #0x20; orr #0x80…`; x20 = 0x13 + 0x17 = 42 |
| likely string | "" (xzr, 0xE000000000000000); `grow(0x16 = 22)` 0x1005f9fb0 (literal 19 + "." 1 + 2×1 interpolation); 0x1005cbbbc `add x8,#0x700` → "Its words point to ", x9 = 0x13 \| 0xd000<<48 |
| default string | `grow(0x11 = 17)`; x8 = 0x64726f7720737449, x9 = 0xEE00792061732073 = "Its words say " |
| interpolation | 0x1005cbc68 `FileCategory.label.getter` 0x1004f6e6c(x23); 0x1005cbc74 `lowercased` 0x1005f9530; 0x1005cbc90 / 0x1005cbca4 `String.append` 0x1005f9638 (second: 0x2e / 0xE100000000000000 = "."); array append 0x1005cbcac-0x1005cbce0 |
| `if onPaper, let lean = PaperKinds.kind(of:)` | 0x1005cbce4 `tbz w22,#0 → 0x1005cbd00`; 0x1005cbcf0 call 0x10053a35c (x0/x1 = text); `and w8,w0,#0xff; cmp #0x16; b.ne` (nil → skip); 0x1005cbd08-0c x19 = category, d8 = probability bits (`fmov d8,x1`) |
| paper string | `grow(0x28 = 40)`; 31 B @0x1006d96e0 "The paper-kind reader leans to "; label.lowercased 0x1005cbd50-74; " (" (0x2820, 0xE200000000000000) 0x1005cbd80-88; `fmul d0,d8,100.0` (0x4059000000000000) + `frinta` 0x1005cbd8c-98; Int traps 0x1005cbda0-dd8 (`brk #1` 0x1005cc258/5c/60), `fcvtzs` 0x1005cbdd8; `_$ss23CustomStringConvertibleP11descriptionSSvgTj` 0x1005fa298 (Int meta 0x100756370, witness 0x1007563b0); "%)." (0x2E2925, 0xE300000000000000) 0x1005cbe0c-18; append 0x1005cbe1c-38 |
| `if let judged` | 0x1005cbe3c `ldur w19,[x29,#-0x8c]; and w8,#0xff; cmp #0x16; b.eq → 0x1005cbee8` |
| AI string | `grow(0x21 = 33)`; 30 B @0x1006d96c0 "Apple Intelligence read it as "; label.lowercased; "."; append 0x1005cbec8-0x1005cbee4 |
| `content.pageKind` | 0x1005cbee8 `ldrsw [x25,#0x54]` (field 17); `ldr x19,[x8,#8]; cbz x19 → 0x1005cc040`; retain 0x1005cbf00 |
| `FileCategory(rawValue:)` | 0x1005cbf0c call 0x100506db0; `and w8,w0,#0xff; cmp #0x16; b.eq → 0x1005cc040` |
| probability nil, ≥ 0.85 | 0x1005cbf1c `ldrsw [x25,#0x58]` (field 18); `ldrb w9,[x8,#8]; cmp #1; b.eq → skip` (tag 1 = nil); `ldr d0,[x8]`; 0x1005cbf34-3c 0x3FEB333333333333 = 0.85; `fcmp; b.lt → 0x1005cc040` |
| switch kind | 0x1005cbf4c `cmp w8,#5; b.eq → 0x1005cbf7c` (idDocument, count 0x13+9 = 28); `cmp w8,#1; b.ne → 0x1005cbf9c`; receipt 0x1005cbf5c-78 (count 0x13+0xd = 32); default: `grow(0x11)`, small "It looks like " (x8 = 0x736b6f6f6c207449, x9 = 0xEE0020656b696c20), label.lowercased, "."; append 0x1005cc024-3c |
| `if let lessonDoubt` | 0x1005cc040 `cbz x28 → 0x1005cc150` (because.object == 0 → nil) |
| lesson string | `grow(0x45 = 69 = 12 + 14 + 39 + 2×2)`; 0x1005cc060 "You said"; 0x1005cc070 " “"; 0x1005cc080-88 append `because` ([x29-0x98], x28); 0x1005cc08c-ac "”files are "; plural switch 0x1005cc0b0-0x1005cc19c (`mov w10,#0x100; movk #0x34,lsl16` = 0x340100; `cmp w8,#6` → "Tickets and bookings" 0x1005cc184; default label + "s" (`mov w0,#0x73`) 0x1005cc1bc); `lowercased` 0x1005cc0e4; 39 B @0x1006d9640 (0x13+0x14); append 0x1005cc130-4c |
| `return doubts` | 0x1005cc150 `mov x0,x21`; epilogue 0x1005cc154-70 |

### (d) OPEN
Spelling variants that compile identically:
- `content.locked == true` vs `== .some(true)` vs `if let locked = content.locked, locked` — all are the bit-0 test (0 and 2 both fail).
- `onPaper`: `facts.type?.conforms(to: .image) != true || content.paper == true` ≡ `!(facts.type?.conforms(to: .image) == true && content.paper != true)` ≡ `… == true ? content.paper == true : true`. `content.paper` is READ only when the type conforms to image, so `content.paper ?? …` spellings that always read `paper` do not match; nil `paper` counts as false in both uses.
- `switch reading.certainty` vs `if == .weak … else if == .likely … else …` (third arm = `.certain` and unknown tags; a `default` is required for the non-frozen enum; `case .certain:` + `default:` with the same body merge into one).
- `split(whereSeparator: \.isWhitespace, omittingEmptySubsequences: true)` vs a closure `{ $0.isWhitespace }`; `maxSplits: Int.max` is the default and is passed.
- `Int((p * 100).rounded())` — `rounded()` = `.toNearestOrAwayFromZero` (`frinta`).
- `.plural.lowercased()` (plural getter inlined, then lowercased).
- `var doubts: [String] = []` + per-arm `append` vs an array-literal/ternary initializer (each arm builds a fresh one-element buffer from the empty storage).
Real unknowns: none in the body. Missing helper: `static TidyCore.PaperKinds.kind(of: Swift.String) -> (category: TidyCore.FileCategory, probability: Swift.Double)?` (0x10053a35c, `<Arg[1] = Dead>`, 2296 B; repo `PaperKinds` is an empty stub) → `// OPEN: body not decoded (0x10053a35c)`. It returns in registers: x0 = category tag, x1 = probability bits.

---

## 3. `weakName` (the "ladder")

### (a) Signature as the binary names it
`function signature specialization <Arg[4] = Dead> of static TidyCore.Tidier.weakName(_: TidyCore.FileDescription, category: TidyCore.FileCategory, facts: TidyCore.FileFacts, content: TidyCore.FileContent) -> Swift.String?` — 0x1005cb1d8, 2160 bytes. Registers: x0 FileDescription→x20, x1 category→[x29-0xc0], x2 facts (NEVER read), x3 content→[x29-0xf0]; result (x0 countAndFlags, x1 object), nil = (0, 0).

### (b) Reconstructed Swift
```swift
static func weakName(_ about: FileDescription, category: FileCategory,
                     facts: FileFacts, content: FileContent) -> String? {
    let words = Classifier.plain(about.title)
        .split(separator: " ", maxSplits: Int.max, omittingEmptySubsequences: true)
        .map(String.init)
    let held = words.filter { $0.contains { $0.isLetter } }
    if !held.isEmpty, held.allSatisfy({ Tidier.vagueNameWords.contains($0) }) {
        return "Its name says only that it's a document; what it is wasn't clear."
    }
    if category == .invoice || category == .receipt || category == .bankStatement || category == .taxDocument,
       held.contains("rent") {
        let headings = (Letterhead.kindHeading(content) ?? "")
            .split(separator: " ", maxSplits: Int.max, omittingEmptySubsequences: true)
            .map(String.init)
        let boring = Set(headings).union(Letterhead.kindNouns.union(Letterhead.kindQualifiers)
            .union(Tidier.vagueNameWords).union(NameQuality.genericWords)
            .union(Letterhead.companyEnds))
        let trimmed = Classifier.plain(about.title).trimmingCharacters(in: .whitespaces)
        if held.allSatisfy({ $0.count < 2 || boring.contains($0) }) {
            return "Its name doesn't say who it's from."
        }
        if Letterhead.worldHeadings.contains(trimmed) { return nil }
        return "Its name doesn't say who it's from."
    }
    return nil
}
```
Rungs in order: (1) all held words vague → "Its name says only that it's a document; what it is wasn't clear."; (2) finance category + the word "rent" → ladder: every held word one-letter or boring → "Its name doesn't say who it's from."; else trimmed title in worldHeadings → nil; else "Its name doesn't say who it's from."; (3) everything else → nil. `facts` is unused.

### (c) Evidence
| Statement | Addresses / instructions |
|---|---|
| `Classifier.plain(about.title)` | 0x1005cb23c `ldp x0,x1,[x20]` (title, field 0) → [x29-0xe0]/[-0xe8]; 0x1005cb248 call 0x10037c220 |
| `split(separator: " ")` | 0x1005cb254-68: w0 = 0x20, x1 = 0xE100000000000000 (" "), x2 = 0x7fffffffffffffff, w3 = 1, x5 = object → 0x1003b42a4 `Collection.split(separator:maxSplits:omittingEmptySubsequences:)`; 0x1005cb274 release plain; 0x1005cb278 count, `cbz → 0x1005cb324` (empty) |
| `.map(String.init)` | 0x1005cb28c-0x1005cb2dc: `_createNewBuffer` 0x100501108 (w0=0, w1=count, w2=0) then `String.init(_fromSubstring)` 0x1005f9554 loop (elements 0x20 apart) → x27 = words |
| `filter { $0.contains { $0.isLetter } }` | 0x1005cb334 x24 = count, x22 = empty (held); loop 0x1005cb368-0x1005cb41c: `retain_n 2` 0x1005cb3a0, `String.Iterator.next` 0x1005f9650 (0x1005cb3a8), `Character.isLetter` 0x1005f9374 (0x1005cb3b4), `tbz w25,#0` → next char, iterator done (`cbz x1` 0x1005cb3ac) → next word; hit → append word 0x1005cb3fc-414 |
| rung 1 `!held.isEmpty` | 0x1005cb444 release words; `ldr x8,[x22,#0x10]`; `cbz x8 → 0x1005cb560` (empty → rung skipped) |
| `Tidier.vagueNameWords` | token 0x1007753d0, static 0x100776200 (`swift_once` 0x1005cb9b0 → one-time init 0x1005c56ac) |
| `held.allSatisfy { vague.contains }` | loop 0x1005cb4a0-0x1005cb54c: set count `ldr [x27,#0x10]; cbz → exit`; `Hasher(seed:)` 0x1005fa394, `String.hash(into:)` 0x1005f95d8, `finalize` 0x1005fa3dc, occupancy word [x27,#0x20]/[x23,#scale], bucket key, `_stringCompareWithSmolCheck` 0x1005fa2d4; not found → 0x1005cb558 → 0x1005cb560; all found → 0x1005cb964 |
| rung 1 string | 0x1005cb970-0x1005cb98c: data 0x1006d9d70, count 0x23 + 0x1e = 65 = "Its name says only that it's a document; what it is wasn't clear."; return 0x1005cb598 |
| category group | 0x1005cb560-68 `ldur w8,[x29,#-0xc0]; and #0xff; cmp #3; b.hs → 0x1005cb588` (nil); tags 0-3 = invoice, receipt, bankStatement, taxDocument |
| `held.contains("rent")` | 0x1005cb570 `mov w0,#0x6572; movk #0x746e,lsl16` ("rent", x1 = 0xE400000000000000); 0x1005cb580 `Sequence.contains` 0x100382760; `tbz w0,#0 → 0x1005cb5b8` |
| `Letterhead.kindHeading(content) ?? ""` | 0x1005cb5b8 call 0x1004aee88 (x0 = [x29-0xf0]); 0x1005cb5c0-cc `cmp x1,#0; csel x4,xzr,x0,eq; mov x8,#-0x2000000000000000; csel x20,x8,x1,eq` |
| headings split/map | 0x1005cb5d0-e4 split (same args) → [x25-0xe8]... x25; empty → 0x1005cb6a0; map loop 0x1005cb5fc-0x1005cb690 |
| `Set(headings)` | 0x1005cb6b0-0x1005cb6c0 `Set.init(sequence:)` 0x10039e3d0 → x25 |
| `kindNouns ∪ kindQualifiers ∪ vagueNameWords ∪ genericWords ∪ companyEnds` | kindNouns (token 0x100772268, static 0x100775f98, once 0x1005cb9b8 → 0x1004aa6dc) retained → [x29-0xa8]; kindQualifiers (token 0x100772270, static 0x100775f90, once 0x1005cb9d0 → 0x1004aa85c); `Set.formUnion` 0x10058bb84 at 0x1005cb708 (← kindQualifiers), 0x1005cb730 (← vagueNameWords), 0x1005cb758 (← genericWords: token 0x100773af8, static 0x1007760a0, once 0x1005cba00 → 0x1005246a8), 0x1005cb784 (← companyEnds: token 0x100772258, static 0x100775f80, once 0x1005cba18 → 0x1004aa3dc) → x19 |
| `Set(headings).union(x19)` | 0x1005cb788-8c `formUnion(&x25, x19)` |
| `Classifier.plain(about.title)` | 0x1005cb794 `ldp x1,x0,[x29,#-0xe8]` (title); 0x1005cb798 call 0x10037c220 → [x29-0xa8] |
| `.trimmingCharacters(in: .whitespaces)` | 0x1005cb7ac `CharacterSet.whitespaces` 0x1005f5da4 (into temp x19, CharacterSet metadata 0x1005f5e1c/VWT from 0x1005cb208-10); witness 0x10036039c; 0x1005cb7c8 `trimmingCharacters(in:)` 0x1005f9e78 → [x29-0xc0]/x23; temp destroyed 0x1005cb7dc-e0 (VWT+8) |
| `held.allSatisfy { $0.count < 2 \|\| boring.contains($0) }` | 0x1005cb7ec `ldr x8,[x29,#-0xb8]`; `cbz x8 → 0x1005cb930` (EMPTY → "doesn't say who it's from"); loop 0x1005cb81c-0x1005cb8dc: `String.count` 0x1005f95e4, `cmp x0,#2; b.lt → next`; Set lookup (same hash calls); not found → 0x1005cb8e0; all found → 0x1005cb930 (releases 0x1005cb930-44) → 0x1005cb948 |
| rung 2 string | 0x1005cb948-0x1005cb960: data 0x1006d9d40, count 0x23 = 35 = "Its name doesn't say who it's from."; return 0x1005cb598 |
| `Letterhead.worldHeadings.contains(trimmed)` | 0x1005cb8e0-ec releases; token 0x100772280, static 0x100775f88 (once 0x1005cba30 → 0x1004ab894); 0x1005cb918 `Set.contains` 0x1003756c8([x29-0xc0], x23); `tbz w19,#0 → 0x1005cb590` (false → the string) |
| `return nil` | 0x1005cb590-94 `mov x0,#0; mov x1,#0`; epilogue 0x1005cb598-b4 |

### (d) OPEN
Spelling variants that compile identically:
- `filter { $0.contains { $0.isLetter } }` vs `$0.contains(where: \.isLetter)` (both call the `Character.isLetter` getter).
- `!held.isEmpty, held.allSatisfy(…)` — the binary tests the count BEFORE the loop and skips the rung when empty (plain `allSatisfy` would be vacuously true for empty, which the binary does NOT do here). In rung 2 the same count test routes empty to the string (vacuous true), so a plain `allSatisfy` fits there.
- `category == .invoice || …` vs `switch category { case .invoice, .receipt, .bankStatement, .taxDocument: … default: break }` — `cmp #3; b.hs` covers exactly tags 0-3.
- `Set(headings).union(a.union(b).union(c).union(d).union(e))` — this nesting is the evaluation order the binary shows (five sets folded into one temp, then unioned into the headings set); a flat left-chain yields the same set but a different temp chain.
- `(Letterhead.kindHeading(content) ?? "")` vs `kindHeading(content) ?? String()`; `.trimmingCharacters(in: .whitespaces)` vs `CharacterSet.whitespaces`; `Tidier.vagueNameWords` vs `Self.vagueNameWords`.
- `if Letterhead.worldHeadings.contains(trimmed) { return nil }; return "…"` vs `return worldHeadings.contains(trimmed) ? nil : "…"`.
Real unknowns: none in the body.

---

## Plain-words summaries

### reasons
1. If `taught` is non-nil, the first reason is `learned` with that word (an empty string still counts; only nil is skipped).
2. When the file has spoken pieces, a `heard` reason carries `content.said` cut to 90 characters (the `excerpt` helper, decoded above, is not in the repo).
3. If a judgement exists, saw the file and has a non-empty summary, a `seen` reason is that summary; otherwise the picture subject from the image labels, if any.
4. When there is no spoken text but there is text, the first title-like line (TextClues.titleLikeLines, limit 25) becomes a `read` reason, cut to 90.
5. If `content.camera` is set, a `record` reason is the camera name; this step is not gated on spoken or text.
6. The last reason is `from` the first download origin that has no slash and a dot, converted by SiteNames.name(ofHost:); then stop.
7. Nothing is appended when nothing matches, so the result can be an empty array.
8. The camera step runs after the read step for quiet files and straight after the seen step for spoken ones; both paths reach the origins loop.
9. Excerpt steps back to the last space inside the cut and appends "…" (U+2026); a string that already fits is returned untouched.
10. No closures exist for this function in the binary; every predicate is inline code.

### doubts
1. A locked file gets no doubts at all.
2. A flag is computed: true unless the file is an image whose `paper` flag is not true (nil counts as not-true).
3. With that flag set and fewer than six whitespace-separated words in the text, again no doubts at all.
4. Always one of three certainty strings, by `reading.certainty` (weak / likely / certain-or-other).
5. The paper-kind reader's lean is reported with its probability as a whole percent, only when the flag is set and the reader returned a kind.
6. A non-nil `judged` category is reported as "Apple Intelligence read it as …"; it is never compared with the reading.
7. When a page kind with probability ≥ 0.85 names a category, one of three "shaped like" strings is added by that category.
8. A lesson doubt adds "You said “<because>”files are <plural>, but this one reads as something else." (no space after the closing quote — that is in the bytes).
9. The same flag from step 2 gates the paper-kind doubt.
10. `PaperKinds.kind(of:)` is a stub in the repo; recorded as OPEN with its address.

### weakName
1. The title is cleaned by Classifier.plain and split on spaces into words.
2. Only words containing a letter are kept.
3. If any words remain and all are vague words, the name gets "Its name says only that it's a document; what it is wasn't clear."
4. Otherwise, for a finance category (invoice, receipt, bank statement, tax document) whose title contains the word "rent", the ladder runs.
5. The ladder builds a "boring" set: heading words from Letterhead.kindHeading, kind nouns, kind qualifiers, vague words, generic words, company endings.
6. The title is plain-cleaned and trimmed of whitespace.
7. If every held word is shorter than two characters or boring, the result is "Its name doesn't say who it's from."
8. Else if the trimmed title is a world heading, the result is nil (the name is fine).
9. Otherwise the result is "Its name doesn't say who it's from."; outside the ladder the result is nil.
10. `facts` is never read; no closures exist for this function in the binary.
