# TidyCore.Tidier.build — SLICE B decode (0x1005bf778 – 0x1005c0f74)

Decoder note: the brief said "lines 2049–4096" of `/tmp/kd/build.txt`, but the
brief's own line↔address rule (and the file's six `;; type` annotation lines,
which shift numbering after line 407) put **0x1005bf778 – 0x1005c0f74 at lines
1543–3078** (slice A = lines 1–1542, ends at 0x1005bf774). I decoded by the
*address range* as instructed; everything below is cited by address.

Conventions used throughout: `getEnumTagSinglePayload` returns **0 = .some, 1 = .none**
(`cmp w0,#1; b.ne` → some path; `cbz w0` → some path). `storeEnumTag` whichCase
**0 = payload/.some, 1 = .none**. The `_ABt/_ADt` metadata caches
(`KnownVSg_AFtMd` 0x1007747b0, `DateVSg_ADtMd` 0x10076fd30, MR 0x100621a00 /
0x1006197e0) are **the TUPLE `(Known?, Known?)` / `(Date?, Date?)`**: the mangled
names in the MR cells are `\x02<rel>Sg_ABt` = `Optional<X> _ <subst Optional<X>> t`,
i.e. `(Optional<X>, Optional<X>)` (type-list + `t`). `[meta+0x30]` of a tuple
metadata is `Element[1].Offset`, so every `T = copy(A); (T + [meta+0x30]) = copy(B);
tag(T); tag(T+off)` sequence is the inlined body of `Optional.==`
(`switch (lhs, rhs)` over a materialised tuple): nil/nil → true, both some →
`Known.__derived_struct_equals` / `Date.==`, mixed → false. The same lowering
appears in `Known.__derived_struct_equals` itself (0x10049dfb8–0x10049e06c).

Local names are NOT recoverable; placeholders are used and marked `/*name?*/`.

---

## (0) Frame slots (x19 = frame base; `[n]` = `[x19, #n]`)

| slot | meaning (this slice) | defined | read (this slice) |
|---|---|---|---|
| `[0x228]` | `self` (Tidier) | entry (A) | 0x1005c0e68 (settings copy, 0x2e bytes at self+0), 0x1005c0ed4 (`[self+0x27]` = settings.sortIntoFolders) |
| `[0x128]` | `folder` URL | entry (A) | 0x1005c0f24 `appendingPathComponent(_:isDirectory:)` |
| `[0x230]` | `judged` (Judgement? buffer) | entry (A) | 0x1005bf95c/0x1005bfc0c/0x1005bfd14/0x1005bfe54/0x1005bff70?/0x1005bff84? (x25), 0x1005c03b0, 0x1005c0894, 0x1005c0b98, 0x1005c0cb0 |
| `[0x270]` | `facts` | A | everywhere (0x1005bf7d0, 0x1005bfb28, 0x1005bfe68/78, 0x1005c035c, 0x1005c0488, 0x1005c0640?…) |
| `[0x260]` | `content` | A | 0x1005bf9ac, 0x1005bfec8, 0x1005bfefc (text), 0x1005c0010 (codes), 0x1005c0360, 0x1005c0450? (x24), 0x1005c0106 (text), 0x1005c0cf4 (text), 0x1005c0d8c … |
| `[0x278]` | `category` (FileCategory) | A | 0x1005bf900 (category byte into F), 0x1005bfefc, 0x1005bfb14ff, 0x1005bff00, 0x1005c02fc?, 0x1005c0450 (x5), 0x1005c0d48 … |
| `[0x244]` | `fixedCategory` (FileCategory? byte, 0x16 = nil) | A | 0x1005bff3c/0x1005bff78 (`== nil` check), 0x1005bff10, 0x1005bf960, 0x1005bfab8 (w22), 0x1005bfae0 … |
| `[0x220]` | Judgement metadata | A (line 880) | getEnumTag args 0x1005bf980, 0x1005bf9dcff, 0x1005c0140 … |
| `[0x238]` | FileDescription VWT → **rewritten here**: at 0x1005c0ce4 `[0x1d0]` gets FileDesc getEnumTag fn; `[0x238]` becomes the `fileName?` **result word 0** at 0x1005c0e8c (and `facts.name` count at 0x1005c0ec8) | A / 0x1005c0e8c | 0x1005bf800, 0x1005bf804, 0x1005c0098, 0x1005c00e0, 0x1005c0140, 0x1005c0328 … (VWT before rewrite) |
| `[0x208]` | FileDescription metadata | A | 0x1005bf890 (x25), 0x1005bfd50, 0x1005c08f0, 0x1005c0b48 … |
| `[0x218]` | Known metadata | A | 0x1005bea54ff-style: 0x1005bf8e8?/0x1005c01cc, 0x1005c08e8, 0x1005c0948 … |
| `[0x210]` | Known VWT | A | 0x1005c0174 (storeEnumTag at +0x38) |
| `[0x1d0]` | Date VWT → **rewritten here**: 0x1005c0ce4 stores FileDesc getEnumTag fn (`[[0x238]+0x30]`) | A | 0x1005bfb40 (+0x38 storeEnumTag), 0x1005bfba8 (+0x30 getEnumTag), 0x1005bf804?, 0x1005c08c0? |
| `[0x1a0]` | Date metadata | A | 0x1005bf75c (x21 = Md for destroy), 0x1005bf9b0 (x28), 0x1005c07cc |
| `[0xa0]` | `Date?_ADt` = `(Date?, Date?)` tuple metadata | A 0x1005be02c | 0x1005bfb64 (`[+0x30]` = element-1 offset) |
| `[0x1f0]` | `Known?_ABt` = `(Known?, Known?)` tuple metadata | A | 0x1005c0190 (`[+0x30]`), 0x1005c090c (`[+0x30]`) |
| `[0x190]` | Known getEnumTag fn | A 0x1005bf48c | 0x1005bfff8 (x28; used 0x1005c01e4/0x1005c0214/0x1005c0248/0x1005c0964 …) |
| `[0x248]` | Judgement getEnumTag fn | A | 0x1005bf97c (judged test) |
| `[0x10]` | FileDescription storeEnumTag fn | A | 0x1005bf92c, 0x1005bffec, 0x1005c0784 |
| `[0x160]` | `$trace` TaskLocal key | A | 0x1005c03b8, 0x1005c0ba8 |
| `[0x88]` | `T` = `Date()` default arg temp for `firstDate(in:now:)` | A (alloca) / value here 0x1005bf78c | 0x1005bf7a8 (x2), destroy 0x1005bf7b4; later `U` = take(R.1) 0x1005bfd88 (scratch reuse) |
| `[0xc8]` | pointer to `D` (Date? temp) then F.title scratch | 0x1005bf76c (x20 = [0xc8]) | 0x1005bf798 (indirect result), 0x1005bf860 (`str x8 → [0xc8]` known.amount count), 0x1005bf8f4 (F.amount = ([0xc8], x22)); zeroed 0x1005bf820/0x1005bf950/0x1005bfef4/0x1005bff94/0x1005c03d8 |
| `[0x148]` | `known.undated` (from A) → zeroed after F is built | A | 0x1005bf914 (F.undated), zeroed 0x1005bf824/0x1005bf954/0x1005bfef8/0x1005bff94/0x1005c03dc |
| `[0x98]` | `described` result temp #1 (describe, x21/x26 indirect result) | 0x1005bf7c8 | 0x1005bf7f4 (take src) |
| `[0x268]` | **`P`** = FileDescription? var (`[0x110]`-spilled ptr in A) | 0x1005bf7fc (take), 0x1005bf94c (take F), 0x1005c079c (take FD) | 0x1005bf970ff (tag), 0x1005bfb0c, 0x1005bfd44, 0x1005bfed0, 0x1005c0148, 0x1005c02f8, 0x1005c0330, 0x1005c08a4, 0x1005c09f0, 0x1005c09a0, 0x1005c0d9c, 0x1005c0e10 … (also read by slice C) |
| `[0xb8]` | `F` (FileDescription temp, known path) → later `name` (letterhead result) → `name.count` | 0x1005bf8fc (F alloc'd in A), 0x1005bff5c (`str x0 → [0xb8]` name count) | F: 0x1005bf89c, 0x1005bf8e8, 0x1005bf8f8 …; name: 0x1005c043c ([0xb8] count), 0x1005c04a0, 0x1005c0628? |
| `[0x78]` | **`described`** (FileDescription? var, A alloc) | 0x1005bff88 (describe, `x8 = x26 = [0x78]`) / nil 0x1005c03e8 | 0x1005c0400 (tag), 0x1005c0428 (copy), destroyed 0x1005c0764 |
| `[0x48]` | copy of `described` (NamePicker `rules:`) | 0x1005c0434 | destroyed 0x1005c04d4 / slice C |
| `[0x60]` | **`PD`** = `printedDate(&judged.date, content, category)` (Date?) | 0x1005c04ec (x8 = [0x60] indirect result) | 0x1005c0680? (copy into PD2) |
| `[0x70]` | `PD2` = copy(PD) | 0x1005c05fcff | FD.date 0x1005c06b4 |
| `[0xb0]` | known copy (A) → `short` object | 0x1005c0600ff | 0x1005c06c4 (FD.title) |
| `[0x40]` | `FD` (FileDescription temp, judged path) | 0x1005c05fcff (alloc in A) | 0x1005c0728 … |
| `[0x120]` | `theme` (Theme? byte, 0xb = nil) | A | 0x1005bf9c4/csel → 0x1005bf9cc (`theme = P.theme ?? theme`) |
| `[0x110]` | Moment? `M` temp ptr → 0x1005bfbc4 spills FileFacts metadata into the slot | 0x1005bf96c (x21) | 0x1005bf9dc (x8 = M → moment()), 0x1005bfbc4 (`str x27 → [0x110]` FileFacts meta), 0x1005bfe60 (origins offset), 0x1005bff08 (x21) |
| `[0x108]` | `D2` = `moment(facts, content)?.taken` (Date?) | 0x1005bfa64ff (copy M.taken) / storeEnumTag nil 0x1005bfa2c | tag 0x1005bfa88, take 0x1005bfc44 |
| `[0xa8]` | `taken` = take(D2) | 0x1005bfc38ff | 0x1005bfd6c (destroy), 0x1005bffc8 (P.date = taken), 0x1005bfcb4 |
| `[0xe8]` | `D3` = `NameBuilder.dateInName(facts.baseName)` | 0x1005bfb34 (x21 = [0xe8] indirect result) | destroyed 0x1005bfbe0 / 0x1005bfd00 / 0x1005bfe2c |
| `[0xd0]` | `Q` = nil (Date? literal for the `== nil` tuple) | 0x1005bfb48 | destroyed 0x1005bfbd0/0x1005bfcf0/0x1005bfe1c |
| `[0xf0]` | `R` = `(Date?, Date?)` tuple = (copy(D3), copy(Q)) | 0x1005bf7c0 (`[0xf0]` = tuple alloc in A) | 0x1005bfb7c, tags 0x1005bfbac/0x1005bfbf4, destroy 0x1005bfbd0ff/0x1005bfd2c/0x1005bfc2c |
| `[0x88]`,`[0x68]` | `U` (Date) / `T` (Date) compare temps (degenerate `D3 == nil` some-path) | 0x1005bfd88ff | 0x1005bfde4 `==` |
| `[0x1c0]` | `G` = nil `Known?` literal temp | 0x1005c0174ff (storeEnumTag none) | copied into tuple 0x1005c01c4, destroyed 0x1005c01f8/0x1005c0264; `[0x1c0]` re-read as scratch at 0x1005bf818/0x1005bfcc8/0x1005bfc30/0x1005bfd5c/0x1005bfd34 (x23 = [0x1c0] loads are dead reloads of a coloured slot) |
| `[0x118]` | `K2` = `(Known?, Known?)` tuple = (copy(known), copy(G)) | 0x1005c01acff | tags 0x1005c01d8/0x1005c0208/0x1005c023c; copy 0x1005c0290; destroyed 0x1005c0234/0x1005c0280 |
| `[0xf8]`,`[0x100]` | `H`/`I` Known compare temps | 0x1005c029c / 0x1005c02b0 | `Known.__derived_struct_equals` 0x1005c02c8; destroyed 0x1005c02dc/0x1005c02e0 (and 0x1005c0a80ff for the second compare) |
| `[0x198]` | `G2` = nil literal (second `known == nil`) | 0x1005c08f4ff | 0x1005c0980, 0x1005c0a08, 0x1005c0ae0, 0x1005c0afc |
| `[0x130]` | `(Known?, Known?)` tuple #2 = (copy(known), copy(G2)) | 0x1005c0928 | tags 0x1005c0958/0x1005c0988/0x1005c09e4; destroyed 0x1005c09a0/0x1005c0a2c |
| `[0x200]` | copy of `P` (FileDescription?) for `NameBuilder.fileName(for:)`; then the `String?` result object word (0x1005c0eac) or `facts.name` object (0x1005c0ecc) | 0x1005c0e30 | 0x1005c0e3c, 0x1005c0e5c, 0x1005c0e80, 0x1005c0eac — **read by slice C** (fileName? with `[0x238]`) |
| `[0x188]`,`[0x1c0]`,`[0x198]`,`[0x1a0]` | `placed` (Lessons.Placed?) spill: word.count @`[0x188]`, word.object @`[0x1c0]`, category/pad @`[0x198]`, folder.count @`[0x1a0]`? (stp x0,x1 → [0x198] = folder count/obj) | 0x1005c0f00ff | nil-clear 0x1005c0f38; **read by slice C** |
| `[0x168]` | URL? temp #1 (A alloc) → the **destination** URL? and, at 0x1005c0f64, the `[0x168]` *slot* is overwritten with `w20` (0 = some / 1 = none flag) | 0x1005c0f18 (x28 = [0x168]) | storeEnumTag 0x1005c0f78; **read by slice C** |
| `[0x1fc]` | Bool flag (slice A sets 0/1 at 0x1005beb5c); the island 0x1005c07a8–0x1005c07b4 stores **1** then jumps back to A (0x1005bf264) | 0x1005c07b0 | A/C |
| `[0x317]` | Bool "picker changed the name" — set in slice C (0x1005c1b50) on the `picked == d.title != name` edge from here | — | C |
| `x29-0x90` | DefaultStringInterpolation buffer (0x18 bytes) / TidySettings copy (0x2e bytes at 0x1005c0e68) / TaskLocal result (0x1005c03c0, 0x1005c0bcc) | — | — |
| `x29-0xf0/-0xe0/-0xd0/-0xc0` | LazyMapSequence<LazyFilterSequence<LazyMapSequence<[PrintedCode],String?>>,String> value (4 words) for `.first` | 0x1005c0024–0x1005c0040 | 0x1005c0048, destroyed 0x1005c0064–0x1005c0094 |
| `x29-0xb8` | `Lessons.place` indirect result (Placed?) | 0x1005c0ee0 | 0x1005c0ef8 |

---

## (1) Swift source of the slice (contiguous, source order; `///` = decisive addresses)

```swift
// ---- A. P is produced differently on two paths, then everything below is shared ----

/// 0x1005bf748–0x1005bf770: tag(known.date): some → 0x1005bf82c, none → 0x1005bf778
/// 0x1005bf82c–0x1005bf85c: D = known.date copy (VWT+0x10 initializeBufferWithCopyOfBuffer),
///   storeEnumTag(&D, 0, 1) at 0x1005bf840 → `.some(known.date)`; retain x25 (known.title obj)
/// 0x1005bf778–0x1005bf7c0: T = Date() default arg ([0x88]), D = TextClues.firstDate(in: content.text, now: T) 0x1005bf7a8
///   (x8 = D = [0xc8] indirect result), destroy T 0x1005bf7b4
let D /*name?*/ = known.date ?? TextClues.firstDate(in: content.text)   // .some(known.date) is injected explicitly: spelling OPEN

/// 0x1005bf860–0x1005bf95c: F ([0xb8]) built field by field through the FileDescription
///   offset vector [0x208]+0x14/0x18/0x1c/0x20/0x24/0x2c:
///   F.title = known.title words ([0x90],[0x98], 0x1005bf8d0), F.date = take(D) 0x1005bf8e8,
///   F.amount = ([0xc8], x22) = known.amount 0x1005bf8f8, F.category = category byte 0x1005bf900,
///   F.summary = category.label (label getter 0x1005bf86c), F.undated = known.undated [0x148] 0x1005bf914,
///   F.theme = 0xb (nil) 0x1005bf8c8, F.settled = 0 0x1005bf8c0; known copy destroyed 0x1005bf88c (0x1005c72a0);
///   storeEnumTag(F, 0, 1) 0x1005bf930; P = take(F) 0x1005bf94c (0x1005ceb2c) → 0x1005bf960
var P /*name?*/: FileDescription? = FileDescription(
    title: known.title, date: D, amount: known.amount, category: category,
    summary: category.label, undated: known.undated, settled: false, theme: nil)

/// 0x1005bf7c4–0x1005bf828 (entered when known == nil, judged has no title, !content.locked):
///   describe(facts, content) 0x1005bf7dc into [0x98]; P = take(describe) 0x1005bf7fc;
///   tag(P) some → 0x1005bfef4: P.category = category (strb via [FileDesc+0x1c] 0x1005bfefc) → 0x1005bff08
var described /*name?*/: FileDescription? = BasicNamer.describe(facts, content)   // spelling OPEN: `P = describe(...)` then `P?.category = category`
P = described
P?.category = category

/// 0x1005bff1c–0x1005bff74 (judged has a title; type nil or not image, or image && !paper — joins at 0x1005bff38):
///   withSender(judged.title, content, category:) 0x1005bff30; spelledAsPrinted(judged.title, withSender) 0x1005bff4c;
///   withoutRecipient(…, content) 0x1005bff58; name = ([0xb8] = count 0x1005bff5c, x23 = obj)
/// 0x1005bff78–0x1005bff94: fixedCategory == 0x16 (nil) → described = describe(facts, content) into [0x78] (x8 = x26 = [0x78])
///   else → 0x1005c03d8: described = nil (storeEnumTag(none) 0x1005c03f4)
let name /*name?*/ = Letterhead.withoutRecipient(
    Letterhead.spelledAsPrinted(judged.title!, Letterhead.withSender(judged.title!, content, category: category)),
    content)                                               // judged.title unwrapped: it was tested non-nil in slice A
described = fixedCategory == nil ? BasicNamer.describe(facts, content) : nil

/// 0x1005c0400–0x1005c04e0: tag(described) some → copy to [0x48] 0x1005c0434;
///   picked = NamePicker.best(model: name ([0xb8], x23), rules: copy.title (x20,x21), content, category) 0x1005c0454;
///   picked == copy.title (word cmp 0x1005c0458/0x1005c0460, _stringCompareWithSmolCheck 0x1005c0484)
///   && copy.title != name (0x1005c049c–0x1005c04c8) → slice C 0x1005c1b4c (sets [0x317] = 1, P = copy(described));
///   otherwise destroy [0x48] 0x1005c04d4 and continue 0x1005c04e0
if let d /*name?*/ = described {
    let picked /*name?*/ = NamePicker.best(model: name, rules: d.title, content: content, category: category)
    if picked == d.title, d.title != name {
        P = d                    // rest of this edge is in slice C (0x1005c1b4c)
        pickerChangedName /*name?*/ = true   // [0x317]
    }
}

/// 0x1005c04e0–0x1005c04fc: PD = Tidier.printedDate(&judged.date (x8 = judged + [Judgement+0x18]), content, category) 0x1005c04f8 → [0x60]
let PD /*name?*/ = printedDate(judged.date, content, category: category)

/// 0x1005c04fc–0x1005c0540: ProcessInfo.processInfo.environment (objc_msgSend 0x1005c0508/0x1005c0518);
///   w22 = (dict["FLORIST_PICKER"] == "1")  (small strings 0x1005bff78? → see 0x1005c0540ff: x0=0x5f54_5349_524f_4c46 "FLORIST_P"…,
///   "1" = 0x31/0xe100…; hasPrefix/== compare); if not "1": category.datedByCreation && judged.date != nil → slice C 0x1005c19d8
///   (dates(in:now:first:) logic) else w22 = 0  (0x1005c07a8ff island is the slice-A return of that logic)
let picker /*name?*/ = ProcessInfo.processInfo.environment["FLORIST_PICKER"] == "1"
//   (when !picker, category.datedByCreation and judged.date != nil, slice C recomputes PD; the w22 flag survives as 0)

/// 0x1005c05fc–0x1005c07a4: short = BasicNamer.shorten(name) 0x1005c0604; PD2 = copy(PD) [0x70];
///   FD ([0x40]) = FileDescription(title: short, date: PD2, amount: w22 ? judged.amount : printedSum(judged.amount, content.text)
///   (printedSum 0x1005c0688), category: category, summary: judged.summary ([Judgement+0x30]),
///   undated: false, settled: false, theme: nil); destroy described [0x78] 0x1005c0764;
///   storeEnumTag(FD, 0, 1) 0x1005c0788; P = take(FD) 0x1005c079c; → 0x1005bf960 (x20 = facts) → 0x1005bf970
P = FileDescription(
    title: BasicNamer.shorten(name), date: PD,
    amount: picker ? judged.amount : printedSum(judged.amount, content.text),
    category: category, summary: judged.summary, undated: false, settled: false, theme: nil)

// ---- B. shared tail: all P-producing paths rejoin at 0x1005bf970 ----

/// 0x1005bf970–0x1005bf9d4: tag(judged): none → 0x1005bf9d4; some → tag(P) (0x1005bf9a8): some →
///   P.theme byte ([FileDesc+0x2c]) == 0xb (nil) ? theme : P.theme  (csel 0x1005bf9c8 → [0x120])
if judged != nil, let p /*name?*/ = P {
    theme /*name?*/ = p.theme ?? theme        // `theme` is the [0x120] Theme? from slice A
}

/// 0x1005bf9dc–0x1005bfa9c: M = Tidier.moment(facts, content) 0x1005bf9e8 ([0x110]); tag(M): none → D2 = nil
///   (storeEnumTag 0x1005bfa2c) & destroy M; some → D2 = copy(M.taken via [Moment+0x2c]) 0x1005bfa6c, destroy M
let takenDate /*name?*/ = moment(facts, content)?.taken        // D2 [0x108]

/// 0x1005bfaa0–0x1005bfb14 (D2 nil) and 0x1005bfcb4ff (first cond false): w22 = fixedCategory;
///   [.photo(0xb), .video(0x13)].contains(category) 0x1005bfabc–0x1005bfaf8 || fixed == .video → 0x1005bfb18
///   else → C 0x1005bfff0
/// 0x1005bfc38–0x1005bfccc (D2 some): taken = take(D2) [0xa8] 0x1005bfc44;
///   [.photo, .graphic(0xc), .video].contains(category) 0x1005bfc54–0x1005bfc98 || fixed == .video (cmp 0x13)
///   → 0x1005bfd3c: tag(P) some → P.date = taken (destroy old 0x1005bffc0, copy 0x1005bffd0,
///   storeEnumTag(&P.date, 0) 0x1005bffec); P nil → destroy taken → C
if fixedCategory == .video || [.photo, .graphic, .video].contains(category),
   let taken /*name?*/ = takenDate {
    P?.date = taken
}

/// 0x1005bfab8–0x1005bfcd0 (else branch of the first `if`): same test with [.photo, .video]:
///   fixed == .video || [.photo, .video].contains(category) → 0x1005bfb18; else → C
///   D3 = NameBuilder.dateInName(facts.baseName) 0x1005bfb3c ([0xe8]); Q ([0xd0]) = nil 0x1005bfb5c;
///   R = (copy(D3), copy(Q)) tuple 0x1005bfb8c/0x1005bfa4 — the inlined `D3 == nil`:
///   R.0 nil (true) → 0x1005bfbc4 ([0x110] ← FileFacts metadata, x27 ← judged, x26 ← P) → E 0x1005bfe60;
///   R.0 some && R.1 nil (false) → destroy Q, D3, tuple → C 0x1005bfd38
///   (R.0 some && R.1 some → `Date ==` on T/U 0x1005bfd7c–0x1005bfe5c: dead, R.1 is the nil literal)
else if fixedCategory == .video || [.photo, .video].contains(category),
        NameBuilder.dateInName(facts.baseName) == nil {
    /// 0x1005bfe60–0x1005bfef0: facts.origins.count ([FileFacts+0x30] then +0x10) != 0 → C 0x1005bfe74;
    ///   c = facts.url.path.utf8CString (path 0x1005bfe7c, utf8CString 0x1005bfe84, x21 = array storage);
    ///   getxattr(c.baseAddress (+0x20), "com.apple.quarantine" (0x1006d98a0), nil, 0, 0, 0) 0x1005bfeb0;
    ///   result >= 0 (tbz #63) → C; tag(P) nil → C; else P.undated ([FileDesc+0x24]) = true 0x1005bfee4
    if facts.origins.isEmpty,
       facts.url.path.utf8CString.withUnsafeBufferPointer({ getxattr($0.baseAddress!, "com.apple.quarantine", nil, 0, 0, 0) })! < 0 {
        P?.undated = true
    }
}

/// 0x1005bfff0–0x1005c00d4: category.carriesAmount (0x1005bfff4); content.codes ([FileContent+0x5c]) 0x1005c000c;
///   .lazy.compactMap(\.writtenAmount)  (implicit closure #30 = constant-propagated keypath → PrintedCode.writtenAmount.getter
///   0x1005c501c; compactMap closures 0x1005c8b34/0x1005c8b44), .first 0x1005c0048; tag(P) some →
///   P.amount = code 0x1005c00b8–0x1005c00c4
if category.carriesAmount,
   let code /*name?*/ = content.codes?.lazy.compactMap(\.writtenAmount).first {
    P?.amount = code
}

/// 0x1005c00d4–0x1005c0128: carriesAmount && tag(P) some && P.amount.object ([+8]) == 0 (nil) →
///   P.amount = TextClues.totalAmount(in: content.text) 0x1005c0110
if category.carriesAmount, P?.amount == nil {
    P?.amount = TextClues.totalAmount(in: content.text)
}

/// 0x1005c012c–0x1005c0170: carriesAmount && tag(judged) some → tag(P) some → release P.amount.object, store nil
if category.carriesAmount, judged != nil {
    P?.amount = nil
}

/// 0x1005c0174–0x1005c0324: G ([0x1c0]) = nil; K2 = (copy(known [0x258]), copy(G)) tuple;
///   nil/nil → true → 0x1005c0328; mixed → false → 0x1005c08f4; both some → Known.__derived_struct_equals 0x1005c02c8 (dead: G is the nil literal)
///   0x1005c0328: tag(P) nil → 0x1005c08f4; some → t = TitleBlock.completed(P.title (x26,x25 retained), facts, content, category) 0x1005c0368;
///   t == P.title (word cmp + smol-check 0x1005c0374/0x1005c0398) → release, 0x1005c08f0;
///   else trace: $trace get 0x1005c03c0 / cached 0x1005c03c8 → "title block: \(t) (was \(P.title))" 0x1005c07f8–0x1005c0888
///   (appendLiteral "title block: ": x0=0x6c62_2065_6c74_6974, x1=0xed00_0020_3a6b_636f = "titl"+"e "+"bl"+"oc"+"k:"+" ", count 13;
///    " (was " x0=0x2073_6177_2820; ")" 0x29), Trace.note 0x1005c0888;
///   then 0x1005c0894: tag(P) some → P.title = BasicNamer.shorten(t) 0x1005c08cc–0x1005c08e4
if known == nil, let p /*name?*/ = P {
    let t /*name?*/ = TitleBlock.completed(p.title, facts, content, category: category)
    if t != p.title {
        Self.trace?.note("title block: \(t) (was \(p.title))")
        P?.title = BasicNamer.shorten(t)
    }
}

/// 0x1005c08f0: x25 = FileDesc meta (join). 0x1005c08f4–0x1005c0b24: G2 ([0x198]) = nil;
///   T = (copy(known), copy(G2)); known nil → true 0x1005c09c4 → 0x1005c0a48; mixed → category == .photo (6) 0x1005c0a34;
///   both some → Known.__derived_struct_equals 0x1005c0aac → equal → category == .photo 0x1005c0b14
///   0x1005c0a48: tag(P) nil → 0x1005c0ccc; some → d = NameDetails.completed(P.title, facts, content, category) 0x1005c0b54;
///   d == P.title → 0x1005c0cb8; else trace "name detail: \(d) (was \(P.title))" 0x1005c0bd4–0x1005c0c64;
///   tag(P) some → P.title = d 0x1005c0ca4
if known == nil || category == .photo, let p /*name?*/ = P {
    let d /*name?*/ = NameDetails.completed(p.title, facts, content, category: category)
    if d != p.title {
        Self.trace?.note("name detail: \(d) (was \(p.title))")
        P?.title = d
    }
}

/// 0x1005c0ccc–0x1005c0d8c: tag(P) some → n = NamePatterns.apply(P.title, category:, text: content.text) 0x1005c0d1c;
///   category == .screenshot (0xa) || facts.isScreenshot ([FileFacts+0x34]) == 1 →
///   ScreenApps.name(for: content.text, title: n) 0x1005c0d6c → non-nil (obj != 0) → n = that
/// 0x1005c0d8c–0x1005c0dfc: tag(P) some → P.title = Versions.marked(n, baseName: facts.baseName) 0x1005c0ddc
if let p /*name?*/ = P {
    var n /*name?*/ = NamePatterns.apply(p.title, category: category, text: content.text)
    if category == .screenshot || facts.isScreenshot,
       let app /*name?*/ = ScreenApps.name(for: content.text, title: n) {
        n = app
    }
    P?.title = Versions.marked(n, baseName: facts.baseName)
}

/// 0x1005c0e18–0x1005c0ed0: copy P → [0x200]; nil → fileName = facts.name ([FileFacts+0x14], retain) 0x1005c0eb4;
///   some → settings copy (0x2e bytes of self.settings 0x1005c0e6c/0x1005c074ff) →
///   NameBuilder.fileName(for: copy, facts: facts, settings: settings) 0x1005c0e88 → [0x238]/x24;
///   nil → facts.name
let fileName /*name?*/ = P.map { NameBuilder.fileName(for: $0, facts: facts, settings: self.settings) } ?? facts.name
    // lives in [0x238] (count) + [0x200] (object); read by slice C

/// 0x1005c0ed4–0x1005c0f48: w8 = [self+0x27] = settings.sortIntoFolders (tbz → nil path: clear [0x188]/[0x198]/[0x1c0], w20 = 1);
///   placed = Lessons.place(for: facts, content, category) 0x1005c0ef4 → [0x188]… ; word.object (x9) == 0 → w20 = 1
///   else → URL? temp [0x168] = folder.appendingPathComponent(word, isDirectory: true) 0x1005c0f28, w20 = 0
let placed /*name?*/ = settings.sortIntoFolders ? Lessons.place(for: facts, content, category) : nil
var destination /*name?*/: URL? = nil
if let placed /*name?*/ = placed {
    destination = folder.appendingPathComponent(placed.word, isDirectory: true)
}

/// 0x1005c0f4c–0x1005c0f74: storeEnumTag(&[0x168] URL?, whichCase = w20 (0 = some, 1 = none), 1) 0x1005c0f78 — slice C starts at 0x1005c0f7c
// (the tag store is the last instruction of this slice; C reads [0x168], the placed spill, [0x238]/[0x200], [0x1fc], [0x317])
```

---

## (2) Evidence per statement

| # | statement | decisive evidence |
|---|---|---|
| 1 | `D = known.date ?? firstDate(...)` | 0x1005bf748 tag(known.date) via Known VWT/dateOff `[Known+0x20]`; 0x1005bf82c copies known.date into D (x20 = [0xc8]) and 0x1005bf840 `storeEnumTag(D, 0, 1, Date meta)` → explicit `.some`; 0x1005bf78c `T = [0x88] = Date()` (default arg thunk 0x1005bf794), `firstDate(in:now:)` 0x1005bf7a8 with indirect result x8 = D, destroy of `Date()` 0x1005bf7b4 |
| 2 | `P = FileDescription(title: known.title, date: D, amount: known.amount, category:, summary: label, undated: known.undated, settled: false, theme: nil)` | 0x1005bf860–0x1005bf930: writes at `[F + [FileDesc+off]]` for title (0x1005bf8d0 `ldp [0x90]`), date (take D 0x1005bf8e8), amount (`[0xc8]`,x22 from known+0x20 0x1005bf860), category (0x1005bf900 byte from [0x278]), summary (label getter 0x1005bf86c, stored 0x1005bf910), undated ([0x148] 0x1005bf914), theme = 0xb (0x1005bf8c8), settled = 0 (0x1005bf8c0); known copy destroyed 0x1005bf88c; `storeEnumTag(F,0,1)` 0x1005bf930; `assign_with_take(src F → [0x268])` 0x1005bf94c |
| 3 | `P = describe(facts, content)`; `P?.category = category` | 0x1005bf7dc `BasicNamer.describe(facts, content)` with x8 = [0x98]; `assign_with_take([0x98] → [0x268])` 0x1005bf7fc; tag(P) 0x1005bf80c; `strb category → [x21 + [FileDesc+0x1c]]` 0x1005bfefc with x21 = [0x268] |
| 4 | `name = withoutRecipient(spelledAsPrinted(judged.title, withSender(judged.title, content, category:)), content)` | calls 0x1005bff30 (withSender, Arg[3] dead), 0x1005bff4c (spelledAsPrinted(x0,x1 = judged.title words, x2,x3 = withSender result)), 0x1005bff58 (withoutRecipient(Arg[2] dead) → x0,x1); `str x0 → [0xb8]`, `mov x21, x1`, `mov x23, x21` 0x1005bff5c–0x1005bff74 |
| 5 | `described = fixedCategory == nil ? describe : nil` | `cmp w22, #0x16; b.ne 0x1005c03d8` 0x1005bff78; describe with x8 = x26 = [0x78] 0x1005bff84–0x1005bff90; 0x1005c03d8 path: `storeEnumTag([0x78], 1, 1, FileDesc meta)` 0x1005c03e8–0x1005c03fc |
| 6 | NamePicker block | 0x1005c0408 tag(described); copy described → [0x48] 0x1005c0434; `NamePicker.best(model:rules:content:category:)` 0x1005c0454 (x0/x1 = name `[0xb8]`/x23, x2/x3 = `[0x48]` title, x4 = content, x5 = category); compare picked vs `[0x48]` words 0x1005c0458/60 + `_stringCompareWithSmolCheck` 0x1005c0484; then `[0x48]` vs name 0x1005c049c–0x1005c04c4; differing → `b 0x1005c1b4c` 0x1005c04c8; else destroy [0x48] 0x1005c04d4 |
| 7 | `PD = printedDate(&judged.date, content, category)` | `ldrsw [x22,#0x18]` (Judgement.date offset) 0x1005c04e4; `add x0, x25, x24` (judged + off); call 0x1005c04f8 with x8 = [0x60] |
| 8 | `environment["FLORIST_PICKER"] == "1"` | `objc_msgSend$processInfo` 0x1005c0508, `$environment` 0x1005c0518, dictionary subscript + `== "1"` (small-string immediates 0x5f54_5349_524f_4c46 "FLORIST_P"… and "1" = 0x31/0xe100…) in 0x1005c0540–0x1005c05a0; w22 carries the result to 0x1005c07a4ff; the `!picker && datedByCreation && judged.date != nil` edge → 0x1005c19d8 (slice C) |
| 9 | `P = FileDescription(title: shorten(name), date: PD, amount: picker ? judged.amount : printedSum(judged.amount, content.text), …)` | `BasicNamer.shorten` 0x1005c0604; copy PD → [0x70] (0x1005c05fcff); `printedSum(judged.amount, content.text)` 0x1005c0688 selected by w22 (`csel` on [Judgement+0x1c]); fields written 0x1005c06b4–0x1005c0750; destroy described 0x1005c0770; storeEnumTag 0x1005c0788; `assign_with_take → [0x268]` 0x1005c079c; `b 0x1005bf960` 0x1005c07a4 |
| 10 | `theme = P.theme ?? theme` | tag(judged) 0x1005bf970–0x1005bf988; tag(P) 0x1005bf9a8; `ldrb [P + [FileDesc+0x2c]]; cmp #0xb; csel w9 = [0x120] : P.theme; str → [0x120]` 0x1005bf9b8–0x1005bf9cc |
| 11 | `moment(facts, content)?.taken` | `Tidier.moment` 0x1005bf9e8 (x8 = M = [0x110]); tag(M) 0x1005bfa08; nil → `storeEnumTag(D2, none)` 0x1005bfa2c + destroy M 0x1005bfa28; some → copy `M + [Moment+0x2c]` → D2 ([0x108]) 0x1005bfa64, destroy M 0x1005bfa7c; tag(D2) 0x1005bfa94 |
| 12 | `if fixed == .video || [.photo,.graphic,.video].contains(category), let taken = takenDate { P?.date = taken }` | D2 nil → 0x1005bfaa0ff (destroy D2 → 0x1005bfab8 = the `else if` test); some → take(D2) → [0xa8] 0x1005bfc44; array literal `strh 0xc0b; strb 0x13` = [0xb,0xc,0x13] 0x1005bfc78–0x1005bfc84; `contains` 0x1005bfc98; `cmp w23,#0x13` 0x1005bfca8; body 0x1005bfd3c: tag(P) nil → destroy taken → C; some → destroy old date 0x1005bffc0, `initializeWithTake([0xa8] → &P.date)` 0x1005bffd0, `storeEnumTag(&P.date, 0, 1)` 0x1005bffec. False → destroy taken 0x1005bfcb4ff → `b 0x1005bfab8` |
| 13 | `else if fixed == .video || [.photo,.video].contains(category), dateInName(facts.baseName) == nil { … }` | 0x1005bfab8 array `strh 0x130b` = [0xb,0x13]; `NameBuilder.dateInName(facts.baseName)` 0x1005bfb3c (baseName via `[FileFacts+0x18]`) with x8 = [0xe8]; Q = [0xd0] set to none 0x1005bfb5c; tuple R ([0xf0], `(Date?,Date?)` metadata [0xa0], element offset `[+0x30]` 0x1005bfb64): copy D3 0x1005bfb8c, copy Q 0x1005bfa4; tags 0x1005bfbb8/0x1005bfc00; nil/nil (true) → 0x1005bfbc4ff → E; some/nil → 0x1005bfcd0ff → C; both-some compare 0x1005bfd7c–0x1005bfe5c (`Optional ==` stub 0x1005bfde4 on T/U = Date copies) never live |
| 14 | `if origins.isEmpty, getxattr(path.utf8CString…, "com.apple.quarantine", nil, 0, 0, 0) < 0 { P?.undated = true }` | `[FileFacts+0x30]` (origins) 0x1005bfe64, count at +0x10 0x1005bfe70; `URL.path` 0x1005bfe7c; `utf8CString` 0x1005bfe84; storage + 0x20 0x1005bfe9c; cstring 0x1006d98a0 → "com.apple.quarantine" (count 0x15); `getxattr` 0x1005bfeb0; `tbz x20,#63` 0x1005bfec0 (≥0 → C); tag(P) 0x1005bfedc; `strb 1 → [P + [FileDesc+0x24]]` 0x1005bfee4 |
| 15 | `if carriesAmount, let code = content.codes?.lazy.compactMap(\.writtenAmount).first { P?.amount = code }` | `carriesAmount.getter` 0x1005bfff4; `[FileContent+0x5c]` (codes) 0x1005c000c; `cbz x0` 0x1005c0014 (nil → skip); retain array, LazyMap/Filter/Map value 0x1005c0024–0x1005c0040 (0x1005c8b34/0x1005c8b44 = the two closures of `LazySequence.compactMap`); `.first` 0x1005c0048; nil → 0x1005c00d4; tag(P) 0x1005c00b0; `stp x21,x20 → [P + [FileDesc+0x18]]` 0x1005c00c4. Transform = implicit closure #30 with constant-propagated keypath (0x1005c4fc0) → `PrintedCode.writtenAmount.getter` 0x1005c501c |
| 16 | `if carriesAmount, P?.amount == nil { P?.amount = totalAmount(in: content.text) }` | 0x1005c00d4–0x1005c0108: tag(P), then `[amount + 8] == 0`; `TextClues.totalAmount(in:)` 0x1005c0110 on `ldp x0,x1,[x24]` (content.text); store + release old 0x1005c011c–0x1005c0128 |
| 17 | `if carriesAmount, judged != nil { P?.amount = nil }` | 0x1005c012c `x26 = x27` (x27 = judged from 0x1005bf970/0x1005bfc0c/0x1005bfd14/0x1005bfe54); tag(judged) 0x1005c0154; tag(P) 0x1005c0158; release old object, `stp xzr` 0x1005c016c |
| 18 | `if known == nil, let p = P { t = TitleBlock.completed(p.title, …); if t != p.title { trace; P?.title = shorten(t) } }` | tuple (known [0x258], G = none 0x1005c0174–0x1005c018c) at [0x118] with `(Known?,Known?)` metadata [0x1f0]; nil/nil → `b 0x1005c0328` 0x1005c0238; mixed → 0x1005c08f4; compare 0x1005c02c8 then `tbz w21 → 0x1005c08f4` 0x1005c0324. 0x1005c0328 tag(P); `TitleBlock.completed` 0x1005c0368; compare 0x1005c0374/0x1005c0398; TaskLocal 0x1005c03c0/0x1005c03c8; interpolation 0x1005c07f8–0x1005c0878 (literals "title block: ", " (was ", ")"); `Trace.note` 0x1005c0888; `shorten` 0x1005c08cc; `stp → [P]` 0x1005c08e4 |
| 19 | `if known == nil || category == .photo, let p = P { d = NameDetails.completed(…); if d != p.title { trace; P?.title = d } }` | second tuple at [0x130] with G2 = none 0x1005c08f4–0x1005c0954; nil → 0x1005c09d4ff → 0x1005c0a48; mixed → `cmp w8,#6` 0x1005c0a38; equal-compare path `cmp #6` 0x1005c0b14; 0x1005c0a48 `cbz w0 → 0x1005c0b2c` (P some); `NameDetails.completed` 0x1005c0b54; compare 0x1005c0b60/0x1005c0b84; note 0x1005c0bd4–0x1005c0c64 (literal "name detail: "); `stp x25,x23 → [P]` 0x1005c0ca8 |
| 20 | `n = NamePatterns.apply(p.title, category:, text:); if screenshot-ish, let app = ScreenApps.name(for: content.text, title: n) { n = app }; P?.title = Versions.marked(n, baseName: facts.baseName)` | 0x1005c0ccc tag(P) some → 0x1005c0cec; apply 0x1005c0d1c; `cmp w25,#0xa` 0x1005c0d38; `[FileFacts+0x34]` isScreenshot 0x1005c0d48; `ScreenApps.name(for:title:)` 0x1005c0d6c, `cbz x1` 0x1005c0d70; `Versions.marked(_:baseName:)` 0x1005c0ddc (baseName via `[FileFacts+0x18]`); `stp → [x24]` 0x1005c0df4; second tag(P) 0x1005c0dac (`cbnz → 0x1005c0dfc` skips) |
| 21 | `fileName = P.map { NameBuilder.fileName(for: $0, facts:, settings:) } ?? facts.name` | 0x1005c0e30 copy P → [0x200]; tag nil → 0x1005c0e4c destroy → 0x1005c0eb4 `facts.name` (`[FileFacts+0x14]`, retain 0x1005c0ed0); some → 0x1005c0e68 copies 0x2e bytes of `self` (= `TidySettings`, first field of `Tidier`) to x29-0x90; `NameBuilder.fileName(for:facts:settings:)` 0x1005c0e88 (x0 = [0x200] copy, x1 = facts, x2 = settings copy); result → `[0x238]`/x24; `cbnz x24` 0x1005c0eb0 |
| 22 | `if settings.sortIntoFolders, let placed = Lessons.place(for: facts, content, category) { destination = folder.appendingPathComponent(placed.word, isDirectory: true) }` | `ldrb [self + 0x27]` 0x1005c0ed8 (`tbz → 0x1005c0f34` clears the Placed? spill and sets w20 = 1); `Lessons.place(for:_:category:)` 0x1005c0ef4 (x8 = x29-0xb8), spill to [0x188]/[0x198]/[0x1c0]/[0x1a0] 0x1005c0ef8–0x1005c0f0c; `cbz x9` (word object) 0x1005c0f14; `appendingPathComponent(_:isDirectory:)` 0x1005c0f28 with x0 = folder [0x128], x20 = word, w2 = 1, x8 = [0x168]; w20 = 0. 0x1005c0f64 stores w20 into slot [0x168]; 0x1005c0f78 `storeEnumTag(x28 = URL? buffer, whichCase = w20, 1, URL meta)` |
| 23 | island 0x1005c07a8 | `w10 = 0x16, w8 = 1, str 1 → [0x1fc]; b 0x1005bf264` — entered from slice A (0x1005bef08 `b.ne`), i.e. belongs to A's logic |

---

## (3) OPEN items

1. **Line-range mismatch in the brief.** Address range 0x1005bf778–0x1005c0f74 = lines 1543–3078 of `/tmp/kd/build.txt`, not 2049–4096 (the brief's `4*(N-1)` rule ignores six `;; type` annotation lines, 21/47/65/178/342/407). I followed the address range.
2. **`_ABt/_ADt` caches resolved as tuples.** `KnownVSg_AFtMd` (0x1007747b0, MR 0x100621a00) = `(Optional<Known>, Optional<Known>)`, `DateVSg_ADtMd` (0x10076fd30, MR 0x1006197e0) = `(Optional<Date>, Optional<Date>)` — the MR cells' names are `\x02<rel>Sg_ABt` (`Optional<X> _ <subst> t`, tuple). `[meta+0x30]` is the tuple's element-1 offset. The `..._ABtFZ...`/`_ADtMd` letters differ only because substitution indices differ per mangled string. Not verified with a demangler (none on this host); but it makes every `copy(G)`/`tag(T+off)` sequence the exact shape of `Known.__derived_struct_equals`'s own `lhs.date == rhs.date` lowering (0x10049dfb8–0x10049e06c), which is strong confirmation. The former "payload offset / degenerate compare" worry is withdrawn.
3. **`known == nil` spelling.** Both tuple compares materialise a `.none` into a temp (`storeEnumTag(G, none)`) then compare. The natural source is `known == nil` / `known != nil`. An expression that the optimiser proved to be nil would look the same; OPEN but unlikely.
4. **`D` spelling** (statement 1): the `.some(known.date)` is written with an explicit `storeEnumTag(0)`, which fits `known.date ?? firstDate(...)` with the compiler re-injecting, but also fits `if let kd = known.date { D = kd } else { D = firstDate(...) }`. OPEN.
5. **E2 join**: the `P = describe(...)` path (0x1005bf7c4–0x1005bf828) never reaches the `F` construction at 0x1005bf860 (P some → 0x1005bfef4 → 0x1005bff08 → 0x1005bf970; P nil → 0x1005bf820 → same), so `F`/statement 2 is only on the known-document path, where `x26` is the `known` copy pointer set up in slice A. `str xzr → [0xc8]/[0x148]` on both paths just retires the A-side temps.
6. **getxarg bridging**: the source probably is `facts.url.path.utf8CString.withUnsafeBufferPointer { getxattr($0.baseAddress!, "com.apple.quarantine", nil, 0, 0, 0) }` (or a `withCString` form); only `utf8CString` + `+0x20` is visible. OPEN.
7. **NamePicker edge**: exact source wording of `picked == d.title && d.title != name` (e.g. `if let picked = …, picked == d.title, d.title != name`) and what slice C does with `[0x317]` are OPEN (C's part).
8. **`theme` merge** (statement 10): `theme = P.theme ?? theme` — whether the source uses `if let t = P?.theme { theme = t }` is OPEN; the `csel` with 0xb is the `??` shape.
9. **Locals in `[0x238]/[0x200]` (fileName), the Placed? spill `[0x188]…[0x1c0]`, the URL? `[0x168]` + its w20 flag** are written here and consumed by slice C — the exact `Proposal` construction that uses them is in C.
10. **Trace literals** are fully decoded: `"title block: \(t) (was \(p.title))"` (0x1005c07f8ff) and `"name detail: \(d) (was \(p.title))"` (0x1005c0bd4ff: x0=0x7465_6420_656d_616e "name det", x1=0xed00_0020_3a6c_6961 "ail: ", count 13). Both notes are followed by the `tag(P)` + `P.title = …` store, so the spelling `Self.trace?.note(…)` then `P?.title = …` is the plain one; `if let t = trace { t.note(...) }` compiles the same (TaskLocal get 0x1005fa4f0, cached 0x1005fb2b8) — OPEN only in that sense.
11. **settings.sortIntoFolders**: `[self+0x27]` assumes the repo's TidySettings field order (3 Bools, Dictionary, Set, Array, 3 Bools, 3 enums, 2 Bools …) which matches the copied size 0x2e; if the real order differs, the field is another Bool in 0x27..0x2d.
12. `known.title`/`known.amount`/`known.undated` in statement 2 are read from the known copy (`[0x90]/[0x98]`, `[0xb0]`, `[0x148]`) set up in slice A; if A's copy is of `Known` itself (not `Known?`), the names are right; otherwise OPEN.
13. `theme`/`[0x120]`: `0xb` is the `.none` tag of `FileDescription.theme` (`Theme?`, 11 cases → empty tag 0xb); `[0x120]` itself holds the `Theme?` byte from slice A. The exact `??` spelling is OPEN (see item 8).
