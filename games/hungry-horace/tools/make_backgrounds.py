#!/usr/bin/env python3
"""Generate greyscale isometric park backgrounds.

Hedges use the original wall-segment geometry (pattern columns
mostly 8 pixels thick vertically, 2-12 at segment ends/corners;
hedge_rows adds one pixel below columns thinner than 8), then
checkerboard dithered (top edge solid) in black on grey. Flowers
are solid black crosses, exits solid black isometric arrows
(pointing east, screen down-right); gate openings are blank
like the original. Every attribute byte is $38.

Output is RLE-compressed for the renderer decompressor:
  control 0..127   literal run, length control+1
  control 128..255 repeat next byte, length control-125
Park stream addresses in adapter/hungry_horace_hooks.asm are updated in place:
the DBPark0-DBPark2 and park-4 LD HL operands are rewritten to the
compressed streams' addresses in src/backgrounds.bin.  This source
rewrite is part of the build (see README "Building"); with the exact
original tape it reproduces the committed operands unchanged.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SOLID = {
    1: [0b110000000,0b111100000,0b111110000,0b111111100,0b111111110,
        0b111111111,0b111111111,0b001111111,0b000111111,0b000001111,
        0b000000111,0b000000001,0],
    4: [0b000000111,0b000001111,0b000111111,0b001111111,0b111111111,
        0b111111111,0b111111111,0b111111100,0b111111000,0b111100000,
        0b111000000,0b100000000,0],
    5: [0,0,0b000010000,0b001110000,0b111111100,0b111111111,
        0b111111111,0b111111111,0b111111111,0b111111111,0b111000111,
        0b100000001,0],
    6: [0b110000000,0b111100000,0b111110000,0b111110000,0b111110000,
        0b111110000,0b111110000,0b111110000,0b111110000,0b111110000,
        0b111000000,0b100000000,0],
    7: [0b000000011,0b000000111,0b000011111,0b000111111,0b000011111,
        0b000011111,0b000011111,0b000011111,0b000011111,0b000011111,
        0b000000111,0b000000001,0],
    8: [0b110000011,0b111100111,0b111111111,0b111111111,0b111111111,
        0b111111111,0b111111111,0b011111110,0b000111000,0b000010000,
        0,0,0],
}
MARKERS = {
    2: [0,0b000010000,0b000111000,0b000010000,0],
    # Entry/exit arrow pointing east in isometric space (screen
    # down-right), matching the original right-pointing arrow tile.
    3: [0b110000000,0b011000000,0b001100010,0b000110011,0b000011111,0b000001111,0b000000111],
    # Gate/teleport openings are blank in the original; drawing a
    # square marker only produced noise artifacts on hedges.
    9: [0,0,0,0,0],
}
PARKS = [0x72F7, 0x6FF7, 0x75F7, 0x78F7]
BASE = 0x5FB5


def hedge_rows(tile):
    rows = list(SOLID[tile])
    for c in range(9):
        occupied = [r for r in range(13) if rows[r] >> (8 - c) & 1]
        if occupied and len(occupied) < 8:
            r = max(occupied) + 1
            if r < 13:
                rows[r] |= 1 << (8 - c)
    return rows


def dither(rows, top):
    out = []
    for r, mask in enumerate(rows):
        dm = 0
        for c in range(9):
            if mask >> (8 - c) & 1:
                topmost = all(not (rows[rr] >> (8 - c) & 1)
                              for rr in range(r))
                if topmost or (c + top + r) % 2 == 0:
                    dm |= 1 << (8 - c)
        out.append(dm)
    return out


def plot(bmp, x, y):
    if 0 <= x < 256 and 0 <= y < 192:
        addr = ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | (x >> 3)
        bmp[addr] |= 1 << (7 - (x & 7))


def background(park):
    bmp = bytearray(6144)
    attr = bytes([0x38]) * 768
    cells = sorted(((x, y, park[y * 32 + x])
                    for y in range(24) for x in range(32)),
                   key=lambda c: c[0] + c[1])
    for x, y, tile in cells:
        if tile == 0:
            continue
        if tile == 3 and y > 0 and park[(y - 1) * 32 + x] == 3:
            continue
        sx = 124 + (x - y) * 4
        sy = 26 + (x + y) * 2 + (x + y) // 2
        if tile in SOLID:
            top = sy - 9
            rows = dither(hedge_rows(tile), top)
        else:
            top = sy - 3 if tile == 3 else sy - 2
            rows = MARKERS[tile]
        for r, mask in enumerate(rows):
            for c in range(9):
                if mask >> (8 - c) & 1:
                    plot(bmp, sx - 4 + c, top + r)
    return bytes(bmp) + attr


def compress(data):
    out = bytearray()
    i = 0
    while i < len(data):
        run = 1
        while i + run < len(data) and data[i + run] == data[i] and run < 130:
            run += 1
        if run >= 3:
            out += bytes([run + 125, data[i]])
            i += run
        else:
            start = i
            i += run
            while i < len(data) and i - start < 128:
                r = 1
                while i + r < len(data) and data[i + r] == data[i] and r < 3:
                    r += 1
                if r >= 3:
                    break
                i += 1
            out.append(i - start - 1)
            out += data[start:i]
    return bytes(out)


def main():
    code = (ROOT / 'analysis/code.bin').read_bytes()
    streams = []
    for ptr in PARKS:
        park = code[ptr - BASE:ptr - BASE + 768]
        streams.append(compress(background(park)))
    blob = b''.join(streams)
    (ROOT / 'src/backgrounds.bin').write_bytes(blob)
    addr = 0xD800
    addresses = []
    for i, stream in enumerate(streams):
        addresses.append(addr)
        print(f'park {i + 1}: ${addr:04X} {len(stream)} bytes')
        addr += len(stream)
    print(f'total {len(blob)} bytes, ends ${addr:04X}')
    asm_path = ROOT / 'adapter/hungry_horace_hooks.asm'
    asm = asm_path.read_text()
    for label, address in zip(['DBPark0', 'DBPark1', 'DBPark2'], addresses):
        asm = re.sub(rf'({label}:\n\s+LD HL,)\$[0-9A-Fa-f]+',
                     rf'\g<1>${address:04X}', asm)
    asm = re.sub(r'(LD HL,)\$[0-9A-Fa-f]+(\s+; park 4)',
                 rf'\g<1>${addresses[3]:04X}\g<2>', asm)
    asm_path.write_text(asm)


if __name__ == '__main__':
    main()
