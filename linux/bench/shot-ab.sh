#!/usr/bin/env bash
# Picture A/B: capped runs with every 8th in-world frame saved (LARP_CAPTURE_WORLD, half size) to
# $prof/shots/<label>/, then tools/shot-diff.py compares them (nearest-frame matching).
# Usage: shot-ab.sh label=ENV... (e.g. plain=LARP_X=0 "exact=LARP_PLAIN_LEGACY_MUL=0")
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
cd "$bench_dir"
for spec in "$@"; do
  label=${spec%%=*}; envs=${spec#*=}; dir=$prof/shots/$label; rm -rf "$dir"; mkdir -p "$dir"
  env $envs LARP_CAPTURE="Z:${dir//\//\\}" LARP_CAPTURE_WORLD=1 LARP_CAPTURE_WORLD_EVERY=${SHOT_EVERY:-8} LARP_RUN_SECONDS=${SHOT_SECONDS:-140} LARP_ENTER_AFTER=60 ./larp-capped-run.sh shot-$label >/dev/null 2>&1
  L=$(grep -m1 '^Log: ' $data/runs/shot-$label/run.out | cut -c6-)
  ts=$(sed 's/\x1b\[[0-9;]*m//g' "$L" | grep 'fps,' | grep -E '[0-9]{4,} draws/frame' | head -1 | cut -c1-27)
  [[ -n $ts ]] && date -d "$ts" +%s.%N > "$dir/WORLD_START"
  echo "$label: in world from ${ts:-never}; $(ls "$dir" | wc -l) pictures; $(cat $data/runs/shot-$label/run.out | grep -cE 'unhandled|WATCHDOG: kernel') watchdog/unhandled"
done
