#!/usr/bin/env bash
# GPU-time A/B: one LARP_CARD_TIMES run per variant (warm caches assumed: warm-until-world.sh first),
# then per variant the mean GPU time of the first 20 in-world card-time windows (the opening cutscene,
# aligned from where the world appears) and of the 7 after, plus in-world ms/frame.
# Usage: card-ab.sh label=ENV... (e.g. plain=LARP_X=0 "base=LARP_HOST_F16=0 LARP_HOST_MINMAX=0 LARP_PLAIN_LEGACY_MUL=0")
# CARD_SECONDS: run length (default 240).
# CARD_LOG_EXTRA: more LARP_LOG targets for these runs, comma-separated (e.g. larp_gpu::rt=info).
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
cd "$bench_dir"
for spec in "$@"; do
  label=${spec%%=*}; envs=${spec#*=}
  env $envs LARP_CARD_TIMES=1 LARP_LOG="warn,larp_gpu::host=info,larp_gpu::cardzones=info${CARD_LOG_EXTRA:+,$CARD_LOG_EXTRA}" \
    LARP_RUN_SECONDS=${CARD_SECONDS:-240} LARP_ENTER_AFTER=60 ./larp-capped-run.sh card-$label >/dev/null 2>&1
done
for spec in "$@"; do
  label=${spec%%=*}; f=$data/runs/card-$label/run.out; L=$(grep -m1 '^Log: ' "$f" | cut -c6-)
  clean=$(sed 's/\x1b\[[0-9;]*m//g' "$L")
  echo "== $label: queue $(grep 'fps,' <<<"$clean" | grep -oE '\([0-9]+ being made\)' | grep -oE '[0-9]+' | sed -n '1p;3p;6p' | tr '\n' ' ')(a cold run stays high); $(grep -cE 'WATCHDOG: kernel|unhandled' "$f" "$L" | awk -F: '{s+=$2} END{print s+0}') watchdog/unhandled"
  grep 'the card.s time by what ran' <<<"$clean" | grep -oE 'graphics queue [0-9.]+' | awk '{t=$3} t>10 {n++; if(n<=20) s+=t; else if(n<=27) s2+=t} END{printf "   GPU ms/frame: cutscene (20 windows) %.2f, next 7 %.2f (%d windows)\n", (n?s/(n<20?n:20):0), (n>20?s2/(n-20<7?n-20:7):0), n}'
  grep 'fps,' <<<"$clean" | grep -oE '[0-9.]+ ms/frame|[0-9]+ draws/frame' | paste - - | awk '$3+0>1000 {n++; s+=$1; a[n]=$1} END {asort(a); printf "   in-world ms/frame: mean %.1f, median %.1f (%d lines)\n", n?s/n:0, n?a[int((n+1)/2)]:0, n}'
done
