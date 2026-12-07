#!/usr/bin/env bash
# One capped, timed larp run for measuring (larp-run.sh under its scope/watchdog): presses Enter at
# the title from LARP_ENTER_AFTER s until the world draws (default 60, through LARP_KEYS_FILE, larp's
# keys file), ends after LARP_RUN_SECONDS (default 200). Usage: larp-capped-run.sh <label>
# Prints the run's log path. Needs the game drive mounted.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
label=${1:?label}
ensure_game_mounted
out=$data/runs/$label; mkdir -p "$out"
touch "$keys"
export LARP_RUN_SECONDS=${LARP_RUN_SECONDS:-200}
export LARP_KEYS_FILE=$keys_win
"$bench_dir"/larp-run.sh run > "$out/run.out" 2>&1 &
pid=$!
# Enter at LARP_ENTER_AFTER s, then every 30 s until the world draws: the menu ignores it while
# its pipelines are held, which with a fresh driver cache outlasts one press.
sleep "${LARP_ENTER_AFTER:-60}"
until L=$(grep -m1 '^Log: ' "$out/run.out" 2>/dev/null | cut -c6-) && [[ -n $L ]]; do sleep 2; done
while kill -0 $pid 2>/dev/null; do
  draws=$(sed 's/\x1b\[[0-9;]*m//g' "$L" | grep 'fps,' | tail -1 | grep -oE '[0-9]+ draws/frame' | grep -oE '[0-9]+' || true)
  (( ${draws:-0} > 1000 )) && break
  echo Enter >> "$keys"
  sleep 30
done
wait $pid || true
grep -m1 '^Log: ' "$out/run.out" | cut -c6-
