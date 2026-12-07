#!/usr/bin/env bash
# One capped larp run under Nsight Graphics GPU Trace (larp-run.sh's scope/watchdog, ngfx through LARP_WRAP):
# Enter at the title at 30/60/90 s (LARP_KEYS_FILE); ngfx-wrap.sh traces NGFX_FRAMES frames from NGFX_START_MS
# after launch and ends the game. Output: $prof/<label>/ (.ngfx-gputrace + BASE/*.xls)
# Usage: larp-ngfx.sh <label>
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
label=${1:?label}
ensure_game_mounted
mkdir -p "$prof"
out=$data/runs/$label; mkdir -p "$out"; rm -f "$out/run.out"
keys=$keys; : > "$keys"
export LARP_RUN_SECONDS=${LARP_RUN_SECONDS:-330}   # backstop only
export LARP_KEYS_FILE=$keys_win
export NGFX_OUT=$prof/$label LARP_WRAP="$bench_dir"/ngfx-wrap.sh
"$bench_dir"/larp-run.sh run > "$out/run.out" 2>&1 &
pid=$!
for t in 30 30 30; do sleep $t; echo Enter >> "$keys"; done
wait $pid || true
grep -m1 '^Log: ' "$out/run.out" | cut -c6-
ls "$prof/$label" "$prof/$label/BASE" 2>/dev/null || { echo "no trace"; tail -20 "$out/run.out"; }
