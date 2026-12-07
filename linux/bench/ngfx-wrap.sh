#!/usr/bin/env bash
# LARP_WRAP for Nsight Graphics' GPU Trace. ngfx wants --exe/--args, and the game's path has spaces,
# so the command this is given (wine larp.exe run ...) goes into a launcher script. ngfx launches it
# detached (its layer injected), and after NGFX_START_MS attaches to larp.exe itself: attaching at
# launch takes the first wine64-preloader, one of Wine's helper processes that never presents.
# Stays until the game exits, so larp-run.sh's watchdog and timer stay up for the whole run.
# Clocks: --set-gpu-clocks unaltered on BOTH the launch and the trace step (a launch alone locked it, 2026-12-06; its default, base, locks the card at 1260 MHz and a session that
# ends badly leaves it locked until `sudo nvidia-smi -rgc`).
# NGFX_OUT: output folder; NGFX_NO_TRACE=1: launch only; NGFX_START_MS: attach after launch (ms); NGFX_FRAMES: frames traced.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"
out=${NGFX_OUT:?NGFX_OUT}; mkdir -p "$out"
inner=$out/launch.sh
# ngfx's detached launch drops the game's stdio: the launcher writes it to a file, streamed here.
log=$out/game.log; : > "$log"
{ echo '#!/usr/bin/env bash'; printf 'exec'; printf ' %q' "$@"; printf ' >> %q 2>&1\n' "$log"; } > "$inner"
chmod +x "$inner"
"$ngfx" --activity "GPU Trace Profiler" --launch-detached --set-gpu-clocks unaltered --exe "$inner" --dir "$PWD" > "$out/launch.log" 2>&1
tail -n +1 -F "$log" 2>/dev/null & streamer=$!
trap 'kill $streamer 2>/dev/null' EXIT
game() { pgrep -f '^Z:.*larp\.exe run' | head -1; }
for _ in $(seq 60); do [[ -n $(game) ]] && break; sleep 1; done
pid=$(game); [[ -n $pid ]] || { echo "ngfx-wrap: larp.exe never started" >&2; exit 1; }
echo "ngfx-wrap: larp.exe is pid $pid; tracing after $(( ${NGFX_START_MS:-160000} / 1000 )) s"
sleep $(( ${NGFX_START_MS:-160000} / 1000 ))
# NGFX_NO_TRACE=1: only launch with the layer in (to see how the game runs under it).
[[ -z ${NGFX_NO_TRACE:-} ]] && kill -0 "$pid" 2>/dev/null && "$ngfx" --activity "GPU Trace Profiler" --attach-pid "$pid" --output-dir "$out" \
  --set-gpu-clocks unaltered --start-after-ms 0 --limit-to-frames "${NGFX_FRAMES:-3}" --max-duration-ms 2000 --auto-export ${NGFX_EXTRA:-} \
  > "$out/trace.log" 2>&1
echo "ngfx-wrap: trace step ended ($(tail -1 "$out/trace.log" 2>/dev/null))"
while kill -0 "$pid" 2>/dev/null; do sleep 2; done
