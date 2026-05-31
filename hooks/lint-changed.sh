#!/usr/bin/env bash
# Loom PostToolUse(Edit|Write) — format + auto-fix the changed JS/TS file in place.
# Always runs prettier --write + eslint --fix SILENTLY (the deterministic value).
# Remaining lint problems:
#   - interactive: advisory only (never block editing legacy/not-lint-clean files)
#   - unattended (LOOM_UNATTENDED=1): exit 2 so autopilot self-corrects to clean code
# A broken/missing linter config (eslint exit >=2) is NEVER treated as a code problem.
# Requires jq only to read the file path; degrades to a safe no-op without it.

input=$(cat 2>/dev/null || true)
command -v jq >/dev/null 2>&1 || exit 0
fp=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
[ -z "$fp" ] && exit 0

case "$fp" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.mts|*.cts) ;;
  *) exit 0 ;;
esac
[ -f "$fp" ] || exit 0

# Walk up to the nearest package.json (multi-project workspace + monorepos).
root=""
d="$(dirname "$fp")"
while [ "$d" != "/" ] && [ -n "$d" ]; do
  [ -f "$d/package.json" ] && { root="$d"; break; }
  d="$(dirname "$d")"
done
[ -z "$root" ] && exit 0
cd "$root" || exit 0

[ -x "node_modules/.bin/prettier" ] && node_modules/.bin/prettier --write "$fp" >/dev/null 2>&1 || true

if [ -x "node_modules/.bin/eslint" ]; then
  out=$(node_modules/.bin/eslint --fix "$fp" 2>&1)
  code=$?
  if [ "$code" -ge 2 ]; then
    # eslint itself failed (bad/missing config, parser/plugin error) — not a code issue.
    echo "loom: eslint could not run on ${fp#$root/} (exit $code) — skipping lint gate." >&2
    exit 0
  fi
  if [ "$code" -eq 1 ]; then
    if [ "${LOOM_UNATTENDED:-0}" = "1" ]; then
      { echo "loom: unfixable lint problems in ${fp#$root/} — fix before continuing:"; echo "$out" | head -40; } >&2
      exit 2
    fi
    # interactive: advisory, do not block edits to files with pre-existing debt.
    { echo "loom (advisory): lint problems remain in ${fp#$root/} (not blocking):"; echo "$out" | head -20; } >&2
    exit 0
  fi
fi
exit 0
