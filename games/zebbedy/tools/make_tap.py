#!/usr/bin/env python3
"""Build the Zebbedy isometric 48K delivery tape.

TAP layout:
  BASIC (modified original, autostart line 1 loader)
  ISORENDER code at $9B00
  GRAPHICS code at $FF58 (original UDGs, unchanged)
  ZEBCODE code at 32000 (scroll destinations patched to shadow)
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




def main():
    basic = (BUILD / "modified-basic.bin").read_bytes()
    renderer = (BUILD / "iso_renderer.bin").read_bytes()
    graphics = (BUILD / "graphics.bin").read_bytes()
    zebcode = (BUILD / "zebcode-patched.bin").read_bytes()
    assert 0x9B00 + len(renderer) <= 0xC000, len(renderer)
    assert len(graphics) == 168 and len(zebcode) == 160
    prog_len = int((BUILD / "basic-proglen.txt").read_text())
    tap = b"".join([
        tap_block(0, header(0, "ZEBBEDY3D", len(basic), 1, prog_len)),
        tap_block(0xFF, basic),
        tap_block(0, header(3, "ISORENDER", len(renderer), 0x9B00, 0x8000)),
        tap_block(0xFF, renderer),
        tap_block(0, header(3, "GRAPHICS", len(graphics), 0xFF58, 0x8000)),
        tap_block(0xFF, graphics),
        tap_block(0, header(3, "ZEBCODE", len(zebcode), 32000, 0x8000)),
        tap_block(0xFF, zebcode),
    ])
    out = BUILD / "zebbedy-isometric-48k.tap"
    out.write_bytes(tap)
    print(f"basic {len(basic)} (program {prog_len}) renderer {len(renderer)} "
          f"graphics {len(graphics)} zebcode {len(zebcode)}")
    print(f"tap {len(tap)} bytes sha256 {hashlib.sha256(tap).hexdigest()} "
          f"md5 {hashlib.md5(tap).hexdigest()}")


if __name__ == "__main__":
    main()
