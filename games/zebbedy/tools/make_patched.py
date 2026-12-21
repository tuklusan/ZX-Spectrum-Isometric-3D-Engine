#!/usr/bin/env python3
"""Transform the original Zebbedy tape into the isometric port inputs.

Reads the user-supplied original .tap (never committed), verifies
every block checksum and the block headers (names, lengths, load
addresses), and writes to build/:
  modified-basic.bin   original BASIC with rendering hooks only
  graphics.bin         original GRAPHICS block, unchanged
  zebcode-patched.bin  original ZEBCODE with scroll destinations
                       patched from real screen to shadow screen
  patches.txt          human-readable list of every change
  basic-proglen.txt    modified BASIC program length (bytes,
                       excluding variables; read by make_tap.py)

Original logic, data, scoring, controls, sound and timing constants
are unchanged.  Changes are rendering destinations/hooks only:
loader lines, PRINT-to-shadow channel setup call, CLS -> clear
shadow, SCREEN$/ATTR reads -> USR reads of the shadow screen,
frame-renderer calls at the end of each main-loop branch and in the
death/bell-strike sequences, and the six scroll-address operands.
"""
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"

INTRO = 39680
FRAME = 39683
CLEAR = 39686


def basic_number(n):
    return str(n).encode() + b"\x0e\x00\x00" + struct.pack("<H", n) + b"\x00"


def usr_call(addr):
    return b"\xf9\xc0" + basic_number(addr)          # RANDOMIZE USR addr


def usr_expr(addr):
    return b"\xc0" + basic_number(addr)              # USR addr


def parse_tap(data):
    blocks = []
    i = 0
    while i < len(data):
        ln = struct.unpack("<H", data[i:i + 2])[0]
        blk = data[i + 2:i + 2 + ln]
        assert len(blk) == ln and len(blk) >= 2 and blk[0] in (0, 0xFF)
        checksum = 0
        for byte in blk:
            checksum ^= byte
        assert checksum == 0, "tape block checksum mismatch"
        blocks.append(blk[1:-1])                     # strip flag/checksum
        i += 2 + ln
    return blocks


def parse_basic(prog):
    lines = []
    i = 0
    while i < len(prog):
        num = struct.unpack(">H", prog[i:i + 2])[0]
        ln = struct.unpack("<H", prog[i + 2:i + 4])[0]
        lines.append([num, bytearray(prog[i + 4:i + 4 + ln])])
        i += 4 + ln
    assert i == len(prog)
    return lines


def serialize_basic(lines):
    out = bytearray()
    for num, toks in lines:
        assert toks[-1] == 0x0D
        out += struct.pack(">H", num) + struct.pack("<H", len(toks)) + toks
    return bytes(out)


def token_positions(toks):
    """Yield (index, byte) for token bytes, skipping strings/numbers."""
    i = 0
    while i < len(toks):
        b = toks[i]
        if b == 0x22:                                # string literal
            j = toks.index(0x22, i + 1)
            i = j + 1
            continue
        if b == 0x0E:                                # hidden FP number
            i += 6
            continue
        yield i, b
        i += 1


def find_token(toks, token, occurrence=0):
    seen = 0
    for i, b in token_positions(toks):
        if b == token:
            if seen == occurrence:
                return i
            seen += 1
    raise AssertionError(f"token {token:02x} occurrence {occurrence} not found")


def replace_screen_attr(lines, patches):
    """SCREEN$/ATTR reads -> USR reads of the shadow screen."""
    plan = {
        140: [39689, 39692],    # SCREEN$(y+2,x), SCREEN$(y+2,x+1) = " "
        150: [39695, 39698],    # SCREEN$(y-1,x), SCREEN$(y-1,x+1) <> " "
        260: [39701],           # ATTR(y,x-1)
        270: [39704],           # ATTR(y,x+2)
        380: [39707],           # ATTR(y+1,x-1)
        390: [39710],           # ATTR(y+1,x+2)
        440: [39710],           # ATTR(y+1,x+2) beam
        460: [39707],           # ATTR(y+1,x-1) beam
    }
    by_num = {num: toks for num, toks in lines}
    for num, addrs in plan.items():
        toks = by_num[num]
        for addr in addrs:
            # first remaining SCREEN$ (AA) or ATTR (AB) token
            pos = None
            for i, b in token_positions(toks):
                if b in (0xAA, 0xAB):
                    pos = i
                    break
            assert pos is not None, (num, addr)
            assert toks[pos + 1] == ord("(")
            end = toks.index(ord(")"), pos)
            span_end = end + 1
            replacement = usr_expr(addr)
            if toks[pos] == 0xAA:
                # consume  =" "  or  <>" "  and replace with  =1
                rest = bytes(toks[span_end:span_end + 5])
                if rest.startswith(b'=" "'):
                    span_end += 4
                elif rest.startswith(b'\xc9" "'):
                    span_end += 4
                else:
                    raise AssertionError((num, rest))
                replacement += b"=" + basic_number(1)
            toks[pos:span_end] = replacement
            patches.append(
                f"line {num}: SCREEN$/ATTR read -> USR {addr} (shadow)")


def insert_frame(lines, patches):
    by_num = {num: toks for num, toks in lines}
    # append after GOSUB 610 on line 40 (first frame / intro exit)
    toks = by_num[40]
    toks[-1:-1] = b":" + usr_call(FRAME)
    patches.append("line 40: frame call after GO SUB 610")
    # before GO TO at end of each main-loop branch / game over / restart
    for num in (220, 290, 410, 520, 550, 590):
        toks = by_num[num]
        pos = find_token(toks, 0xEC)                 # GO TO
        toks[pos:pos] = usr_call(FRAME) + b":"
        patches.append(f"line {num}: frame call before GO TO")
    # bell strike: after PRINT strike glyph, before BEEP
    toks = by_num[120]
    pos = find_token(toks, 0xD7)                     # BEEP
    toks[pos:pos] = usr_call(FRAME) + b":"
    patches.append("line 120: frame call before bell BEEP")
    # death fall: after PRINT player, before BEEP
    toks = by_num[530]
    pos = find_token(toks, 0xD7)
    toks[pos:pos] = usr_call(FRAME) + b":"
    patches.append("line 530: frame call in death fall")
    # death flash: after PRINT player, before NEXT
    toks = by_num[540]
    pos = find_token(toks, 0xF3)                     # NEXT
    toks[pos:pos] = usr_call(FRAME) + b":"
    patches.append("line 540: frame call in death flash")


def main():
    if len(sys.argv) < 2:
        print("usage: make_patched.py /path/to/original/Zebbedy.tap")
        return 2
    data = Path(sys.argv[1]).read_bytes()
    blocks = parse_tap(data)
    assert len(blocks) == 6, len(blocks)
    hdr = blocks[0]
    assert hdr[0] == 0 and hdr[1:11].strip() == b"ZEBBEDY"
    basic_len = struct.unpack("<H", hdr[11:13])[0]
    autostart = struct.unpack("<H", hdr[13:15])[0]
    prog_len = struct.unpack("<H", hdr[15:17])[0]
    assert (basic_len, autostart) == (3634, 10), (basic_len, autostart)
    basic = blocks[1]
    assert len(basic) == basic_len
    assert blocks[2][0] == 3 and blocks[2][1:11].strip() == b"GRAPHICS"
    assert struct.unpack("<HH", blocks[2][11:15]) == (168, 65368)
    graphics = blocks[3]
    assert len(graphics) == 168
    assert blocks[4][0] == 3 and blocks[4][1:11].strip() == b"ZEBCODE"
    assert struct.unpack("<HH", blocks[4][11:15]) == (160, 32000)
    zebcode = bytearray(blocks[5])
    assert len(zebcode) == 160

    patches = []
    lines = parse_basic(basic[:prog_len])
    variables = basic[prog_len:]

    # Line 30 originally LOADs GRAPHICS/ZEBCODE; loader lines do that.
    by_num = {num: toks for num, toks in lines}
    by_num[30][:] = b"\xea ISO: SEE LOADER LINES 1-3\x0d"
    patches.append("line 30: LOAD/CLEAR replaced by REM (loader lines 1-3)")

    # CLS -> clear shadow scene
    toks = by_num[610]
    pos = find_token(toks, 0xFB)                     # CLS
    toks[pos:pos + 1] = usr_call(CLEAR)
    patches.append("line 610: CLS -> RANDOMIZE USR 39686 (clear shadow)")

    replace_screen_attr(lines, patches)
    insert_frame(lines, patches)

    loader = [
        [1, bytearray(
            b"\xfd" + basic_number(31999) + b":"     # CLEAR 31999
            b"\xe7" + basic_number(0) + b":"         # BORDER 0
            b"\xda" + basic_number(0) + b":"         # PAPER 0
            b"\xd9" + basic_number(0) + b":"         # INK 0 (original ATTR_P: PAPER 0, boot INK 0)
            b"\xfb\x0d")],                           # CLS
        [2, bytearray(
            b"\xef\"\"\xaf:\xef\"\"\xaf:\xef\"\"\xaf\x0d")],  # LOAD ""CODE x3
        [3, bytearray(
            usr_call(INTRO) + b":" + b"\xec" + basic_number(40) + b"\x0d")],
    ]
    patches.append("lines 1-3: loader (CLEAR/BORDER/PAPER/INK/CLS, "
                   "LOAD renderer+GRAPHICS+ZEBCODE, intro+setup, GO TO 40)")
    patches.append("autostart line 10 -> 1")

    modified = serialize_basic(loader + lines) + variables

    # ZEBCODE scroll destinations: real screen -> shadow (+$4000)
    for offset, expect in [(64, 0x4040), (70, 0x40BF), (76, 0x4800),
                           (82, 0x487F), (88, 0x48C0), (94, 0x503F)]:
        value = zebcode[offset] | (zebcode[offset + 1] << 8)
        assert value == expect, (offset, hex(value))
        zebcode[offset + 1] += 0x40
        patches.append(
            f"ZEBCODE+{offset}: scroll destination "
            f"${expect:04X} -> ${expect + 0x4000:04X} (shadow)")

    BUILD.mkdir(exist_ok=True)
    (BUILD / "modified-basic.bin").write_bytes(modified)
    (BUILD / "graphics.bin").write_bytes(graphics)
    (BUILD / "zebcode-patched.bin").write_bytes(bytes(zebcode))
    (BUILD / "patches.txt").write_text("\n".join(patches) + "\n")
    (BUILD / "basic-proglen.txt").write_text(str(len(modified) - len(variables)) + "\n")
    print(f"modified BASIC {len(modified)} bytes "
          f"(program {len(modified) - len(variables)}, "
          f"variables {len(variables)}), {len(patches)} patches")
    for p in patches:
        print(" ", p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
