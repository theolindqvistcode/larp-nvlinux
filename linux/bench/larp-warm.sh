#!/usr/bin/env bash
# larp's one-time pipeline warm-up: release build, long cap; presses Enter (twice, 20 s apart) once
# the menu's pipeline queue is empty, so the world loads and its second batch is made too.
# Prints progress lines. Usage: larp-warm.sh [seconds]
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
d=$data; out=$d/runs/warm-final; mkdir -p "$out"
touch "$keys"
ensure_game_mounted
rm -f "$out/run.out"
LARP_KEYS_FILE=$keys_win \
  LARP_RUN_SECONDS=${1:-4500} "$bench_dir"/larp-run.sh run > "$out/run.out" 2>&1 &
pid=$!
until L=$(grep -m1 '^Log: ' "$out/run.out" 2>/dev/null | cut -c6-) && [[ -n $L ]]; do sleep 2; done
echo "log $L"
ingame=0; t=0
while kill -0 $pid 2>/dev/null; do
  sleep 30; t=$((t+30))
  last=$(sed 's/\x1b\[[0-9;]*m//g' "$L" | grep 'fps,' | tail -1)
  made=$(grep -oE '\(([0-9]+) being made\)' <<<"$last" | grep -oE '[0-9]+')
  draws=$(grep -oE '[0-9]+ draws/frame' <<<"$last" | grep -oE '[0-9]+')
  (( t % 300 == 0 )) && echo "t=${t}s: ${made:-?} being made, ${draws:-?} draws/frame; $(cut -c60-140 <<<"$last")"
  if (( ingame == 0 )) && (( ${draws:-0} > 1000 )); then ingame=1; echo "t=${t}s: in the world (${draws} draws/frame)"; fi
  # Until the world draws: Enter every minute (the menu ignores it while its pipelines are held).
  (( ingame == 0 && t % 60 == 0 )) && echo Enter >> "$keys"
done
echo "ended: $(grep -c 'unhandled exception' "$L") crash reports; last: $(sed 's/\x1b\[[0-9;]*m//g' "$L" | grep 'fps,' | tail -1 | cut -c60-230)"
