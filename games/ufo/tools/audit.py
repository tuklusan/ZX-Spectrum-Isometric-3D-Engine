#!/usr/bin/env python3
"""Paired equivalence audit: original UFO vs isometric port.

Runs both tapes headlessly in tools/harness.c at equal main-loop
counts (key-read/player-move entries at $6276), with loop-aligned
scripted keys (LOOPKEYS), a forced RNG seed (SEED, the FRAMES bytes
the original random routine reads) and optional memory pokes to
reach states deterministically (POKE; screen addresses are given in
original terms and translated to the port shadow screen).

Strict scenarios (strict_shadow=True) must match exactly:
headline state, alien slots, loop count, and the port shadow
screen byte-for-byte against the original real screen (bitmap
+ attributes).  Exemption: game-over is not strict_shadow --
its shadow-screen diff is reported but not failed, and its
loop counts need only equal each other, not the target (state
and alien slots are still compared).  In every scenario the
port real display attributes must be only $38 (greyscale)
with a white border.

Usage: audit.py ORIGINAL.tap PORT.tap
Env: ROM (default 48.rom; supply your own 48K ROM), SHOTDIR
     (directory for port screenshots; default build/audit-shots)
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(HERE)
ROM = os.environ.get("ROM", "48.rom")
SHOTDIR = os.environ.get("SHOTDIR", os.path.join(GAME, "build", "audit-shots"))
HARNESS = "/tmp/ufo-harness"

# Poke helpers (original addresses; screen addrs translated for port)
def attr(col, row, val):
    return (0x5800 + row * 32 + col, val)

KILL_POKES = [
    (2, 0x5B04, 3), (2, 0x5B05, 22),          # human at (3,22)
    (2, 0x5B0B, 3), (2, 0x5B0C, 16),          # alien 0 at (3,16)
    (2,) + attr(0, 22, 0x00), (2,) + attr(3, 22, 0x47),
    (2,) + attr(3, 16, 0x45),
]
LEVEL5_POKES = [(2, 0x5C82, 5), (2, 0x5B0A, 5), (2, 0x5CB0, 4)]
for i, col in enumerate((6, 12, 18, 24)):
    LEVEL5_POKES += [(2, 0x5B0D + i * 2, col), (2, 0x5B0E + i * 2, 1),
                     (2,) + attr(col, 1, 0x45)]

# name, seed, stoploops, loopkeys, pokes, strict_shadow
SCENARIOS = [
    ("no-input",       12345, 60, "", [], True),
    ("move-right",     12345, 30, "1-29:7", [], True),
    ("right-edge",     12345, 40, "1-39:7", [], True),
    ("left-blocked",   12345, 20, "1-19:6", [], True),
    ("up-corridor",    12345, 24, "1-3:7;4-23:8", [], True),
    ("up-wall-blocked", 12345, 16, "1-1:7;2-15:8", [], True),
    ("down-no-deposit", 12345, 16, "1-15:9", [], True),
    ("energy-pickup",  999,   60, "1-59:7", [], True),
    ("kill-deposit",   12345, 40, "20-39:9",
     KILL_POKES + [(2, 0x5CB0, 1)], True),
    ("death",          12345, 40, "",
     KILL_POKES + [(2, 0x5CB0, 0)], True),
    ("game-over",      12345, 40, "",
     KILL_POKES + [(2, 0x5CB0, 0), (2, 0x5B06, 1)], False),
    ("time-up-level2", 12345, 30, "",
     [(2, 0x5B07, 1), (2, 0x5CB1, 2)], True),
    ("level5-aliens",  12345, 60, "", LEVEL5_POKES, True),
    ("long-play",      777,   300,
     "1-30:7;31-60:8;61-90:6;91-120:9;121-180:7;181-240:8;241-299:6",
     [(2, 0x5B06, 99)], True),
]

LOOP_RE = re.compile(
    r"loop_t n=(\d+) median=(\d+) mean=(\d+) p95=(\d+) min=(\d+) max=(\d+) "
    r"fps_median=([\d.]+)")


def poke_env(pokes, port):
    out = []
    for loop, addr, val in pokes:
        if port and 0x4000 <= addr < 0x5B00:
            addr += 0x4000
        out.append("%d:%d=%d" % (loop, addr, val))
    return ";".join(out)


def run(tap, seed, stoploops, loopkeys, pokes, shot, memdump, port):
    env = dict(os.environ)
    env["STOPLOOPS"] = str(stoploops)
    env["SEED"] = str(seed)
    if loopkeys:
        env["LOOPKEYS"] = loopkeys
    if pokes:
        env["POKE"] = poke_env(pokes, port)
    if shot:
        env["SHOTS"] = "%d@%s" % (stoploops, shot)
    frames = 1500 + stoploops * 10
    out = subprocess.run(
        [HARNESS, ROM, tap, str(frames), "/tmp/ufo-audit.ppm",
         "200-700:SPACE", memdump],
        env=env, capture_output=True, text=True, timeout=180)
    text = out.stdout + out.stderr
    state = aliens = None
    for line in text.splitlines():
        if line.startswith("state "):
            state = line
        if line.startswith("aliens:"):
            aliens = line
    m = LOOP_RE.search(text)
    timing = None
    if m:
        timing = {"median": int(m.group(2)), "mean": int(m.group(3)),
                  "p95": int(m.group(4)), "fps": float(m.group(7))}
    loops = border = None
    m = re.search(r"loops=(\d+) border=(\d+)", text)
    if m:
        loops, border = int(m.group(1)), int(m.group(2))
    return {"state": state, "aliens": aliens, "timing": timing,
            "loops": loops, "border": border, "text": text}


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    orig_tap, port_tap = sys.argv[1], sys.argv[2]
    subprocess.run(["gcc", "-O2", "-o", HARNESS,
                    os.path.join(HERE, "harness.c"), "-lz80ex"], check=True)
    os.makedirs(SHOTDIR, exist_ok=True)
    failures = 0
    for name, seed, loops, keys, pokes, strict in SCENARIOS:
        shot = os.path.join(SHOTDIR, name + ".ppm")
        o = run(orig_tap, seed, loops, keys, pokes, None,
                "/tmp/ufo-orig.bin", False)
        p = run(port_tap, seed, loops, keys, pokes, shot,
                "/tmp/ufo-port.bin", True)
        problems = []
        if strict and (o["loops"] != loops or p["loops"] != loops):
            problems.append("loops orig=%s port=%s want=%d" %
                            (o["loops"], p["loops"], loops))
        if not strict and o["loops"] != p["loops"]:
            problems.append("loops orig=%s port=%s" % (o["loops"], p["loops"]))
        if o["state"] != p["state"]:
            problems.append("state orig [%s] port [%s]" %
                            (o["state"], p["state"]))
        if o["aliens"] != p["aliens"]:
            problems.append("aliens orig [%s] port [%s]" %
                            (o["aliens"], p["aliens"]))
        with open("/tmp/ufo-orig.bin", "rb") as f:
            om = f.read()
        with open("/tmp/ufo-port.bin", "rb") as f:
            pm = f.read()
        bmp = sum(a != b for a, b in zip(om[0x4000:0x5800], pm[0x8000:0x9800]))
        attr = sum(a != b for a, b in zip(om[0x5800:0x5B00], pm[0x9800:0x9B00]))
        if strict and bmp:
            problems.append("shadow bitmap diff %d bytes" % bmp)
        if strict and attr:
            problems.append("shadow attr diff %d bytes" % attr)
        real_attrs = sorted(set(pm[0x5800:0x5B00]))
        if real_attrs != [0x38]:
            problems.append("port real attrs %s (want only 38)" %
                            [hex(a) for a in real_attrs])
        if p["border"] != 7:
            problems.append("port border %s (want 7)" % p["border"])
        status = "FAIL" if problems else "ok"
        if problems:
            failures += 1
        print("%-16s %s loops=%s shadow_bmp=%d attr=%d %s" %
              (name, status, p["loops"], bmp, attr, p["state"]))
        for pr in problems:
            print("    " + pr)
        if o["timing"] and p["timing"]:
            print("    timing orig median=%d mean=%d fps=%.2f | "
                  "port median=%d mean=%d p95=%d fps=%.2f" %
                  (o["timing"]["median"], o["timing"]["mean"],
                   o["timing"]["fps"], p["timing"]["median"],
                   p["timing"]["mean"], p["timing"]["p95"],
                   p["timing"]["fps"]))
    print("audit: %d/%d scenarios ok" %
          (len(SCENARIOS) - failures, len(SCENARIOS)))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
