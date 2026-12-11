#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 nulliocaesar
# Assemble the SD-card release tree for the Analogue Pocket.
#
# Usage: scripts/package.sh <ap_core.rbf> <output_dir>
#
# Copies pkg/pocket/ (openGateware layout) and adds the bit-reversed bitstream:
#   <output_dir>/Cores/<CORE_ID>/      core definition JSONs, info.txt, icon.bin, bitstream.rbf_r
#   <output_dir>/Platforms/            platform JSON and _images/
#   <output_dir>/Assets/<platform>/    instance JSONs, and common/ for the user's ROMs
#
# The core ID is set once here so it is easy to rename.
set -euo pipefail

CORE_ID="${CORE_ID:-nulliocaesar.ATetris}"

RBF="${1:?usage: $0 <ap_core.rbf> <output_dir>}"
OUT="${2:?usage: $0 <ap_core.rbf> <output_dir>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/pkg/pocket"

if [ ! -d "$SRC/Cores/$CORE_ID" ]; then
    echo "error: $SRC/Cores/$CORE_ID not found" >&2
    exit 1
fi

rm -rf "$OUT"
mkdir -p "$OUT"
cp -R "$SRC/." "$OUT/"
# .png files are editable previews of the .bin images; the Pocket only uses the .bin.
find "$OUT" -name "*.png" -delete

python3 "$ROOT/scripts/reverse_bits.py" "$RBF" "$OUT/Cores/$CORE_ID/bitstream.rbf_r"

echo "Release tree:"
find "$OUT" | sort | sed "s|^$OUT/||"
