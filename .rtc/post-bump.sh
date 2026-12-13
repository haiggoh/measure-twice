#!/bin/sh
# .rtc/post-bump.sh — regenerate the committed portable/ package after a version bump:
# portable/.claude-plugin/plugin.json is a verbatim copy of the host manifest, so a bump
# without this hook leaves portable/ stale and the test_portable.py freshness pin red.
# Runs at the end of `rtc-ship.sh --bump-versions` (cwd = worktree, RTC_VERSION set, no args).
# shellcheck shell=sh
set -eu
case ${1:-} in
  "") ;;
  -h|--help)
    cat <<'EOF'
Usage: post-bump.sh

rtc-ship lifecycle hook (no arguments): regenerates the committed portable/ package after
`rtc-ship.sh --bump-versions`, because portable/.claude-plugin/plugin.json is a verbatim
copy of the host manifest. Env read: RTC_VERSION (accepted, unused — the build reads the
manifest itself).
EOF
    exit 0 ;;
  *) printf 'post-bump.sh: unknown argument: %s (this hook takes none)\n' "$1" >&2; exit 2 ;;
esac
exec python3 scripts/build-portable.py
