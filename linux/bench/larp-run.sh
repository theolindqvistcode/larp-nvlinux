#!/usr/bin/env bash
# One larp run for measuring under Proton, with run safety: a capped systemd scope, an NVRM watchdog
# and a LARP_RUN_SECONDS timer that asks larp to end cleanly (LARP_EXIT_FILE) before killing it.
# Usage: larp-run.sh [run|cmd ARGS...]   Extra LARP_* switches from the environment.
# Paths and personal settings: bench-env.sh.
set -euo pipefail
# shellcheck source=bench-env.sh
source "$(dirname "${BASH_SOURCE[0]}")/bench-env.sh"

mode=${1:-run}; shift || true
repo=$larp_repo
game_dir=${LARP_GAME_DIR_LINUX:?set LARP_GAME_DIR_LINUX (the game folder) in bench.env, see bench-env.sh}

# Default: v3.2 (LARP_VKD3D= empty for Proton's own, then also LARP_LOOP_SHAPE=1 and the lists).
v32=${LARP_VKD3D_DEFAULT:-$HOME/build/vkd3d-proton-3.2-dl/vkd3d-proton-3.2/x64}
if [[ -z ${LARP_VKD3D+set} && -f $v32/d3d12core.dll ]]; then
  export LARP_VKD3D=$v32 LARP_LOOP_SHAPE=${LARP_LOOP_SHAPE:-0}
  export LARP_REPLACE_SKIP_FILE=${LARP_REPLACE_SKIP_FILE:-/dev/null} LARP_LEAVE_OUT_FILE=${LARP_LEAVE_OUT_FILE:-/dev/null}
  export LARP_CACHE_LINUX=${LARP_CACHE_LINUX:-$data/cache-v32}
fi

mkdir -p "$data/cache" "$data/data" "$data/logs"
export STEAM_COMPAT_DATA_PATH=$vdata/pfx
export STEAM_COMPAT_CLIENT_INSTALL_PATH=${STEAM_COMPAT_CLIENT_INSTALL_PATH:-$vdata}
export WINEPREFIX=$vdata/pfx/pfx
export WINEDLLOVERRIDES="d3d12,d3d12core,dxgi,d3d11,d3d10core,nvapi64,nvapi=n,b;d3dcompiler_47=n${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"
export WINEESYNC=1 WINEFSYNC=1
export WINEDEBUG=${WINEDEBUG:--all}
export VKD3D_DEBUG=${VKD3D_DEBUG:-warn}
wine=$proton/files/bin/wine
wineserver=$proton/files/bin/wineserver

export LARP_GAME_DIR="$(winpath "$game_dir")"
# LARP_CACHE_LINUX: another cache folder (cache-shaped: translations with LARP_LOOP_SHAPE=1).
export LARP_CACHE_DIR="$(winpath "${LARP_CACHE_LINUX:-$data/cache-shaped}")"
export LARP_DATA_DIR="$(winpath "$data/data")"
# Replacement shaders: build.rs writes them to the larp tree's own target/shader-replace.
replace=${LARP_SHADER_REPLACE_LINUX:-$repo/target/shader-replace}
# Replacements vkd3d-proton's dxil-spirv can't take (ids in $data/replace-skip.txt: the RT shadow
# trace ones make its structurizer recurse until the pipeline worker's stack overflows, the worker
# dies and its pipeline is never made; one gives invalid SPIR-V) are left out of a copy of the
# folder made of links, so larp's own translation of those programs is used instead.
skiplist=${LARP_REPLACE_SKIP_FILE:-$data/replace-skip.txt}   # /dev/null: skip none
if [[ -d $replace && -s $skiplist ]]; then
  linked=$data/shader-replace-linux
  rm -rf "$linked"; mkdir -p "$linked"
  for f in "$replace"/*; do
    grep -qxF "$(basename "$f" | cut -d. -f1)" "$skiplist" || ln -s "$f" "$linked/"
  done
  replace=$linked
fi
[[ -d $replace ]] && export LARP_SHADER_REPLACE="$(winpath "$replace")"
# Programs vkd3d-proton's dxil-spirv crashes on (or larp can't translate), kept out of every run:
# one id per line in $data/leave-out.txt (LARP_LEAVE_OUT from the environment wins).
leavelist=${LARP_LEAVE_OUT_FILE:-$data/leave-out.txt}   # /dev/null: leave none out
if [[ -z ${LARP_LEAVE_OUT:-} && -s $leavelist ]]; then
  export LARP_LEAVE_OUT=$(grep -oE '^[0-9a-f]{16}' "$leavelist" | paste -sd,)
fi
# LARP_VKD3D=<folder with d3d12.dll, d3d12core.dll>: that vkd3d-proton in place of Proton's, linked beside
# the larp exe run (found there first: d3d12,d3d12core=n,b). Unset: links made here are taken away again.
# (v3.2: ~/build/vkd3d-proton-3.2-dl/vkd3d-proton-3.2/x64; its dxil-spirv takes every shader the
# older one crashed on, so neither replace-skip.txt nor LARP_LOOP_SHAPE is needed with it.)
exe_dir=$(dirname "$larp")
for dll in d3d12.dll d3d12core.dll; do
  if [[ -n ${LARP_VKD3D:-} ]]; then
    [[ -f $LARP_VKD3D/$dll ]] || { echo "LARP_VKD3D: no $dll in $LARP_VKD3D" >&2; exit 2; }
    [[ -e $exe_dir/$dll && ! -L $exe_dir/$dll ]] && { echo "LARP_VKD3D: $exe_dir/$dll is a real file; not replacing it" >&2; exit 2; }
    ln -sfn "$LARP_VKD3D/$dll" "$exe_dir/$dll"
  elif [[ -L $exe_dir/$dll ]]; then
    rm -f "$exe_dir/$dll"
  fi
done
# Comparable runs: 2560x1440 output, no DLSS/FG, 60 fps cap (as larp's run.sh).
export LARP_RESOLUTION=${LARP_RESOLUTION:-2560x1440}
export LARP_FRAME_RATE=${LARP_FRAME_RATE:-60}
export LARP_LOG=${LARP_LOG:-warn,larp_gpu::host=info}
export LARP_NO_ADVISOR=${LARP_NO_ADVISOR:-1}
# Loop shaping for vkd3d-proton's dxil-spirv (LARP_LOOP_SHAPE): without it dxil-spirv
# segfaults on some compute shaders (d3d12core.dll+0x224091).
export LARP_LOOP_SHAPE=${LARP_LOOP_SHAPE:-1}
# NVIDIA's own shader disk cache without its size limit (as larp's linux/run.sh): at the default
# cap (~1 GB, reached by this title) the driver evicts and its compiler (libnvidia-gpucomp) keeps a
# core busy recompiling in the world.
export __GL_SHADER_DISK_CACHE=${__GL_SHADER_DISK_CACHE:-1}
export __GL_SHADER_DISK_CACHE_SKIP_CLEANUP=${__GL_SHADER_DISK_CACHE_SKIP_CLEANUP:-1}
# 620.85 caps the cache at about 1 GiB despite SKIP_CLEANUP (620.73 did not): a warm's
# 80k pipelines need about 5 GB, so ask for room explicitly (bytes).
export __GL_SHADER_DISK_CACHE_SIZE=${__GL_SHADER_DISK_CACHE_SIZE:-21474836480}
# Its own folder, as larp's linux/run.sh: in the shared ~/.cache/nvidia/GLCache any other GL/Vulkan
# program (desktop, browser) trims the whole folder to ~1 GB and deletes this title's cache.
# One folder per larp_shader::SWITCHES setting: the driver's index holds about two variants' pipelines,
# so A/B chains across three switch sets evicted the least recently run one (its run started cold).
switch_key=$(sed -n '/pub const SWITCHES/,/];/p' "$repo/crates/larp-shader/src/lib.rs" |
  grep -oE '"LARP_[A-Z0-9_]+"' | tr -d '"' | while read -r n; do if [[ -n ${!n:-} ]]; then echo "$n=${!n}"; fi; done)
switch_dir=$( [[ $switch_key == "LARP_LOOP_SHAPE=1" ]] && echo default || sha1sum <<<"$switch_key" | cut -c1-12)
export __GL_SHADER_DISK_CACHE_PATH=${__GL_SHADER_DISK_CACHE_PATH:-$data/gl-shader-cache/$switch_dir}
echo "driver cache: $__GL_SHADER_DISK_CACHE_PATH ($(tr '\n' ' ' <<<"$switch_key"))"
# Restore the folder from its snapshot (<folder>.snap, made by warm-until-world.sh after a warm):
# runs end by SIGKILL, and some runs found the driver's cache missing and recompiled everything
# (89% of CPU in libnvidia-gpucomp) though nothing had touched the folder since a warm run. A btrfs
# reflink copy is instant and shares the data. LARP_GLCACHE_NO_RESTORE=1 (warms) keeps the folder.
if [[ -d $__GL_SHADER_DISK_CACHE_PATH.snap && -z ${LARP_GLCACHE_NO_RESTORE:-} ]]; then
  rm -rf "$__GL_SHADER_DISK_CACHE_PATH"
  cp -a --reflink=always "$__GL_SHADER_DISK_CACHE_PATH.snap" "$__GL_SHADER_DISK_CACHE_PATH"
  echo "driver cache restored from its snapshot"
fi
mkdir -p "$__GL_SHADER_DISK_CACHE_PATH"

# Settle first: a run started seconds after one killed by the NVRM watchdog came up cold (NVIDIA's
# compiler rebuilding pipelines whose blobs were on disk) twice; one started after the old game was
# gone and the card's memory freed was warm. Wait (90 s at most) for both.
for _ in $(seq 90); do
  pgrep -f '\\larp\.exe run' >/dev/null || \
    { (( $(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits 2>/dev/null || echo 0) < 2000 )) && break; }
  sleep 1
done
log="$data/logs/larp-$(date +%Y%m%d-%H%M%S)-$mode.log"
{ echo "# mode=$mode"; env | grep -E '^(LARP|VKD3D|PROTON)_' | sort; } > "$log"
echo "Log: $log"
cd "$data"
unit=larp-$mode-$$
capped() {
  systemd-run --user --scope --quiet --unit="$unit" \
    -p MemoryMax="${LARP_MEM_MAX:-20G}" -p MemoryHigh="${LARP_MEM_HIGH:-18G}" -p MemorySwapMax=2G \
    -p CPUWeight=50 -- nice -n 5 "$@"
}
if [[ $mode == run ]]; then
  # Watchdog: any NVRM line ends the run, except the driver refusing a profiler's admin-only register
  # reads (nsys logs 48 of those at every start; they are refusals, not faults),
  # and the driver's own fallback when 2 MB pages of PC memory run out (fragmented RAM: it logs
  # NV_ERR_NO_MEMORY from these sites, then retries with 4 KB pages; NVIDIA bugs 5042223/5299603).
  export VKD3D_CONFIG=${VKD3D_CONFIG-no_upload_hvv}
  export unit wineserver log
  stop='systemctl --user kill --signal=KILL "$unit.scope" 2>/dev/null; "$wineserver" -k 2>/dev/null; true'
  # A clean end first (larp's LARP_EXIT_FILE: blobs written, std::process::exit, so the driver closes
  # its shader cache): a SIGKILL can leave NVIDIA's cache unreadable to the next run. KILL after 60 s.
  export LARP_EXIT_FILE_LINUX=$data/exit-now LARP_EXIT_FILE="$(winpath "$data/exit-now")"
  rm -f "$LARP_EXIT_FILE_LINUX"
  gentle='touch "$LARP_EXIT_FILE_LINUX"; for i in $(seq 60); do systemctl --user is-active -q "$unit.scope" || { echo "ended cleanly after ${i}s" | tee -a "$log" >&2; exit 0; }; sleep 1; done; echo "no clean end in 60 s; killing" | tee -a "$log" >&2; '"$stop"
  setsid bash -c 'journalctl -k -f -n0 -o cat 2>/dev/null | grep --line-buffered NVRM | grep -v --line-buffered "gpuValidateRegOffset_IMPL: User does not have permission to access register offset" | grep -vE --line-buffered "Allocation failed with big page size, retrying with default page size|NV_ERR_NO_MEMORY.*(mem_desc\\.c:1196|system_mem\\.c:555|nv_gpu_ops\\.c:5152)" | grep -m1 --line-buffered . | while read -r line; do
      echo "WATCHDOG: kernel said \"$line\"; killing the game" | tee -a "$log" >&2; '"$stop"'; done' &
  helpers=($!)
  if [[ -n ${LARP_RUN_SECONDS:-} ]]; then
    setsid bash -c 'sleep '"$LARP_RUN_SECONDS"'; echo "WATCHDOG: '"$LARP_RUN_SECONDS"'s up; ending the run" | tee -a "$log" >&2; '"$gentle" &
    helpers+=($!)
  fi
  trap 'for h in "${helpers[@]}"; do kill -- -"$h" 2>/dev/null; done; true' EXIT
fi
case $mode in
  # LARP_WRAP: a command put before wine inside the scope (a profiler: perf record -D ... --).
  # LARP_RUN_ARGS: more `larp run` arguments (e.g. --stream-budget 3000).
  run) capped ${LARP_WRAP:-} "$wine" "$larp" run "$LARP_GAME_DIR\\game_scarlett_master.exe" --console "${LARP_CONSOLE:-series-x}" --execute ${LARP_RUN_ARGS:-} "$@" ;;
  cmd) "$wine" "$larp" "$@" ;;
  *) echo "unknown mode $mode" >&2; exit 2 ;;
esac 2>&1 | tee -a "$log"
