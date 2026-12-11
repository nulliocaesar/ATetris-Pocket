#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 nulliocaesar
"""Reverse the bit order of every byte in a Quartus .rbf.

The Analogue Pocket loads bitstreams as `bitstream.rbf_r`: the raw binary
file Quartus produces, with each byte's bits mirrored (bit 0 <-> bit 7).

Usage: reverse_bits.py <input.rbf> <output.rbf_r>
"""
import sys

TABLE = bytes(int(f"{i:08b}"[::-1], 2) for i in range(256))


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, "rb") as f:
        data = f.read()
    with open(dst, "wb") as f:
        f.write(data.translate(TABLE))
    print(f"{src} -> {dst} ({len(data)} bytes)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
