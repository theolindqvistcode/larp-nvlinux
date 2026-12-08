# larp-nvlinux

A fork of [LarpCity](https://github.com/larpcity/larp)'s Linux branch, tuned for **NVIDIA GPUs
under Linux / Proton**. LarpCity is a compatibility layer, based on
[VIctory](https://github.com/Marvisak/VIctory), that runs an Xbox Series title natively from files
the user supplies.

**This repository contains no game files, code or assets.** You need your own copy of the game.
It is not affiliated with or endorsed by the game's developer or publisher, or by NVIDIA.

> **Preview.** So far it has been tested on one machine: RTX 3080 12 GB, NVIDIA driver 620.x,
> Proton. Reports from other hardware, working or not, are what it needs most. See
> **[docs/fork-preview.md](docs/fork-preview.md)**.

## What's different from LarpCity

| Change | Effect |
|---|---|
| Native GPU forms for f16 rounding, min/max and the console's legacy multiply (NVIDIA under Wine only) | About 17% less GPU time in the opening cutscene |
| Half-precision NaNs left as the GPU makes them (NVIDIA under Wine only) | About 1 to 1.5 ms less GPU time a frame |
| Automatic stream budget on NVIDIA under Wine at any VRAM size (at most 3000 MB) | Avoids the NVIDIA kernel driver's `intermapRegisterDmaMapping` failure that kills the game, or the PC |
| Smaller full-size ray tracing and geometry buffers | About 300 MB less VRAM |
| NVIDIA shader disk cache allowed to 20 GB in `linux/run.sh` | No recompiling every launch on driver 620.85+ |
| `linux/bench/` | Scripts for timed runs, shader warms, and GPU-time and picture A/B comparisons |

Every change to the game's behaviour can be turned off; [docs/fork-preview.md](docs/fork-preview.md) lists how. On AMD,
Intel and native Windows it behaves as upstream does.

## Getting it running

**Easiest:** download the latest package from [Releases](../../releases) (no GitHub login
needed), extract it, and run:

```bash
./linux/setup.sh
./linux/run.sh /path/to/game/game_scarlett_master.exe
```

The package has a prebuilt `bin/larp.exe` from GitHub Actions, so you don't need Rust or a
build. [docs/linux.md](docs/linux.md) lists the requirements per distro.

**From source:** clone this repository and build first:

```bash
./linux/build.sh --install-toolchain
./linux/setup.sh
./linux/run.sh /path/to/game/game_scarlett_master.exe
```

Builds of every push to `main` are also on the [Actions](../../actions) page, under
**Artifacts** (`larp.exe` only; downloading needs a GitHub login).

The first run compiles tens of thousands of shaders. That takes a while once; later launches
reuse the NVIDIA driver's shader cache.

## Reporting bugs

Report in **this repository's [Issues](../../issues)**, not upstream LarpCity's. Their code is
different and they can't act on reports about this one. The bug template asks for:

- GPU and VRAM, NVIDIA driver, Proton version, distro and kernel;
- the logs from `larp.exe zip-logs` (your username is stripped);
- any `NVRM` lines from `journalctl -k`, if the game died or the PC froze;
- whether turning off this fork's changes helps.

Pull requests are welcome. [CodeRabbit](https://coderabbit.ai) reviews each non-draft pull request into `main`
automatically (comment `@coderabbitai review` to ask again); its comments are suggestions, not a requirement to merge.

## Documentation

Upstream's docs apply unless the fork notes say otherwise:
[setup and quick start](docs/setup-and-quickstart.md), [Linux](docs/linux.md),
[environment variables](docs/environment-variables.md),
[troubleshooting](docs/troubleshooting-and-crashes.md), [FAQ](docs/faq.md),
[controls](docs/controls-and-input.md).

---

## Credits, Contributors & License

### This fork
Based on LarpCity's `main` (v1.2.5 and later, at `6e1c82a2`) with its Linux port (`release/linux-v1.2.4`,
`linux-test`). All credit for the layer itself goes to the people
below; this fork only adds the NVIDIA/Linux changes listed above.

### Upstream Foundations
- **CNF (`larp` commit `1c2a608`, `GPL-3.0-or-later`)** — original `larp` base preserved untouched on the [`stock-original`](https://github.com/larpcity/larp/tree/stock-original) branch.
- **[VIctory](https://github.com/Marvisak/VIctory)** by Marvisak and contributors (`GPL-3.0-or-later`).
- **[Darner](https://github.com/tyr0nsur/Darner)** and contributors (`GPL-3.0-or-later`) for DualSense HID, button prompts, `nv-profile`, HDR10, exposure, AMD `amdxc64` fixes, phone audio, direct mouse camera, and Z-ROX controller hold.
- **[XCL](https://github.com/ivall/xcl)** by ivall and contributors (`GPL-2.0-only`) as behavioral reference.

### Community Contributors & Maintainers
Huge thanks to everyone whose PRs, debugging, DRED/RGD captures, and hardware testing made LarpCity possible:
- **Core Reviewers, GPU, Shaders, Memory & Stability:** `@vanya890`, `@ZerefDragnee1l`, `@Kal0s-design`, `@weidana678-star`, `@snakeed`, `@erdtreefaithful`, `@yyc160`, `@kadiratesdev`, `@ambrosia-works`, `@Lakanya`, `@smacket-dev`, `@prikhi`, `@SteamEngineAmur`, `@ExzoTikStyle`, `@unluckiestly`, `@mikakod`, `@az1111mb`, `@HolyRoses`, `@DriifterSelf`, `@Logan1h`, `@iws322112`, `@rtho782`, `@kirksw`, `@talfour`, `@Sans0001010`, `@owsware`, `@Bud-Open`, **Mitto** (`drawn-pipelines.txt` hot-PSO residency design).
- **AMD RDNA Debugging, Live-Quads Breakthrough & Community Forks:** `@Dyll-Dot`, `@Skilletz-ttv`, `@Spo7ty`, `@iceboerg00` (`larp-amd`), `@Bov3rs` (`larp-amd`), `@Zelbrad` (`VIda-LARP`), `@StormicK` (`larp-amd-linux`), `@MrStuffnStuff` ([`MrStuffnStuff/larp-amd-linux`](https://github.com/MrStuffnStuff/larp-amd-linux)).
- **Linux / SteamOS / Proton:** `@cadae`, `@r32601366`.
- **Controls, Input, Ultrawide, UI & Localisation:** `@greedtv92`, `@IndianStalker`, `@Kassadd`, `@860776819`, `@Logard0`, `@Lynat1k`, `@Wraithstalker90`, `@H-Bole`, `@Magn-coder`, `@SheppardX`, `@Omnicrash`, `@compl3xity1337`.
- **Fluxer Community Moderators:** **Xinsys** (`Xinsys#6772`) and **NotPecunia** (`9soqko#7988`).

Licensed under **GPL-3.0-or-later**. See [LICENSE](LICENSE).

