#!/usr/bin/env bash
# larp-warm.sh until the world is drawn and nothing is being made for 3 frame lines, then ends the run
# (TERM to the scope). Usage: warm-until-world.sh [cap seconds]   (environment as for larp-run.sh)
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
w=$data/runs/warm-final/run.out
rm -f "$w"   # else the previous run's Log line is read before larp-warm.sh clears it
LARP_GLCACHE_NO_RESTORE=1 "$bench_dir"/larp-warm.sh "${1:-3600}" &
warm=$!
until L=$(grep -m1 '^Log: ' "$w" 2>/dev/null | cut -c6-) && [[ -n $L ]]; do sleep 2; done
echo "log $L"
while [[ -d /proc/$warm && $(cut -d" " -f3 /proc/$warm/stat 2>/dev/null) != Z ]]; do
  last=$(sed 's/\x1b\[[0-9;]*m//g' "$L" | grep 'fps,' | tail -3)
  dr=$(tail -1 <<<"$last" | grep -oE '[0-9]+ draws/frame' | grep -oE '[0-9]+')
  if [[ $(grep -cE '\(0 being made\)' <<<"$last") == 3 && ${dr:-0} -gt 1000 ]]; then
    echo "in the world, nothing being made: $(tail -1 <<<"$last" | cut -c30-150)"
    sleep 30
    # A clean end (larp-run.sh's LARP_EXIT_FILE), so the driver closes its cache; KILL after 90 s.
    touch "$data/exit-now"
    for _ in $(seq 90); do systemctl --user list-units --type=scope --no-legend | grep -q 'larp-run-' || break; sleep 1; done
    systemctl --user list-units --type=scope --no-legend | grep -q 'larp-run-' && echo "no clean end in 90 s; killing"
    systemctl --user list-units --type=scope --no-legend | grep -o 'larp-run-[0-9]*\.scope' |
      while read -r u; do systemctl --user kill --signal=KILL "$u"; done
    break
  fi
  sleep 20
done
wait $warm
echo "crash reports: $(grep -c 'unhandled exception' "$L")"
# Snapshot the variant's driver cache folder (larp-run.sh restores it before each later run).
dc=$(grep -m1 '^driver cache: ' "$w" | cut -d' ' -f3)
if [[ -n $dc && -d $dc ]]; then sleep 5; rm -rf "$dc.snap"; cp -a --reflink=always "$dc" "$dc.snap" && echo "snapshot: $dc.snap ($(du -sh "$dc.snap" | cut -f1))"; fi
