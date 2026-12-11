#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 nulliocaesar
"""Generate the Pocket core icon and platform image (original pixel art).

Writes a .png (for viewing/editing) and the Pocket .bin for each:
  pkg/pocket/Cores/nulliocaesar.ATetris/icon.{png,bin}    36x36
  pkg/pocket/Platforms/_images/atetris.{png,bin}           521x165

Pocket .bin format: 16 bits per pixel, brightness in the first byte, second
byte 0x00; the image is stored rotated 90 degrees counter-clockwise.

Brightness conventions follow the references that work on hardware:
  - icon.bin: stored as drawn (dark glyph on light background), like the
    core-template's icon.bin.
  - platform image: the .bin is the inverse of the .png, like openGateware's
    platform images (e.g. arcade-galaga's galaga.png / galaga.bin).
Flip INVERT_ICON / INVERT_PLATFORM if one looks wrong on the device.

Usage: python3 scripts/make_images.py   (no dependencies)
"""
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CORE_DIR = os.path.join(ROOT, "pkg/pocket/Cores/nulliocaesar.ATetris")
PLAT_DIR = os.path.join(ROOT, "pkg/pocket/Platforms/_images")

INVERT_ICON = False
INVERT_PLATFORM = True

WHITE, BLACK, SHADE = 255, 0, 96

FONT = {
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "I": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
}


def canvas(w, h, value=WHITE):
    return [[value] * w for _ in range(h)]


def block(img, x0, y0, size):
    """A tile: dark square, 1px lighter inner bevel, 1px gap on the right/bottom."""
    s = size - 1
    for y in range(s):
        for x in range(s):
            edge = x == 0 or y == 0 or x == s - 1 or y == s - 1
            img[y0 + y][x0 + x] = BLACK if edge else SHADE


def draw_cells(img, cells, x0, y0, size):
    for r, row in enumerate(cells):
        for c, ch in enumerate(row):
            if ch == "#":
                block(img, x0 + c * size, y0 + r * size, size)


def platform_image():
    w, h = 521, 165
    img = canvas(w, h)
    word = "TETRIS"
    # Letters joined with a 1-column gap.
    rows = [".".join(FONT[ch][r] for ch in word) for r in range(7)]
    size = 13
    tw, th = len(rows[0]) * size, len(rows) * size
    draw_cells(img, rows, (w - tw) // 2, (h - th) // 2, size)
    return img


def icon_image():
    img = canvas(36, 36)
    size = 10
    # T tetromino, centred: 30 x 20 px
    draw_cells(img, ["###", ".#."], 3, 8, size)
    return img


def write_png(path, img):
    h, w = len(img), len(img[0])
    raw = b"".join(b"\x00" + bytes(row) for row in img)
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9))
            + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(data)


def write_bin(path, img, invert):
    h, w = len(img), len(img[0])
    out = bytearray()
    # Rotated 90 degrees CCW: rows of the output run from the image's
    # rightmost column to its leftmost, each top to bottom.
    for x in range(w - 1, -1, -1):
        for y in range(h):
            v = img[y][x]
            out += bytes((255 - v if invert else v, 0))
    with open(path, "wb") as f:
        f.write(out)


def main():
    os.makedirs(PLAT_DIR, exist_ok=True)
    icon = icon_image()
    write_png(os.path.join(CORE_DIR, "icon.png"), icon)
    write_bin(os.path.join(CORE_DIR, "icon.bin"), icon, INVERT_ICON)
    plat = platform_image()
    write_png(os.path.join(PLAT_DIR, "atetris.png"), plat)
    write_bin(os.path.join(PLAT_DIR, "atetris.bin"), plat, INVERT_PLATFORM)
    print("wrote icon (36x36) and platform image (521x165)")


if __name__ == "__main__":
    main()
