#!/usr/bin/env bash
# One capped larp run under Nsight Systems (larp-run.sh's scope/watchdog, nsys through LARP_WRAP):
# Enter at the title at 30/60/90 s (LARP_KEYS_FILE), Vulkan API + per-workload GPU timestamps
# recorded for NSYS_DUR s starting NSYS_DELAY s after launch; nsys ends the game when done.
# Usage: larp-nsys.sh <label>   Report: $prof/<label>.nsys-rep
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
label=${1:?label}
ensure_game_mounted
mkdir -p "$prof"
out=$data/runs/$label; mkdir -p "$out"; rm -f "$out/run.out"
keys=$keys; : > "$keys"
delay=${NSYS_DELAY:-150} dur=${NSYS_DUR:-15}
export LARP_RUN_SECONDS=${LARP_RUN_SECONDS:-$((delay + dur + 90))}   # backstop only
export LARP_KEYS_FILE=$keys_win
export LARP_WRAP="nsys profile -f true -o $prof/$label -t vulkan --vulkan-gpu-workload=individual -s none --cpuctxsw=none -y $delay -d $dur --kill=sigterm"
"$bench_dir"/larp-run.sh run > "$out/run.out" 2>&1 &
pid=$!
for t in 30 30 30; do sleep $t; echo Enter >> "$keys"; done
wait $pid || true
grep -m1 '^Log: ' "$out/run.out" | cut -c6-
ls -la "$prof/$label".nsys-rep 2>/dev/null || { echo "no report"; tail -20 "$out/run.out"; }
