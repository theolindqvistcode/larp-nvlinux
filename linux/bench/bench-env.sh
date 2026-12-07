# Shared settings for the linux/bench scripts (sourced, not run). Personal values (the game's
# folder, a drive to mount) go in ${XDG_CONFIG_HOME:-~/.config}/larp/bench.env, outside the repo:
#   LARP_GAME_DIR_LINUX="/path/to/GTA6.Xbox.v1.0.2.1"   # folder with game_scarlett_master.exe (required)
#   LARP_GAME_MOUNT_LABEL="My Drive"                    # optional: udisks label mounted before a run
# Every default below can be overridden from the environment or that file.
bench_cfg=${LARP_BENCH_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/larp/bench.env}
# shellcheck source=/dev/null
[[ -f $bench_cfg ]] && source "$bench_cfg"
bench_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
larp_repo=$(cd "$bench_dir/../.." && pwd -P)
# Data (caches, logs, runs) and the Proton prefix: outside the repo (.larp-root forbids game output there).
data=${LARP_LINUX_DATA:-$HOME/build/larp-data}
vdata=${LARP_BENCH_PREFIX:-$HOME/build/larp-prefix}
prof=${LARP_BENCH_PROF:-$HOME/build/larp-prof}
proton=${PROTON:?set PROTON (in bench.env) to your Proton folder, e.g. ~/.steam/steam/compatibilitytools.d/GE-Proton10-1}
larp=${LARP_EXE:-${CARGO_TARGET_DIR:-$larp_repo/target}/x86_64-pc-windows-msvc/release/larp.exe}
ngfx=${NGFX:-$HOME/build/nsight-graphics/NVIDIA-Nsight-Graphics-2026.4/host/linux-desktop-nomad-x64/ngfx}
winpath() { printf 'Z:%s' "${1//\//\\}"; }
# The keys file the game reads (LARP_KEYS_FILE lines: `<key> [<hold s> [<after s>]]`).
keys=$data/keys.txt
keys_win=$(winpath "$keys")
ensure_game_mounted() {
  [[ -n ${LARP_GAME_MOUNT_LABEL:-} ]] || return 0
  local dev="/dev/disk/by-label/${LARP_GAME_MOUNT_LABEL// /\\x20}"
  findmnt -no TARGET "$dev" >/dev/null || udisksctl mount -b "$dev" >/dev/null
}
