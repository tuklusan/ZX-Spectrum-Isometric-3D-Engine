#!/usr/bin/env python3
"""Patch the original UFO code block for the isometric port.

Reads the user-supplied original tape (.tap or .tzx, never committed),
verifies every block checksum and the BASIC/CODE block headers
(names, lengths, load address), and writes
build/ufo-code-patched.bin plus
build/patches.txt.  Original logic, data, scoring, controls, sound
and timing constants are unchanged; the 17 patches are rendering
destinations (real screen -> shadow screen $8000/$9800), greyscale
border values, and hooks into the adapter (five call-operand
redirects plus the delay-setup instruction replaced by a call).
"""
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
CODE_BASE = 24500
CODE_LEN = 1663


def check_block(blk):
    assert len(blk) >= 2 and blk[0] in (0, 0xFF), blk[:4]
    checksum = 0
    for byte in blk:
        checksum ^= byte
    assert checksum == 0, "tape block checksum mismatch"
    return blk[1:-1]


def tap_blocks(data):
    blocks = []
    i = 0
    while i < len(data):
        ln = struct.unpack("<H", data[i:i + 2])[0]
        blk = data[i + 2:i + 2 + ln]
        assert len(blk) == ln, "truncated .tap block"
        blocks.append(check_block(blk))
        i += 2 + ln
    return blocks


def tzx_blocks(data):
    assert data[:8] == b"ZXTape!\x1a"
    blocks = []
    i = 10
    while i < len(data):
        bid = data[i]
        if bid == 0x10:
            ln = struct.unpack("<H", data[i + 3:i + 5])[0]
            blocks.append(check_block(data[i + 5:i + 5 + ln]))
            i += 5 + ln
        elif bid == 0x20:  # pause
            i += 3
        elif bid == 0x5A:  # glue block
            i += 10
        elif bid == 0x30:  # text description
            i += 2 + data[i + 1]
        elif bid == 0x32:  # archive info: word length + data
            i += 3 + struct.unpack("<H", data[i + 1:i + 3])[0]
        elif bid == 0x35:  # custom info: 16-byte ID, dword length
            i += 1 + 16 + 4 + struct.unpack("<I", data[i + 17:i + 21])[0]
        elif bid == 0x33:  # hardware type
            i += 2 + 3 * data[i + 1]
        elif bid == 0x21:  # group start
            i += 2 + data[i + 1]
        elif bid in (0x22, 0x25, 0x27):  # group/loop end, return
            i += 1
        elif bid in (0x23, 0x24):  # jump / loop start: one word
            i += 3
        elif bid == 0x26:  # call sequence: word count + word offsets
            i += 3 + 2 * struct.unpack("<H", data[i + 1:i + 3])[0]
        elif bid in (0x2A, 0x2B):  # stop-if-48K / set signal level:
            # dword length, then that many bytes (0 / 1 respectively)
            i += 5 + struct.unpack("<I", data[i + 1:i + 5])[0]
        elif bid == 0x28:  # select block
            i += 3 + struct.unpack("<H", data[i + 1:i + 3])[0]
        elif bid == 0x31:  # message block
            i += 3 + data[i + 2]
        else:
            raise AssertionError(f"unsupported TZX block {bid:#x}")
    return blocks


def symbols():
    syms = {}
    for line in (BUILD / "iso_renderer.sym").read_text().splitlines():
        parts = line.split()
        if len(parts) == 3 and parts[1] == "EQU":
            syms[parts[0]] = int(parts[2].rstrip("H"), 16)
    return syms


def main():
    src = Path(sys.argv[1])
    data = src.read_bytes()
    blocks = tzx_blocks(data) if data[:8] == b"ZXTape!\x1a" else tap_blocks(data)
    # BASIC "UFO" (469, autostart field 0, program length 433) +
    # CODE "c" 24500,1663.  Full 10-byte header names and every
    # header word (length, autostart/load address, program
    # length/32768) are asserted.
    assert len(blocks) == 4, len(blocks)
    basic_hdr = blocks[0]
    assert len(basic_hdr) == 17, basic_hdr
    assert basic_hdr[0] == 0 and basic_hdr[1:11] == b"UFO       ", basic_hdr[:12]
    basic_len, autostart, prog_len = struct.unpack("<HHH", basic_hdr[11:17])
    assert (basic_len, autostart, prog_len) == (469, 0, 433), (
        basic_len, autostart, prog_len)
    assert len(blocks[1]) == 469
    hdr = blocks[2]
    assert len(hdr) == 17, hdr
    assert hdr[0] == 3 and hdr[1:11] == b"c         ", hdr[:12]
    length, start, code_p2 = struct.unpack("<HHH", hdr[11:17])
    assert (length, start, code_p2) == (CODE_LEN, CODE_BASE, 32768), (
        length, start, code_p2)
    code = bytearray(blocks[3])
    assert len(code) == CODE_LEN
    syms = symbols()
    patches = []

    def patch(addr, old, new, why):
        off = addr - CODE_BASE
        assert bytes(code[off:off + len(old)]) == bytes(old), (
            f"{addr:#06x}: {code[off:off+len(old)].hex()} != {bytes(old).hex()}")
        code[off:off + len(new)] = bytes(new)
        patches.append(f"${addr:04X}: {bytes(old).hex(' ')} -> "
                       f"{bytes(new).hex(' ')}  {why}")

    def word(v):
        return [v & 0xFF, v >> 8]

    # shadow screen destinations
    patch(0x5FD2, word(0x4000), word(0x8000), "CLS bitmap -> shadow")
    patch(0x5FD5, [0x58], [0x98], "CLS bitmap end -> shadow")
    patch(0x5FDD, [0x5B], [0x9B], "CLS attribute end -> shadow")
    patch(0x6039, [0x58], [0x98], "get-attribute -> shadow (collision)")
    patch(0x60EA, [0x58], [0x98], "print-char attribute -> shadow")
    patch(0x6110, [0x40], [0x80], "set-print-position -> shadow")
    patch(0x6075, word(0x5840), word(0x9840), "wall attributes -> shadow")
    patch(0x6093, word(0x581F), word(0x981F), "right border attr -> shadow")
    patch(0x609D, word(0x5AE0), word(0x9AE0), "bottom row attr -> shadow")
    # greyscale border (original blue, border 1)
    patch(0x604E, [1], [7], "playfield border white (greyscale)")
    patch(0x6118, [1], [7], "title border white (greyscale)")
    # hooks (five call-operand redirects; the delay patch below
    # replaces LD BC,5121 with CALL DelayHook)
    patch(0x64E6, word(0x6117), word(syms["IntroHook"]),
          "CALL title -> intro + original title loop")
    patch(0x6512, word(0x604D), word(syms["SceneHook"]),
          "CALL draw-field -> scene hook (shadow + background)")
    patch(0x6530, word(0x621A), word(syms["PreMusicHook"]),
          "CALL tune -> render frame, then tune")
    patch(0x6540, [0x01, 0x01, 0x14],
          [0xCD] + word(syms["DelayHook"]),
          "LD BC,5121 delay -> delay hook (renderer cost charged)")
    patch(0x6549, word(0x6276), word(syms["FrameKeysHook"]),
          "CALL read-keys/move -> move, then render frame")
    patch(0x6596, word(0x600C), word(syms["GameOverHook"]),
          "CALL print GAME OVER -> shadow + greyscale copy")
    assert len(patches) == 17, len(patches)
    BUILD.mkdir(exist_ok=True)
    (BUILD / "ufo-code-patched.bin").write_bytes(code)
    (BUILD / "patches.txt").write_text(
        "UFO isometric port: 17 rendering patches to the original\n"
        "code block (24500,1663).  No logic/data/scoring/sound/\n"
        "timing constants changed.\n\n" + "\n".join(patches) + "\n")
    print(f"patched code {len(code)} bytes, {len(patches)} patches")


if __name__ == "__main__":
    main()
