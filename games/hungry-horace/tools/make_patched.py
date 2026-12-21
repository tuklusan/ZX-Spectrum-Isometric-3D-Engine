#!/usr/bin/env python3
"""Patch the original Hungry Horace code for the isometric renderer.

Only rendering is redirected: gameplay screen writes go to a shadow
screen at $8000/$9800, colour-cycle attribute constants are made
greyscale, the flashing title banner is replaced by centred
credit text, and call sites hook the renderer in
src/iso_renderer.asm (loaded at $9B00).  No gameplay logic, park data,
sprite data, timings or scoring bytes are changed.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ORIG_BASE = 0x5FB5


def renderer_symbols():
    syms = {}
    for line in (ROOT / "build/iso_renderer.sym").read_text().splitlines():
        parts = line.split()
        if len(parts) >= 3 and parts[1] == "EQU":
            syms[parts[0]] = int(parts[2].rstrip("H"), 16)
    return syms


def main():
    code = bytearray((ROOT / "analysis/code.bin").read_bytes())
    syms = renderer_symbols()

    def patch(addr, data, expect=None):
        off = addr - ORIG_BASE
        if expect is not None:
            old = bytes(code[off:off + len(expect)])
            assert old == bytes(expect), (
                f"${addr:04X}: {old.hex()} != {bytes(expect).hex()}; "
                "not the expected original Hungry Horace code")
        code[off:off + len(data)] = data

    def patch_word(addr, value, expect=None):
        patch(addr, bytes([value & 0xFF, value >> 8]),
              None if expect is None
              else bytes([expect & 0xFF, expect >> 8]))

    def patch_call(addr, target):
        patch(addr, bytes([0xCD, target & 0xFF, target >> 8]))

    # Gameplay screen destinations: real $4000 -> shadow $8000.
    # (Title-screen destinations at $601A-$6098 stay on the real screen;
    # caught/game-over attribute flashes at $6769/$6799/$67EF also stay
    # real so they flash over the isometric display.)
    for addr in (0x6141, 0x6150, 0x616A, 0x6213, 0x656C, 0x65C8,
                 0x6BDA, 0x6C24, 0x6C6C, 0x6CC6):
        patch_word(addr, 0x8000, expect=0x4000)
    for addr in (0x6196, 0x65F3, 0x6749):
        patch_word(addr, 0x8007, expect=0x4007)
    patch_word(0x6184, 0x9800, expect=0x5800)  # HUD attr flash -> shadow

    # Greyscale rendering: title clear, caught flash and game-over
    # flash become black/grey with flash bit ($38/$B8) instead of
    # cycling ink colours. Logic is unchanged; only the attribute
    # constants/masks below differ.
    patch(0x6024, bytes([0x38]), expect=bytes([0x3F]))  # title clear
    for and_addr, or_addr in ((0x675F, 0x6761), (0x67F7, 0x67F9)):
        # AND $07 colour mask -> AND 0; OR $38 -> OR $B8 (flash).
        # The original AND mask operand ($07) is asserted.
        patch(and_addr, bytes([0x00]), expect=bytes([0x07]))
        patch(or_addr, bytes([0xB8]), expect=bytes([0x38]))

    # Intro screen, two steps: replace flashing banner + title
    # text draw ($604C-$6085) with CALL IsoTitle; JP $6086, and
    # replace the flashing attribute cycle's entry at $6086 (also
    # the title loop's return point) with CALL IsoTitleDelay;
    # JP $60AA, so the rest of the cycle ($608C-$60A9) is skipped
    # and each title-loop iteration is padded.  The original
    # title loop then runs from the music sweep ($60AA); music,
    # attract timer and press-any-key behaviour are original.
    title = syms["IsoTitle"]
    patch(0x604C, bytes([0xCD, title & 0xFF, title >> 8,
                         0xC3, 0x86, 0x60]))   # CALL IsoTitle; JP $6086
    delay = syms["IsoTitleDelay"]
    patch(0x6086, bytes([0xCD, delay & 0xFF, delay >> 8,
                         0xC3, 0xAA, 0x60]))   # CALL delay; JP $60AA

    # Renderer hooks.
    patch_call(0x6146, syms["IsoParkDraw"])
    patch_call(0x624A, syms["IsoFrame"])
    patch_call(0x69CC, syms["IsoDelay"])
    patch_call(0x6766, syms["IsoCaught"])
    # Attribute-address routine: jump to renderer version.
    target = syms["IsoAttrAddr"]
    patch(0x6C0F, bytes([0xC3, target & 0xFF, target >> 8]))

    out = ROOT / "build/original-patched.bin"
    out.write_bytes(code)
    print(f"patched original: {len(code)} bytes at ${ORIG_BASE:04X} -> {out}")


if __name__ == "__main__":
    main()
