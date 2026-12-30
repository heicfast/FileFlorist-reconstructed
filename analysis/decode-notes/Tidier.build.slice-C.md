# build_C — slice C of `TidyCore.Tidier.build(_: FileFacts, _: FileContent, judged: Judgement?, folder: URL) -> Proposal`

Function at 0x1005bdf78, size 0x4d60 (ends at 0x1005c2cd8). Disassembly: /tmp/kd/build.txt
(`line = address 0x1005bdf78 + 4*(line-1)`, plus 6 annotation continuation lines, so
line N ≈ address 0x1005bdf60 + 4*N).

**Range actually covered here:** 0x1005c0f78 – 0x1005c2cd4 = build.txt lines 3079–4958
(the address range given in the assignment; note that "lines 4097–4958" in the assignment
is 0x1005c1f60–0x1005c2cd4 — the Proposal construction the assignment says is in this slice
lives at 0x1005c1138–0x1005c1260 = lines 3191–3260, i.e. *before* line 4097, so the line
numbers in the assignment are off by ~1018 lines; the address range is the right one and
is what I decoded). Closures: 0x1005c4ba0, 0x1005c4f1c, 0x1005c4fc0, 0x1005c5248,
0x1005b7cec, 0x1005b80c8, 0x1005b89a8, 0x1005c8b60.

Helper scripts written for this (all under /tmp/kd): c_help.py (lit/words/bytes/name/fn/callees/mng),
c_layout.py (not useful: metadata is runtime-instantiated), c_lits.py (literal decoder),
c_preds.txt (block predecessors).

Everything under ff-repo was only read.

---------------------------------------------------------------------------

## 0. Frame slots (x19 = frame base; x29 = frame pointer)

Layout facts used throughout (verified in this binary): `String` = (countAndFlags, object);
`String?` has NO tag byte — nil is object word 0 (16 bytes); `Optional<Placed>` also uses
the extra inhabitant in `word.object` (5 words, no tag); `FileCategory?` is 1 byte with 0x16 = none;
`URL` is 1 word (self in x20 only, results indirect via x8); `Date` is 8 bytes (Double), `Date?` via NaN.
Outlined helpers are generic and take (x0 = src/ptr, x1 = dest/cache, x2 = mangled-name ref):
  0x1005ceb74 init-with-copy (src x0, dest x1), 0x1005ceb2c assign-with-take (src x0, dest x1),
  0x1005cec18 destroy (x0), 0x1005c72a0 destroy(x0, accessor x1), 0x1005c8fcc init-with-take(x0 src, x1 dest, accessor x2).
Type-name pairs: (0x10076f690,0x100618670)=URL?, (0x100770568,0x10061a4b8)=FileDescription?,
(0x100772050,0x10061c9e0)=Known?, (0x1007747b0,0x100621a00)=Known?, (0x100775500,0x1006194d8)=Date?,
(0x100773148,0x10061f1e0)=Moment?, 0x100501124 = FileDescription accessor, 0x100506e00 FileFacts accessor.

| slot | meaning | defined | read in slice |
|---|---|---|---|
| [0x0c] | Bool: sharpened == judged.whatItIs | 0x1005c1cb4 | 0x1005c2a10 |
| [0x10] | FileDescription VWT.storeEnumTagSinglePayload | slice B 0x1005bf4dc/62c/6ac | 0x1005c1b9c |
| [0x18] | ptr to Date? temp (replayed date) | slice A 0x1005be1d4 | 0x1005c1d18, 0x1005c2400, 0x1005c24e8 |
| [0x20] | ptr to Date? `date` captured by closure #7 | nil 0x1005c1d1c; copied from [0x78]+dateOff 0x1005c2408 | 0x1005c1d18, 0x1005c2400, 0x1005c2430 |
| [0x28] | closure-#7 context pointer (= &Date? at [0x20] region) | prologue | 0x1005c19e4, 0x1005c2448, 0x1005c2524 |
| [0x30] | ptr to FileDescription? copy (`desc2`) | dest of copy at 0x1005c1a90 | 0x1005c1d68, 0x1005c2330, 0x1005c2490, 0x1005c25f8 |
| [0x38] | whichOne.countAnd saved (was UTType temp) | 0x1005c2704 | 0x1005c284c |
| [0x48] | ptr to FileDescription? (saved description) | slice A | copied to [0x268] 0x1005c1b84; destroyed 0x1005c1bf8 |
| [0x50]/[0x58] | judged.whatItIs String (countAnd, obj) | 0x1005c1ca0 | 0x1005c26b8 (note), 0x1005c1cc4 |
| [0x60] | ptr to Date? temp | slice A | 0x1005c24d8, 0x1005c24e4, 0x1005c2458 |
| [0x78] | ptr to FileDescription? (`description` copy used for its date) | slice A 0x1005be3bc | 0x1005c1cf0, 0x1005c23fc, 0x1005c2460, 0x1005c247c |
| [0x88] | Date.now (8 bytes) | Date.now 0x1005c1a04 | 0x1005c1a00 |
| [0x90]/[0xc8] | summary String (countAnd, obj) = judged.summary | 0x1005c1c80/88 | 0x1005c2a44, 0x1005c2744, 0x1005c2748 |
| [0x98] | forModel result .object | 0x1005c276c | 0x1005c2a04, 0x1005c29e0 |
| [0xb0] / [0xb8] | title/doubt spill pair ([0xb8] = [0xb0] copy; also forModel countAnd at 0x1005c2754) | 0x1005c19d8/19bc, 0x1005c2754/279c | 0x1005c2468, 0x1005c2798, 0x1005c2868 |
| [0xc0] | lessons pointer (self.lessons) | slice A 0x1005be804 | 0x1005c1f9c (lessons.kind) |
| [0xc8]/[0x148] | `X: String?` — the doubtful-name string (countAnd @0xc8, object @0x148; object also kept in x26) | weakName 0x1005c234c; picture doubt 0x1005c2b6c–7c; nil: slice B 0x1005c03d8, 0x1005c19b0, 0x1005c2464, 0x1005c29d8, 0x1005c2a78, 0x1005c2ac8 | 0x1005c1570 (== nil?), 0x1005c1fe8, 0x1005c2010/14, 0x1005c25a4/a8, 0x1005c281c, 0x1005c2bf0 |
| [0xd8]/[0x1a8] | `taught: String?` (countAnd, obj) | slice A | 0x1005c12a4–12b0, 0x1005c20a0 (release) |
| [0xe0] | ptr Known? (copy of `known` for ==) | prologue | 0x1005c13e4–0x1005c14e4 |
| [0xe8]/[0xf0] | (doubts array storage, doubts offset in P) | 0x1005c1184 | 0x1005c1f64 |
| [0xf8]/[0x100] | (Known?, Known?) tuple temps for `known == x` | 0x1005c16ec/1700, 0x1005c1860/1874 | — |
| [0x108]/[0x110] | `amount: String?` = description?.amount | 0x1005c111c/1130 | 0x1005c124c |
| [0x118] | source tag (0 appleIntelligence, 1 basicRules, 2 unchanged) | 0x1005c1100 / 0x1005c16d8 | 0x1005c1244 |
| [0x120]/[0x128] | summary (obj @0x120, countAnd @0x128) | 0x1005c1058/106c | 0x1005c1238 |
| [0x130] | URL VWT | 0x1005c0f94 | — |
| [0x138] | flag: flag1fc && lessonCategory != none | slice A 0x1005bed10 | 0x1005c13c0 |
| [0x13c] / [0x174] | bytes -> closure #10 evidenceDoubt / nameDoubt | slice A 0x1005becbc / 0x1005bea6c | 0x1005c1dd0/dd4 |
| [0x150] | spill (x21, x0: protocol witnesses / cut value) | 0x1005c1a54, 0x1005c291c, 0x1005c2994 | 0x1005c1a48, 0x1005c1dd8, 0x1005c28dc, 0x1005c2954 |
| [0x158] / [0x178] | ptr Known? temps set to nil (for `known == nil`) | 0x1005c1610 / 0x1005c13dc | 0x1005c13bc, 0x1005c14b0, 0x1005c1524, 0x1005c17b0, 0x1005c1810/84/8c |
| [0x160] | TaskLocal key for `Tidier.trace` | slice A 0x1005be728 | 0x1005c213c, 0x1005c2140, 0x1005c1dfc, 0x1005c2640, 0x1005c277c, 0x1005c2b80 |
| [0x168] | Bool flag `noPlacement` (1 = lesson placement not used); earlier URL? temp ptr | 0x1005c0f64 | 0x1005c12e8, 0x1005c1e4c |
| [0x188],[0x190],[0x1c0],[0x198],[0x1a0] | `placed: Lessons.Placed?` = (word.countAnd, category, word.obj, folder.countAnd, folder.obj) | 0x1005c0ef8–0x1005c0f0c / nil 0x1005c0f34 | 0x1005c12fc–0x1005c1368, 0x1005c1eec, 0x1005c1f40, 0x1005c20cc |
| [0x1b0] | 32-bit packed (category byte, bit 8 = flag) | slice B 0x1005beffc | 0x1005c152c, 0x1005c1d88, 0x1005c1c34 |
| [0x1bc] | Bool: category did NOT come from a lesson kind | slice A 0x1005be8b4..91c | 0x1005c1534, 0x1005c1f68 |
| [0x1c8] | kind byte (VideoKind?) for destination() | slice B | 0x1005c0fac |
| [0x1d0] | Date VWT | prologue | 0x1005c1d10, 0x1005c1a74, 0x1005c17d0 |
| [0x1d8] | ptr `place: URL?` (-> P.destinationFolder); reused as `sureOffset` value | prologue; 0x1005c1540 | 0x1005c0f9c/fb4/fec, 0x1005c121c; 0x1005c1568, 0x1005c2134 |
| [0x1e4] | reading.certainty byte | slice A 0x1005be7e0 | 0x1005c1f84, 0x1005c1dc8 |
| [0x1e8] | indirect result pointer = Proposal storage P | prologue 0x1005bdfb0 | many |
| [0x1fc] | Bool flag (slice A/B; 1 when no taught word / category not from a lesson) | slice A | 0x1005c12a0, 0x1005c1478, 0x1005c14f8, 0x1005c1770, 0x1005c1b24, 0x1005c1e3c(244) |
| [0x200]/[0x238] | `name: String` (object @0x200, countAnd @0x238) | slice B 0x1005c0eac/ecc, 0x1005c0e8c | 0x1005c1160, 0x1005c10d4/e4, 0x1005c1200, 0x1005c1574–0x1005c15ac, 0x1005c1d7c, 0x1005c1da0 |
| [0x208] | FileDescription metadata | prologue | 0x1005c109c(?) — see evidence |
| [0x210]/[0x218] | Known VWT / Known metadata | prologue | 0x1005c13c8, 0x1005c15f4 |
| [0x220] | Judgement metadata | 0x1005bed1c | 0x1005c1c44, 0x1005c1d04, 0x1005c178c, 0x1005c1f04, 0x1005c17a8, 0x1005c26f0/0x1005c28dc |
| [0x228] | self (Tidier) | entry 0x1005bdf9c | 0x1005c0fb0, 0x1005c0ed8, 0x1005c1e2c |
| [0x230] | judged pointer (Judgement? param) | entry 0x1005bdfa4 | many |
| [0x244] | judged.category byte | slice A 0x1005be720 | 0x1005c15e4, 0x1005c1e3c |
| [0x248] | FileDescription VWT.getEnumTagSinglePayload | slice B 0x1005bece4 | 0x1005c1018, 0x1005c1074, 0x1005c13e4, 0x1005c17a8 |
| [0x254] | 16-bit (reading.category @0x254, reading.certainty @0x255) | slice A 0x1005be6fc | 0x1005c17a4, 0x1005c1dc4, 0x1005c1f80 |
| [0x258] | ptr `known: Known?` | slice A | 0x1005c1400, 0x1005c162c, 0x1005c1bd8, 0x1005c1e98, 0x1005c20f0/98 |
| [0x260] | content pointer | slice A | many |
| [0x268] | ptr `description: FileDescription?` | slice A | 0x1005c0dfc(=x25), 0x1005c1018.., 0x1005c15b4, 0x1005c1b64.. |
| [0x270] | facts pointer | slice A 0x1005bed20 | many |
| [0x278] | final category byte (slice A/B); reused as d0 spill for swift_once at the end | slice A | 0x1005c1228 (-> P.category), 0x1005c1bac, 0x1005c2c34.. |
| [0x2f8]/[0x300] | DefaultStringInterpolation temp | each note | — |
| [0x317] | byte flag set to 1 before the printed-sum/whatItIs work | prologue 0; 0x1005c1b50 | closure #10 capture (0x1005c1da8) |
| [0x318]/[0x320] | weakName copy (0x1005c2350); signals dict (closure #10 indirect result, 0x1005c1d90); picture doubt (0x1005c2b70) | — | 0x1005c1df8 |
| [x29-0xf1] | stack byte = `var category` captured by reference by closure #10 | slice A | 0x1005c1db0 |

Named by the binary (closures): `judged`, `folder`, `facts`, `content` (from the mangled
signature of build) and the tuple labels `category:`/`because:` (Lessons.kind). Everything
else is a placeholder.

---------------------------------------------------------------------------

## 1. Swift source of the slice (statement by statement, address order)

Placeholder names: `known` [0x258], `description` [0x268], `desc2` [0x30], `descDate` [0x78],
`name` ([0x238],[0x200]), `summary` ([0x128],[0x120]), `amount` [0x108], `place` [0x1d8],
`placed` [0x188..], `sure`, `renamed` (w28), `flag27` (w27), `X` ([0xc8],[0x148] doubtful name),
`taught` ([0xd8],[0x1a8]), `category` [x29-0xf1] / [0x278], `reading` [0x254]/[0x255],
`flag1fc` [0x1fc], `flag1bc` [0x1bc], `flag138` [0x138], `noPlacement` [0x168].

```swift
// ---- (slice B tail, lines 3038–3078: context, not mine) ----
/// 0x1005c0ed4–0x1005c0f14
let placed: Lessons.Placed? = settings.sortIntoFolders ? lessons.place(for: facts, content, category: category) : nil

/// 0x1005c0f18–0x1005c0f2c, 0x1005c0f34–0x1005c0f4c: URL? temp [0x168] = placed != nil
///   ? folder.appendingPathComponent(placed.folder, isDirectory: true) : nil  (indirect result in x8 = [0x168])
/// 0x1005c0f4c–0x1005c0f8c: storeEnumTag(.none) if no lesson path (w20 = 1) and re-read the tag
/// 0x1005c0f9c–0x1005c0fec: nil  -> destination(for:in:theme:kind:) into [0x1d8] (x8 = indirect result)
/// 0x1005c0fec–0x1005c1014: some -> initializeWithTake([0x1d8] <- [0x168]); storeEnumTag(.some) (no-op)
let place: URL? = (placed != nil ? folder.appendingPathComponent(placed!.folder, isDirectory: true) : nil)
                   ?? destination(for: category, in: folder, theme: theme /*[0x120]*/, kind: kind /*[0x1c8]*/)

/// 0x1005c1018–0x1005c106c: getEnumTag(description, FileDescription) ; summary.count ; label getter
let summary: String = {
    if let d = description, !d.summary.isEmpty { return d.summary }   // 0x1005c1038–0x1005c105c
    return category.label                                             // 0x1005c1064–0x1005c106c
}()

/// 0x1005c1070–0x1005c10b4, 0x1005c10b8–0x1005c10f4, 0x1005c16d8–0x1005c16dc
var source: Proposal.Source
if judged != nil, judged!.heard != true,                               // 0x1005c1070, 0x1005c1090 (bit 0 of heard byte)
   !(judged!.title == nil && wantsName(facts)) {                      // 0x1005c109c–0x1005c10b4 ([0x180] = wantsName(facts), slice A 0x1005be7f0)
    source = .appleIntelligence                                        // 0x1005c16d8 (wzr -> [0x118])
} else {
    source = (name == facts.name) ? .unchanged : .basicRules           // 0x1005c10b8–0x1005c10f4 (fast word compare + _stringCompareWithSmolCheck)
}

/// 0x1005c1104–0x1005c1134
let amount: String? = description?.amount          // nil -> (0,0); some -> copy field 3 (+0x18) and retain

/// 0x1005c1138–0x1005c125c: Proposal(...) built in place at P (fields at Proposal field-offset-vector entries 0x10..0x48)
///   destinationFolder = nil 0x1005c114c (default), why temp = [] 0x1005c1170, doubts = [] 0x1005c1188 (default),
///   sharpens = false 0x1005c1190, amount = <amount> 0x1005c1250, rule = nil 0x1005c11a4 (default),
///   moment = nil 0x1005c11c0 (default), original = facts.url 0x1005c11e4 (initializeWithCopy, URL vwt+0x10),
///   newName = name 0x1005c1204, destinationFolder = take(place) 0x1005c1220, category = category([0x278]) 0x1005c122c,
///   summary = summary 0x1005c1238, source = source 0x1005c1248, moment = moment(facts, content) 0x1005c1274 (assign-with-take)
var proposal = Proposal(original: facts.url, newName: name, destinationFolder: place, category: category,
                        summary: summary, source: source,
                        why: reasons(facts, content, judged: judged, taught: taught),   // 0x1005c12cc
                        doubts: [])                                                  // replaced at 0x1005c1fe4
// (the order of stores says `why` is a var: an empty [Reason] array is allocated at 0x1005c1170 and released at 0x1005c12d8
//  after reasons() returns — `var why = [Reason]()`-like default then overwritten; see OPEN 7)

/// 0x1005c12a0–0x1005c12e4: `taught` is passed as (countAnd [0xd8], object [0x1a8] retained only when flag1fc == 0)
/// 0x1005c12e8–0x1005c13b8
if placed != nil {   // [0x168] bit 0 clear
    // interpolation "you keep these in \(placed!.folder)" 0x1005c12f4–0x1005c1390 (outlined copy of Placed? retains word+folder)
    proposal.why.insert(Reason(kind: .learned, text: "you keep these in \(placed!.folder)"), at: 0)   // 0x1005c1394–0x1005c13b0 replaceSubrange 0..<0 CollectionOfOne, kind tag 5
}

/// 0x1005c13bc–0x1005c1508, 0x1005c15f4–0x1005c16c8, 0x1005c1784–0x1005c1850 (Bool `settled` -> x20)
let settledOK: Bool = (flag138 == false) ? true                        // 0x1005c14a8 (x20 = 1)
    : (known == nil /* nil temp [0x178], temps [0xe0] */)              // 0x1005c1448 / 0x1005c1508
        ? (([0x148] != nil /* Judgement? temp */)                       // 0x1005c148c–0x1005c1788: pointer [0x148] tested with Judgement metadata
            || reading.certainty != .weak                              // 0x1005c17a4 ([0x254] & 0xffff <= 0xff)
            || (description?.settled ?? false))                        // 0x1005c17b0–0x1005c184c (FileDescription field 7 = settled)
        : true
    : true;

/// 0x1005c152c–0x1005c156c
var sure = (([0x1b0] & 0x100) == 0 ? flag1bc : false) && settledOK      // w8 = bit8 ? 0 : [0x1bc]; and w25, w8, w20; strb -> P.sure
if flag1fc && (content.locked ?? false) { sure = false }                // 0x1005c1548–0x1005c156c (FileContent field 15 = locked)

/// 0x1005c1570–0x1005c15d8  (first pass: X == nil -> skipped; entered again from 0x1005c261c with X = weakName)
if X != nil {                                                            // cbz x26 ([0x148])
    if flag1fc && name != facts.name { proposal.sure = false; flag27 = true; renamed = true }   // 0x1005c15a0–0x1005c15cc
    else { renamed = false }                                             // 0x1005c15d8
}

/// 0x1005c15e0–0x1005c1d70, 0x1005c18e8–0x1005c1954, 0x1005c1958–0x1005c19d4 (only when X == nil)
if flag1fc {                                                             // cbz w27 -> 0x1005c16cc (renamed = 0, x26 = 0)
    if judged?.category == nil {                                         // 0x1005c15e4 (byte [0x244] != 0x16 -> 0x1005c1d70: renamed = 0, x26 = 0, flag27 = 1)
        // `known == nil` against nil temp [0x158]  (0x1005c15f4–0x1005c16c4) -> when known == nil:
        if name != facts.name {                                          // 0x1005c18e8–0x1005c1924
            if description != nil {                                      // 0x1005c1928–0x1005c1940
                // 0x1005c1a80–0x1005c1a90: desc2 = description (copy to [0x30])
                if !TextClues.dates(in: content.text, now: Date.now, first: false)      // 0x1005c19d8–0x1005c1a4c
                      .contains(where: { Calendar.current.isDate($0, inSameDayAs: descDate!.date!) })   // closure #7, date copied from descDate 0x1005c23e8 / 0x1005c1cfc(=nil path)
                {
                    if ProcessInfo.processInfo.environment["FLORIST_NO_LADDER"] != "1" {  // 0x1005c1a94–0x1005c1d48
                        X = Self.weakName(desc2, category: category, facts: facts, content: content)  // 0x1005c2330–0x1005c2354
                        if X != nil { Self.trace?.note("name not sure: \(X!)") }          // 0x1005c235c–0x1005c2604
                        // -> 0x1005c261c -> 0x1005c1574 (name compare above, with X != nil)
                    }
                }
            }
        }
        // 0x1005c1958–0x1005c19ac (slice A jumps in at 0x1005bf73c): [.invoice, .receipt, .bankStatement, .taxDocument].contains(category)
        //   not contained -> 0x1005c1c44 (PictureTitle.sharpened ladder, see below)
    }
}

/// 0x1005c1d80–0x1005c1e2c (pool block, entered with x26 = X.object or 0)
autoreleasepool {                                                          // __objc_autoreleasePoolPush 0x1005c1d80
    let signals = Confidence.signals(Confidence.Inputs(                    // closure #10 0x1005c5248, called 0x1005c1ddc
        facts: facts, content: content, category: category /*&[x29-0xf1] by ref*/, reading: reading,
        judged: judged, known: <byte [x29-0xf1+8]>, headed: <byte [+9]>, formatKind: <byte [+10]>,
        pickedRules: <byte [+11]>, description: description, newName: name,
        evidenceDoubt: <[0x13c]>, nameDoubt: <[0x174]>))
    Self.trace?.keepSignals(signals)                                       // 0x1005c1e00–0x1005c1e28
}
let modelOn = self.modelOn                                                 // 0x1005c1e2c–0x1005c1e30 (x22 = w0)
if !sure {                                                                 // cbz w25 0x1005c1e34
    /* -> L1 below with x27 = x26 */
} else {
    if flag27 == 0 { /* consume placed; release signals; return */ }      // 0x1005c1e38 -> 0x1005c1f38 -> 0x1005c2068
    else if judged?.category != nil { /* consume placed; return */ }        // 0x1005c1e3c/0x1005c1e48 -> 0x1005c1f38
    else if !noPlacement { /* consume placed; return */ }                  // 0x1005c1e4c -> 0x1005c20c8 -> 0x1005c1f4c -> 0x1005c2068
    else {  // sure, flag27, judged.category == nil, no lesson placement used
        guard Confidence.isOn else { /* return */ }                        // 0x1005c1e58, 0x1005c20f8
        if let chance = Confidence.chance(signals, rulesOnly: !modelOn),   // 0x1005c1e64–0x1005c1e78 (pool push/pop)
           !modelOn,                                                       // w24 == 1 -> 0x1005c2068 (rules-only: return silently)
           let cut = modelOn ? Confidence.cut : (Confidence.rulesModel != nil ? Confidence.rulesCut : nil),  // 0x1005c1ea4–0x1005c1edc, 0x1005c2290–0x1005c22cc
           cut > chance                                                    // fcmp d1, d0 ; b.le 0x1005c2068
        {
            proposal.sure = false                                           // 0x1005c2134–0x1005c2138
            Self.trace?.note("confidence\(modelOn ? "" : " (rules only)"): \(String(format: "%.2f", chance)) below \(cut)")   // 0x1005c2180–0x1005c2318
        }
        /* -> L1 (0x1005c232c -> 0x1005c1f00) */
    }
}

// L1: 0x1005c1f00–0x1005c2064
let judgedCategory = judged?.category           // w20 = ldrb [judged] or 0x16
let lessonDoubt: (category: FileCategory, because: String)? = flag1bc ? nil : lessons.kind(for: facts, content)   // 0x1005c1f68–0x1005c1fb4
let doubts = Self.doubts(facts, content, reading: (category: reading.category /*[0x254]*/, certainty: reading.certainty /*[0x1e4]*/),
                        judged: judgedCategory, lessonDoubt: lessonDoubt)       // 0x1005c1fc8 (Arg[6] = Dead: lessonDoubt.because unused)
proposal.doubts = doubts                                                                 // 0x1005c1fe4 (replaceSubrange-less store into P.doubts)
if renamed && X == nil { proposal.doubts.insert(X!, at: 0) }   // 0x1005c1fe8–0x1005c2020: String ([0xc8], [0x148]); INFEASIBLE (renamed => X != nil) — see OPEN 9
if sure && !renamed {                                                     // 0x1005c2024–0x1005c2064 (w8 = renamed || !sure)
    proposal.doubts.insert("Files like this one are often named or filed wrongly, so it waits for you to check.", at: 0)
}
return proposal                                                            // 0x1005c2068–0x1005c20c4: release X.object (x26), destroy description, destroy known, release taught.obj, epilogue

// ---- other exits/entries of the slice (blocks reachable from slices A/B) ----

/// 0x1005c1b4c–0x1005c1c14 (from slice B 0x1005c04c8): restore description from the saved copy and mark the category
description = savedDescription /* copy [0x48] -> [0x268], destroy old */; description!.category = category /*[0x278]*/   // storeEnumTag(.some) 0x1005c1ba0
if let sum = Self.printedSum(judged?.amount, content.text) {              // 0x1005c1bd8
    description?.amount = sum                                             // 0x1005c24a0–0x1005c24c0 -> then slice A 0x1005bf970
}
/// 0x1005c1c44–0x1005c1cdc, 0x1005c264c–0x1005c26d8 (picture ladder; X == nil, finance categories excluded)
let sharpened = PictureTitle.sharpened(judged!.whatItIs!, summary: judged!.summary, content: content)   // 0x1005c1c44–0x1005c1c94 (whatItIs nil -> 0x1005c2460)
if sharpened != judged!.whatItIs! { Self.trace?.note("picture kind: \(sharpened) (the model said \(judged!.whatItIs!))") }   // [0x0c], 0x1005c264c–0x1005c26d8
let model = PictureTitle.forModel(title: title /*(x24,x27)*/, whatItIs: sharpened, whichOne: judged!.whichOne ?? "", summary: summary /*[0x90],[0xc8]*/, content: content)   // 0x1005c26f0–0x1005c274c
if let model { Self.trace?.note("picture name: \(model) (what: \(sharpened), which: \(judged!.whichOne ?? ""))") }   // 0x1005c2770–0x1005c2898
let clean = content.text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline)   // 0x1005c28bc–0x1005c28e0 (merged split 0x1005b7cec, key path Character.isNewline)
                 .filter { (piece: Substring) in /* closure #4, see 1b */ }                   // 0x1005c28e8
                 .joined(separator: " ")                                                      // 0x1005c2900–0x1005c295c
let words = clean.split(omittingEmptySubsequences: true, whereSeparator: { !$0.isLetter })  // 0x1005c2970–0x1005c2984 (closure #5, via 0x1005b89a8)
if words.contains(where: { $0.count > 1 }) {                                                  // inlined loop 0x1005c2988–0x1005c29bc
    if model != nil, sharpened == judged!.whatItIs! /*[0x0c]*/ {                              // 0x1005c2a04–0x1005c2a14
        if !PictureTitle.agrees(sharpened, summary: summary), !PictureTitle.seen(sharpened, in: content) {   // 0x1005c2a30–0x1005c2a74
            X = "Apple Intelligence called it “\(sharpened)”, but its own description didn't say so."   // 0x1005c2af4–0x1005c2b5c
        }   // agrees or seen -> X = nil 0x1005c2a78
    } else {
        X = PictureTitle.printed(title /*(x24,x27)*/, in: content) != nil   // 0x1005c2a84–0x1005c2ad4
              ? "Its name is only the words written on it; what it is wasn't clear."
              : "Nothing else in it bears out Apple Intelligence's name for it."
    }
} else { X = nil }                                                                          // 0x1005c29c4–0x1005c29d8
if X != nil { Self.trace?.note("picture not sure: \(X!)") }                                 // 0x1005c2b6c–0x1005c2c10
/* -> 0x1005c03e8 (slice B) */

/// 0x1005c23e8–0x1005c2454 (from 0x1005c1cf0 when descDate != nil): date = descDate.date (Date? copy into [0x20]) -> 0x1005c05fc (slice B)
/// 0x1005c1d10–0x1005c1d34, 0x1005c2430 (descDate == nil): [0x20] = nil; destroy -> weakName(desc, ...) 0x1005c2330
/// 0x1005c1d60 (env == "1"): destroy desc2; renamed = 0 -> pool
```

Note on `??` vs ternary: the URL? LHS of `??` is built as a URL? temp that is `.none` when
there is no lesson path, and the `??` is the generic `Optional.??` inlined (tag test, take, and
`storeEnumTagSinglePayload(.some)` which is a no-op) — this is the exact shape of
`optional ?? autoclosure`, not of `if let`.

---------------------------------------------------------------------------

## 1b. Closures

### closure #4 (Substring) -> Bool, body inlined into specialization 0x1005c8b60 (`Arg[0] = Owned To Guaranteed` of `<[Substring]> of Sequence.filter`)
Captures: none (`Argument Types : []`).
```swift
{ (piece: Substring) -> Bool in
    let word = String(piece).trimmingCharacters(in: .whitespaces)    // 0x1005c8cd0 _fromSubstring, 0x1005c8ce4 CharacterSet.whitespaces, 0x1005c8d04 trimmingCharacters
    if word.hasPrefix("©") || word.hasPrefix("@") { return false }   // 0x1005c8d24 (0xc2a9), 0x1005c8d3c ("@"), tbnz -> 0x1005c8c68 (skip)
    let lowered = word.lowercased()                                  // 0x1005c8d5c
    if lowered.hasPrefix("(c)") { return false }                    // 0x1005c8d68 (0x28 63 29)
    return lowered.range(of: "^(photo|photos|shot|image|picture)\\s+by\\b|\\b(photography|studio|pictures)\\b.*\\b(19|20)\\d{2}\\b|\\bnot for sale\\b|\\bwatermark\\b",
                         options: [.regularExpression, .caseInsensitive], locale: nil) == nil   // 0x1005c8d94–0x1005c8e30: options 0x401, range nil (x2=x3=0), locale nil (x4=1), tag 1 = nil -> keep
}
```
Literal at 0x1006cf8b0 (124 bytes, large literal 0xd000_0000_0000_007c). `locale: nil` vs default: same code (OPEN).

### closure #5 (Character) -> Bool, inlined into the split specializations 0x1005b89a8 (String.split) and 0x1005b80c8 (ArraySlice<Character>.split)
No captures. Body: `_$sSJ8isLetterSbvg` at 0x1005b816c, `tbz w26, #0 -> separator path 0x1005b8194`, i.e.
`{ !$0.isLetter }` (separator when `isLetter` is false). The split is `split(omittingEmptySubsequences: true, maxSplits: .max, whereSeparator:)` (x0 = Int.max, w1 = 1 at the call 0x1005c2970).

### merged split specialization 0x1005b7cec — `split(omittingEmptySubsequences:maxSplits:whereSeparator: \.isNewline)` with closure #25 = key-path implicit closure `Character.isNewline` (`[Constant Propagated KeyPath]`): separators = U+000A–U+000E, U+0085, U+2028/2029 (`sub w8, w28, #0xa; cmp #4`, `add w8, w28, -0x2028; cmp #2`, `cmp w28, #0x85` at 0x1005b7db8–0x1005b7dd8). Called at 0x1005c28e0 with (Int.max, 1).

### implicit closure #1 body: closure #1 () -> FileCategory? at 0x1005c4ba0 — called from slice A (0x1005be898) with x0 = 16-bit (category byte | flag<<8), x1 = pointer to a String
Captures: a category byte + a 1-byte flag (packed in x0), and a String pointer (x1).
```swift
{ () -> FileCategory? in
    guard flag == 2, let (kind, probability) = PaperKinds.kind(of: pageKindString),   // 0x1005c4bb0 cmp #0x200, 0x1005c4bc0 PaperKinds.kind(of:), tag 0x16 -> nil
          kind == pageKindCategory, probability >= 0.9 else { return nil }           // cmp w9, w8, uxtb; fccmp d0, d1(0.9 = 0x3feccccccccccd), #8, eq; b.ge
    return kind                                                                   // 0x1005c4c08
}
```
It is the `??` autoclosure body of `... ?? PaperKinds...` in slice A (OPEN: names; the captured flag == 2 is likely `content.paper == .some(true)`-like 1-byte enum; see OPEN 12).

### closure #7 (Date) -> Bool at 0x1005c4f1c (partial apply forwarder 0x1005cebfc; called by `[Date].contains(where:)` 0x1005c1a4c with context = [x29-0xf0] = &date)
Capture: a Date (x1 = context value, copied via `initializeWithCopy` from `descDate.date` at 0x1005c2408/0x1005c1cdc).
```swift
{ Calendar.current.isDate($0, inSameDayAs: date) }   // 0x1005c4f78 Calendar.current, 0x1005c4f88 isDate(_:inSameDayAs:)
```

### implicit closure #30 (PrintedCode) -> String? at 0x1005c4fc0 — key path as function `\.writtenAmount` (copies the PrintedCode, calls `PrintedCode.writtenAmount.getter` 0x1003a6fe8). Used by slice B's `LazyMapSequence<LazyFilterSequence<LazyMapSequence<[PrintedCode], String?>>, String>.first` (0x1005c0048): `codes?.lazy.map(\.writtenAmount)...`.

### closure #10 () -> [String: Double] at 0x1005c5248 (called 0x1005c1ddc; result returned indirectly through the caller's [0x318])
Captures (passed as explicit parameters by the specialized call): facts (x0), content (x1), `category` BY REFERENCE (x2 = &[x29-0xf1] — a `var` on the caller's stack), reading.category (w3), judged (x4 = &Judgement?), known (x5 = &Known?), evidenceDoubt (w6), nameDoubt (w7), indirect result ptr (x8), stack: &flag317 (-> `known` field of Inputs), description ptr (-> `description` field), newName (countAnd, obj), 2 bytes (headed, formatKind) + (pickedRules byte, ...) from `strh w8` of `[0x1b0] & 0x1ff`.
```swift
{ () -> [String: Double] in
    let lessonAgrees: Bool = {   // 0x1005c52a8–0x1005c55a0: `known == Known(.some kind)` — `Known.__derived_struct_equals` on two Known? copies (0x1005c5400 Known? type, 0x1005c5434 Known)
        // nil-vs-nil handling: 0x1005c5474/0x1005c54a0/0x1005c54dc tags, result w19 = !equals (0x1005c55a0 eor w22, #1) / 0 / 1
    }()
    let inputs = Confidence.Inputs(facts: facts, content: content, category: category,   // 0x1005c53c8–0x1005c565c
                                   reading: (reading.category, reading.certainty /* from [x29-0x6c] halfword */),
                                   judged: judged, known: <byte [x29-0xa0]>, headed: <bit 8 of halfword>,
                                   formatKind: <[0x1b0] bit>, pickedRules: <byte>, description: description, newName: newName,
                                   evidenceDoubt: evidenceDoubt, nameDoubt: nameDoubt)
    return Confidence.signals(inputs)       // 0x1005c5668 -> specialization 0x1003b72d8
}
```
(Exact field mapping of the 2-byte halfword and the three byte captures is only partly resolved — OPEN 10.)

---------------------------------------------------------------------------

## 2. Evidence per statement

1. **placed / place** — 0x1005c0ed8 `ldrb w8, [x8, #0x27]` (Tidier+0x27 = `settings.sortIntoFolders`), 0x1005c0ef4 `lessons.place(for:_:category:)` (Exploded 5 words -> [0x188],[0x190],[0x1c0],[0x198],[0x1a0]); 0x1005c0f14 `cbz x9` (word.object == 0 -> nil); 0x1005c0f24/28 `folder.appendingPathComponent(_:isDirectory:)` (x20 = [0x128] folder, w2 = 1, result indirect into [0x168]); 0x1005c0f34–0x1005c0f40 zero store (nil) with w20 = 1; 0x1005c0f64 `str w20, [x19, #0x168]`; 0x1005c0f78 storeEnumTagSinglePayload(x28, w20, 1, URL) at the VWT slot +0x38; 0x1005c0f8c getEnumTag; 0x1005c0f98 `b.ne 0x1005c0fec` (some path: initializeWithTake [0x1d8] <- [0x168], then store `.some` = no-op); 0x1005c0fb4 `destination(for:in:theme:kind:)` (x0 = category, x1 = folder, w2 = theme [0x120], w3 = kind [0x1c8], x20 = self, x8 = [0x1d8]); 0x1005c1220 assign-with-take(src [0x1d8], dest P.destinationFolder).
2. **summary** — 0x1005c1018 getEnumTag(x25 = [0x268], 1, x22 = [0x220]): hmm — x22 here must be FileDescription metadata; see OPEN 1. 0x1005c1038 `ldrsw [x22,#0x20]` field 4 = summary, `and x8, x10, #0xffffffffffff` / `ubfx x9, x0, #0x38, #4` = count; 0x1005c1058 `stp x0, x10, [0x120]` (object, countAnd) + retain; 0x1005c1064 `FileCategory.label.getter(x0 = x26 = category)`; 0x1005c1238 `stp x10, x9, [P+0x20]`.
3. **source** — 0x1005c1070 getEnumTag(description); 0x1005c1090 `ldrsw [x22,#0x30]` (field 8 = heard) `tbnz w8, #0` (== `.some(true)`); 0x1005c109c `ldr x8, [x25, #0x10]` (title.object) `cmp #0` + `ldr w9, [0x180]` (wantsName(facts), set at 0x1005be7f0) `and` -> `b.ne 0x1005c16d8` (`str wzr, [0x118]` = .appleIntelligence); 0x1005c10b8–0x1005c10f4 compare ([0x238],[0x200]) with `facts.name` (`[FileFacts meta+0x14]`), `_stringCompareWithSmolCheck` 0x1005c10ec, result tag 2 (.unchanged) / 1 (.basicRules) `str w8, [0x118]` 0x1005c1100; stored to P.source 0x1005c1248.
4. **amount** — 0x1005c1104 getEnumTag([0x268]); nil -> `stp xzr, xzr, [0x108]`; some -> `ldrsw [x21,#0x18]` field 3 amount, retain 0x1005c1134, `stp x10, x8, [x24]` into P.amount 0x1005c1250.
5. **Proposal construction** — 0x1005c1138 Proposal metadata (x25); 0x1005c1144 `ldrsw [x25,#0x18]` (destinationFolder); 0x1005c114c storeEnumTag(.none, URL); 0x1005c1170 `_allocateUninitializedArray<Reason>(0)` -> [0x180] (old `why`, released 0x1005c12d8); 0x1005c1178 `ldrsw [x25,#0x30]` (doubts) `str [] -> P.doubts` 0x1005c1188; 0x1005c118c `ldrsw [x25,#0x34]` strb 0 (sharpens); 0x1005c1194 `ldpsw x28, x8, [x25,#0x38]` (videoKind, amount); 0x1005c119c `[x25,#0x40]` rule: `stp xzr, xzr` (16-byte String? = nil); 0x1005c11a8 `[x25,#0x44]` moment: storeEnumTag(.none, Moment); 0x1005c11e4 URL vwt+0x10 initializeWithCopy(P <- facts) = `original = facts.url`; 0x1005c11f8 `[x25,#0x14]` newName `stp [0x238],[0x200]`; 0x1005c1220 destinationFolder = take(place); 0x1005c1224 `[x25,#0x1c]` category `strb [0x278]`; 0x1005c1238 summary; 0x1005c1244 `[x25,#0x24]` source; 0x1005c124c `ldp [0x108]` -> `[x24]` (amount); 0x1005c1254 `[0x1c8]` byte -> `[P + x28]` = videoKind (= the kind byte [0x1c8]!); 0x1005c1274 `Tidier.moment(facts, content)` -> `[P + x21]` (moment, assign-with-take 0x1005c1290); 0x1005c12cc `Tidier.reasons(_:judged:taught:)` -> `str x23, [x28, x21]` P.why 0x1005c12e4.
6. **"you keep these in"** — 0x1005c12e8 `tbnz w8(=[0x168]), #0` skip; 0x1005c1314 outlined copy of Placed?; 0x1005c1354 appendLiteral (large literal at 0x1006d9870, 18 bytes "you keep these in "); 0x1005c136c appendInterpolation<String>(([0x198], x22 = [0x1a0]) = folder); 0x1005c13b0 `replaceSubrange<Reason, CollectionOfOne<Reason>>` range (0,0), kind tag 5 (`mov w2, #5`), text (x3, x4); dest = P + [Proposal meta + 0x2c] (why).
7. **settledOK** — 0x1005c13c0 `ldr w8, [0x138]; cbz -> 0x1005c14a8 (x20 = 1)`; 0x1005c13dc storeEnumTag(.none, Known) into [0x178]; 0x1005c1400/0x1005c1418/0x1005c1428 Known? copies ([0x258] -> [0xe0], [0x178] -> [0xe0]+x21); 0x1005c143c/0x1005c1470 getEnumTag (Known vwt+0x30); both nil -> 0x1005c148c -> getEnumTag([0x148] as Judgement?, 0x1005c1788/0x1005c17a4): nil -> `[0x254] & 0xffff <= 0xff` (certainty == 0 = weak) then FileDescription field 7 (settled) at 0x1005c17b0–0x1005c184c, nil -> x20 = 0; `known != nil` -> x20 = 1 (0x1005c14dc/0x1005c1508/0x1005c1520). The `__derived_struct_equals` path 0x1005c16e0–0x1005c1780 compares against the just-nilled temp (dead-ish).
8. **sure** — 0x1005c152c `tst w24, #0x100` ([0x1b0]); 0x1005c1534/38 `csel w8, wzr, w8, ne` (bit8 ? 0 : [0x1bc]); 0x1005c153c `and w25, w8, w20`; 0x1005c1540 `[0x1d8] = sureOffset ([x25+0x28])`; 0x1005c1544 `strb w25, [P + sureOffset]`; 0x1005c1550 FileContent field 15 (locked) `and w8, w27(flag1fc), w8` -> 0x1005c156c `strb wzr` P.sure, w25 = 0.
9. **name compare (first pass / after weakName)** — 0x1005c1570 `cbz x26` ([0x148]); 0x1005c1580–0x1005c159c word compare with facts.name; 0x1005c15ac `_stringCompareWithSmolCheck`; 0x1005c15b8 `and w8, w27(flag1fc), w8(!=)` -> 0x1005c15c8 `strb wzr` P.sure, w27 = 1, w28 = 1; else w28 = 0.
10. **flag1fc / judged.category / known == nil** — 0x1005c15e4 `[0x244] & 0xff == 0x16`; 0x1005c15f4–0x1005c16c4 nil temp [0x158], copies into [0x80] ([0x80] + x21), tags 0x1005c1668/0x1005c1698; equal -> 0x1005c16ac -> 0x1005c18e8 (name compare) -> 0x1005c1a80 (desc2 = copy of description 0x1005c1a90) -> 0x1005c1a94 `NSProcessInfo.processInfo.environment` bridged `Dictionary<String,String>` 0x1005c1ae0, lookup "FLORIST_NO_LADDER" 0x1005c1b0c (large literal 0x1006d9860), `cbz x20 -> weakName` (unset), small-string compare with "1" 0x1005c1b2c–0x1005c1b40 / 0x1005c1d38–0x1005c1d4c.
11. **dates** — 0x1005c19dc Date vwt+0x10 initializeWithCopy([x28+0x10] <- desc2.date); 0x1005c1a04 `Date.now` -> [0x88]; 0x1005c1a18 `TextClues.dates(in: content.text, now:, first: false)` (w3 = 0); 0x1005c1a2c destroy Date? (now); 0x1005c1a38 `swift_initStackObject` partial apply for closure #7 (0x1005cebfc), context [x29-0xf0]; 0x1005c1a4c `[Date].contains(where:)` (witness 0x1005cebfc).
12. **weakName** — 0x1005c2330 `ldr x28, [x19, #0x30]`; 0x1005c2344 `weakName(desc2, category: x1, facts: x21, content: x23)`; result -> x26 (object) / [0xc8] (countAnd) / [0x318],[0x320] (copy); 0x1005c2358 `cbz x1 -> 0x1005c2488` (nil: destroy desc2, renamed = 0 -> pool); note 0x1005c254c–0x1005c25f8: grow(0x11), "name not sure: " (0x1005c2598), appendInterpolation<String>(([0xc8], x26)), empty literal, `Trace.note`; destroy desc2 0x1005c25f8; 0x1005c261c -> 0x1005c1574.
13. **pool block** — 0x1005c1d80 pool push; stack closure args 0x1005c1d90–0x1005c1db8; 0x1005c1ddc closure #10; 0x1005c1de8 release name.object; 0x1005c1df4 pool pop; 0x1005c1df8 `[0x2f8]` = signals (object kept in x21); 0x1005c1e04 task-local get; 0x1005c1e1c `Trace.keepSignals`; 0x1005c1e30 `modelOn` getter.
14. **sure gate** — 0x1005c1e34 `cbz w25`; 0x1005c1e38 `cbz w27`; 0x1005c1e3c `[0x244] == 0x16`; 0x1005c1e4c `[0x168]` bit 0 -> 0x1005c20c8; 0x1005c1e58 `Confidence.isOn`; 0x1005c1e74 `Confidence.chance(signals, rulesOnly: !modelOn)`; 0x1005c1e9c `cmp w24, #1` (rulesOnly -> return); 0x1005c1ea4 `tbnz w22` (modelOn -> cut); 0x1005c1eb8 rulesModel nil -> return; 0x1005c1ec4 rulesCut one-time init; 0x1005c2120 `fcmp d1, d0; b.le` return; 0x1005c2134–0x1005c2138 P.sure = 0.
15. **confidence note** — 0x1005c2184 grow(0x19); "confidence" (0x1005c2198–0x1005c21b4); one interpolation whose content is a csel between the small literals "" and " (rules only)" selected by `modelOn` (0x1005c21b8–0x1005c21ec, `ands w24, w22, #1`); ": " 0x1005c21fc; `String(format: "%.2f", chance)` 0x1005c2208–0x1005c225c (CVarArg array, `_ContiguousArrayStorage<CVarArg>`); appendInterpolation<String> 0x1005c2268; " below " 0x1005c2274–0x1005c228c; appendInterpolation<Double> 0x1005c22f4 (d0 = cut / rulesCut); "" 0x1005c22fc; `Trace.note` 0x1005c2318; -> L1 0x1005c232c.
16. **L1** — 0x1005c1f00 getEnumTag([0x230], Judgement); 0x1005c1f58 `ldrb w20, [x26]` (category) / 0x1005c1f1c 0x16; 0x1005c1f60 `mov x26, x27` (X.object); 0x1005c1f64 `ldp x23, x22, [0xe8]`; 0x1005c1f68 `tbz w8([0x1bc]) -> 0x1005c1f90` (lessons.kind 0x1005c1fa0, x2 = [0xc0]); 0x1005c1fc8 `Tidier.doubts(...)`; 0x1005c1fe4 `str x20, [P + doubtsOff]`; 0x1005c1fe8–0x1005c2020 insert guarded by `x26 == 0 && w28 == 1`; 0x1005c2024 `eor w8, w25, #1; orr w8, w28, w8` -> 0x1005c2064 insert "Files like this one…" (large literal 0x1006d9800, 83 bytes, 0xd000_0000_0000_0053).
17. **return** — 0x1005c2068 release x26; 0x1005c2080 destroy description (FileDescription?); 0x1005c2098 destroy known (Known?); 0x1005c20a0 release taught.object [0x1a8]; 0x1005c20a8–0x1005c20c4 epilogue `ret` (Proposal lives in the caller's x8 buffer).
18. **restore description** — 0x1005c1b4c `[0x317] = 1`; 0x1005c1b6c destroy [0x268]; 0x1005c1b84 copy [0x48] -> [0x268]; 0x1005c1ba0 storeEnumTag(.some, FileDescription); 0x1005c1ba4 `ldrsw [x21,#0x1c]` category `strb [0x278]`; 0x1005c1bbc getEnumTag; 0x1005c1bd8 `printedSum(judged.amount, content.text)`; 0x1005c1c14 nil -> 0x1005c23cc destroy desc2 -> pool.
19. **picture ladder** — 0x1005c1c44 `ldrsw [x22,#0x34]` (whatItIs), nil -> 0x1005c2460; 0x1005c1c94 `PictureTitle.sharpened(whatItIs, summary: ([0x20+0x20] judged.summary), content)`; [0x50]/[0x58] = whatItIs; 0x1005c1cb4 `[0xc] = sharpened == whatItIs`; 0x1005c1ccc string compare; note 0x1005c264c–0x1005c26d8 ("picture kind: " 0x1005c268c, " (the model said " 0x1005c26b4 large 17 bytes at 0x1006d99d0, ")" 0x1005c26c8); 0x1005c26f0 whichOne ([Judgement+0x38]); 0x1005c274c `PictureTitle.forModel(title:whatItIs:whichOne:summary:content:)`; note 0x1005c27a4–0x1005c28a8 ("picture name: " 0x1005c27f4, " (what: " 0x1005c2818, ", which: " 0x1005c2840, ")" 0x1005c2888).
20. **clean/words/X** — 0x1005c28bc content.text; 0x1005c28e0 split(key path isNewline); 0x1005c28e8 filter; 0x1005c295c joined(" "); 0x1005c2984 split(closure #5); 0x1005c2988–0x1005c29c0 `contains { $0.count > 1 }`; 0x1005c2a04 `[0x98]` (model); 0x1005c2a14 `[0xc]`; 0x1005c2a34 `PictureTitle.agrees`; 0x1005c2a70 `PictureTitle.seen(_:in:)`; 0x1005c2af4–0x1005c2b5c X = "Apple Intelligence called it “\(…)”, but its own description didn't say so." (literals 0x1006d9970 [32 B] and 0x1006d99a0 [44 B], both non-ASCII: countAnd flags 0x1000<<48); 0x1005c2a90 `PictureTitle.printed(title, in: content)`, result object released unread (0x1005c2aac) -> `!= nil`; 0x1005c2ad4/0x1005c2ae4 X literals 0x1006d9920 (66 B) / 0x1006d98c0 (62 B); 0x1005c2b6c–0x1005c2b7c X stored ([0xc8],[0x148],[0x318],[0x320]); note 0x1005c2bbc "picture not sure: " (18 B, 0x1006d9900) + interpolation(([0xc8],[0x148])) 0x1005c2bf4.
21. **descDate** — 0x1005c1cf0 getEnumTag([0x78], FileDescription) some -> 0x1005c23e8 copy date -> [0x20] -> 0x1005c2458 `b 0x1005c05fc`; nil -> 0x1005c1d10 `[0x20] = nil` -> 0x1005c2430 destroy -> 0x1005c2330 weakName(desc = x28 = [0x30]?? see OPEN 4).

---------------------------------------------------------------------------

## 3. OPEN items

1. **[0x220] = Judgement metadata vs FileDescription**: at 0x1005c1018 the tag test on `description` ([0x268]) uses x22 = [0x220]; the same slot is used at 0x1005c1c44 for `Judgement` field offsets (+0x34 whatItIs, +0x20 summary) and at 0x1005c1f04/0x1005c17a8 (Judgement meta). The summary/source code only makes sense if [0x220] is *FileDescription* metadata at 0x1005c1018–0x1005c1098 (fields 4 summary, 8 ???). I treated it as FileDescription (summary) and `heard` as Judgement field 8 — these two cannot both be true with one metadata; **slice A/B must confirm which type [0x220] holds on entry**. (At 0x1005c1090 `ldrb [x25 + [x22+0x30]]`: with Judgement layout field 8 = heard; with FileDescription, +0x30 is past the 8 fields.) The decoded `source` logic assumes Judgement fields there.
2. `taught`: at 0x1005c12a0 the retain of [0x1a8] is skipped when `flag1fc` is set (taught treated as nil). Whether the source is `taught: flag1fc ? nil : taught` or whether [0x1fc] IS `taught == nil` is slice A's call.
3. `why`: evidence of a `var` (empty array temp allocated then released) — could be `var why: [Reason] = []; why = reasons(...)` or the Proposal default argument materialization; not decidable here.
4. `weakName` first argument: at 0x1005c2330 it is `[0x30]` (desc2, a copy of `description` made at 0x1005c1a90) on the env-check path, but the block is also entered from 0x1005c1d5c (`tbz w22`) where x28 = the `description` pointer — i.e. `Self.weakName(description, category:…)` with `description` possibly being the copy. Spelling OPEN.
5. The `??` LHS: `placed.map { folder.appendingPathComponent($0.folder, isDirectory: true) }` vs `if placed != nil {…} else {nil}` — both give the URL? temp + tag test; not decidable.
6. `summary` spelling: `if let d = description, !d.summary.isEmpty` vs `description.flatMap { $0.summary.isEmpty ? nil : $0.summary } ?? category.label` — same code.
7. `settledOK` (item 13): the pointer [0x148] tested with *Judgement* metadata at 0x1005c1788 is stack-colored with the `X` String slot; on every path reaching that block from this slice it is 0 (nil) (slice B zeroes it at 0x1005bfef8/0x1005bff94/0x1005c03d8) so that sub-expression is effectively `false` — but what the original variable was (a replayed Judgement?) is OPEN; slice A/B to name it.
8. `sure` spelling: `var sure = a && b; if flag1fc && content.locked == true { sure = false }` (two stores) — the `?? false`/`== true` on the `Bool?` locked is OPEN (`content.locked == true` vs `content.locked ?? false`).
9. **Dead insert at 0x1005c1ff8–0x1005c2020**: inserts the String ([0xc8],[0x148]) at index 0 of `doubts` when `X == nil && renamed`. Since `renamed` becomes 1 only on the path where X != nil (0x1005c1570 fallthrough requires x26 != 0), this is infeasible; it is kept because the optimizer cannot see the correlation. The original statement is probably `if renamed, X == nil { doubts.insert(…, at: 0) }` with some other String — the one at [0xc8]/[0x148] at that point is nil's countAnd. Slice A/B must supply it.
10. Closure #10's byte captures: the exact mapping halfword -> (known, headed), byte -> (formatKind, pickedRules) is partly guessed from the Inputs field stores (0x1005c55f8–0x1005c5660). Also the `lessonAgrees` Bool (0x1005c52a8–0x1005c55a0) compares two `Known?` values that are copies of the caller's `known` and a literal/empty one; the semantic name is OPEN.
11. `confidence` note spelling: the interpolation `\(modelOn ? "" : " (rules only)")` — alternatively the source could be two separate interpolations; the single `appendInterpolation<String>` with two `csel`s says one interpolation with a ternary of two string literals.
12. Closure #1's captured 1-byte flag (== 2) and the String pointer: slice A territory (call at 0x1005be898 passes x0 = [0x254] 16 bits, x1 = x24).
13. `X` after `PictureTitle.printed`/`agrees`: the `title` String in (x24, x27) at the `forModel`/`printed` calls comes from slice A (0x1005bf73c: the string later passed to `Letterhead.withSender`); its name is OPEN.
14. `P.videoKind` is stored from byte [0x1c8] (0x1005c1254) and `P.category` from byte [0x278] (0x1005c122c): [0x278]/[0x1c8] are slice-A/B locals; the stores confirm they are the final `category` / `videoKind`.
15. `X == nil` path 0x1005c2460 (whatItIs == nil) and 0x1005c24a0–0x1005c24c0 jump back into slice A (0x1005bf970): those continuations are outside this slice.
16. The `0x1005c1e38` gate: `sure && flag27 && judged?.category == nil && !noPlacement -> return` — the source shape (guard vs nested if) is OPEN.
