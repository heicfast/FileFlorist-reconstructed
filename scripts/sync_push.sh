#!/bin/bash
# sync_push.sh — fetch, rebase onto origin/main, run both local gates, push, dispatch
# the macOS CI. Only for a clean working tree (commit first). Parallel sessions push
# to the same branch constantly, so this loops: a rejected push or a new upstream
# commit means "rebase and gate again".
#
# Auth: the token is read from $GH_TOKEN or /tmp/gh_token (chmod 600, never in the
# repo) and handed to git through a throw-away askpass script in /tmp.
#
# Conflicts: SESSIONS.md is append-only on both sides, so both sides are kept in
# order (ours then theirs); any other conflicting file is left for a human.
#
# Usage: scripts/sync_push.sh            (gates use /tmp/tc, /tmp/lib, /tmp/stubbuild-$TAG)
#        TAG=zai scripts/sync_push.sh    (own stub scratch dirs; default "zai")
set -u
cd "$(dirname "$0")/.." || exit 2
TAG=${TAG:-zai}
if [ -n "${GH_TOKEN:-}" ]; then TOKEN=$GH_TOKEN; elif [ -r /tmp/gh_token ]; then TOKEN=$(cat /tmp/gh_token); else echo "no token (GH_TOKEN or /tmp/gh_token)"; exit 2; fi
ASKPASS=/tmp/askpass-$TAG.sh
umask 077
printf '#!/bin/sh\necho "%s"\n' "$TOKEN" > "$ASKPASS"; chmod 700 "$ASKPASS"
export GIT_ASKPASS="$ASKPASS" GIT_TERMINAL_PROMPT=0 GH_TOKEN="$TOKEN"
export SWIFTBIN=${SWIFTBIN:-/tmp/tc/usr/bin}
export FF_LIBS=${FF_LIBS:-/tmp/lib:/tmp/tc/usr/lib/swift/linux:/tmp/tc/usr/lib/swift/host/compiler}
export FF_SWIFT_DEMANGLE=$SWIFTBIN/swift-demangle FF_REPO=$PWD
export FF_TC_STUBS=/tmp/stubbuild-$TAG FF_TC_COPYROOT=/tmp/tcz-$TAG
[ -n "$(git status --short)" ] && { echo "working tree not clean — commit first"; git status --short | head; exit 2; }

gate() {  # both modules must print "=== 0 errors" and no DI line
    local bad=0 mod log
    for mod in TidyCore Tidy; do
        log=/tmp/gate_${mod}_$TAG.log
        bash scripts/typecheck.sh "$mod" > "$log" 2>&1
        grep -E "STUB BUILD FAIL|DEP BUILD FAIL" "$log" | head -3
        if grep -qE "^=== [1-9][0-9]* (definite-initialization )?errors" "$log" || ! grep -qE "^=== 0 errors" "$log"; then
            grep -E "^=== " "$log"; bad=1
        fi
    done
    grep -E "^=== " /tmp/gate_TidyCore_$TAG.log /tmp/gate_Tidy_$TAG.log | sed 's#/tmp/gate_##'
    return $bad
}

keep_both_sides() {  # SESSIONS.md: ours then theirs, conflict block by conflict block
    python3 - <<'PY'
import re
p = 'SESSIONS.md'
s = open(p, encoding='utf-8').read()
s2 = re.sub(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n', lambda m: m.group(1) + m.group(2), s, flags=re.S)
open(p, 'w', encoding='utf-8').write(s2)
PY
}

for attempt in 1 2 3 4 5; do
    git fetch -q origin || { echo "fetch failed"; exit 2; }
    if ! GIT_EDITOR=true git rebase origin/main > /tmp/rebase_$TAG.log 2>&1; then
        conflicted=$(git status --short | grep '^UU ' | awk '{print $2}')
        if [ "$conflicted" = "SESSIONS.md" ]; then
            keep_both_sides
            git add SESSIONS.md
            GIT_EDITOR=true git rebase --continue >> /tmp/rebase_$TAG.log 2>&1 || { echo "rebase --continue failed"; exit 2; }
        else
            echo "CONFLICT in: $conflicted — resolve by hand, then rerun"; git status --short | grep '^UU '
            exit 2
        fi
    fi
    if gate; then
        if git push -q origin HEAD:main 2>/tmp/push_$TAG.err; then
            echo "PUSHED $(git rev-parse --short HEAD) (attempt $attempt)"
            code=$(curl -s -o /tmp/dispatch_$TAG.out -w '%{http_code}' -X POST \
                -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" \
                https://api.github.com/repos/heicfast/FileFlorist-reconstructed/actions/workflows/mac-build.yml/dispatches \
                -d '{"ref":"main"}')
            echo "dispatch HTTP $code"
            git status -sb | head -1
            exit 0
        fi
        echo "push rejected (attempt $attempt): $(head -c 300 /tmp/push_$TAG.err)"
    else
        echo "gate red at $(git rev-parse --short HEAD) — not pushed (attempt $attempt)"
        exit 1
    fi
done
echo "gave up after 5 attempts"
exit 1
