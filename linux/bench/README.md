# linux/bench: measuring larp under Proton

Scripts for timed, repeatable larp runs on Linux: warming caches, GPU-time A/B comparisons
between translator switches, picture A/B comparisons, and profiler wrappers. They were written
for an NVIDIA card under Proton; the NVRM watchdog and the driver cache handling are NVIDIA-specific.

## Setup

Put your own values in `${XDG_CONFIG_HOME:-~/.config}/larp/bench.env` (outside the repo). That
file is sourced by `bench-env.sh`, which holds every other default:

```bash
LARP_GAME_DIR_LINUX="/path/to/GTA6.Xbox.v1.0.2.1"   # folder with game_scarlett_master.exe (required)
LARP_GAME_MOUNT_LABEL="My Drive"                    # optional: drive label to mount before a run
LARP_EXE="$HOME/build/larp-target/x86_64-pc-windows-msvc/release/larp.exe"  # if not in ./target
PROTON="$HOME/.steam/steam/compatibilitytools.d/GE-Proton10-1"     # the Proton to run with (required)
```

Data (caches, logs, runs) defaults to `~/build/larp-data`, the Proton prefix to
`~/build/larp-prefix`, profiler output to `~/build/larp-prof`.

## Scripts

| Script | What it does |
|---|---|
| `larp-run.sh [run\|cmd ...]` | One run in a capped systemd scope with an NVRM watchdog. `LARP_RUN_SECONDS` asks larp to exit cleanly (`LARP_EXIT_FILE`), then kills after 60 s. `LARP_CONSOLE` picks the console profile (default `series-x`). |
| `larp-capped-run.sh <label>` | A timed run that presses Enter at the title after `LARP_ENTER_AFTER` s. Output in `$data/runs/<label>/`. |
| `warm-until-world.sh [cap s]` | Warms pipelines until the world draws with nothing left to make, ends the run cleanly, then snapshots the driver cache. |
| `card-ab.sh label=ENV...` | GPU-time A/B with `LARP_CARD_TIMES`: cutscene GPU ms/frame per variant (`CARD_SECONDS` run length, `CARD_LOG_EXTRA` more `LARP_LOG` targets). |
| `shot-ab.sh label=ENV...` | Picture A/B: saves in-world frames per variant (`SHOT_EVERY`, `SHOT_SECONDS`). Compare with `tools/shot-diff.py REF TEST [OUT]`. |
| `larp-nsys.sh <label>` | One run under Nsight Systems (`NSYS_DELAY`, `NSYS_DUR`). |
| `larp-ngfx.sh <label>` | One run under Nsight Graphics GPU Trace (via `ngfx-wrap.sh`). Currently hangs larp before its first frame. |

Variants are environment strings, for example:

```bash
./warm-until-world.sh                        # once per variant, with that variant's switches set
./card-ab.sh plain=LARP_X=0 "base=LARP_HOST_F16=0 LARP_HOST_MINMAX=0 LARP_PLAIN_LEGACY_MUL=0"
```

The defaults are larp's fastest translation (`LARP_HOST_F16`, `LARP_HOST_MINMAX`,
`LARP_PLAIN_LEGACY_MUL`, `LARP_HOST_F16_NAN` on), so day to day only that one variant needs a warm: after a driver
update or a larp-shader change. Each other variant costs its own warm and driver cache folder;
delete those folders when the comparison is done.

## Pitfalls these scripts handle

- **Driver cache per switch set.** NVIDIA's shader disk cache holds about two variants. Each
  `larp_shader::SWITCHES` setting gets its own folder under `$data/gl-shader-cache/`, so a
  three-way A/B doesn't evict one variant.
- **Snapshots and clean exits.** A run ended by SIGKILL can leave NVIDIA's cache unusable for the
  next run, which then recompiles every pipeline. Runs end through `LARP_EXIT_FILE`, a warm
  snapshots its folder (btrfs reflink copy), and each later run restores that snapshot first.
- **Settle wait.** A run started seconds after an NVRM-killed run came up cold, so `larp-run.sh`
  waits (90 s at most) until the old game is gone and the card's memory is freed.
- **Rebuilding mid-chain.** The translation cache key covers larp-shader's sources: a rebuild with
  a larp-shader change during a chain invalidates that chain's warms.
- **zsh.** Run variant loops in bash: zsh doesn't split an unquoted `$v` like `A=1 B=1` into words.
- **NVRM mapping errors.** `intermapRegisterDmaMapping: Failed to insert new mapping node` kills
  some runs after about 2.5 minutes, most often runs that save frames. Saving every 32nd frame
  lets most picture runs finish.
- **Nsight Graphics.** Launching through `ngfx` can lock GPU clocks at base; `ngfx-wrap.sh` passes
  `--set-gpu-clocks unaltered`. If clocks stay locked, run `sudo nvidia-smi -rgc` or reboot.
