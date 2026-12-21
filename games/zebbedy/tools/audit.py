#!/usr/bin/env python3
"""Paired equivalence audit: original Zebbedy vs isometric port.

Runs both tapes headlessly in tools/harness.c at equal main-loop
counts (scroll-routine entries), with loop-aligned scripted keys
(LOOPKEYS) and optional BASIC-variable pokes (POKEVAR) to reach
stages/states deterministically.  Compares headline BASIC variables
and the port shadow screen against the original real screen.

Known accepted divergence: hole positions are seeded from the
Spectrum FRAMES/RND state at setup, so they differ between runs
(original load timing vs port intro key-press timing) exactly as
they would between two original loads.  Exemptions from the
byte-for-byte shadow comparison (rows 0-21 only; rows 22-23 are
not compared): platform-row bitmap bytes in every scenario
(the hole cells), and the whole non-platform bitmap/attribute
diff in the RNG scenarios jump, jump-hold, stage3-robot and
stage4-alien (reported, not failed).  Headline variables are
compared only in compare_vars scenarios, always excluding q
(the stage-2 UFO position), and excluding men in jump
(hole-RNG death timing).  Loop counts must match the target
and port real attributes in rows 0-21 must be only $38 in
every scenario.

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
HARNESS = "/tmp/zebbedy-harness"

# name, stoploops, loopkeys, pokevar, compare_vars
SCENARIOS = [
    ("no-input",      60, "", "", True),
    ("move-left",     40, "5-14:1", "", True),
    ("move-right",    40, "5-14:2", "", True),
    ("wrap-left",     60, "5-40:1", "", True),
    ("jump",          12, "5-5:0", "", True),
    ("jump-hold",     12, "5-11:0", "2:men=99", False),
    ("bell-stage2",   20, "", "5:x=1;5:y=0", True),
    ("stage2-ufo",    80, "", "2:st=2", False),
    ("stage3-robot",  35, "", "2:st=3", False),
    ("stage4-alien",  35, "", "2:st=4", False),
    ("death-fall",    30, "", "5:y=18;5:x=15;5:men=5", False),
    ("long-play",    300, "10-30:1;60-80:2;120-121:0;200-220:1", "", False),
]

VAR_RE = re.compile(r"(\w+)=(-?[\d.]+)")
LOOP_RE = re.compile(
    r"loop_t n=(\d+) median=(\d+) mean=(\d+) p95=(\d+) min=(\d+) max=(\d+) "
    r"fps_median=([\d.]+)")


def run(tap, stoploops, loopkeys, pokevar, shot, memdump, port):
    env = dict(os.environ)
    env["STOPLOOPS"] = str(stoploops)
    if loopkeys:
        env["LOOPKEYS"] = loopkeys
    if pokevar:
        env["POKEVAR"] = pokevar
    if shot:
        env["SHOTS"] = "%d@%s" % (stoploops, shot)
    keys = "120-135:ANY" if port else ""
    frames = 600 + stoploops * 250
    out = subprocess.run(
        [HARNESS, ROM, tap, str(frames), "/tmp/zebbedy-audit.ppm", keys, memdump],
        env=env, capture_output=True, text=True, timeout=120)
    text = out.stdout + out.stderr
    vars_ = {}
    for line in text.splitlines():
        if line.startswith("vars:"):
            vars_ = {k: float(v) for k, v in VAR_RE.findall(line)}
    m = LOOP_RE.search(text)
    timing = None
    if m:
        timing = {"n": int(m.group(1)), "median": int(m.group(2)),
                  "mean": int(m.group(3)), "p95": int(m.group(4)),
                  "fps": float(m.group(7))}
    attrs = []
    for line in text.splitlines():
        if line.startswith("real attrs:"):
            attrs = line.split(":")[1].split()
    loops = None
    m = re.search(r"loops=(\d+)", text)
    if m:
        loops = int(m.group(1))
    return {"vars": vars_, "timing": timing, "attrs": attrs,
            "loops": loops, "text": text}


def screen_diffs(orig_mem, port_mem):
    """Bitmap/attr byte diffs, original screen vs port shadow, rows 0-21.
    Returns (non_platform_bmp_diff, attr_diff, platform_bmp_diff)."""
    def rowbytes(m, base, r):
        out = b""
        for py in range(8):
            y = r * 8 + py
            addr = base | ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2)
            out += m[addr:addr + 32]
        return out
    bmp = attr = plat = 0
    for r in range(22):
        ob, pb = rowbytes(orig_mem, 0x4000, r), rowbytes(port_mem, 0x8000, r)
        d = sum(a != b for a, b in zip(ob, pb))
        if r in (2, 5, 8, 11, 14, 17, 20):
            plat += d
        else:
            bmp += d
        oa = orig_mem[0x5800 + r * 32:0x5800 + r * 32 + 32]
        pa = port_mem[0x9800 + r * 32:0x9800 + r * 32 + 32]
        attr += sum(a != b for a, b in zip(oa, pa))
    return bmp, attr, plat


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    orig_tap, port_tap = sys.argv[1], sys.argv[2]
    subprocess.run(["gcc", "-O2", "-o", HARNESS,
                    os.path.join(HERE, "harness.c"), "-lz80ex"], check=True)
    os.makedirs(SHOTDIR, exist_ok=True)
    failures = 0
    for name, loops, keys, poke, cmp_vars in SCENARIOS:
        shot = os.path.join(SHOTDIR, name + ".ppm")
        o = run(orig_tap, loops, keys, poke, None, "/tmp/zebbedy-orig.bin", False)
        p = run(port_tap, loops, keys, poke, shot, "/tmp/zebbedy-port.bin", True)
        problems = []
        if o["loops"] != loops or p["loops"] != loops:
            problems.append("loops orig=%s port=%s want=%d" %
                            (o["loops"], p["loops"], loops))
        if cmp_vars:
            for k in sorted((set(o["vars"]) | set(p["vars"])) - {"q"}):
                if o["vars"].get(k) != p["vars"].get(k):
                    if name == "jump" and k == "men":
                        pass  # hole-RNG death timing, see above
                    else:
                        problems.append("var %s orig=%s port=%s" %
                                        (k, o["vars"].get(k), p["vars"].get(k)))
        with open("/tmp/zebbedy-orig.bin", "rb") as f:
            om = f.read()
        with open("/tmp/zebbedy-port.bin", "rb") as f:
            pm = f.read()
        bmp, attr, plat = screen_diffs(om, pm)
        # Death/enemy scenarios diverge through FRAMES-seeded RND
        # (hole positions, robot/alien t, UFO q) and death-sequence
        # timing; report those diffs as notes, not failures.  Strict
        # scenarios above must match byte-for-byte.
        rng_scenario = name in ("jump", "jump-hold", "stage3-robot",
                                "stage4-alien")
        if bmp and not rng_scenario:
            problems.append("shadow bitmap diff (non-platform) %d bytes" % bmp)
        if attr and not rng_scenario:
            problems.append("shadow attr diff %d bytes" % attr)
        # HUD-sync assertion: port real row 22 must equal the
        # shadow HUD row 21 byte-for-byte (regression: displayed
        # score lagged one step when UpdateHud triggered on
        # sc/hi/men changes instead of the shadow bitmap).
        def hudrow(m, base, r):
            out = b""
            for py in range(8):
                y = r * 8 + py
                addr = base | ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2)
                out += m[addr:addr + 32]
            return out
        hud_diff = sum(a != b for a, b in zip(hudrow(pm, 0x4000, 22),
                                              hudrow(pm, 0x8000, 21)))
        if hud_diff:
            problems.append("HUD real row22 vs shadow row21 diff %d bytes"
                            % hud_diff)
        real_attrs = sorted(set(pm[0x5800:0x5800 + 22 * 32]))
        if real_attrs != [0x38]:
            problems.append("port real attrs rows0-21 %s (want only 38)" %
                            [hex(a) for a in real_attrs])
        status = "FAIL" if problems else "ok"
        if problems:
            failures += 1
        print("%-14s %s loops=%d vars_o=%s vars_p=%s shadow_bmp=%d attr=%d "
              "hole_plat_bmp=%d" % (
                  name, status, loops,
                  {k: o["vars"].get(k) for k in ("sc", "men", "st", "x", "y")},
                  {k: p["vars"].get(k) for k in ("sc", "men", "st", "x", "y")},
                  bmp, attr, plat))
        for pr in problems:
            print("    " + pr)
        if o["timing"] and p["timing"]:
            print("    timing orig median=%d fps=%.2f | port median=%d "
                  "mean=%d p95=%d fps=%.2f" % (
                      o["timing"]["median"], o["timing"]["fps"],
                      p["timing"]["median"], p["timing"]["mean"],
                      p["timing"]["p95"], p["timing"]["fps"]))
    print("audit: %d/%d scenarios ok" % (len(SCENARIOS) - failures, len(SCENARIOS)))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
