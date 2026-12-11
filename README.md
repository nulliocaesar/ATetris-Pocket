# Atari Tetris for Analogue Pocket

[![Build](https://github.com/nulliocaesar/ATetris-Pocket/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/nulliocaesar/ATetris-Pocket/actions/workflows/build.yml)

An [openFPGA](https://www.analogue.co/developer) core for the Analogue Pocket that recreates the **Tetris** arcade board by Atari Games (1988).

It is a port of the [MiSTer Atari Tetris core](https://github.com/MiSTer-devel/Arcade-ATetris_MiSTer) by MiSTer-X. The game logic is MiSTer-X's; this project adds the Pocket integration: clocks, video and audio output, ROM loading, controls, settings and high score saves.

## Features

- Original 336×240 video at ~60 Hz, with 2× POKEY sound
- One or two players (player 2 on the second controller in the dock)
- High score table saved to the SD card when you quit
- Pause button, and optional pause while the Pocket menu is open
- Diagonal input filter for the D-pad (same options as MiSTer)
- Self-test (service) mode

## Status

Everything above has been tested on a Pocket in handheld mode. Two-player mode and docked (HDMI) output haven't been tested on hardware yet. Reports from dock owners are welcome.

Found a bug? See [Reporting issues](#reporting-issues).

## Installation

1. Download the latest `nulliocaesar.ATetris_<version>_<date>.zip` from [Releases](https://github.com/nulliocaesar/ATetris-Pocket/releases).
2. Extract it to the root of your Pocket's SD card. It adds `Cores/nulliocaesar.ATetris/`, `Platforms/atetris.json` (+ image) and `Assets/atetris/`.
3. Build `atetris.rom` (see below) and copy it to `Assets/atetris/common/` on the SD card.
4. On the Pocket: **openFPGA → Arcade → Tetris (Atari)**.

## ROM

ROMs are not included. You need the MAME ROM set **`atetris`** (`atetris.zip`). The core uses a single 128 KB file, `atetris.rom`: the CPU ROM followed by the character ROM.

| File | Expected checksum |
|---|---|
| `atetris.zip` (MAME set) | SHA-1 `2c2dfad6d04b23486a53b576099b9b01b7e133f9` |
| `atetris.rom` (result) | SHA-1 `008b20d9027e90d4f36bce0917e7f20154a1119f`, MD5 `a0c77ec919e7958798ce6ca999df4f85` |

Other dumps of the zip may have a different SHA-1 and still be fine. The checksum of the resulting `atetris.rom` is what matters.

### With ORCA (recommended)

Like other openFPGA arcade cores, this repo ships a ROM recipe (the MRA) for [ORCA](https://github.com/opengateware/tools-orca), the Open ROM Conversion Assistant:

1. Copy `atetris.zip` to `pkg/rom-recipes/roms/`.
2. Run `pkg/rom-recipes/tools/make_roms.sh` (macOS/Linux) or `make_roms.ps1` (Windows).
3. The ROM is written to `pkg/rom-recipes/Assets/atetris/common/atetris.rom`, and the script checks it against `checklist.sha1`.

### By hand

The ROM is just two files from the zip joined together, in this order:

```sh
(unzip -p atetris.zip 136066-1100.45f; unzip -p atetris.zip 136066-1101.35a) > atetris.rom
md5 atetris.rom      # macOS; use md5sum on Linux. Expect a0c77ec919e7958798ce6ca999df4f85
```

## Controls

| Pocket | Game |
|---|---|
| D-pad left / right | Move |
| D-pad down | Drop |
| A or B | Rotate |
| Start | Rotate. The original has no start button: rotate starts a game after a coin. |
| Select | Insert coin |
| X | Pause / resume |

Controller 1 (the Pocket itself, or the first dock controller) is player 1. The second dock controller is player 2.

## Settings

Under **Core Settings** in the Pocket menu:

| Setting | Description |
|---|---|
| Diagonal | How the D-pad handles two directions at once: Default, Change Direction (newest press wins), Keep Direction (first press wins), Vertical, Horizontal, Stop (ignore both). Same options as the MiSTer core. |
| Pause When Menu Open | Pause the game while the Pocket menu is open (default on). |
| Self-Test | Restart into the arcade board's test mode; turn off to restart into the game. Not saved between launches. |

Sound is muted while the game is paused.

## High scores

The high score table (the board's 512-byte NVRAM) is saved to `Saves/atetris/nulliocaesar.ATetris/Tetris.sav` when you quit the core, and loaded the next time you start it. The file is the same size and layout as the MiSTer core's NVRAM save.

## Building from source

The core targets Quartus Prime 18.1 Lite (device 5CEBA4F23C8). Every push and pull request is built by GitHub Actions in the [`raetro/quartus:pocket`](https://hub.docker.com/r/raetro/quartus) container (see `.github/workflows/build.yml`), which uploads the SD-card tree as an artifact. The build fails if any timing requirement is not met.

To release version `X.Y.Z`:

1. Set `version` (`X.Y.Z`) and `date_release` in `pkg/pocket/Cores/nulliocaesar.ATetris/core.json`.
2. Write the release notes in `.github/release-notes/vX.Y.Z.md`. Keep the "Source and license" section from the previous notes, with the new tag.
3. Merge to `main`, then tag and push: `git tag vX.Y.Z && git push origin vX.Y.Z`.

The tag build checks both files, then publishes a GitHub Release with the SD-card zip `nulliocaesar.ATetris_<version>_<date>.zip` and those notes.

To build locally with Quartus 18.1:

```sh
cd src/fpga && quartus_sh --flow compile ap_core
scripts/package.sh src/fpga/output_files/ap_core.rbf release   # SD-card tree in release/
```

Layout:

- `src/fpga/core/atetris/`: game RTL from the MiSTer core
- `src/fpga/core/core_top.v`: Pocket integration (clocks, ROM loading, video, audio, inputs, settings, NVRAM)
- `pkg/pocket/`: core definition files, platform and assets for the SD card
- `pkg/rom-recipes/`: MRA, checksums and ORCA scripts
- `scripts/`: packaging, bitstream bit-reversal, and the generator for the icon and platform image

## Reporting issues

Use the [issue forms](https://github.com/nulliocaesar/ATetris-Pocket/issues/new/choose). Check your ROM checksum first. Don't post ROMs, links to them, or requests for them. Pull requests are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

- **MiSTer-X** ([MrX-8B](https://github.com/MrX-8B)): the Atari Tetris core (`FPGA_ATetris.v`, `ATARI_SLAPSTIK1.v`, `DPRAMs.v`, `HVGEN`)
- **T65** 65xx-compatible CPU: Daniel Wallner, Mike Johnson, Wolfgang Scherr, Morten Leikvoll
- **POKEY**: Mark Watson
- **Diagonal input filter (fourWay)**: Eniva ([fpga-controls](https://github.com/eniva/fpga-controls))
- **MRA**: Bruno Silva ([@eubrunosilvapt](https://twitter.com/eubrunosilvapt))
- **Analogue**: the openFPGA framework and [core template](https://github.com/open-fpga/core-template)
- **openGateware**: the packaging and ROM recipe conventions this core follows, and ORCA

## License

Copyright (c) 2019 MiSTer-X (the game core); copyright (c) 2026 nulliocaesar (the Analogue Pocket port).

This project is released under the **GNU General Public License v3.0 or later** (see [`LICENSE`](LICENSE)). The Pocket port's own files carry `SPDX-License-Identifier: GPL-3.0-or-later` headers. `FPGA_ATetris.v` was changed for the port, and its header says what changed. Some included components have their own terms:

| Component | Path | License |
|---|---|---|
| POKEY (Mark Watson) | `src/fpga/core/atetris/Pokey/` | **Non-commercial use only.** Commercial use or sale, in source, binary or derived form, needs the author's explicit permission. |
| fourWay (Eniva) | `src/fpga/core/atetris/fourWay/` | GPLv2 or later (see `fourWay/LICENSE`) |
| T65 | `src/fpga/core/atetris/t65/` | BSD-style (see the file headers) |
| Analogue Pocket Framework | `src/fpga/apf/` | Analogue's APF license / EULA, not GPL (see the file headers) |
| Analogue core-template files | `core_bridge_cmd.v`, `pin_ddio_clk.*`, and the starting point of `core_top.v` | Provided by Analogue for building Pocket cores ([core-template](https://github.com/open-fpga/core-template)) |

**No commercial use.** Because the POKEY sound core is licensed for non-commercial use only, the compiled core (the bitstream and the release zip) as a whole may not be used commercially or sold without Mark Watson's permission. This applies even though the rest of the project is GPL.

Tetris is a trademark of The Tetris Company. This project is not affiliated with The Tetris Company, Atari Games or Analogue. No ROMs are included.
