# Changelog

## [0.2.8] — 2026-12-13 — door-kit shim no longer loops on itself

### Fixed
- **`bin/door-kit` can no longer exec itself.** The shim ended in a bare `exec door-kit "$@"`. When it, or another plugin's identical shim, came first on PATH, it re-exec'd itself forever, and a ship's `door-kit check` gate hung with no output (2026-12-13: 17 min). It is now a verbatim copy of run-to-completion's `install/door-kit-shim.sh` (1.16.1). That shim skips its own directory and every shim on PATH, execs the real tool, and exits 127 with one line when only shims are found.

## [0.2.7] — 2026-12-13 — dependency floor: hook door routed through the door kit

- Fixed the floor crash from the rollout audit (`hooks/nudge.sh: line 25: TMPDIR: unbound
  variable` — bash 3.2 + `set -u`, `TMPDIR` unset): the nudge text now uses
  `${TMPDIR:-/tmp}`. The hook is the repo's one user-facing door and must run at the
  dependency floor (bash 3.2, no CLT, no python3).
- New `hooks/mt-door` (POSIX sh) fronts `hooks/nudge.sh`; `hooks/hooks.json` routes through
  it (`sh <mt-door> <nudge.sh>`). It sources the vendored door kit (`lib/door/door.sh`,
  checksum-pinned in `lib/door/door-kit.json`), needs no external binaries in its failure
  path, and if bash is missing prints ONE reason naming the dependency and a root-free
  install route — once per session, stdout, exit 0 — and never downloads or installs
  anything itself.
- New `tests/test_doors.sh`: probes the routed door and the raw entry at the base floor via
  `floor-sandbox.sh macos --probe` and asserts WORKS/REASON (never CRASH/SILENT, never a
  skip); pins the reason path (one line, once per session, exit 0, a stub curl never
  invoked) and `--help`. rtc-ship declares `shell_floor: "3.2"` with
  `shell_floor_test_cmd: sh tests/test_doors.sh` — the `shell floor (bash 3.2)` gate passed
  (receipt 2026-12-13), and the fan-out gate (obs 0241) now gets one lowercase
  `N passed, N failed` result line per shell suite (test_hook.sh, test_skill_yaml.sh,
  test_doors.sh; exit logic unchanged).
- New `bin/door-kit` shim (rtc-ship's `door-kit check` gate: pass) and `.rtc/post-bump.sh`
  (regenerates `portable/` after a version bump — portable/.claude-plugin/plugin.json is a
  verbatim manifest copy). `build-portable.py` carries `hooks/mt-door` + `lib/door/door.sh`
  into the committed portable tree (COMPONENTS updated).
- README gains `## Requirements and floor` (feature | needs | on the floor | root-free
  route + verdict line). Full compatibility at the floor: **yes** — base-floor probes of the
  routed door: WORKS at base and CLT floors (previously CRASH at both).

## [0.2.6] — 2026-11-14

### Added — Phase 2 pilot: committed portable package (COORDINATION C1/C2)

- New `scripts/build-portable.py` (stdlib only, `--help`/`--check`/`--zip`) generates the
  committed `portable/` directory deterministically from the host tree: manifest with the
  SAME name (no double-run in Code), skill, and hook closure — no top-level `bin/`,
  `${CLAUDE_PLUGIN_ROOT}`-relative hook path. Emits `portable/PORTABLE-BUILD.json`
  (schema `haiggoh-portable-build/1`: source repo/commit, builder, per-file sha256,
  components with adaptation class / evidence level / per-surface support) and, with
  `--zip`, `dist/<name>-portable.zip` with the manifest at the zip root (gitignored).
- Freshness is a gate: `--check` rebuilds into a temp dir and fails on any drift; the new
  `tests/test_portable.py` pins freshness, same-name manifest, closure completeness
  (every `${CLAUDE_PLUGIN_ROOT}` reference resolves inside portable/, no symlinks, no
  `..` escapes), the C2 schema, and the zip shape.
- The strict-YAML frontmatter test now globs `portable/skills/*/SKILL.md` too (carried
  review note from the 0.2.4 wave: the glob must cover the portable tree).

All notable changes to the `measure-twice` plugin are documented here.

## [0.2.5] — 2026-11-13

### Changed
- `tests/test_skill_yaml.sh` hardened per independent cross-family review: a duplicated
  `name:`/`description:` key now fails the guard (PyYAML silently keeps the last value;
  js-yaml-class parsers reject duplicates), and per-file open/read/match moved inside the try so
  a non-UTF-8 SKILL.md reports a FAIL line instead of a raw traceback. Negative control: a
  duplicated `name:` key → RED, restored → GREEN; gate test_hook 18/18 + yaml PASS.

### Fixed
- Release-notes accuracy: the 0.2.4 entry's clause "the same class claude.ai upload validation
  enforces" reads as a demonstrated repro; it is an inference from the same error class (verified
  against PyYAML only — no upload validator was run). Recorded here rather than rewriting the
  published 0.2.4 notes; no code behavior change.

## [0.2.4] — 2026-11-12

### Fixed
- SKILL.md frontmatter: the `description:` value is now a double-quoted YAML scalar. It previously
  contained unquoted `: ` sequences ("…before you create anything: (1) survey…"), which strict YAML
  parsers reject outright (PyYAML `ScannerError`; the same class claude.ai upload validation
  enforces). Claude Code's lenient loader masked it. The rendered description is byte-identical
  (verified, 810 chars) — packaging changed, content did not.

### Added
- `tests/test_skill_yaml.sh`: strictly parses every `skills/*/SKILL.md` frontmatter (PyYAML;
  falls back to the pipx pytest venv python when system python3 lacks pyyaml; exit 2, same
  convention as the jq requirement) and asserts non-empty `name`/`description`; chained into the
  rtc-ship gate after `test_hook.sh`.

## [0.2.3] — 2026-11-09

### Added
- Transient-watcher exemption (nudge + skill): a bounded, one-event, `$TMPDIR`-only,
  `run_in_background` watcher (prefer free-agents' `bin/watch-until`) is NOT durable
  automation — no survey needed; anything that outlives the session or re-arms itself still is.

## [0.2.2] — 2026-10-31

### Changed
- The plugin description (plugin.json, and the marketplace listing it feeds) is rewritten to describe
  the plugin's full current capabilities.

## [0.2.1] — 2026-10-31 — ⚖️: the credit-moment mark on the plugin's surfaces

- The repo's GitHub About emoji (⚖️) now leads what the user and model read at the plugin's credit
  moments (plan 2026-10-28, §Wave 3 Task 8): the SessionStart nudge's first token, a ≤3-line
  Branding section in the SKILL.md, the plugin.json description, and the README h1.
- tests/test_hook.sh: the nudge label pin strengthened from substring to the exact branded prefix.

## [0.2.0] — 2026-09-23

### Added — a third check: do not assume your hook runs in the order you wrote it

The skill covered *survey before you build* and *match the trigger to the real event*. It said nothing
about the case where more than one hook can fire on the same event — and there, ordering is not yours
to decide.

- **New skill section "3. Do not assume your hook runs in the order you wrote it."** SessionStart hooks
  contributed by different plugins run in **parallel with no ordering guarantee**; neither `hooks.json`
  nor `plugin.json` has any priority, weight, or order field, and observed order matches neither
  install order, plugin name, nor the sequence in settings. So a hook that reads state another hook
  writes, or a banner that must appear above someone else's, rests on an assumption the platform never
  made.
- **Two designs given, in order of preference:** win on prominence rather than position when the output
  only needs to be noticed; and when a predecessor genuinely must finish first, use a **one-way,
  best-effort, session-scoped done-flag** — producer writes it atomically in a `finally` whether or not
  it emitted anything and never waits on anything itself; consumer detects the producer from **config**
  (never by importing its code), polls with a **bounded** wait, and **always proceeds regardless**.
  Ordering without a dependency: no import either direction, both hooks still work standalone, and the
  worst case is the race you already had.
- **Verification guidance:** a timing- or TTY-gated path needs a live three-case smoke test (producer
  not installed / installed but flag absent / flag present) before the automated tests, because that is
  the only thing that proves the bounded wait actually bounds.
- The SessionStart nudge now carries the check as item (3), so it fires without the skill being read.

### Testing

`tests/test_hook.sh` 9 → **12** checks. Each of the three new assertions was **mutation-tested** — the
nudge wording was broken deliberately (`PARALLEL`→`SEQUENTIAL`, `fail-open`→`fail-closed`,
`no priority field`→`a priority field`) and each was confirmed to fail, then restored. A doc assertion
that cannot fail is decoration.

## [0.1.0]

Initial release: the survey-before-you-build and match-the-trigger checks, the SessionStart nudge, the
skill, and the Claude Desktop instruction template.
