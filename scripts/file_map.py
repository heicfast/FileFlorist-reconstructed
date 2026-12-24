#!/usr/bin/env python3
"""Map every type to its ORIGINAL source file, using the __swift5_reflstr
string-pool link order (alphabetical .o order within each target) plus the
known .o file lists recovered from the original build paths.

Outputs analysis/FF_FILE_MAP.json: file -> [types] for Tidy and TidyCore.
"""
import json, re, sys

ORDER = "/home/z/my-project/analysis/FF_TYPE_ORDER.json"

# Original .o files per target (from SwiftPM build paths in the binary, session 1)
TIDY_FILES = ["AppModel", "Blossom", "Browser", "CameraImport", "CleanupView", "CommandBar",
              "Commands", "Dashboard", "Deadlines", "FileMapView", "FocusWatch", "FolderView",
              "HistoryView", "InsightsView", "Intents", "Island", "LivingBranch", "MainView",
              "Mark", "Notifier", "OverviewView", "Paperwork", "Permissions", "PersonalContext",
              "Pond", "PracticeFiles", "ProView", "Profile", "RenameNow", "SearchView",
              "Seasons", "SettingsView", "SmartRename", "Sounds", "SpendingView", "Studio",
              "Theme", "TidyApp", "Tour", "Updates", "Viewer", "Vortex", "Washi", "Welcome",
              "WidgetFeed"]
TIDYCORE_FILES = ["AppleIntelligence", "BasicNamer", "BestShot", "CameraCard", "Classifier",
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


def main():
    order = json.load(open(ORDER))
    # strip module prefixes for matching, keep pool index
    items = []
    for o in order:
        qn = o["type"]
        mod = qn.split(".")[0]
        items.append({"idx": o["nameIndex"], "module": mod, "qn": qn,
                      "kind": o["kind"], "fields": o["fields"]})

    tidy = [i for i in items if i["module"] == "Tidy"]
    core = [i for i in items if i["module"] == "TidyCore"]
    print(f"Tidy types: {len(tidy)}, TidyCore types: {len(core)}")

    # Anchors: type-name (unqualified, may be nested "Outer.Inner") -> file stem.
    # A type belongs to FILE if its TOP-LEVEL name matches a type strongly tied
    # to that file (same name), else we segment by index runs.
    def top_name(qn):
        return qn.split(".", 1)[1] if "." in qn else qn

    def top_level(qn):
        # Tidy.X.Y -> X (outermost type in module)
        return qn.split(".")[1]

    anchors = {}
    for f in TIDY_FILES:
        anchors.setdefault(f, set())
    for f in TIDYCORE_FILES:
        anchors.setdefault(f, set())
    # same-name anchors
    for f in TIDY_FILES + TIDYCORE_FILES:
        anchors[f].add(f)
    # explicit knowledge
    anchors["Codes"].add("FileCategory")
    anchors["Models"].update({"FileFacts", "FileContent", "Proposal", "Reason", "Payment",
                              "FileDescription", "Soundscape"})
    anchors["Rules"].update({"Rule", "RuleSuggestion"})
    anchors["Lessons"].add("Lessons")
    anchors["Licence"].update({"Licence", "Pro"})
    anchors["HistoryDatabase"].add("HistoryEntry")
    anchors["MeaningSearch"].update({"MeaningSearch", "SearchItem", "SearchHit"})
    anchors["ModelJudge"].update({"Judgement", "AnswerBook", "AIPicture", "AIRecording",
                                  "AIVideo", "AIWrittenPicture", "PictureAnswer"})
    anchors["AppleIntelligence"].update({"AIRule", "AIOccasionName", "AIKind", "AIDocument",
                                         "AIVerdict", "AIPictureKind", "AITheme",
                                         "AIPictureDetail", "AIVideoKind", "AIAnswer",
                                         "AISummary", "AIOutline", "Lane", "ModelHealth"})
    anchors["Insights"].update({"Insight", "InsightFile", "InsightKind"})
    anchors["Eyes"].update({"Eyes"})
    anchors["Events"].update({"Occasion", "OccasionKind"})
    anchors["EventCover"].update({"Moment"})
    anchors["FocusWatch"].update({"Turns", "Vigil"})
    anchors["Cleanup"].update({"CleanupItem"})
    anchors["ContentCache"].add("ContentCache")
    anchors["PhotoLooks"].update({"PhotoLook", "SimilarPhotos"})
    anchors["Commands"].update({"FileCommand"})
    anchors["Confidence"].add("Confidence")
    anchors["Paperwork"].update({"PrintedCode", "TaxPack"})
    anchors["FileQuestions"].update({"FileQuestions", "Streamed"})
    anchors["PaperKinds"].update({"PaperKind"})
    anchors["OccasionContext"].update({"OccasionContext"})
    anchors["Scoreboard"].update({"Scoreboard", "Golden"})
    anchors["SearchIndex"].update({"SearchIndex", "IndexStore"})
    anchors["SpokenTitle"].update({"SpokenTitle", "SpokenPiece"})
    anchors["Themes"].update({"Theme"})
    anchors["Tidier"].update({"Tidier"})
    anchors["Organizer"].update({"Organizer"})
    anchors["Translator"].update({"Translator"})
    anchors["Stopwatch"].update({"Stopwatch"})
    anchors["Truth"].add("Truth")
    anchors["Part"].add("Part")
    anchors["Past"].add("Past")

    def anchor_file(type_qn, module_files):
        """Find the file whose anchor set contains the type's top-level name."""
        tl = top_level(type_qn)
        for f in module_files:
            if tl in anchors.get(f, set()):
                return f
        return None

    # For each module: walk types in pool order; when an anchor fires, start a
    # new file segment. Types after an anchor belong to that file until the next
    # anchor. Files with no types get nothing.
    def segment(types, files):
        file_of = {}
        current = None
        for t in types:
            f = anchor_file(t["qn"], files)
            if f is not None:
                current = f
            if current is None:
                # before any anchor: belongs to the first file alphabetically?
                current = files[0] if files else None
            t["file"] = current
        return types

    segment(tidy, TIDY_FILES)
    segment(core, TIDYCORE_FILES)

    out = {"Tidy": {}, "TidyCore": {}}
    for t in tidy:
        out["Tidy"].setdefault(t["file"], []).append(t["qn"])
    for t in core:
        out["TidyCore"].setdefault(t["file"], []).append(t["qn"])

    json.dump(out, open("/home/z/my-project/analysis/FF_FILE_MAP.json", "w"), indent=1)
    for mod in out:
        print(f"\n=== {mod} ===")
        for f in sorted(out[mod], key=lambda x: (x is None, x)):
            print(f"  {f or '(unassigned)'}.swift: {len(out[mod][f])} types")


if __name__ == "__main__":
    main()
