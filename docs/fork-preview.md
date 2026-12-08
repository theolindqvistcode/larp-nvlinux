# Linux/NVIDIA preview: what's different and how to report

This fork is based on LarpCity's `main` (v1.2.5 and later) with its Linux port (`release/linux-v1.2.4`,
`linux-test`), plus changes aimed at
NVIDIA cards under Proton. It's a **preview**: so far it has been tested on one machine (RTX 3080
12 GB, NVIDIA driver 620.x, Proton). Reports from other hardware are what it needs most.

**Report bugs in this fork's own Issues, not upstream LarpCity's.** Their code is different and
they can't act on reports about this one.

Install and run it the same way as upstream's Linux port: see [linux.md](linux.md).

## What's different

| Change | Where it applies | Turn it off / change it |
|---|---|---|
| Faster shader math: f16 rounding, min/max and the console's "legacy" multiply use the GPU's native forms. About 17% less GPU time in the opening cutscene. | NVIDIA under Wine/Proton only | `LARP_PLAIN_LEGACY_MUL=0` (most likely to matter), `LARP_HOST_MINMAX=0`, `LARP_HOST_F16=0` |
| Half-precision NaNs left as the GPU makes them, which halves the registers of packed half-precision shaders. About 1 to 1.5 ms less GPU time a frame. | NVIDIA under Wine/Proton only | `LARP_HOST_F16_NAN=0` |
| Automatic streaming budget, at most 3000 MB, on any VRAM size. The game's own budget (about 6 GB) makes the NVIDIA kernel driver fail GPU mappings under Wine and kills the game (sometimes the whole PC). | Discrete NVIDIA under Wine | `--stream-budget <MB>` overrides it |
| Smaller full-size buffers for ray tracing and streamed geometry (about 300 MB less VRAM). | NVIDIA under Wine (where reserved buffers are off) | `LARP_RT_POSITIONS_MB=<MB>` (default 384), `LARP_PIECES_WHOLE_MB=<MB>` (default 64) |
| NVIDIA shader disk cache allowed to 20 GB. Driver 620.85 otherwise trims it to about 1 GB, and every launch recompiles shaders. | NVIDIA, `linux/run.sh` | `__GL_SHADER_DISK_CACHE_SIZE=<bytes>` |

AMD, Intel and native Windows behave as upstream does.

## If something looks wrong

- **Lighting glitches: black or flashing pixels, NaN "holes", wrong water or fog.** Run with
  `LARP_PLAIN_LEGACY_MUL=0`, then `LARP_HOST_F16_NAN=0`. If either fixes it, please report the
  scene. These are the two changes that aren't bit-exact.
- **Ray-traced shadows missing in some areas.** The log will say `the positions' pool is full`.
  Try `LARP_RT_POSITIONS_MB=512` and report it.
- **Game dies after a few minutes, or the PC freezes.** Check the kernel log for NVRM errors:

  ```bash
  journalctl -k -b -1 | grep NVRM
  ```

  (`-b -1` is the previous boot, after a freeze; use `-b 0` if the PC kept running.)
  `intermapRegisterDmaMapping: Failed to insert new mapping node` means the streaming budget is
  still too high for your card: try `--stream-budget 2000` and report it.
- **Stutter on every launch.** Shaders are being recompiled. Make sure you start through
  `linux/run.sh`; check that its `gl-shader-cache` folder keeps growing past 1 GB.

## What to include in a report

1. GPU model and VRAM, driver version (`nvidia-smi` or `cat /proc/driver/nvidia/version`), Proton
   version, distro and kernel.
2. The logs: `larp.exe zip-logs` (see [environment-variables.md](environment-variables.md)).
   The log also records which of the changes above were on: look for `host float forms`,
   `pool budget lowered` and `whole buffers:`.
3. Any NVRM lines from the kernel log (above).
4. What you changed from the defaults, including any of the settings above.
5. Where in the game it happened and whether it happens every time.

Reports that something **works** on hardware other than an RTX 3080 are useful too, especially
for AMD (to confirm nothing changed there), 8 GB and 16 GB+ NVIDIA cards, RTX 20/40/50 series,
and Steam Deck / Legion Go.
