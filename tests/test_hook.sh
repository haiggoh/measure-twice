#!/usr/bin/env bash
# Framework-free tests for nudge.sh. Requires bash + jq (test-only).
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
HOOK="$HERE/../hooks/nudge.sh"

pass=0; fail=0
check() { if [ "$1" -eq 0 ]; then echo "  PASS: $2"; pass=$((pass+1)); else echo "  FAIL: $2"; fail=$((fail+1)); fi; }
ctx()    { jq -r '.hookSpecificOutput.additionalContext' "$1"; }

command -v jq >/dev/null 2>&1 || { echo "jq required for tests"; exit 2; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

echo "== Case A: emits one valid JSON object with the nudge =="
OUT="$TMP/a.json"; bash "$HOOK" > "$OUT"
jq . "$OUT" >/dev/null 2>&1; check $? "valid JSON"
[ "$(jq -s 'length' "$OUT")" = "1" ]; check $? "exactly one JSON object"
# Credit-moment mark (plan 2026-10-28): the nudge leads with the About-emoji — exact prefix (R2).
case "$(ctx "$OUT")" in "⚖️ measure-twice: before building or proposing durable automation"*) r=0;; *) r=1;; esac; check $r "nudge leads with '⚖️ measure-twice:'"
case "$(ctx "$OUT")" in *"SURVEY"*) r=0;; *) r=1;; esac; check $r "survey check present"
case "$(ctx "$OUT")" in *"MATCH the trigger"*) r=0;; *) r=1;; esac; check $r "trigger-match check present"
case "$(ctx "$OUT")" in *"no-hidden-changes"*) r=0;; *) r=1;; esac; check $r "hand-off to no-hidden-changes present"

case "$(ctx "$OUT")" in *"PARALLEL"*) r=0;; *) r=1;; esac; check $r "hook-ordering warning present"
case "$(ctx "$OUT")" in *"fail-open"*) r=0;; *) r=1;; esac; check $r "coordination flag must be fail-open"
case "$(ctx "$OUT")" in *"no priority field"*) r=0;; *) r=1;; esac; check $r "names the absent priority field"

echo "== Case B: stateless — no systemMessage, no marker files written =="
[ "$(jq -r '.systemMessage // "none"' "$OUT")" = "none" ]; check $? "no user-visible banner (model-only)"
HOMEB="$TMP/home_b"; mkdir -p "$HOMEB"
HOME="$HOMEB" bash "$HOOK" >/dev/null
[ -z "$(find "$HOMEB" -type f 2>/dev/null)" ]; check $? "writes no state files"

echo "== Case C: hookEventName is SessionStart =="
[ "$(jq -r '.hookSpecificOutput.hookEventName' "$OUT")" = "SessionStart" ]; check $? "hookEventName correct"

echo "== Case D: transient watchers are exempt, durable automation still covered (2026-11-08 route-watcher Task 6) =="
ctx "$OUT" | /usr/bin/grep -qi "transient watcher"; check $? "nudge names the transient-watcher exemption"
ctx "$OUT" | /usr/bin/grep -qi "run_in_background"; check $? "exemption names run_in_background"
ctx "$OUT" | /usr/bin/grep -qi "outlives the session or re-arms itself"; check $? "exemption states the durable boundary"
# discriminant: the ORIGINAL durable wording must still be there (a launchd plist / cron line
# description still trips the survey) — the exemption must not swallow durable cases
ctx "$OUT" | /usr/bin/grep -q "durable automation"; check $? "durable-automation trigger wording still present"
ctx "$OUT" | /usr/bin/grep -qi "launch agent"; check $? "launchd case still covered"
ctx "$OUT" | /usr/bin/grep -qi "cron job"; check $? "cron case still covered"

echo; echo "PASS=$pass FAIL=$fail"
# rtc-ship's fan-out gate (obs 0241) counts one lowercase 'N passed, N failed' line per suite file
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
