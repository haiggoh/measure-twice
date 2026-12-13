#!/bin/sh
# test_doors.sh — every door listed in README "Requirements and floor" must probe WORKS or
# REASON at the base floor (never CRASH, never SILENT). Run: sh tests/test_doors.sh
# The probe classifier (floor-sandbox.sh): WORKS = exit 0 + stdout; REASON = non-zero +
# a stderr line naming the dependency or an install command; SILENT/CRASH fail here.
# A door test NEVER skips for a floor reason: a missing probe tool is a FAIL.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
fail=0

FS=${FLOOR_SANDBOX:-$(command -v floor-sandbox.sh || true)}
if [ -z "$FS" ]; then
  echo "FAIL floor-sandbox.sh not found (run-to-completion >= 1.13 bin must be on PATH, or set FLOOR_SANDBOX) — cannot probe the floor"
  exit 1
fi

STEPS=$(mktemp)
printf '# dummy step list — only --probe is used\n' > "$STEPS"
T=$(mktemp -d)
trap 'rm -f "$STEPS"; rm -rf "$T"' EXIT

probe() { # <name> <cmd>
  name=$1; cmd=$2
  out=$("$FS" macos "$STEPS" --probe "$cmd" 2>/dev/null | tail -1)
  case $out in
    WORKS*|REASON*) printf 'ok   %s: %s\n' "$name" "$out" ;;
    *) printf 'FAIL %s: %s\n' "$name" "$out"; fail=1 ;;
  esac
}

probe hook-door  "printf '%s' '{}' | sh '$ROOT/hooks/mt-door' '$ROOT/hooks/nudge.sh'"
probe hook-entry "printf '%s' '{}' | bash '$ROOT/hooks/nudge.sh'"

echo "== reason path: no bash on PATH -> ONE reason, exit 0, once per session, nothing installed =="
mkdir -p "$T/bin"
ln -s /bin/mkdir "$T/bin/mkdir"
# stub curl: the door must NEVER download or install (Do-not 9) — a call fails the test
printf '#!/bin/sh\ntouch "%s/curl-called"\nexit 1\n' "$T" > "$T/bin/curl"
chmod +x "$T/bin/curl"
check() { if [ "$1" -eq 0 ]; then echo "ok   $2"; else echo "FAIL $2"; fail=1; fi; }

REASON_OUT=$(env -i PATH="$T/bin" TMPDIR="$T" DOOR_SESSION="t7-$$" \
  /bin/sh "$ROOT/hooks/mt-door" "$ROOT/hooks/nudge.sh" 2>&1)
rc=$?
check "$rc" "reason path exits 0 (got rc=$rc)"
NLINES=$(printf '%s\n' "$REASON_OUT" | grep -c .)
[ "$NLINES" = "1" ]; check $? "exactly one reason line (got: $REASON_OUT)"
case "$REASON_OUT" in *bash*) r=0 ;; *) r=1 ;; esac; check $r "reason names the dependency (bash)"
case "$REASON_OUT" in *"brew install bash"*) r=0 ;; *) r=1 ;; esac; check $r "reason names a root-free route"
REASON2=$(env -i PATH="$T/bin" TMPDIR="$T" DOOR_SESSION="t7-$$" \
  /bin/sh "$ROOT/hooks/mt-door" "$ROOT/hooks/nudge.sh" 2>&1)
case "$REASON2" in "") r=0 ;; *) r=1 ;; esac; check $r "second call same session: silent (got: $REASON2)"
[ ! -e "$T/curl-called" ]; check $? "curl never invoked (door installs nothing)"

echo "== door wrapper --help =="
sh "$ROOT/hooks/mt-door" --help >/dev/null 2>&1
check $? "mt-door --help"

rm -f "$STEPS"
if [ "$fail" -eq 0 ]; then
  echo "all doors WORKS/REASON at the base floor"
fi
# rtc-ship's fan-out gate (obs 0241) counts one lowercase 'N passed, N failed' line per suite file
echo "9 passed, $fail failed"
exit "$fail"
