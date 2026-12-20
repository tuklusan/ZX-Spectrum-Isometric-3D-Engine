#!/usr/bin/env python3
"""Build the UFO isometric 48K delivery tape.

TAP layout:
  UFO3D BASIC loader (autostart 10): CLEAR 24499, BORDER/PAPER 7,
    INK 0, CLS, LOAD "" CODE x2, RANDOMIZE USR 25807
  UFOCODE code at 24500 (original code, rendering patches only)
  ISORENDER code at $9B00 (generic engine + UFO adapter)
Original and delivery tapes are never committed to git.
"""
import hashlib
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"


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


def num(n):
    return str(n).encode() + b"\x0e\x00\x00" + struct.pack("<H", n) + b"\x00"


def basic_loader():
    # tokens: CLEAR FD, BORDER E7, PAPER DA, INK D9, CLS FB,
    # LOAD EF, CODE AF, RANDOMIZE F9, USR C0
    line = (b"\xfd" + num(24499) + b":" +
            b"\xe7" + num(7) + b":" +
            b"\xda" + num(7) + b":" +
            b"\xd9" + num(0) + b":" +
            b"\xfb:" +
            b'\xef""\xaf:' +
            b'\xef""\xaf:' +
            b"\xf9\xc0" + num(25807) + b"\x0d")
    return struct.pack(">HH", 10, len(line)) + line


def main():
    basic = basic_loader()
    code = (BUILD / "ufo-code-patched.bin").read_bytes()
    renderer = (BUILD / "iso_renderer.bin").read_bytes()
    assert len(code) == 1663
    assert 0x9B00 + len(renderer) <= 0xC000, len(renderer)
    tap = b"".join([
        tap_block(0, header(0, "UFO3D", len(basic), 10, len(basic))),
        tap_block(0xFF, basic),
        tap_block(0, header(3, "UFOCODE", len(code), 24500, 0x8000)),
        tap_block(0xFF, code),
        tap_block(0, header(3, "ISORENDER", len(renderer), 0x9B00, 0x8000)),
        tap_block(0xFF, renderer),
    ])
    out = BUILD / "ufo-isometric-48k.tap"
    out.write_bytes(tap)
    print(f"basic {len(basic)} code {len(code)} renderer {len(renderer)}")
    print(f"tap {len(tap)} bytes sha256 {hashlib.sha256(tap).hexdigest()} "
          f"md5 {hashlib.md5(tap).hexdigest()}")


if __name__ == "__main__":
    main()
