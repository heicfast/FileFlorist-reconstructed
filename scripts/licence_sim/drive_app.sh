#!/bin/bash
# drive_app.sh — walk one File Florist app through its screens with stills,
# video, and accessibility element dumps (screen "understanding"), best-effort
# at every step: nothing here may fail the build.
#
# Session-15 redesign. The green-run 51771444081 evidence showed:
#   • the Focus/TCC permission panel floats ABOVE the app but keystrokes go to
#     the app anyway (Return/Escape did not dismiss it; it only cleared around
#     the first AX interaction) — so we now dismiss dialogs FIRST, explicitly,
#     by clicking "Don't Allow"/"Not Now" on every process that has one;
#   • the key entry via `set value of AXTextField` + Return works (the original
#     unlocked locally — the FF1 founder path never calls the server);
#   • while LOCKED, Return does nothing on the hello page (Begin is disabled),
#     so the order must be: dismiss dialogs → enter key → unlock → THEN walk
#     the four onboarding pages with Return → Start Sorting lands on the main
#     window → exercise the sidebar.
#
# Usage: drive_app.sh <app-bundle-path> <process-name> <stage-prefix> <licence-key> [video-secs]
set -u
APP="${1:?app path}"
PROC="${2:?process name}"
PREFIX="${3:?stage prefix}"
KEY="${4:-}"
VSECS="${5:-30}"
OUT="$(dirname "$PREFIX")"
mkdir -p "$OUT"

log() { echo "[drive $(date +%H:%M:%S)] $*" | tee -a "$OUT/drive.log"; }

# Bring the app frontmost before any keystroke. The AX dumps on run
# 51771444081 said "no window found" for BOTH apps while stills showed
# windows — the process existed but was never frontmost/key, so System
# Events keystrokes went to whatever was (or nothing was). `open -a`
# activates; the AX fallback covers cases where LaunchServices refuses.
activate_app() {
  open -a "$APP" 2>/dev/null || true
  osascript -e "tell application \"System Events\" to set frontmost of process \"$PROC\" to true" 2>/dev/null || true
  sleep 1
}

capture() {  # capture <stage-name>
  screencapture -x "$PREFIX-$1.png" 2>/dev/null || true
  log "captured $1"
  # Black-render detector: if the still is mostly pure black the app window
  # has blanked (blocked main thread / covering layer). Sample the process
  # stack so the CI log shows exactly where the main thread is stuck.
  verdict=$(python3 - "$PREFIX-$1.png" <<'PY' 2>/dev/null || echo UNKNOWN
import sys
from PIL import Image
try:
    im = Image.open(sys.argv[1]).convert('L')
    px = im.load()
    W, H = im.size
    black = sum(1 for y in range(0, H, 8) for x in range(0, W, 8) if px[x, y] < 8)
    n = len(range(0, H, 8)) * len(range(0, W, 8))
    print("BLACK" if black > n * 0.55 else "OK")
except Exception:
    print("UNKNOWN")
PY
)
  if [ "$verdict" = "BLACK" ]; then
    log "WARNING: $1 is a BLACK render — sampling the process stack"
    sample "$PROC" 2 -file "$OUT/$1-sample.txt" 2>/dev/null || true
    log "sample saved: $OUT/$1-sample.txt"
  fi
}

press() {  # press <key-code> [count]
  local code="$1"; local n="${2:-1}"
  for _ in $(seq 1 "$n"); do
    osascript -e "tell application \"System Events\" to key code $code" 2>/dev/null || true
    sleep 0.8
  done
}

type_text() {  # type_text <string>
  osascript -e "tell application \"System Events\" to keystroke \"$1\"" 2>/dev/null || true
}

# Dismiss any system permission panel (Focus sharing, notifications, folders…)
# by clicking its negative button wherever it lives. Best-effort, retried:
# these panels can appear a few seconds after launch.
dismiss_panels() {
  cat > /tmp/dismiss_panels.applescript <<AS
on dismissFor(procName)
  tell application "System Events"
    try
      tell process procName
        repeat with w in (every window)
          try
            repeat with b in {(every button of w), (every button of every UI element of w)}
              repeat with candidate in b
                try
                  set t to (title of candidate) as text
                  if t is "Don’t Allow" or t is "Don't Allow" or t is "Not Now" or t is "Deny" or t is "Cancel" then
                    click candidate
                    return "clicked " & t & " in " & procName
                  end if
                end try
              end repeat
            end repeat
          end try
        end repeat
      end tell
    end try
  end tell
  return ""
end dismissFor

set hits to {}
repeat with p in {"$PROC", "File Florist", "File Florist Rebuilt", "UserNotificationCenter", "CoreNotificationsUI", "Notification Center", "SystemUIServer", "Dock"}
  set h to my dismissFor(p)
  if h is not "" then set end of hits to h
end repeat
return (count of hits) & " dismissed"
AS
  for attempt in 1 2 3 4 5; do
    local r
    r=$(osascript /tmp/dismiss_panels.applescript 2>&1 | tr -d '\r' | head -2 | tr '\n' ' ')
    log "dismiss attempt $attempt: $r"
    case "$r" in
      *"dismissed"*) ;;
    esac
    sleep 2
  done
}

# Dump the AX tree of the app's windows (screen understanding). Errors are
# logged into the dump itself so failures are diagnosable in the artifacts.
dump_tree() {  # dump_tree <stage-name>
  cat > /tmp/dump_tree.applescript <<AS
with timeout of 25 seconds
  tell application "System Events"
    set out to ""
    try
      tell process "$PROC"
        set wc to count of every window
        set out to "process $PROC: " & wc & " window(s)" & linefeed
        repeat with w in (every window)
          try
            set out to out & "-- window: " & ((name of w) as text) & linefeed
          on error errMsg
            set out to out & "-- window (unnamed)" & linefeed
          end try
          try
            repeat with e in (UI elements of w)
              try
                set r to (role of e) as text
                set tt to ""
                try
                  set tt to (title of e) as text
                end try
                set d to ""
                try
                  set d to (description of e) as text
                end try
                set v to ""
                try
                  set v to (value of e) as text
                end try
                set out to out & "  " & r & " | " & tt & " | " & d & " | " & v & linefeed
                try
                  repeat with c in (UI elements of e)
                    try
                      set r2 to (role of c) as text
                      set t2 to ""
                      try
                        set t2 to (title of c) as text
                      end try
                      set v2 to ""
                      try
                        set v2 to (value of c) as text
                      end try
                      set out to out & "    " & r2 & " | " & t2 & " | " & v2 & linefeed
                    end try
                  end repeat
                end try
              end try
            end repeat
          on error errMsg
            set out to out & "  (elements error: " & errMsg & ")" & linefeed
          end try
        end repeat
      end tell
    on error outerErr
      set out to "(dump error for $PROC: " & outerErr & ")"
    end try
  end tell
  return out
end timeout
AS
  { osascript /tmp/dump_tree.applescript 2>&1 || true; } | head -400 > "$PREFIX-$1-elements.txt"
  log "dumped elements $1 ($(wc -l < "$PREFIX-$1-elements.txt" | tr -d ' ') lines)"
}

log "=== driving $APP (process: $PROC) ==="

# video of the whole session (screen recording; same TCC as stills)
screencapture -v "$PREFIX-session.mov" 2>/dev/null & VID=$!
log "video pid $VID"

# 1. launch
open -n "$APP" 2>/dev/null || true
sleep 9
activate_app
capture "01-first-window"
dump_tree "01-first-window"

# 2. clear the permission panels, then look again
dismiss_panels
sleep 1
capture "02-dialogs-cleared"
dump_tree "02-dialogs-cleared"

# 3. the licence page: focus the key field, enter the key, unlock
if [ -n "$KEY" ]; then
  cat > /tmp/fill_key.applescript <<AS
tell application "System Events"
  tell process "$PROC"
    set did to false
    repeat with w in (every window)
      if not did then
        repeat with f in (every UI element of w)
          try
            set r to (role of f) as text
            if r is "AXTextField" or r is "AXSecureTextField" then
              try
                set focused of f to true
              end try
              try
                set value of f to "$KEY"
                set did to true
              end try
            end if
          end try
        end repeat
        if not did then
          repeat with g in (every UI element of w)
            try
              repeat with f in (every UI element of g)
                try
                  set r to (role of f) as text
                  if r is "AXTextField" or r is "AXSecureTextField" then
                    try
                      set focused of f to true
                    end try
                    try
                      set value of f to "$KEY"
                      set did to true
                    end try
                  end if
                end try
              end repeat
            end try
          end repeat
        end if
      end if
    end repeat
  end tell
end tell
AS
  osascript /tmp/fill_key.applescript 2>&1 | head -1 | sed 's/^/fill: /' | tee -a "$OUT/drive.log" >/dev/null
  sleep 1
  capture "03-key-entered"
  dump_tree "03-key-entered"
  press 36 1              # Return = Unlock (the field's onSubmit)
  sleep 5
  capture "04-after-unlock"
  dump_tree "04-after-unlock"
fi

# 4. walk the onboarding pages (Return = Begin/Next/Start Sorting; the key
#    page's Begin is enabled once unlocked) — pages: hello → permissions →
#    folders → how to sort → main window. Re-activate before each page:
#    permission panels and transitions can steal focus mid-walk.
press 36 1; sleep 1.5; capture "05-page-permissions"; dump_tree "05-page-permissions"
press 36 1; sleep 1.5; capture "06-page-folders";     dump_tree "06-page-folders"
press 36 1; sleep 1.5; capture "07-page-sorting";    dump_tree "07-page-sorting"
activate_app
press 36 1; sleep 4;   capture "08-main-window";     dump_tree "08-main-window"

# 5. a taste of real use: move around the sidebar (AX-click rows by title —
#    arrows don't focus the List reliably)
click_sidebar_row() {  # click_sidebar_row <title>
  # Session-22 fix: match title OR description (SwiftUI rows label via
  # description), and descend recursively like click_button — the sidebar
  # rows live deep inside the split view's group nesting.
  cat > /tmp/click_row.applescript <<AS
on matchClick(e, want)
  tell application "System Events"
    try
      set r to (role of e) as text
      if r is "AXButton" or r is "AXRow" or r is "AXStaticText" or r is "AXImage" or r is "AXCheckBox" or r is "AXRadioButton" then
        try
          if ((title of e) as text) is want then
            click e
            return true
          end if
        end try
        try
          if ((description of e) as text) is want then
            click e
            return true
          end if
        end try
      end if
    end try
    try
      repeat with c in (every UI element of e)
        if my matchClick(c, want) then return true
      end repeat
    end try
    return false
  end tell
end matchClick

tell application "System Events"
  tell process "$PROC"
    set frontmost to true
    repeat with w in (every window)
      try
        if my matchClick(w, "$1") then return "clicked $1"
      end try
    end repeat
  end tell
end tell
return "not found: $1"
AS
  local r
  r=$(osascript /tmp/click_row.applescript 2>&1 | tr -d '\r' | head -1)
  log "sidebar click: $r"
}

activate_app
press 125 1; sleep 2; capture "09-browse-down"; dump_tree "09-browse-down"
click_sidebar_row "History"; sleep 2; capture "10-history"; dump_tree "10-history"
click_sidebar_row "File Map"; sleep 2; capture "11-file-map"; dump_tree "11-file-map"
press 126 2; sleep 1

# 5b. THE LESSON: drive the one-minute tour with practice files — every stop
#     captured as a still + AX dump, so the original and rebuilt cards can be
#     compared word-for-word (the task-button titles are the decoded strings
#     from the binary: "Make Practice Files", "Watch them being read", …).
#     The tour is started from the Help menu's "Take the Tour" (the same
#     item the finish card points at), then each stop's button is AX-clicked.
click_button() {  # click_button <title> — click any button by AX title/description
  # Session-22 fix: the original's SwiftUI buttons expose their label as AX
  # description, NOT title (the AX dumps show every button's title as
  # "missing value"), so the old title-only matcher never matched anything —
  # which is why stages 08-19 of run 52017342893 were frozen. Match all three
  # label attributes and descend recursively through nested groups (SwiftUI
  # nests buttons inside AXGroup > AXGroup > …).
  cat > /tmp/click_button.applescript <<AS
on matchClick(e, want)
  tell application "System Events"
    try
      set r to (role of e) as text
      if r is "AXButton" then
        try
          if ((title of e) as text) is want then
            click e
            return true
          end if
        end try
        try
          if ((description of e) as text) is want then
            click e
            return true
          end if
        end try
        try
          if ((value of e) as text) is want then
            click e
            return true
          end if
        end try
      end if
    end try
    -- descend into children (buttons live several groups deep in SwiftUI)
    try
      repeat with c in (every UI element of e)
        if my matchClick(c, want) then return true
      end repeat
    end try
    return false
  end tell
end matchClick

tell application "System Events"
  tell process "$PROC"
    set frontmost to true
    repeat with w in (every window)
      try
        if my matchClick(w, "$1") then return "clicked $1"
      end try
    end repeat
  end tell
end tell
return "not found: $1"
AS
  local r
  r=$(osascript /tmp/click_button.applescript 2>&1 | tr -d '\r' | head -1)
  log "button click: $r"
}

menu_click() {  # menu_click <menu-name> <item-name> — Help › Take the Tour
  osascript -e "tell application \"System Events\" to tell process \"$PROC\" to click menu item \"$2\" of menu \"$1\" of menu bar 1" 2>&1 | head -1
  log "menu $1 › $2"
}

click_button_index() {  # click_button_index <n> — click the n-th AXButton of window 1
  # Session-22: the tour-card buttons expose NO label on macOS 26 (all AX
  # titles/descriptions read "missing value"), so label matching can never
  # fire. The buttons ARE in the tree in view order — the card's buttons come
  # first, before the toolbar's. Click by position instead.
  # Session-25 FIX: `every button of w` returns only the window's DIRECT
  # children — the traffic lights (close/full-screen/minimize) — so
  # "button 3 of 3" minimized the app's only window (the rebuilt stages
  # 14-22 went black = the window was gone on the runner's bare desktop,
  # and the original only survived because its window 1 was its hidden
  # menu-bar panel). Enumerate the whole tree with `entire contents` so the
  # card's real buttons (AXGroup's children) come first in tree order.
  cat > /tmp/click_btn_ix.applescript <<AS
tell application "System Events"
  tell process "$PROC"
    set frontmost to true
    set w to window 1
    set btns to (every button of entire contents of w)
    if (count of btns) >= $1 then
      click (item $1 of btns)
      return "clicked button $1 of " & (count of btns)
    end if
    return "only " & (count of btns) & " buttons"
  end tell
end tell
AS
  local r
  r=$(osascript /tmp/click_btn_ix.applescript 2>&1 | tr -d '\r' | head -1)
  log "button ix $1: $r"
}

activate_app
menu_click "Help" "Take the Tour"; sleep 3
capture "12-tour-start"; dump_tree "12-tour-start"
# Start card: buttons 1..3 = Not Now / Use My Folders / Make Practice Files,
# and the prominent one carries the keyboard shortcut (buttons getter
# 0x10030e76c — the DottedRing+Bloom-decorated button; the green run's stage
# 19→20 proved Return advances the original AND creates the practice folder).
# Session-24 evidence pack around the Return press: who is frontmost, and —
# after the press — whether the practice folder materialized, so a failed
# advance is diagnosable from the artifacts.
log "frontmost before Return: $(osascript -e 'tell application "System Events" to get name of first process whose frontmost is true' 2>/dev/null)"
press 36 1; sleep 6
log "practice folder after Return: $(ls "$HOME/File Florist Practice" 2>&1 | head -12 | tr '\n' ' ')"
capture "13a-post-return"; dump_tree "13a-post-return"
capture "13-tour-pond"; dump_tree "13-tour-pond"
# Mid cards: buttons = End Lesson (1), Back (2), Skip (3) — the task line is
# static text (an instruction, e.g. "Press Sort" refers to the main UI), so
# Skip is what walks the lesson forward.
click_button_index 3; sleep 3
capture "14-tour-card"; dump_tree "14-tour-card"
click_button_index 3; sleep 4
capture "15-tour-sort"; dump_tree "15-tour-sort"
click_button_index 3; sleep 3
capture "16-tour-undo"; dump_tree "16-tour-undo"
click_button_index 3; sleep 3
capture "17-tour-search"; dump_tree "17-tour-search"
click_button_index 3; sleep 3
capture "18-tour-auto-sort"; dump_tree "18-tour-auto-sort"
click_button_index 3; sleep 3
capture "19-tour-insights"; dump_tree "19-tour-insights"
click_button_index 3; sleep 3
capture "20-tour-intelligence"; dump_tree "20-tour-intelligence"
click_button_index 3; sleep 3
capture "21-tour-finder"; dump_tree "21-tour-finder"
click_button_index 3; sleep 3
capture "22-tour-finish"; dump_tree "22-tour-finish"
# Finish card: foot buttons = Remove Practice Folder (1), Keep It and
# Finish (2), Back disabled (3) — no End Lesson link on the finish card.
click_button_index 2; sleep 3
capture "23-tour-ended"; dump_tree "23-tour-ended"

# 6. quit cleanly
osascript -e "tell application \"$PROC\" to quit" 2>/dev/null || pkill -f "File Florist" 2>/dev/null || true
sleep 2

# stop the video (SIGINT finalizes the file)
kill -INT $VID 2>/dev/null || true
sleep 3
kill -9 $VID 2>/dev/null || true
log "=== done: $(ls "$PREFIX"-*.png 2>/dev/null | wc -l | tr -d ' ') stills + video ==="
