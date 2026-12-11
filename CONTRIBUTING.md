# Contributing

Thanks for helping with Atari Tetris for the Analogue Pocket. Bug reports, hardware test results and pull requests are all welcome.

## Reporting bugs

Use the [bug report form](https://github.com/nulliocaesar/ATetris-Pocket/issues/new/choose). Before you file:

- Check that your `atetris.rom` has MD5 `a0c77ec919e7958798ce6ca999df4f85` (see the [README](README.md#rom)). A wrong ROM causes most "doesn't boot" or "garbled graphics" problems.
- Make sure you're on the latest release and Pocket firmware.
- If the same bug happens in the MiSTer core or in MAME, it's probably in the game logic or the original game. Game-logic bugs belong upstream in [Arcade-ATetris_MiSTer](https://github.com/MiSTer-devel/Arcade-ATetris_MiSTer).

**No ROMs.** Don't post ROM files, links to them, or requests for them. Those issues and comments are closed or removed. Pull requests must never add ROM files, not even for testing.

## Pull requests

1. Fork the repo and create a branch from `main`.
2. Make your change. Keep PRs focused on one thing.
3. Open a pull request into `main` and fill in the template.

**Building.** GitHub Actions builds every push and pull request with Quartus Prime 18.1 Lite in a container (see `.github/workflows/build.yml`), so you don't need Quartus installed. Enable Actions on your fork to build your branches there. The build fails if timing isn't met; put the worst slack from the run's timing summary in your PR. To build locally, see [Building from source](README.md#building-from-source).

**Testing.** Changes are tested on a real Pocket before they're merged. If you have one, describe what you tested in the PR. If you don't, say so, and the maintainer will test it.

**Ground rules:**

- Don't edit `src/fpga/apf/`. It's Analogue's framework, under Analogue's license.
- Keep changes to `src/fpga/core/atetris/` (the MiSTer game RTL) to a minimum, so the port stays easy to compare with upstream. Pocket-specific logic goes in `core_top.v` and the other files in `src/fpga/core/`. If you do modify a file you didn't write, add a dated note saying what you changed (GPL-3.0 §5a).
- Follow the openFPGA and [openGateware](https://github.com/opengateware) conventions for packaging (`pkg/pocket/`) and ROM recipes (`pkg/rom-recipes/`).
- Logic that feeds the CPU clock domain must be clocked on PCLK, never MCLK. See the comments in `core_top.v` and `core_constraints.sdc`.

## License of contributions

This project is licensed under the GNU GPL v3.0 or later (see [LICENSE](LICENSE) and the license table in the [README](README.md#license)). By opening a pull request, you agree that your contribution is licensed under the same terms. New source files should start with an `SPDX-License-Identifier: GPL-3.0-or-later` line and your copyright line.

## Code of Conduct

This project follows the [Contributor Covenant](CODE_OF_CONDUCT.md). Be kind and constructive.
