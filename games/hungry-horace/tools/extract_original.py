#!/usr/bin/env python3
"""Extract Hungry Horace build inputs from a user-supplied original tape.

Reads a .tap or .tzx (standard-speed blocks) containing the original
Hungry Horace and writes, next to this game tree:

  analysis/screen.scr   loading screen, 6912 bytes, CODE at $4000
  analysis/code.bin     game code/data, 8267 bytes, CODE at $5FB5

Blocks are matched by their tape headers (type CODE, length, load
address; block names are not checked) and every block checksum is
verified. The extracted files
are original game data: they are build inputs only and must not be
committed to the repository or redistributed.

Usage: python3 tools/extract_original.py /path/to/HungryHorace.tzx
"""
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WANTED = {  # (length, load address) -> output path
    (6912, 0x4000): ROOT / "analysis/screen.scr",
    (8267, 0x5FB5): ROOT / "analysis/code.bin",
}


def tap_blocks(data):
    """Yield raw tape blocks (flag + payload + checksum) from .tap."""
    i = 0
    while i + 2 <= len(data):
        (length,) = struct.unpack_from("<H", data, i)
        i += 2
        if length == 0 or i + length > len(data):
            raise ValueError("truncated .tap block")
        yield data[i:i + length]
        i += length


def tzx_blocks(data):
    """Yield raw tape blocks from .tzx standard-speed (0x10) blocks.

    Other block types that carry no standard tape data are skipped;
    turbo/custom loaders are rejected plainly rather than guessed at.
    """
    if not data.startswith(b"ZXTape!\x1a"):
        raise ValueError("not a .tzx file")
    i = 10
    while i < len(data):
        block_id = data[i]
        i += 1
        if block_id == 0x10:  # standard speed data
            (length,) = struct.unpack_from("<H", data, i + 2)
            yield data[i + 4:i + 4 + length]
            i += 4 + length
        elif block_id == 0x20:  # pause
            i += 2
        elif block_id == 0x5A:  # glue block
            i += 9
        elif block_id == 0x30:  # text description
            i += 1 + data[i]
        elif block_id == 0x32:  # archive info: word length + data
            (length,) = struct.unpack_from("<H", data, i)
            i += 2 + length
        elif block_id == 0x35:  # custom info: 16-byte ID, dword
            # length, then that many data bytes
            (length,) = struct.unpack_from("<I", data, i + 16)
            i += 16 + 4 + length
        elif block_id == 0x33:  # hardware type
            i += 1 + 3 * data[i]
        elif block_id == 0x21:  # group start
            i += 1 + data[i]
        elif block_id in (0x22, 0x27):  # group end / return from sequence
            pass
        elif block_id in (0x23, 0x24):  # jump / loop start: one word
            i += 2
        elif block_id == 0x26:  # call sequence: word count, then
            # that many word offsets
            (count,) = struct.unpack_from("<H", data, i)
            i += 2 + 2 * count
        elif block_id == 0x2A:  # stop tape if 48K: dword length
            (length,) = struct.unpack_from("<I", data, i)
            i += 4 + length
        elif block_id == 0x2B:  # set signal level: dword length
            # (1) plus that many bytes (the level byte)
            (length,) = struct.unpack_from("<I", data, i)
            i += 4 + length
        elif block_id == 0x25:  # loop end
            pass
        elif block_id == 0x28:  # select block
            (length,) = struct.unpack_from("<H", data, i)
            i += 2 + length
        elif block_id == 0x31:  # message block
            i += 2 + data[i + 1]
        else:
            raise ValueError(
                f"unsupported .tzx block 0x{block_id:02X} at offset {i - 1}; "
                "supply a standard-speed .tap/.tzx of the original")


def main(argv):
    if len(argv) != 2:
        print(__doc__)
        return 2
    path = Path(argv[1])
    data = path.read_bytes()
    blocks = list(tzx_blocks(data) if data.startswith(b"ZXTape!\x1a")
                  else tap_blocks(data))

    found = {}
    header = None
    for block in blocks:
        if len(block) < 2:
            continue
        checksum = 0
        for byte in block:
            checksum ^= byte
        if checksum != 0:
            raise ValueError("tape block checksum mismatch; tape is corrupt "
                             "or not the expected original")
        flag, payload = block[0], block[1:-1]
        if flag == 0x00 and len(payload) == 17:  # header block
            kind = payload[0]
            length, p1 = struct.unpack_from("<HH", payload, 11)
            header = (kind, length, p1)
        elif flag == 0xFF and header is not None:
            kind, length, p1 = header
            if kind == 3 and len(payload) == length and (length, p1) in WANTED:
                found[(length, p1)] = payload
            header = None

    missing = [key for key in WANTED if key not in found]
    if missing:
        raise ValueError(
            "original Hungry Horace blocks not found "
            f"(missing length/load {missing}); supply the original tape")
    for key, out in WANTED.items():
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(found[key])
        print(f"{out.relative_to(ROOT)}: {len(found[key])} bytes "
              f"from CODE block at ${key[1]:04X}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
