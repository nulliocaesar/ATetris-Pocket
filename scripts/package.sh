#!/usr/bin/env bash
# Assemble the SD-card release tree for the Analogue Pocket.
#
# Usage: scripts/package.sh <ap_core.rbf> <output_dir>
#
# Produces:
#   <output_dir>/Cores/<CORE_ID>/   core definition JSONs, info.txt, icon.bin, bitstream.rbf_r
#   <output_dir>/Platforms/         platform JSON(s) and _images/
#   <output_dir>/Assets/            (only if dist/assets has content)
#
# The core ID is set once here so it is easy to rename.
set -euo pipefail

CORE_ID="${CORE_ID:-nulliocaesar.ATetris}"

RBF="${1:?usage: $0 <ap_core.rbf> <output_dir>}"
OUT="${2:?usage: $0 <ap_core.rbf> <output_dir>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

CORE_DIR="$OUT/Cores/$CORE_ID"
rm -rf "$OUT"
mkdir -p "$CORE_DIR" "$OUT/Platforms"

# Core definition files (template layout: they live in the repo root).
for f in audio.json core.json data.json input.json interact.json \
         variants.json video.json info.txt; do
    cp "$ROOT/$f" "$CORE_DIR/"
done
cp "$ROOT/dist/icon.bin" "$CORE_DIR/"

python3 "$ROOT/scripts/reverse_bits.py" "$RBF" "$CORE_DIR/bitstream.rbf_r"

# Platform metadata and graphics.
cp -R "$ROOT/dist/platforms/." "$OUT/Platforms/"

# Assets (ROM instance JSONs etc.), skipping placeholder files.
if find "$ROOT/dist/assets" -type f ! -name '.keep' ! -name '.gitkeep' | grep -q .; then
    mkdir -p "$OUT/Assets"
    cp -R "$ROOT/dist/assets/." "$OUT/Assets/"
    find "$OUT/Assets" \( -name '.keep' -o -name '.gitkeep' \) -delete
fi

echo "Release tree:"
find "$OUT" -type f | sort
