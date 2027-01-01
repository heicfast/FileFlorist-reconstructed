#!/bin/bash
# drive_app.sh — walk one File Florist app through its screens with stills,
# video, and accessibility element dumps (screen "understanding"). Best-effort
# at every step: nothing here may fail the build.
#
# Session-30 rewrite (the slow-recording fix). Run 52295857508's drive.log
# showed where the ~190 s per app went and why stages 10-23 were dead:
#   • dismiss_panels ran 5 attempts x ~8.5 s and dismissed NOTHING (42 s/app);
#   • every tour-card click died on "Can't make every button of entire
#     contents ... (-1700)" — `entire contents` cannot be filtered by class
#     on macOS 26 — so stages 14-23 were all the same card;
#   • sidebar rows never matched (SwiftUI labels live in AXStaticText VALUES,
#     the old matcher read title/description only);
#   • fixed sleeps (0.8 s per key, 5-6 s after Return) padded every step.
# The new flow drives the AX API directly through a tiny compiled helper
# (scripts/licence_sim/axtool.swift → /tmp/axtool): full-tree dumps with
# frames in milliseconds, label clicks that match title/description/value,
# and state polling (wait until a text appears) instead of fixed sleeps.
# Every primitive falls back to the proven AppleScript form when the helper
# is unavailable or the runner has not trusted it for Accessibility.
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
AX=/tmp/axtool
AXOK=0

log() { echo "[drive $(date +%H:%M:%S)] $*" | tee -a "$OUT/drive.log"; }
t0=$(date +%s)
elapsed() { echo "$(( $(date +%s) - t0 ))s"; }

# ------------------------------------------------------------------ AX helper
# Build the helper once (the first app's drive); reuse for the second.
# build_axtool.sh prints the WHOLE compiler output on failure (the old
# `tail -2` form hid the real diagnostic behind the deprecation note).
if [ ! -x "$AX" ]; then
  log "building axtool"
  bash "$(dirname "$0")/build_axtool.sh" "$AX" > /tmp/axtool-build.out 2>&1 \
    || { log "axtool build failed:"; sed 's/^/[axtool] /' /tmp/axtool-build.out | tee -a "$OUT/drive.log" | tail -40; }
fi
if [ -x "$AX" ] && [ "$("$AX" trusted 2>/dev/null)" = "1" ]; then AXOK=1; log "axtool trusted (fast AX path)"; else log "axtool unavailable/untrusted — AppleScript fallback"; fi
# A harness fault must not hide behind a green run: when axtool could not be
# built or is untrusted, every AX step below is skipped and the stills show an
# undriven app (run 52878299287: kAXOpenAction missing, 16 compiler errors,
# both apps' demo stage dead). The marker sits beside the stage dumps.
if [ "$AXOK" != 1 ]; then
  { echo "axtool unavailable or untrusted for $PREFIX at $(date -u +%FT%TZ)"; echo "every AX-driven step (clicks by label, element dumps, the demo picker) was skipped"; } > "$OUT/HARNESS-axtool.txt"
  log "HARNESS PROBLEM: axtool unavailable — the AX steps below are skipped (see HARNESS-axtool.txt)"
fi

PID=""
ax() {  # ax <subcommand> args…  (prints "ERR …" on failure, never exits)
  [ "$AXOK" = 1 ] || { echo "ERR no-axtool"; return 1; }
  "$AX" "$@" 2>/dev/null || echo "ERR ax $1 rc=$?"
}
resolve_pid() {
  [ "$AXOK" = 1 ] || return 1
  PID="$("$AX" pid "$APP" 2>/dev/null)" || { PID=""; return 1; }
  [ -n "$PID" ] || return 1
}
texts() {  # every label the app shows right now (one per line)
  if [ "$AXOK" = 1 ] && resolve_pid; then "$AX" texts "$PID" 2>/dev/null; return; fi
  echo ""
}
# wait_for <mode: has|lacks> <extended-regex> [timeout-secs] → 0 when satisfied
wait_for() {
  local mode="$1" re="$2" to="${3:-6}" start=$(date +%s) n=0
  if [ "$AXOK" != 1 ]; then sleep "$(( to < 3 ? to : 3 ))"; return 1; fi   # AppleScript fallback: fixed wait
  while :; do
    local t; t="$(texts)"
    if [ "$mode" = has ]; then grep -Eq -- "$re" <<<"$t" && return 0
    else grep -Eq -- "$re" <<<"$t" || return 0; fi
    [ $(( $(date +%s) - start )) -ge "$to" ] && return 1
    sleep 0.25; n=$((n+1))
  done
}
wait_window() {  # up to 12 s for the app to show any window
  local start=$(date +%s)
  while [ $(( $(date +%s) - start )) -lt 12 ]; do
    if [ "$AXOK" = 1 ] && resolve_pid; then
      [ -n "$("$AX" windows "$PID" 2>/dev/null)" ] && return 0
    else
      osascript -e "tell application \"System Events\" to tell process \"$PROC\" to count windows" 2>/dev/null | grep -q '[1-9]' && return 0
    fi
    sleep 0.5
  done
  return 1
}
activate_app() {
  if [ "$AXOK" = 1 ] && resolve_pid; then "$AX" frontmost "$PID" 2>/dev/null || true; fi
  open -a "$APP" 2>/dev/null || true
  osascript -e "tell application \"System Events\" to set frontmost of process \"$PROC\" to true" 2>/dev/null || true
  sleep 0.4
}
key() {  # key <keycode> — Return(36)/Escape(53)/Down(125)/Up(126), delivered to the app
  activate_app
  if [ "$AXOK" = 1 ] && resolve_pid; then "$AX" press "$PID" "$1" 2>/dev/null || true; else
    osascript -e "tell application \"System Events\" to key code $1" 2>/dev/null || true
  fi
  sleep 0.3
}
click_label() {  # click_label <label> — button/row/text by title, description or value
  local r
  if [ "$AXOK" = 1 ] && resolve_pid; then
    r="$("$AX" click "$PID" "$1" 2>&1 | head -1)"
    case "$r" in clicked*) log "click '$1': $r"; return 0;; esac
  fi
  r=$(osascript - "$PROC" "$1" <<'AS' 2>&1 | tr -d '\r' | head -1
on run argv
  set procName to item 1 of argv
  set want to item 2 of argv
  tell application "System Events"
    tell process procName
      set frontmost to true
      repeat with w in (every window)
        if my matchClick(w, want) then return "clicked " & want
      end repeat
    end tell
  end tell
  return "not found: " & want
end run
on matchClick(e, want)
  tell application "System Events"
    try
      set r to (role of e) as text
      if r is in {"AXButton", "AXRow", "AXStaticText", "AXImage", "AXCheckBox", "AXRadioButton"} then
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
    try
      repeat with c in (every UI element of e)
        if my matchClick(c, want) then return true
      end repeat
    end try
  end tell
  return false
end matchClick
AS
  )
  log "click '$1' (AppleScript): $r"
  case "$r" in clicked*) return 0;; esac
  return 1
}
click_nth_button() {  # click_nth_button <n> — the n-th button in depth-first tree order
  local r
  if [ "$AXOK" = 1 ] && resolve_pid; then
    r="$("$AX" clickn "$PID" "$1" 2>&1 | head -1)"
    case "$r" in clicked*) log "$r"; return 0;; esac
    log "clickn $1: $r"
  fi
  r=$(osascript - "$PROC" "$1" <<'AS' 2>&1 | tr -d '\r' | head -1
on run argv
  set procName to item 1 of argv
  set n to (item 2 of argv) as integer
  tell application "System Events"
    tell process procName
      set frontmost to true
      set btns to my collect(window 1)
      if (count of btns) < n then return "only " & (count of btns) & " buttons"
      click (item n of btns)
      return "clicked button " & n & " of " & (count of btns)
    end tell
  end tell
end run
on collect(e)
  tell application "System Events"
    set acc to {}
    try
      if ((role of e) as text) is "AXButton" then set end of acc to e
    end try
    try
      repeat with c in (every UI element of e)
        set acc to acc & (my collect(c))
      end repeat
    end try
  end tell
  return acc
end collect
AS
  )
  log "$r"
}
dump_tree() {  # dump_tree <stage-name> — full AX tree with frames
  if [ "$AXOK" = 1 ] && resolve_pid; then
    "$AX" dump "$PID" 40 2>/dev/null > "$PREFIX-$1-elements.txt" || echo "(dump error)" > "$PREFIX-$1-elements.txt"
  else
    osascript - "$PROC" <<'AS' 2>/dev/null > "$PREFIX-$1-elements.txt" || true
on run argv
  set out to ""
  tell application "System Events"
    try
      tell process (item 1 of argv)
        set out to out & "process " & (item 1 of argv) & ": " & (count of every window) & " window(s)" & linefeed
        repeat with w in (every window)
          set out to out & my line(w, 1)
        end repeat
      end tell
    end try
  end tell
  return out
end run
on line(e, depth)
  tell application "System Events"
    set out to ""
    try
      set r to (role of e) as text
      set t to ""
      try
        set t to (title of e) as text
      end try
      set v to ""
      try
        set v to (value of e) as text
      end try
      set pad to ""
      repeat depth times
        set pad to pad & "  "
      end repeat
      set out to pad & r & " | " & t & " | " & v & linefeed
      if depth < 30 then
        repeat with c in (every UI element of e)
          set out to out & my line(c, depth + 1)
        end repeat
      end if
    end try
  end tell
  return out
end line
AS
  fi
  log "dumped elements $1 ($(wc -l < "$PREFIX-$1-elements.txt" | tr -d ' ') lines)"
}
# Black-render detector: a mostly-black still means the window blanked.
# One interpreter for the whole run's stills (the old per-capture check
# paid a Python start-up 24 times per app).
check_black() {  # check_black <stage-name> — samples the stack when black
  local verdict
  verdict=$(python3 - "$PREFIX-$1.png" <<'PY' 2>/dev/null || echo UNKNOWN
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert('L').resize((128, 96))
px = im.load()
black = sum(1 for y in range(96) for x in range(128) if px[x, y] < 8)
print("BLACK" if black > 128 * 96 * 0.55 else "OK")
PY
)
  if [ "$verdict" = "BLACK" ]; then
    log "WARNING: $1 is a BLACK render — sampling the process stack"
    sample "$PROC" 2 -file "$OUT/$1-sample.txt" 2>/dev/null || true
  fi
}
tree_of() {  # tree_of <dir> <name> — the folder's tree and file sizes on disk
  local dir="$1" name="$2" tag; tag="$(basename "$PREFIX")"
  {
    echo "# $(date +%H:%M:%S) $dir"
    find "$dir" -print 2>/dev/null | sort
    echo "# sizes (bytes, path)"
    find "$dir" -type f -exec stat -f '%z %N' {} \; 2>/dev/null | sort -k2
  } > "$OUT/$tag-$name.txt"
  log "$name: $(find "$dir" -type f 2>/dev/null | wc -l | tr -d ' ') files, $(find "$dir" -type d 2>/dev/null | wc -l | tr -d ' ') dirs -> $tag-$name.txt"
}
capture() {  # capture <stage-name>
  screencapture -x "$PREFIX-$1.png" 2>/dev/null || true
  log "captured $1 ($(elapsed))"
}
sample_app() {  # sample_app <stage-name> — two seconds of every thread's stacks
  # Run 53091832852: the rebuilt's folder scan sat at "Reading 2 of 19 files"
  # from the demo drop (stage 24) through the sort click (stage 27) while the
  # original had read and auto-sorted all twenty within 13 s. A sample of the
  # process while it waits shows which call the reader is parked in.
  if resolve_pid; then
    sample "$PID" 2 -mayDie -file "$PREFIX-$1-sample.txt" >/dev/null 2>&1 || true
    log "sampled $1 (pid $PID)"
  fi
}

# Dismiss a system permission panel (Focus sharing, notifications, folders…)
# by clicking its negative button. The runner rarely shows one (five
# attempts dismissed nothing in every recent run), so: only when one of the
# notification hosts is actually running, and only once.
dismiss_panels() {
  if ! pgrep -xq UserNotificationCenter && ! pgrep -xq CoreNotificationsUI && ! pgrep -qf "UserNotificationCenter"; then
    log "no notification host running — skipping dialog dismissal"; return
  fi
  local r
  r=$(osascript - "$PROC" <<'AS' 2>&1 | tr -d '\r' | head -1
on run argv
  set hits to {}
  repeat with p in {(item 1 of argv), "UserNotificationCenter", "CoreNotificationsUI", "Notification Center"}
    try
      tell application "System Events"
        tell process p
          repeat with w in (every window)
            repeat with b in (every button of w)
              try
                set t to (title of b) as text
                if t is in {"Don’t Allow", "Don't Allow", "Not Now", "Deny", "Cancel"} then
                  click b
                  set end of hits to (t & " in " & p)
                end if
              end try
            end repeat
          end repeat
        end tell
      end tell
    end try
  end repeat
  return (count of hits) & " dismissed"
end run
AS
  )
  log "dismiss attempt: $r"
}

# Sparkle's "A new version… is available" alert. BOTH apps check the real
# appcast on first launch (stage 01 of run 52371315601 shows it on the
# original and the rebuilt alike); left alone it is modal and the licence
# keystrokes land on its default "Install Update" button (the rebuilt's
# "Update Error" alert in that run). Pick "Skip This Version" — the buttons
# are direct children of the alert window in the app's own process.
dismiss_sparkle() {
  local r
  r=$(osascript - "$PROC" <<'AS' 2>&1 | tr -d '\r' | head -1
on run argv
  set hits to 0
  try
    tell application "System Events"
      tell process (item 1 of argv)
        repeat with w in (every window)
          repeat with b in (every button of w)
            try
              set t to (title of b) as text
              if t is in {"Skip This Version", "Skip This Version", "Remind Me Later"} then
                click b
                set hits to hits + 1
                exit repeat
              end if
            end try
          end repeat
          if hits > 0 then exit repeat
        end repeat
      end tell
    end tell
  end try
  return hits
end run
AS
  )
  log "sparkle alert: skipped $r"
  [ "$r" != "0" ]
}

# A clean slate per app: both apps share com.fileflorist.app, so the second
# launch would otherwise inherit the first app's licence/welcome/folders.
reset_state() {
  local bid; bid="$(defaults read "$APP/Contents/Info.plist" CFBundleIdentifier 2>/dev/null || echo com.fileflorist.app)"
  defaults delete "$bid" >/dev/null 2>&1 && log "defaults cleared ($bid)" || log "defaults already clean ($bid)"
  rm -rf "$HOME/File Florist Practice" 2>/dev/null && log "practice folder cleared"
  # Both apps also share ~/Library/Application Support/Tidy (History.tidy, the
  # moves journal, lessons, caches): AppModel.init restores history from it and
  # counts a non-empty history as welcomed, so the second app must start with
  # the same empty folder the first one had.
  rm -rf "$HOME/Library/Application Support/Tidy" 2>/dev/null && log "support folder cleared"
  # Notification permission lives in usernoted's own database, keyed by bundle
  # id (not in defaults): the first app's run asks UNUserNotificationCenter on
  # the sorting page (automatic on → settingsChanged step 5) and the runner
  # records a denial, which the second app then shows as "Not allowed…" on its
  # permissions page (run 53086634058: original "Allow…", rebuilt refused).
  # Clear the record so both apps start unasked.
  # Run 53091832852: the delete ran before each launch and the rebuilt still
  # read .denied, so the record is kept elsewhere or under another key; the
  # schema and the matching rows go to the log before and after the delete.
  local ndb="$HOME/Library/Group Containers/group.com.apple.usernoted/db2/db"
  if sudo test -f "$ndb"; then
    log "usernoted tables: $(sudo sqlite3 "$ndb" '.tables' 2>/dev/null | tr -s ' \n' ' ' | cut -c1-300)"
    log "usernoted app schema: $(sudo sqlite3 "$ndb" '.schema app' 2>/dev/null | tr '\n' ' ' | cut -c1-400)"
    for t in $(sudo sqlite3 "$ndb" '.tables' 2>/dev/null); do
      sudo sqlite3 "$ndb" "SELECT '$t', * FROM $t;" 2>/dev/null | grep -i "florist" | cut -c1-200 | while IFS= read -r row; do log "usernoted row: $row"; done
    done
    sudo sqlite3 "$ndb" "DELETE FROM app WHERE identifier LIKE '%fileflorist%';" 2>/dev/null \
      && { sudo killall usernoted 2>/dev/null || true; log "notification record cleared ($bid)"; } \
      || log "notification record left as is ($bid)"
    log "usernoted rows after: $(sudo sqlite3 "$ndb" "SELECT count(*) FROM app WHERE identifier LIKE '%fileflorist%';" 2>/dev/null)"
  else
    log "notification database not found at $ndb"
  fi
}

log "=== driving $APP (process: $PROC) ==="
reset_state

# video of the whole session (screen recording; same TCC as stills)
screencapture -v "$PREFIX-session.mov" 2>/dev/null & VID=$!
log "video pid $VID"

# 1. launch — wait for the first window instead of sleeping 9 s
# The rebuilt alone writes its decisions to a sort log (TidyCore/SortLog.swift,
# our diagnostic): launchd hands the variable to apps opened through LaunchServices.
case "$PREFIX" in
  *rebuilt*)
    SORTLOG="$PWD/${PREFIX}-sort.log"   # PREFIX is screenshots/stages/rebuilt; the app's own cwd is /, so the path must be absolute
    launchctl setenv FLORIST_SORTLOG "$SORTLOG" 2>/dev/null && log "sort log: $SORTLOG" || { unset SORTLOG; log "launchctl setenv unavailable: no sort log"; }
    ;;
esac
if [ -n "${SORTLOG:-}" ]; then
  # --env (macOS 11+) hands the variable straight to the app; launchctl's copy
  # did not reach it (run 52870043497: "nothing was written").
  open -n --env "FLORIST_SORTLOG=$SORTLOG" "$APP" 2>/dev/null || open -n "$APP" 2>/dev/null || true
else
  open -n "$APP" 2>/dev/null || true
fi
wait_window && log "window up after $(elapsed)" || log "no window after 12s (continuing)"
sleep 1.5
activate_app
capture "01-first-window"; dump_tree "01-first-window"

# 1b. Sparkle's update alert (deterministic: the licence keystrokes must not
# reach its "Install Update" default button)
for _ in 1 2 3 4; do dismiss_sparkle && break; sleep 1.5; done

# 2. permission panels (only if a host process is showing one)
dismiss_panels
capture "02-dialogs-cleared"; dump_tree "02-dialogs-cleared"

# 3. the licence page: fill the key field, Return, wait for the unlock
# Once more right before the key (the alert can arrive late on a slow
# network); the workflow now also disables the automatic check in both sim
# copies so the live feed is never consulted and 1.1.0 is never downloaded.
dismiss_sparkle || true
if [ -n "$KEY" ]; then
  if [ "$AXOK" = 1 ] && resolve_pid; then
    log "key: $(ax settext "$PID" "$KEY" 2>&1 | head -1)"
  else
    # AppleScript fallback: walk the WHOLE tree (the SwiftUI text field sits
    # two or more groups below the window — run 52371315601's one-level search
    # never reached it, the key was never typed and the original stayed on the
    # Welcome page for every later stage), set the value, and if that is
    # refused type the key with the field focused.
    fill=$(osascript - "$PROC" "$KEY" <<'AS' 2>&1 | tr -d '\r' | head -1
on run argv
  set procName to item 1 of argv
  set theKey to item 2 of argv
  tell application "System Events"
    tell process procName
      set frontmost to true
      repeat with w in (every window)
        set f to my findField(w)
        if f is not missing value then
          try
            set focused of f to true
          end try
          try
            set value of f to theKey
            return "set " & ((value of f) as text)
          end try
          delay 0.2
          keystroke theKey
          return "typed " & ((value of f) as text)
        end if
      end repeat
    end tell
  end tell
  return "no text field"
end run
on findField(e)
  tell application "System Events"
    try
      if ((role of e) as text) is in {"AXTextField", "AXSecureTextField", "AXComboBox", "AXSearchField"} then return e
    end try
    try
      repeat with c in (every UI element of e)
        set r to my findField(c)
        if r is not missing value then return r
      end repeat
    end try
  end tell
  return missing value
end findField
AS
)
    log "key entry (AppleScript): $fill"
  fi
  sleep 0.6
  capture "03-key-entered"; dump_tree "03-key-entered"
  key 36
  wait_for lacks 'YOUR LICENCE KEY' 6 && log "unlocked after $(elapsed)" || log "licence row still showing (unlock not confirmed)"
  sleep 0.8
  capture "04-after-unlock"; dump_tree "04-after-unlock"
fi

# 4. the onboarding pages: Return on each; advance when the page marker shows
key 36; wait_for has '1 OF 3' 5 || true; sleep 0.6; capture "05-page-permissions"; dump_tree "05-page-permissions"
key 36; wait_for has '2 OF 3' 5 || true; sleep 0.6; capture "06-page-folders";     dump_tree "06-page-folders"
key 36; wait_for has '3 OF 3' 5 || true; sleep 0.6; capture "07-page-sorting";    dump_tree "07-page-sorting"
activate_app
key 36; wait_for lacks '3 OF 3' 6 || true; sleep 1.2
capture "08-main-window"; dump_tree "08-main-window"
check_black "08-main-window"

# 5. the sidebar pages (rows are found by their label text)
key 125; sleep 1; capture "09-browse-down"; dump_tree "09-browse-down"
click_label "History"  && { sleep 1.2; } || log "sidebar History not clicked"
capture "10-history"; dump_tree "10-history"
# The other sidebar pages, each one still + element dump (session 40,
# continued 25): the Browse page, the Activity pages.
click_label "All Files" && { sleep 1.2; } || log "sidebar All Files not clicked"
capture "10b-all-files"; dump_tree "10b-all-files"
click_label "Today" && { sleep 1.2; } || log "sidebar Today not clicked"
capture "10c-today"; dump_tree "10c-today"
click_label "Clean Up" && { sleep 1.2; } || log "sidebar Clean Up not clicked"
capture "10d-clean-up"; dump_tree "10d-clean-up"
click_label "File Map" && { sleep 1.2; } || log "sidebar File Map not clicked"
capture "11-file-map"; dump_tree "11-file-map"

# 5b. THE LESSON: Help › Take the Tour, then walk every stop. Each stop
#     advances on its own when its task is done, or on Skip — the card's
#     "LESSON · n OF 10" counter tells us when it moved.
menu_click() {  # menu_click <menu-name> <item-name>
  osascript -e "tell application \"System Events\" to tell process \"$PROC\" to click menu item \"$2\" of menu \"$1\" of menu bar 1" 2>&1 | head -1
  log "menu $1 › $2"
}
tour_counter() { texts | grep -oE 'LESSON · [0-9]+ OF [0-9]+' | head -1; }
activate_app
menu_click "Help" "Take the Tour"
wait_for has 'LESSON · ' 5 || true
sleep 0.8
capture "12-tour-start"; dump_tree "12-tour-start"
log "practice folder before Return: $(ls "$HOME/File Florist Practice" 2>&1 | head -3 | tr '\n' ' ')"
key 36                                  # the start card's default button: Make Practice Files
wait_for has '2 OF 10' 10 || true
log "practice folder after Return: $(ls "$HOME/File Florist Practice" 2>&1 | tr '\n' ' ')"
capture "13a-post-return"; dump_tree "13a-post-return"
# 2b. The landing, frame by frame: ten stills ~0.35 s apart record the tiles
# flying in and (with auto-sort on) leaving again — the "bloom" and the
# sorting animation both apps must share. Both drives take them at the same
# moments after the Return, so compare_stages.py can diff them pair by pair.
# The landing itself comes after the lesson's wait (the original's pond is still
# empty at +9 s, run 52855225543), so the frames cover twelve seconds.
for i in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24; do capture "13b-landing-$i"; sleep 0.5; done
tree_of "$HOME/File Florist Practice" "practice-tree"
capture "13-tour-pond"; dump_tree "13-tour-pond"
sample_app "13-tour-pond"
prev="$(tour_counter)"; log "tour at: ${prev:-?}"
# Mid cards: End Lesson (1), Back (2), Skip (3). Prefer the label; the
# index is the fallback for cards whose buttons expose no label.
n=14
for want in 3 4 5 6 7 8 9 10; do
  click_label "Skip" || click_nth_button 3
  start=$(date +%s)
  while :; do
    cur="$(tour_counter)"
    [ -n "$cur" ] && [ "$cur" != "$prev" ] && break
    [ $(( $(date +%s) - start )) -ge 5 ] && break
    sleep 0.25
  done
  sleep 0.8
  cur="$(tour_counter)"; log "tour at: ${cur:-?} (wanted $want)"
  name=$(printf "%02d" $n)
  capture "$name-tour-stop$want"; dump_tree "$name-tour-stop$want"
  prev="$cur"; n=$((n+1))
done
# Finish card: Remove Practice Folder (1) / Keep It and Finish (2)
click_label "Keep It and Finish" || click_nth_button 2
sleep 1.5
capture "23-tour-ended"; dump_tree "23-tour-ended"
tree_of "$HOME/File Florist Practice" "practice-tree-after-tour"   # the settled tree: the first one is taken mid-sort
check_black "23-tour-ended"

# 5c. REAL FILES: samples fetched from the web (a PDF with text, a second
#     PDF, two JPEGs — one with EXIF — a PNG, an MP4, a text file, a HEIC, a
#     WAV, a portrait JPEG and an AVI — plus a duplicate copy and locally
#     made ZIP/CSV/DOCX/XLSX/HTML/JSON/Markdown files) go into
#     "~/Documents/File Florist Demo" under messy names and are opened the way
#     a user would: Add Folder… → the folder's row → Sort This Folder. The app
#     reads them (still "N waiting to bloom" with
#     the cards on the right), a burst of stills records the reading, the
#     tree on disk and the AX dump record what each app made of them, and a
#     Sort click (when a button says so) records the sorting animation.
# The picker opens on the runner's empty Documents (NSOpenPanel's default once
# the defaults are cleared — run 52826617740 showed it there for both apps,
# while a sidebar click on "runner" did not navigate and the Go to Folder
# sheet took the typed path but ignored the posted Return), so the demo
# folder lives INSIDE Documents: the panel's first column lists it by name.
demo_assets="/tmp/ff-demo-assets"; demo_folder="$HOME/Documents/File Florist Demo"
UA="FileFloristParityHarness/1.0 (https://github.com/heicfast/FileFlorist-reconstructed; CI sample fetch)"
make_demo_folder() {  # the files wait in a staging folder beside the demo folder
  # The 20 files are dropped in only after the folder has been added (below):
  # a folder's existing files are not arrivals, so both apps showed "Nothing
  # waiting" for a full demo folder (runs 52896950177, 52904490380); files
  # that land in a watched folder afterwards fly into the pond and are sorted.
  local demo_stage="$demo_folder.staging"
  rm -rf "$demo_stage"; mkdir -p "$demo_stage"
  mkdir -p "$demo_assets"
  fetch() { [ -s "$demo_assets/$2" ] || curl -fsSL -A "$UA" --max-time 60 -o "$demo_assets/$2" "$1" || log "fetch failed: $1"; }
  fetch "https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf" dummy.pdf
  fetch "https://www.learningcontainer.com/wp-content/uploads/2019/09/sample-pdf-file.pdf" sample.pdf
  fetch "https://www.w3.org/MarkUp/Test/xhtml-print/20050519/tests/jpeg420exif.jpg" exif.jpg
  fetch "https://httpbin.org/image/jpeg" small.jpg
  fetch "https://httpbin.org/image/png" small.png
  fetch "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/360/Big_Buck_Bunny_360_10s_1MB.mp4" bunny.mp4
  fetch "https://www.w3.org/TR/2003/REC-PNG-20031110/iso_8859-1.txt" latin1.txt
  # 5c-2 (session 40, continued 16): four more web samples so the audio,
  #       HEIC, face-photo and AVI paths get real bytes too, plus files
  #       generated locally (a Word document, a spreadsheet, a real ZIP, a
  #       web page, a JSON config, Markdown) — every one under a messy name.
  fetch "https://raw.githubusercontent.com/tigranbs/test-heic-images/master/image4.heic" photo.heic
  fetch "https://raw.githubusercontent.com/rafaelreis-hotmart/Audio-Sample-files/master/sample.wav" voice.wav
  fetch "https://raw.githubusercontent.com/opencv/opencv/master/samples/data/lena.jpg" faces.jpg
  fetch "https://raw.githubusercontent.com/opencv/opencv/4.x/samples/data/Megamind.avi" clip.avi
  rm -rf "$demo_stage"; mkdir -p "$demo_stage"
  rm -rf "$demo_folder"; mkdir -p "$demo_folder"      # empty when the picker adds it
  [ -s "$demo_assets/dummy.pdf" ]  && cp "$demo_assets/dummy.pdf"  "$demo_stage/scan_final_FINAL.pdf"
  [ -s "$demo_assets/sample.pdf" ] && cp "$demo_assets/sample.pdf" "$demo_stage/document.pdf"
  [ -s "$demo_assets/sample.pdf" ] && cp "$demo_assets/sample.pdf" "$demo_stage/document (2).pdf"
  [ -s "$demo_assets/exif.jpg" ]   && cp "$demo_assets/exif.jpg"   "$demo_stage/IMG_0001.jpg"
  [ -s "$demo_assets/small.jpg" ]  && cp "$demo_assets/small.jpg"  "$demo_stage/download (3).jpg"
  [ -s "$demo_assets/small.png" ]  && cp "$demo_assets/small.png"  "$demo_stage/Screenshot 2026-12-30 at 9.00.00 AM.png"
  [ -s "$demo_assets/bunny.mp4" ]  && cp "$demo_assets/bunny.mp4"  "$demo_stage/VID_20261230.mp4"
  [ -s "$demo_assets/latin1.txt" ] && cp "$demo_assets/latin1.txt" "$demo_stage/untitled.txt"
  [ -s "$demo_assets/photo.heic" ] && cp "$demo_assets/photo.heic" "$demo_stage/IMG_2207.heic"
  [ -s "$demo_assets/voice.wav" ] && cp "$demo_assets/voice.wav" "$demo_stage/Voice Memo (12).wav"
  [ -s "$demo_assets/faces.jpg" ] && cp "$demo_assets/faces.jpg" "$demo_stage/DSC04321.jpg"
  [ -s "$demo_assets/clip.avi" ]  && cp "$demo_assets/clip.avi"  "$demo_stage/clip_0001.avi"
  python3 - "$demo_stage" <<'PY' || log "demo generator failed"
import sys, zipfile, os
d = sys.argv[1]
with zipfile.ZipFile(os.path.join(d, "a8f3e2b1c4d5e6f7a9b0.zip"), "w") as z:
    z.writestr("readme.txt", "sample archive for the File Florist parity harness\n")
open(os.path.join(d, "export.csv"), "w").write("date,amount,vendor\n2026-11-02,1200.00,Acme\n")
# A Word document (minimal OOXML), a spreadsheet (minimal SpreadsheetML), a
# real ZIP with two members, a web page, a JSON config and a Markdown note.
XML = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
doc_xml = XML + ('<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>'
  '<w:p><w:pPr><w:pStyle w:val="Title"/></w:pPr><w:r><w:t>Quarterly report</w:t></w:r></w:p>'
  '<w:p><w:r><w:t>Prepared for the board on 12 March 2026. Revenue grew 14% while costs held flat.</w:t></w:r></w:p>'
  '<w:sectPr></w:sectPr></w:body></w:document>')
def types(main, part):
    return XML + ('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/%s" ContentType="%s"/></Types>') % (part, main)
def rels(target):
    return XML + ('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="%s"/>'
      '</Relationships>') % target
with zipfile.ZipFile(os.path.join(d, "Report final.docx"), "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", types("application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml", "word/document.xml"))
    z.writestr("_rels/.rels", rels("word/document.xml"))
    z.writestr("word/document.xml", doc_xml)
sheet_xml = XML + ('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>'
  '<row r="1"><c r="A1" t="inlineStr"><is><t>Item</t></is></c><c r="B1" t="inlineStr"><is><t>Amount</t></is></c></row>'
  '<row r="2"><c r="A2" t="inlineStr"><is><t>Rent</t></is></c><c r="B2"><v>2200</v></c></row>'
  '<row r="3"><c r="A3" t="inlineStr"><is><t>Groceries</t></is></c><c r="B3"><v>487.5</v></c></row>'
  '</sheetData></worksheet>')
wb_xml = XML + ('<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
  'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>'
  '<sheet name="Budget" sheetId="1" r:id="rId1"/></sheets></workbook>')
wb_rels = XML + ('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
  '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
  '</Relationships>')
sml_types = XML + ('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
  '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
  '<Default Extension="xml" ContentType="application/xml"/>'
  '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
  '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>')
with zipfile.ZipFile(os.path.join(d, "budget.xlsx"), "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", sml_types)
    z.writestr("_rels/.rels", rels("xl/workbook.xml"))
    z.writestr("xl/workbook.xml", wb_xml)
    z.writestr("xl/_rels/workbook.xml.rels", wb_rels)
    z.writestr("xl/worksheets/sheet1.xml", sheet_xml)
with zipfile.ZipFile(os.path.join(d, "Backup old.zip"), "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("photos/notes.txt", "holiday notes\n")
    z.writestr("photos/list.csv", "a,b\n1,2\n")
open(os.path.join(d, "page.html"), "w").write('<!doctype html><html><head><title>Saved page</title></head>'
    '<body><h1>Recipe: sourdough</h1><p>500 g flour, 350 g water, 100 g starter.</p></body></html>\n')
open(os.path.join(d, "config.json"), "w").write('{"theme": "dark", "autosave": true, "recent": ["a.txt", "b.txt"]}\n')
open(os.path.join(d, "notes.md"), "w").write('# Ideas\n\n- sort the downloads folder\n- back up photos\n')
# Title probes (session 42): the same bytes go to the original and the rebuilt, so
# the after-sort tree shows how each names a heading, a first-line title, a
# diary page, a list, a letter-style file and a long first sentence.
open(os.path.join(d, "probe-heading.md"), "w").write('# Project Plan\n\nThis document describes the plan for the migration.\nMore body text follows.\n')
open(os.path.join(d, "probe-title.txt"), "w").write('Migration Plan\n\nThis document describes the plan for the migration.\nMore body text follows.\n')
open(os.path.join(d, "probe-diary.txt"), "w").write('Dear diary,\n\nToday I sorted the downloads folder and it felt good.\n')
open(os.path.join(d, "probe-list.txt"), "w").write('Shopping list\n- milk\n- eggs\n- bread\n- butter\n')
open(os.path.join(d, "probe-letter.txt"), "w").write('Acme GmbH\nInvoice 2026-041\n\nBilled to: Jane Doe\nAmount due: 42.00 EUR\n')
open(os.path.join(d, "probe-sentence.txt"), "w").write('This is a long sentence that goes on and on about nothing in particular at all.\nShort line.\n')
# Title probes (session 43), named "untitled" so both apps rename them: which
# title-like line a note is named by when its first line is a markdown heading,
# a plain heading, or lowercase; a subject line; a long first line.
open(os.path.join(d, "untitled a.md"), "w").write('Ideas\n\nsort the downloads folder\nback up photos\n')
open(os.path.join(d, "untitled b.md"), "w").write('# Ideas\n\nsort the downloads folder\nback up photos\n')
open(os.path.join(d, "untitled c.md"), "w").write('My Great Plan\n\n- sort the downloads folder\n- back up photos\n')
open(os.path.join(d, "untitled d.md"), "w").write('# My Great Plan\n\nsort the downloads folder\nback up photos\n')
open(os.path.join(d, "untitled e.txt"), "w").write('The following are the graphical (non-control) characters defined by\n\nHex Description Hex Description\n')
open(os.path.join(d, "untitled f.md"), "w").write('sort the downloads folder\nback up photos\n\n# Ideas\n')
open(os.path.join(d, "untitled g.md"), "w").write('Subject: Broken thermostat in room 12\n\nThe heater has not worked since Monday.\n')
PY
  log "generated: $(ls "$demo_stage" 2>/dev/null | grep -E "\.(zip|csv|docx|xlsx|html|json|md)$" | tr "\n" " ")"
  log "demo folder: $(ls "$demo_stage" 2>/dev/null | wc -l | tr -d ' ') files"
}
open_panel_up() {  # the app's open panel (the window titled "Open") is showing
  [ "$AXOK" = 1 ] && resolve_pid && "$AX" windows "$PID" 2>/dev/null | grep -q '|Open|'
}
make_demo_folder
activate_app
# Open the picker the way a user does: the sidebar's "Add Folder…" button
# (AppModel.addFolder 0x10005d90c → NSOpenPanel.runModal). Runs 52837398966
# never got a panel because nothing pressed the button — the three "not
# listed" lines and the 25-demo-panel dump (the main window, no "Open") are
# the evidence.
if click_label "Add Folder…"; then
  n=0; until open_panel_up || [ $n -ge 20 ]; do sleep 0.5; n=$((n+1)); done
  open_panel_up && log "the open panel is up after $(elapsed)" || { log "Add Folder… pressed but no Open window appeared"; dump_tree "25-demo-panel-no-open"; }
else
  log "Add Folder… was not found"; dump_tree "25-demo-panel-no-button"
fi
# The picker. Add Folder… opens an NSOpenPanel on the runner's empty Documents,
# so the folder is reached through the panel's own sidebar: its "runner" row
# (the home folder, where the demo folder lives — run 52818447878's element
# dump: AXOutline › AXRow › AXCell › AXStaticText "runner") lists the demo
# folder by name, a click on that row selects it, and Return presses the
# panel's default button ("Sort This Folder"). The Cmd+Shift+G keystrokes of
# the first form never reached the panel (both drives stayed on Documents
# and the "sort" click landed on the panel's disabled button), so Go to
# Folder is only the fallback now, and every step waits on the panel itself.
choose_demo_folder() {  # → 0 once the panel has closed with the folder chosen
  local start=$(date +%s) tries=0
  while [ $(( $(date +%s) - start )) -lt 60 ]; do
    resolve_pid || true
    # Zeroth: the same keys through the HID tap. macOS hosts an app's open panel
    # in openAndSavePanelService, another process — keys posted to the app's pid
    # never reach it (run 52878299287: the panel's own tree dumped 0 lines and
    # "the demo folder is not listed in the panel" for BOTH apps), while a HID
    # event goes to whatever window is frontmost. Cmd+Shift+G opens Go to
    # Folder, the path is typed, Return navigates, a second Return confirms.
    if [ "$AXOK" = 1 ] && resolve_pid && open_panel_up; then
      activate_app; sleep 0.5
      "$AX" hidkey 5 shift cmd >/dev/null 2>&1; sleep 1.5
      "$AX" hidtype "$demo_folder" >/dev/null 2>&1; sleep 1.0
      "$AX" hidkey 36 >/dev/null 2>&1; sleep 1.5
      "$AX" hidkey 36 >/dev/null 2>&1; sleep 1.5
      if ! open_panel_up; then
        log "the panel closed after the HID Go to Folder at $(elapsed)"
        return 0
      fi
      log "the panel is still up after the HID keys"
      dump_tree "25-demo-hidkeys"
      key 53; sleep 0.6
    fi
    # First: Go to Folder (Cmd+Shift+G) with the path typed into its sheet and
    # Return — the panel then stands INSIDE the demo folder, and "Sort This
    # Folder" (its confirm button) hands that folder back. Run 52855225543
    # showed the AX row selection is not enough: both apps closed the panel
    # with nothing chosen and no sidebar row appeared.
    if [ "$AXOK" = 1 ] && resolve_pid; then
      activate_app
      "$AX" pressmod "$PID" 5 cmd shift >/dev/null 2>&1; sleep 1.2
      "$AX" type "$PID" "$demo_folder" >/dev/null 2>&1; sleep 0.8
      "$AX" press "$PID" 36 >/dev/null 2>&1; sleep 1.5
      if texts | grep -qE 'Backup old\.zip|budget\.xlsx|clip_0001\.avi|config\.json'; then
        log "the panel went to the demo folder after $(elapsed)"
        click_label "Sort This Folder"; sleep 1.5
        open_panel_up || { log "demo folder chosen through Go to Folder after $(elapsed)"; return 0; }
        log "the panel is still up after Sort This Folder"
      else
        log "Go to Folder did not reach the demo folder"
        dump_tree "25-demo-gotofolder"
        log "panel texts after Go to Folder: $(texts | head -12 | tr '\n' '|' | cut -c1-300)"
        key 53; sleep 0.6
      fi
    fi
    # Second: a real double-click on the row opens the folder in the panel
    # (run 52870043497: the Go to Folder sheet never appeared, and a single
    # click + "Sort This Folder" handed back the panel's own folder,
    # Documents — both apps showed a "Documents" row afterwards); the confirm
    # button then returns the folder the panel stands in.
    if wait_for has 'File Florist Demo' 6; then
      if [ "$AXOK" = 1 ] && resolve_pid; then
        r="$("$AX" open "$PID" "File Florist Demo" 2>&1 | head -1)"; log "open: $r"
        case "$r" in opened*) ;; *) log "dblclick: $("$AX" dblclick "$PID" "File Florist Demo" 2>&1 | head -1)" ;; esac
        sleep 1.2
      fi
      if texts | grep -qE 'Backup old\.zip|budget\.xlsx|clip_0001\.avi|config\.json'; then
        log "the panel opened the demo folder after $(elapsed)"
        click_label "Sort This Folder"; sleep 1.5
        open_panel_up || { log "demo folder chosen by opening it after $(elapsed)"; return 0; }
        log "the panel is still up after Sort This Folder"
      else
        log "the panel did not open the demo folder"
        dump_tree "25-demo-dblclick"
      fi
    else
      log "the demo folder is not listed in the panel"
    fi
    tries=$((tries + 1)); [ $tries -ge 3 ] && break
    key 53                                    # Escape closes a sheet left open
    sleep 0.8
  done
  return 1
}
if choose_demo_folder; then
  # The folder shows as a sidebar row once added (runs 52842042447/52848335089 closed the
  # panel with nothing chosen for either app: the row was never selected).
  if wait_for has 'File Florist Demo' 10; then log "the demo folder is in the sidebar after $(elapsed)"
  else log "the demo folder was not added (no sidebar row)"; dump_tree "25-demo-not-added"; fi
  # No click on the folder's sidebar row: run 52921339814 showed the rebuilt's
  # two-second quiet-period task for the demo folder begin right after that
  # click and never wake (every other folder's woke), while the window still
  # answered AX — a main queue left undrained after a synthetic click on the
  # row. The watcher needs no selection: the arrivals fly in on their own.
  # Now the files arrive: copied from the staging folder into the watched one.
  mkdir -p "$demo_folder"
  if cp "$demo_folder.staging"/* "$demo_folder"/ 2>/dev/null; then
    log "demo files dropped into the folder as arrivals: $(ls "$demo_folder" | wc -l | tr -d ' ')"
  else
    log "demo files could not be dropped into the folder"
  fi
  wait_for has 'Sort [0-9]+ File|Nothing waiting|waiting to bloom' 30 || true
else
  log "demo folder not confirmed on screen"
  dump_tree "25-demo-panel"                   # the panel's tree, for the next fix
  key 53                                      # leave the picker
fi
for i in 01 02 03 04 05 06 07 08 09 10 11 12; do capture "24-demo-reading-$i"; sleep 0.5; done
sleep 6
capture "25-demo-read"; dump_tree "25-demo-read"
sample_app "25-demo-read"
tree_of "$demo_folder" "demo-tree-before-sort"
log "demo texts: $(texts | grep -iE 'sort|waiting|bloom|tidy' | tr '\n' '|' | cut -c1-300)"
# The real pill (TopBar.action) reads "Sort 1 File" / "Sort N Files" while the
# folder is ready and "Sorting…" once pressed, so the exact names go first and a
# prefix ("~sort ") catches the count; it is disabled until the read is done.
for i in $(seq 1 30); do            # the pill is disabled until the read ends
  texts | grep -qE 'Sort [0-9]+ File' && break; sleep 1
done
log "demo sort pill: $(texts | grep -E 'Sort [0-9]+ File|Sorting|Reading|Looking' | head -1)"
# The pill's exact label ("Sort 20 Files"), never the "~sort " prefix: that
# also matched the picker's "Sort This Folder" button while the panel was up.
pill="$(texts | grep -oE 'Button:Sort [0-9]+ Files?' | head -1 | sed 's/^Button://')"
if [ -n "$pill" ] && click_label "$pill"; then log "demo sort click: $pill"
else
  for label in "Sort All" "Sort all" "Sort Now" "Sort now" "Tidy"; do
    if click_label "$label"; then log "demo sort click: $label"; break; fi
  done
fi
for i in 01 02 03 04 05 06 07 08 09 10 11 12; do capture "26-demo-sorting-$i"; sleep 0.5; done
sleep 5
capture "27-demo-sorted"; dump_tree "27-demo-sorted"
sample_app "27-demo-sorted"
tree_of "$demo_folder" "demo-tree-after-sort"

# 5d. The search field: "invoice" typed through the accessibility value of
#     the first text field (the sidebar's search box), the results given two
#     seconds, then cleared.
if [ "$AXOK" = 1 ] && resolve_pid && "$AX" settext "$PID" "invoice" >/dev/null 2>&1; then
  sleep 2; capture "28-search-invoice"; dump_tree "28-search-invoice"
  "$AX" settext "$PID" "" >/dev/null 2>&1 || true
  sleep 0.5
else
  log "search field not set"
fi

# 6. quit cleanly, stop the video (SIGINT finalizes the file)
osascript -e "tell application \"$PROC\" to quit" 2>/dev/null || pkill -f "File Florist" 2>/dev/null || true
if [ -n "${SORTLOG:-}" ]; then
  launchctl unsetenv FLORIST_SORTLOG 2>/dev/null || true
  if [ -s "$SORTLOG" ]; then log "sort log: $(wc -l < "$SORTLOG" | tr -d ' ') lines"; else log "sort log: nothing was written"; fi
fi
sleep 1.5
kill -INT $VID 2>/dev/null || true
sleep 2.5
kill -9 $VID 2>/dev/null || true
log "=== done in $(elapsed): $(ls "$PREFIX"-*.png 2>/dev/null | wc -l | tr -d ' ') stills + video ==="
