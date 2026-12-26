# SESSION 16 FINAL STATE (2026-12-25 night)

## Done this session
1. **CI fix pushed (1104e88)**: removed Tidy-local HistoryEntry duplicate (original has ONLY
   TidyCore.HistoryEntry — 201 mangled refs, zero Tidy.HistoryEntry); the leftover stub shadowed
   it and fed OverviewView `String` instead of `FileCategory` (run 51826835032's only 2 errors).
   `_ = await searchableItems()` warning fix in MainView.task.
2. **Toolchain rebuilt** at /tmp/tcdl/toolchain-pkg (Swift 6.4.4 Ubuntu 24.04 tarball;
   swiftc = usr/bin/swiftc; libncurses6 extracted to /tmp/lib). typecheck.sh + wmo_check.sh
   updated. TidyCore 0/0; Tidy 4 Linux-only ActorIsolatedCall artifacts (CommandBar — real SDK fine).
3. **New analysis tools (scripts/)**: deep_disas.py (GOT-stub-resolving disassembler + cstring
   annotation; fixed the ldr-bracket split bug), range_disas.py (function-mapped range dump),
   file_evidence.py, swiftui_tree.py.
4. **HistoryView.swift fully reconstructed from binary evidence** (pushed as 84761c1 after rebase
   on the parallel session's 5eb0c48):
   - file hash 7154C0AB owns HistoryView + BatchCard + HistoryRow; InsightDetailView → InsightsView
     (hash 86CF2238), BeforeAfter → FolderView (3174B0A1), UndoReport is TidyCore's.
   - Full body trees, navigationTitle/Subtitle, toolbar Clear History/clear + Animation.default,
     export Menu (ForEach periods + Divider + Export Receipts…/tablecells), BatchCard 3-way undo
     control with checkmark.circle.fill / arrow.uturn.backward.circle.fill .font(.title2),
     relativeDate capitalize idiom (formatted(.relative(.named,.wide)) → prefix(1).uppercased() +
     dropFirst()), HistoryRow HStack + onHover + grafted changed(from:to:undone:) smart-diff.
   - ALL strings verified against de.lproj (keys = the source literals; en.lproj is empty).
   - TaxPack → namespace enum in Paperwork.swift with kinds = [.invoice,.receipt,.bankStatement,
     .taxDocument] (array const 0x100730b20 decoded) + Period.title/isMonth/contains.
   - Thumbnails → class + tile(for:dark:); FileTile view added; AppModel.undo(HistoryEntry) added.
5. **Session record**: SESSIONS.md appended (also copied to download/) and pushed (9f5ed0d).
6. **CI dispatched** on main after each push (macos-26 pool: runs may queue).

## File-structure corrections recorded (do the restructure next)
Original Tidy = 21 files. Ours has 46. Confirmed moves: DottedRing/FileTile/StudioCanvas/
PillButtonStyle/StudioCard/RollingNumber/MixedTitle/CapsLabel/FolderChip/RevealText/GlyphReveal/
Thumbnails/Appearance/Motion → SpendingView.swift; WhySheet/PageSwitch → Island.swift;
Season/SeasonVignette → SearchView.swift; TourStop/TourOverlay/TourMark/TourCard/KoiMark →
TidyApp.swift; ViewerOverlay/PhotoView/PDFPages/QuickLookView/Previewing/Flight* → Updates.swift;
BeforeAfter/StageLabel/HistoryRow-context → FolderView.swift. Studio.swift/Pond.swift/Vortex.swift/
Blossom.swift/Tour.swift/Viewer.swift/Seasons.swift/Mark.swift/Dashboard.swift don't exist upstream.

## Next session checklist
1. Check the CI run on 9f5ed0d/84761c1 (stage screenshots; the History page = stage 10).
2. Do the 21-file restructure (move types per the map above; delete the extra files).
3. FolderView deep-dive (ScrollPosition State, pond family, BeforeAfter GridRow editor).
4. FileMapView deep-dive (stage 11; FolderCard/TilePeek/SortedBar/CheckSheet, '…file map.csv').
5. BatchCard 100/12 csel (0x10017ec54) + the two A21_/frame wrappers — unresolved constants.
6. The remaining ~50 targets from session-15 notes (PermissionsPage strings, KeyPage BuyChoices,
   tourStop, origins grouping, trial-start key, etc.).
