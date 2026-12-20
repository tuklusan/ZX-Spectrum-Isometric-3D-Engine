#!/usr/bin/env python3
"""Build TAP/SNA for the faithful isometric Hungry Horace port.

TAP layout:
  BASIC loader (autostart line 10)
  greyscale-converted original loading screen at $4000
  patched original game code at $5FB5 (entry $6000)
  isometric renderer at $9B00
"""
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def basic_number(n):
    return str(n).encode() + b"\x0e\x00\x00" + struct.pack("<H", n) + b"\x00"


def basic_program():
    # 10 CLEAR 24500: BORDER 7: PAPER 0: INK 7: LOAD "" SCREEN$:
    #    LOAD "" CODE: LOAD "" CODE: BORDER 7: RANDOMIZE USR 24576
    line = (
        b"\xfd" + basic_number(24500) + b":"
        b"\xe7" + basic_number(7) + b":"
        b"\xda" + basic_number(0) + b":"
        b"\xd9" + basic_number(7) + b":"
        b"\xef\"\"\xaa:"
        b"\xef\"\"\xaf:"
        b"\xef\"\"\xaf:"
        b"\xe7" + basic_number(7) + b":"
        b"\xf9\xc0" + basic_number(24576) + b"\x0d"
    )
    lines = struct.pack(">HH", 10, len(line)) + line
    return lines + b"\x80", len(lines)


def tap_block(flag, data):
    body = bytes([flag]) + data
    checksum = 0
    for b in body:
        checksum ^= b
    body += bytes([checksum])
    return struct.pack("<H", len(body)) + body


def header(kind, name, length, p1, p2):
    return struct.pack("<B10sHHH", kind, name.encode().ljust(10)[:10],
                       length, p1, p2)


def greyscale_screen(screen):
    """Map loading-screen attributes to black/grey/white, bitmap intact."""
    light = {2, 3, 4, 5, 6, 7}
    out = bytearray(screen)
    for i in range(6144, 6912):
        at = screen[i]
        ink, paper = at & 7, (at >> 3) & 7
        grey_ink = 7 if ink in light else 0
        grey_paper = 7 if paper in light else 0
        bright = 0x40 if 7 in (ink, paper) else 0
        out[i] = (at & 0x80) | bright | (grey_paper << 3) | grey_ink
    return bytes(out)


def main():
    screen = greyscale_screen((ROOT / "analysis/screen.scr").read_bytes())
    code = (ROOT / "build/original-patched.bin").read_bytes()
    renderer = (ROOT / "build/iso_renderer.bin").read_bytes()
    assert len(screen) == 6912
    assert len(code) == 8267
    assert 0x9B00 + len(renderer) <= 0x10000

    prog, prog_len = basic_program()
    tap = b"".join([
        tap_block(0, header(0, "HoraceISO", len(prog), 10, prog_len)),
        tap_block(0xFF, prog),
        tap_block(0, header(3, "SCREEN$", len(screen), 0x4000, 0x8000)),
        tap_block(0xFF, screen),
        tap_block(0, header(3, "HORACE", len(code), 0x5FB5, 0x8000)),
        tap_block(0xFF, code),
        tap_block(0, header(3, "ISORENDER", len(renderer), 0x9B00, 0x8000)),
        tap_block(0xFF, renderer),
    ])
    dist = ROOT / "build"
    dist.mkdir(exist_ok=True)
    (dist / "hungry-horace-isometric-48k.tap").write_bytes(tap)

    # 48K SNA: RAM $4000-$FFFF, PC popped from stack at SP.
    ram = bytearray(0xC000)
    ram[0:len(screen)] = screen
    ram[0x5FB5 - 0x4000:0x5FB5 - 0x4000 + len(code)] = code
    ram[0x9B00 - 0x4000:0x9B00 - 0x4000 + len(renderer)] = renderer
    ram[0x5C78 - 0x4000] = 0x34          # FRAMES seed read by original code
    ram[0x5C79 - 0x4000] = 0x12
    ram[0x5C48 - 0x4000] = 0x38          # BORDCR: BORDER 7, as TAP loader sets;
    # ROM beeper ($03B5) takes border colour from BORDCR>>3, so 0 here
    # made the border flash black (beeper) / white (game sound writes)
    sp = 0x5EF0
    ram[sp - 0x4000] = 0x00              # return/PC = $6000
    ram[sp - 0x4000 + 1] = 0x60
    regs = struct.pack(
        "<BHHHHHHHHHBBHHBB",
        0,              # I
        0, 0, 0, 0,     # HL' DE' BC' AF'
        0, 0, 0,        # HL DE BC
        0x5C3A,         # IY
        0,              # IX
        0,              # IFF2 (game starts with DI)
        0,              # R
        0,              # AF
        sp,
        1,              # IM 1
        7,              # border white
    )
    assert len(regs) == 27
    (dist / "hungry-horace-isometric-48k.sna").write_bytes(regs + ram)
    print(f"screen {len(screen)} code {len(code)} renderer {len(renderer)}")
    print(f"tap {len(tap)} bytes; sna {27 + len(ram)} bytes")


if __name__ == "__main__":
    main()
