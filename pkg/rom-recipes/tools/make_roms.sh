#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 nulliocaesar
# Build atetris.rom from the MAME ROM set with ORCA (Open ROM Conversion
# Assistant): https://github.com/opengateware/tools-orca
#
#   1. Put atetris.zip (MAME set "atetris") in pkg/rom-recipes/roms/
#   2. Run this script (from any directory)
#   3. Copy Assets/atetris/common/atetris.rom to the same path on your SD card
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
XML="$BASE/xml"
ROMS="$BASE/roms"
ASSETS="$BASE/Assets/atetris/common"

if ! command -v orca >/dev/null 2>&1; then
    echo "error: 'orca' not found. Get it from https://github.com/opengateware/tools-orca" >&2
    exit 1
fi

find "$XML" -name '*.mra' | while read -r mra; do
    echo "Processing '$mra'"
    orca -z "$ROMS" -O "$ASSETS" "$mra"
done

echo "Checking result..."
(cd "$ASSETS" && shasum -a 1 -c checklist.sha1)
echo "Done. Copy Assets/atetris/common/atetris.rom to your SD card."
