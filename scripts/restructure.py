#!/usr/bin/env python3
"""Restructure the source tree to match the ORIGINAL file layout.

Evidence: analysis/FF_TYPE_ORDER.json (__swift5_reflstr link order = alphabetical
.o order per target) + .o file lists from build paths. Types are re-filed into
their original homes; duplicate declarations are deduplicated (largest wins).

Run: python3 restructure.py          (writes Sources/ in place; git tracks diffs)
"""
import os, re, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swift_decls import parse_decls

SRC = "/home/z/my-project/Sources"

# ---------------- TidyCore type -> file assignments (evidence) ----------------
CORE = {
    # AppleIntelligence.swift
    "AppleIntelligence": "AppleIntelligence", "Status": "AppleIntelligence",
    "Lane": "AppleIntelligence", "ModelHealth": "AppleIntelligence",
    "AIRuleAction": "AppleIntelligence", "AIRule": "AppleIntelligence",
    "AIOccasionName": "AppleIntelligence",
    "AIKind": "Models", "AIDocument": "Models", "AIVerdict": "Models",
    "AIPictureKind": "Models", "AITheme": "Models", "AIPictureDetail": "Models",
    "AIVideoKind": "Models",
    # BestShot.swift
    "SimilarPhotos": "BestShot", "PhotoLook": "BestShot",
    # Classifier.swift
    "Classifier": "Classifier", "Certainty": "Classifier", "Signs": "Classifier",
    # Cleanup.swift
    "CleanupItem": "Cleanup",
    # Codes.swift (printed codes + tax packs)
    "PrintedCode": "Codes", "TaxPack": "Codes",
    # Commands.swift
    "FileCommand": "Commands", "RuleSuggestion": "Commands",
    # Confidence.swift
    "Confidence": "Confidence", "Inputs": "Confidence",
    # ContentCache.swift
    "ContentCache": "ContentCache",
    # EventCover.swift
    "Moment": "EventCover",
    # Events.swift
    "Occasion": "Events", "OccasionKind": "Events", "Turns": "Events", "Vigil": "Events",
    # Eyes.swift
    "Eyes": "Eyes", "Reading": "Eyes", "Shown": "Eyes", "Label": "Eyes",
    # FileInspector.swift
    "FileInspector": "FileInspector",
    # FileQuestions.swift
    "FileQuestions": "FileQuestions", "Streamed": "FileQuestions",
    "AIAnswer": "FileQuestions", "AISummary": "FileQuestions",
    "AIOutline": "FileQuestions", "RecordingOutline": "FileQuestions",
    # FloristLink.swift
    "FloristLink": "FloristLink",
    # FolderWatcher.swift
    "FolderWatcher": "FolderWatcher",
    # Formats.swift
    "Formats": "Formats",
    # HistoryDatabase.swift
    "HistoryDatabase": "HistoryDatabase",
    # IndexStore.swift
    "IndexStore": "IndexStore",
    # Insights.swift
    "Insights": "Insights", "InsightFile": "Insights", "InsightKind": "Insights",
    "Insight": "Insights", "Context": "Insights",
    # Keepsakes.swift
    "Keepsakes": "Keepsakes", "Still": "Keepsakes",
    # KeyDetails.swift
    "KeyDetails": "KeyDetails",
    # KnownDocuments.swift
    "KnownDocuments": "KnownDocuments",
    # Lessons.swift
    "Lessons": "Lessons",
    # Licence.swift
    "Licence": "Licence", "Edition": "Licence", "Pro": "Licence",
    # MeaningSearch.swift
    "MeaningSearch": "MeaningSearch", "SearchItem": "MeaningSearch",
    "SearchHit": "MeaningSearch",
    # ModelJudge.swift
    "ModelJudge": "ModelJudge", "Judgement": "ModelJudge", "AnswerBook": "ModelJudge",
    "AIPicture": "ModelJudge", "AIRecording": "ModelJudge", "AIVideo": "ModelJudge",
    "AIWrittenPicture": "ModelJudge", "PictureAnswer": "ModelJudge",
    # Models.swift
    "FileCategory": "Models", "FileFacts": "Models", "FileContent": "Models",
    "Reason": "Models", "Soundscape": "Models", "FileDescription": "Models",
    "Proposal": "Models", "TidySettings": "Models", "TidyError": "Models",
    # OccasionContext.swift
    "OccasionContext": "OccasionContext", "CalendarEvent": "OccasionContext",
    "Birthday": "OccasionContext",
    # Organizer.swift
    "Organizer": "Organizer", "HistoryEntry": "Organizer", "HistoryStore": "Organizer",
    # PDFSplitter.swift
    "PDFSplitter": "PDFSplitter",
    # PaperFields.swift
    "PaperFields": "PaperFields",
    # PaperKinds.swift
    "PaperKinds": "PaperKinds",
    # PaperPictures.swift
    "PaperPictures": "PaperPictures",
    # PhotoLooks.swift
    "PhotoLooks": "PhotoLooks",
    # ReaderHelper.swift
    "ReaderHelper": "ReaderHelper",
    # ReadingGuard.swift
    "ReadingGuard": "ReadingGuard",
    # Rules.swift
    "Rule": "Rules",
    # Scoreboard.swift
    "Scoreboard": "Scoreboard",
    # ScreenTop.swift
    "ScreenTop": "ScreenTop",
    # SearchIndex.swift
    "SearchIndex": "SearchIndex",
    # SearchQuery.swift
    "SearchQuery": "SearchQuery",
    # SiteNames.swift
    "SiteNames": "SiteNames",
    # SpeechReader.swift
    "SpeechReader": "SpeechReader", "SpeechLanguages": "SpeechReader",
    # SpokenPiece.swift
    "SpokenPiece": "SpokenPiece",
    # Stopwatch.swift
    "Stopwatch": "Stopwatch",
    # Themes.swift
    "Theme": "Themes", "VideoKind": "Themes",
    # Tidier.swift
    "Tidier": "Tidier", "FirstAnswer": "Tidier", "Duplicates": "Tidier",
    # TitleBlock.swift
    "TitleBlock": "TitleBlock",
    # Translator.swift
    "Translator": "Translator",
    # VideoReader.swift
    "VideoReader": "VideoReader", "SoundReader": "VideoReader", "FramePicker": "VideoReader",
    # WorldWords.swift
    "WorldWords": "WorldWords",
    # ZipReader.swift
    "ZipReader": "ZipReader",
}

# ---------------- Tidy (UI) type -> file assignments (evidence) ----------------
TIDY = {
    "AppModel": "AppModel", "SidebarItem": "AppModel", "SortedFile": "AppModel",
    "SplitOffer": "AppModel", "FolderState": "AppModel",
    "AirbornePetal": "Blossom", "PetalShower": "Blossom",
    "Browser": "Browser", "BrowserItem": "Browser", "BrowserView": "Browser",
    "Pickable": "Browser",
    "ImportOffer": "CameraImport", "ImportSheet": "CameraImport",
    "CleanupView": "CleanupView", "CleanupRow": "CleanupView", "SimilarRow": "CleanupView",
    "CommandBar": "CommandBar", "Command": "CommandBar", "CommandCard": "CommandBar",
    "SuggestedRules": "CommandBar",
    "ColumnChart": "Dashboard", "MiniFigure": "Dashboard", "Monogram": "Dashboard",
    "RankBar": "Dashboard", "HoverRow": "Dashboard", "DashColumns": "Dashboard",
    "RowRule": "Dashboard", "CardTitle": "Dashboard", "MiniFigures": "Dashboard",
    "HeroFigure": "Dashboard", "PlaceholderBar": "Dashboard", "PlaceholderCard": "Dashboard",
    "DashHeader": "Dashboard", "RowButtonStyle": "Dashboard",
    "FileMapRow": "FileMapView", "FileMapView": "FileMapView", "FolderPick": "FileMapView",
    "FolderCard": "FolderView", "TilePeek": "FolderView", "SortedBar": "FolderView",
    "CheckSheet": "FolderView", "FolderView": "FolderView", "GroupPanel": "FolderView",
    "KeepsakeButton": "FolderView", "ProposalRow": "FolderView", "TopBar": "FolderView",
    "SortedRow": "FolderView", "SphereStage": "FolderView", "BoardView": "FolderView",
    "CardModel": "FolderView", "Board": "FolderView", "WhyLines": "FolderView",
    "ReviewSheet": "FolderView", "Stillness": "FolderView",
    "BeforeAfter": "HistoryView", "HistoryView": "HistoryView",
    "InsightDetailView": "InsightsView", "InsightsView": "InsightsView",
    "InsightChart": "InsightsView", "BackPill": "InsightsView",
    "FindFilesIntent": "Intents", "SortFolderIntent": "Intents", "SortDownloadsIntent": "Intents",
    "Island": "Island", "IslandItem": "Island", "NotchShape": "Island", "IslandView": "Island",
    "BranchView": "LivingBranch", "FallView": "LivingBranch", "AmbientFall": "LivingBranch",
    "BranchLayers": "LivingBranch", "LayerClock": "LivingBranch", "DriftingPetals": "LivingBranch",
    "MainView": "MainView", "Sidebar": "MainView", "PageArrival": "MainView",
    "Bloom": "MainView", "PlumPetal": "MainView",
    "OverviewView": "OverviewView", "Nudge": "OverviewView",
    "DetailsCard": "Paperwork", "Reminders": "Paperwork",
    "MacPermissions": "Permissions", "PermissionsPage": "Permissions", "NumberedSteps": "Permissions",
    "PersonalContext": "PersonalContext",
    "PondView": "Pond", "PondTile": "Pond", "FileSphere": "Pond",
    "StoreLicence": "ProView", "LicenceServer": "ProView", "ProOffer": "ProView",
    "ProSheet": "ProView", "DemoPill": "ProView", "KeyPage": "ProView",
    "LicenceField": "ProView", "ProPane": "ProView", "LicenceProblem": "ProView",
    "Access": "ProView",
    "Profile": "Profile",
    "RenameNow": "RenameNow", "SpotlightSearch": "RenameNow",
    "ScreenTop": "ScreenTop",
    "SearchView": "SearchView", "SplitSheet": "SearchView", "SearchStyle": "SearchView",
    "FileMenu": "SearchView",
    "Season": "Seasons", "SeasonVignette": "Seasons",
    "SettingsView": "SettingsView",
    "RenameSession": "SmartRename", "SmartRename": "SmartRename", "RenameWindow": "SmartRename",
    "RenameItem": "SmartRename",
    "SoundVoice": "Sounds", "Sounds": "Sounds",
    "Payment": "SpendingView", "SpendingView": "SpendingView",
    "Thumbnails": "Studio", "DottedRing": "Studio", "FileTile": "Studio",
    "StudioCanvas": "Studio", "PillButtonStyle": "Studio", "MixedTitle": "Studio",
    "CapsLabel": "Studio", "StudioCard": "Studio", "RollingNumber": "Studio",
    "Appearance": "Studio", "Motion": "Studio", "FolderChip": "Studio",
    "RevealText": "Studio", "GlyphReveal": "Studio",
    "AppDelegate": "TidyApp", "TidyApp": "TidyApp", "MenuBarLabel": "TidyApp",
    "MenuBarPond": "TidyApp", "DockFace": "TidyApp",
    "TourStop": "Tour", "TourOverlay": "Tour", "TourCard": "Tour", "KoiMark": "Tour",
    "Updates": "Updates", "RehearsalFeed": "Updates", "CheckForUpdatesButton": "Updates",
    "FileView": "Viewer", "PDFPages": "Viewer", "PhotoView": "Viewer",
    "Previewing": "Viewer", "QuickLookView": "Viewer", "ViewerOverlay": "Viewer",
    "FlightDeck": "Vortex", "FlightView": "Vortex", "CardTally": "Vortex",
    "FlightLayer": "Vortex",
    "SakuraBranch": "Washi", "Seigaiha": "Washi", "WashiGrain": "Washi",
    "Hanko": "Washi", "InkReveal": "Washi",
    "WelcomeView": "Welcome",
}

# original file lists (for creating missing files / ordering)
TIDY_FILES = ["AppModel", "Blossom", "Browser", "CameraImport", "CleanupView", "CommandBar",
              "Commands", "Dashboard", "Deadlines", "FileMapView", "FocusWatch", "FolderView",
              "HistoryView", "InsightsView", "Intents", "Island", "LivingBranch", "MainView",
              "Mark", "Notifier", "OverviewView", "Paperwork", "Permissions", "PersonalContext",
              "Pond", "PracticeFiles", "ProView", "Profile", "RenameNow", "ScreenTop",
              "SearchView", "Seasons", "SettingsView", "SmartRename", "Sounds", "SpendingView",
              "Studio", "TidyApp", "Theme", "Tour", "Updates", "Viewer", "Vortex", "Washi",
              "Welcome", "WidgetFeed"]
CORE_FILES = ["AppleIntelligence", "BasicNamer", "BestShot", "CameraCard", "Classifier",
              "Cleanup", "Codes", "CommandReader", "Commands", "Confidence", "ContentCache",
              "ContentReader", "EventCover", "Events", "Eyes", "FileInspector", "FileQuestions",
              "FileSafety", "FinderMarks", "FloristLink", "FolderWatcher", "Formats", "Fuzz",
              "HistoryDatabase", "IndexStore", "Insights", "Keepsakes", "KeyDetails",
              "KnownDocuments", "Lessons", "Letterhead", "Licence", "MeaningSearch",
              "ModelJudge", "Models", "MoveJournal", "NameBuilder", "NameDetails",
              "NamePatterns", "NamePicker", "NameQuality", "OccasionContext", "Organizer",
              "PDFSplitter", "PaperFields", "PaperKinds", "PaperPictures", "Paperwork",
              "Part", "Past", "PhotoLooks", "PictureTitle", "PictureWords", "ReaderHelper",
              "ReadingGuard", "Rules", "Scoreboard", "ScreenTop", "SearchIndex", "SearchQuery",
              "SiteNames", "SpeechReader", "SpokenPiece", "SpokenTitle", "Stopwatch",
              "TextClues", "Themes", "Tidier", "TitleBlock", "Translator", "Truth",
              "Versions", "VideoReader", "WorldWords", "ZipReader"]


def collect(module_dir, table, module_files):
    """Parse every file; return {filename: [decl,...]} plus unassigned decls."""
    decls_by_file = {}
    all_decls = []
    for fn in sorted(os.listdir(module_dir)):
        if not fn.endswith(".swift"):
            continue
        path = os.path.join(module_dir, fn)
        text = open(path).read()
        # split header comment (first line(s) starting with //)
        decls = parse_decls(text)
        header = ""
        for line in text.split("\n"):
            if line.startswith("//"):
                header += line + "\n"
            else:
                break
        decls_by_file[fn[:-6]] = {"header": header, "decls": decls}
        for d in decls:
            d["src"] = fn[:-6]
            all_decls.append(d)
    return decls_by_file, all_decls


def main():
    for module, table, files in [("TidyCore", CORE, CORE_FILES), ("Tidy", TIDY, TIDY_FILES)]:
        d = os.path.join(SRC, module)
        by_file, all_decls = collect(d, table, files)
        # dedupe: same kind+name — keep the LARGEST block
        best = {}
        for dl in all_decls:
            if dl["kind"] in ("import",):
                continue
            key = (dl["kind"], dl["name"])
            if key not in best or len(dl["text"]) > len(best[key]["text"]):
                best[key] = dl
        # assign target files
        out = {f: [] for f in files}
        leftovers = []
        for (kind, name), dl in best.items():
            stem = table.get(name)
            if stem and stem in out:
                out[stem].append(dl)
            else:
                leftovers.append(dl)
        # keep leftover decls in their current file if that file is an original file
        # otherwise file them into the first original file that doesn't exist yet
        # (or their source file if it is original)
        for dl in leftovers:
            if dl["kind"] == "extension":
                # extensions follow extended type
                base = dl["name"].split(".")[0]
                stem = table.get(base)
                if stem and stem in out:
                    out[stem].append(dl)
                    continue
            src = dl.get("src")
            if src in out:
                out[src].append(dl)
            else:
                # find best home: keep in a file named after source (non-original)
                # by appending to the closest original file: use AppModel/Models as fallback
                out[files[0] if module == "Tidy" else "Models"].append(dl)
        # emit
        for fname in files:
            decls = out[fname]
            path = os.path.join(SRC, module, fname + ".swift")
            # imports: union of imports from contributing decls' source files
            imports = set()
            for dl in decls:
                for x in by_file.get(dl["src"], {}).get("decls", []):
                    if x["kind"] == "import":
                        imports.add(x["text"])
            # always import Foundation for TidyCore, SwiftUI for Tidy (cheap)
            if module == "TidyCore":
                imports.add("import Foundation")
            else:
                imports.add("import SwiftUI")
            # order: preserve pool order if available, else alphabetical
            order_idx = {}
            try:
                torder = json.load(open("/home/z/my-project/analysis/FF_TYPE_ORDER.json"))
                for i, o in enumerate(torder):
                    nm = o["type"].split(".")[-1] if "." in o["type"] else o["type"]
                    order_idx.setdefault(nm, i)
            except Exception:
                pass
            decls.sort(key=lambda dl: (order_idx.get(dl["name"], 9999), dl["name"]))
            # stable import order
            imp_lines = sorted(imports, key=lambda s: s.replace("import ", ""))
            body = "\n".join(imp_lines) + "\n\n" + "\n\n".join(dl["text"] for dl in decls)
            body = body.rstrip() + "\n"
            if not decls:
                body = "\n".join(imp_lines) + "\n\n// (no reflected types in the original; logic only)\n"
            open(path, "w").write(body)
        # delete non-original files
        for fn in sorted(os.listdir(d)):
            if fn.endswith(".swift") and fn[:-6] not in files:
                os.remove(os.path.join(d, fn))
        print(f"{module}: {len(files)} files emitted, {len(leftovers)} leftover decls re-homed")


if __name__ == "__main__":
    main()
