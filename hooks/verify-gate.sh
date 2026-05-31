#!/usr/bin/env bash
# Loom Stop hook — conditional verification gate for walk-away / unattended runs.
# Enforces ONLY when LOOM_UNATTENDED=1 or .loom/unattended exists, so interactive
# sessions are never gated. When active, blocks turn-end until typecheck passes —
# the run self-corrects instead of stopping at "looks done". Bounded retries +
# timeout watchdog so a hanging check can't wedge the session.

input=$(cat 2>/dev/null || true)
cwd="${CLAUDE_PROJECT_DIR:-$PWD}"

# Interactive session? never gate.
if [ "${LOOM_UNATTENDED:-0}" != "1" ] && [ ! -f "$cwd/.loom/unattended" ]; then
  exit 0
fi

cd "$cwd" || exit 0
[ -f package.json ] || exit 0   # only gate JS/TS projects for now

mkdir -p "$cwd/.loom" 2>/dev/null || true
# Keep .loom/ out of the user's repo.
if git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  grep -qxF '.loom/' "$cwd/.gitignore" 2>/dev/null || echo '.loom/' >> "$cwd/.gitignore" 2>/dev/null || true
fi

countfile="$cwd/.loom/verify-attempts"
count=$(cat "$countfile" 2>/dev/null || echo 0)
case "$count" in ''|*[!0-9]*) count=0 ;; esac
count=$((count + 1))
echo "$count" > "$countfile" 2>/dev/null || true
if [ "$count" -gt 5 ]; then
  echo "loom verification gate: gave up after $((count-1)) failed attempts — allowing stop. This is a BLOCKED state, NOT a clean finish. See .loom/verify.log." >&2
  rm -f "$countfile" 2>/dev/null || true
  exit 0
fi

# Portable timeout: timeout / gtimeout / python3 (the bash `& wait` watchdog is
# unreliable under the macOS sandbox — it loses the child's real exit code).
run_with_timeout() {
  local secs=$1; shift
  if command -v timeout  >/dev/null 2>&1; then timeout  "$secs" "$@"; return $?; fi
  if command -v gtimeout >/dev/null 2>&1; then gtimeout "$secs" "$@"; return $?; fi
  if command -v python3  >/dev/null 2>&1; then
    python3 - "$secs" "$@" <<'PY'
import subprocess, sys
secs = float(sys.argv[1]); cmd = sys.argv[2:]
try:
    sys.exit(subprocess.run(cmd, timeout=secs).returncode)
except subprocess.TimeoutExpired:
    sys.exit(124)
except FileNotFoundError:
    sys.exit(127)
PY
    return $?
  fi
  "$@"   # last resort: no timeout facility available
}

check() {
  if grep -q '"typecheck"' package.json 2>/dev/null; then run_with_timeout 180 npm run --silent typecheck; return $?; fi
  if [ -x node_modules/.bin/tsc ];           then run_with_timeout 180 node_modules/.bin/tsc --noEmit;   return $?; fi
  return 0   # nothing fast to check — don't block (a full prod build is the wrong gate)
}

if out=$(check 2>&1); then
  rm -f "$countfile" 2>/dev/null || true
  exit 0
fi

printf '%s\n' "$out" > "$cwd/.loom/verify.log" 2>/dev/null || true   # write log only on failure
{
  echo "loom verification gate: typecheck FAILED (attempt ${count}/5). Do NOT stop — fix these, then continue:"
  printf '%s\n' "$out" | tail -40
} >&2
exit 2
