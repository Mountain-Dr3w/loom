#!/usr/bin/env bash
# Loom statusline — model · dir · branch · context% bar (color-coded) · session cost
# Reads Claude Code's JSON session blob on stdin. Copy to ~/.claude/statusline.sh.
input=$(cat)
j() { jq -r "$1" <<<"$input" 2>/dev/null; }

model=$(j '.model.display_name // "?"')
dir=$(j '.workspace.current_dir // .cwd // ""')
base=$(basename "${dir:-?}")
pct=$(j '.context_window.used_percentage // 0'); pct=${pct%.*}
[[ "$pct" =~ ^[0-9]+$ ]] || pct=0
size=$(j '.context_window.context_window_size // 200000')
[[ "$size" =~ ^[0-9]+$ ]] || size=200000
cost=$(j '.cost.total_cost_usd // 0')
branch=$(git -C "${dir:-.}" rev-parse --abbrev-ref HEAD 2>/dev/null)

e=$'\033'; reset="${e}[0m"; dim="${e}[2m"; bold="${e}[1m"
if   [ "$pct" -ge 80 ]; then col="${e}[31m"
elif [ "$pct" -ge 50 ]; then col="${e}[33m"
else col="${e}[32m"; fi

win="200k"; [ "$size" -ge 1000000 ] && win="1M"
filled=$(( pct / 10 )); bar=""
for i in 1 2 3 4 5 6 7 8 9 10; do
  if [ "$i" -le "$filled" ]; then bar="${bar}█"; else bar="${bar}░"; fi
done
cost=$(printf '%.2f' "${cost:-0}" 2>/dev/null || echo 0.00)

out="${bold}${model}${reset} ${dim}·${reset} ${base}"
[ -n "$branch" ] && out="${out} ${dim}⎇ ${branch}${reset}"
out="${out}  ${col}${bar} ${pct}%${reset} ${dim}of ${win}${reset}  ${dim}·${reset} \$${cost}"
printf '%s' "$out"
