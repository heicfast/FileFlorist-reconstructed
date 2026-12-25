#!/bin/bash
# drive_app.sh — walk one File Florist app through its screens with stills,
# video, and accessibility element dumps (screen "understanding"), best-effort
# at every step: nothing here may fail the build.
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

capture() {  # capture <stage-name>
  screencapture -x "$PREFIX-$1.png" 2>/dev/null || true
  log "captured $1"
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

dump_tree() {  # dump_tree <stage-name>
  cat > /tmp/dump_tree.applescript <<AS
on dumpEl(el, depth)
  tell application "System Events"
    set out to ""
    repeat with e in el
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
        set pad to ""
        repeat depth times
          set pad to pad & "  "
        end repeat
        set out to out & pad & r & " | " & tt & " | " & d & " | " & v & linefeed
        try
          set out to out & dumpEl(UI elements of e, depth + 1)
        end try
      end try
    end repeat
    return out
  end tell
end dumpEl

tell application "System Events"
  try
    tell process "$PROC"
      return dumpEl(UI elements of window 1, 0)
    end tell
  end try
end tell
return "(no window found for $PROC)"
AS
  osascript /tmp/dump_tree.applescript 2>/dev/null | head -250 > "$PREFIX-$1-elements.txt" || true
  log "dumped elements $1 ($(wc -l < "$PREFIX-$1-elements.txt" | tr -d ' ') lines)"
}

log "=== driving $APP (process: $PROC) ==="

# video of the whole session (screen recording; same TCC as stills)
screencapture -v "$PREFIX-session.mov" 2>/dev/null & VID=$!
log "video pid $VID"

# 1. launch
open -n "$APP" 2>/dev/null || true
sleep 9
capture "01-first-window"
dump_tree "01-first-window"

# 2. walk the onboarding pages (Begin/Continue carry keyboard shortcuts;
#    Return advances; Escape dismisses any system permission dialog)
for i in 2 3 4 5; do
  press 36 1              # Return
  capture "0${i}-onboarding"
  dump_tree "0${i}-onboarding"
done
# a system Focus/permissions alert may be frontmost — dismiss, then look again
press 53 1                # Escape
sleep 1
capture "06-after-alerts"
dump_tree "06-after-alerts"

# 3. the licence page: focus the key field and enter the key
if [ -n "$KEY" ]; then
  # SwiftUI SecureField via System Events: focus + set value, then keystroke
  cat > /tmp/fill_key.applescript <<AS
tell application "System Events"
  tell process "$PROC"
    set w to window 1
    set did to false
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
    -- search one level deeper too (groups)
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
  end tell
end tell
AS
  osascript /tmp/fill_key.applescript 2>/dev/null || true
  sleep 1
  # fallback: tab into the field, then type the key by hand
  press 48 3              # Tab x3
  type_text "$KEY"
  sleep 1
  capture "07-key-entered"
  press 36 1              # Return = Unlock
  sleep 5
  capture "08-after-unlock"
  dump_tree "08-after-unlock"
  sleep 4
  capture "09-unlocked-later"
  dump_tree "09-unlocked-later"
fi

# 4. a taste of real use: move around the sidebar
press 125 2               # Down arrow x2
sleep 2
capture "10-browse"
press 126 2               # back up
sleep 1

# 5. quit cleanly
osascript -e "tell application \"$PROC\" to quit" 2>/dev/null || pkill -f "File Florist" 2>/dev/null || true
sleep 2

# stop the video (SIGINT finalizes the file)
kill -INT $VID 2>/dev/null || true
sleep 3
kill -9 $VID 2>/dev/null || true
log "=== done: $(ls "$PREFIX"-*.png 2>/dev/null | wc -l | tr -d ' ') stills + video ==="
