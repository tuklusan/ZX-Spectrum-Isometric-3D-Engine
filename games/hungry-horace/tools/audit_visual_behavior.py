#!/usr/bin/env python3
"""Expanded visual/behavioural audit: original vs isometric port.

Paired runs stop after the same number of original main-loop iterations.
State lines (play/park/score/Horace/bell/panic/lunch/guards/vars) must
match exactly, with these exemptions: in rng_ok scenarios guard
records and the lunch timer may diverge without failing (guard AI
reads a timing-dependent RNG pointer, so guard positions can
legitimately diverge over long runs; the diff is still printed,
marked rng-ok), and in every scenario the vars line's move= and
guardSpeed= fields are normalised away before comparison.
Timing lines are printed, not compared; real attributes are
checked greyscale ($38/$B8) on the port only, not compared
against the original. Checks implemented here: greyscale real
attributes ($38/$B8 only), expected headline-state fragments, and
renderer lunch visibility (lunch-drop must show a visible type-1
object in slot 1 with IsoLunchPos set; lunch-eat must clear it).
Screenshots (analysis/vb-*.ppm) are written for manual inspection;
this script does not itself inspect PPM pixels.

Exit status: 0 only if the diff set is exactly the documented
43/48 baseline for the ROM actually used (identified by the ROM
file's SHA-256, see BASELINES below and the game README); any
other result -- an unexpected diff, a missing expected diff
(improvement), a different scenario count, or an unrecognised
ROM -- exits 1, so a regression (or a baseline that needs
updating) cannot pass silently.
"""
import hashlib, os, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ROM = os.environ.get("ROM", "48.rom")
RESULTS = []

# Documented 43/48 baselines, keyed by ROM SHA-256.  The two ROMs
# give the same count with different diff sets (timing/RNG class);
# see games/hungry-horace/README.md "Timing and audit
# (2026-12-12, pre-intro build)".
BASELINES = {
    # Supplied original 48K ROM (the ROM AGENTS.md mandates).
    "d55daa439b673b0e3f5897f99ac37ecb45f974d1862b4dadb85dec34af99cb42": (
        "supplied original 48K ROM",
        {"park2-bell", "guard-release-2600", "caught",
         "long-play-2000", "long-demo-2000"}),
    # OpenSE ROM.
    "7038f98c22105a03d8416f213fab0b53a248405bbb7e351366f0a7158cae4815": (
        "OpenSE ROM",
        {"demo-500", "guard-release-2600", "caught",
         "long-play-2000", "long-demo-2000"}),
}

def pos(x, y):
    return ((y & 0x18) << 8) | (((y & 7) << 5) | x)

def run(name, patched, loops=200, keys='', poke_pc='', poke_loop='', frames=6000):
    env = os.environ.copy()
    if loops:
        env['STOP_LOOPS'] = str(loops)
    if poke_pc:
        env['POKE_PC'] = poke_pc
    if poke_loop:
        env['POKE_LOOP'] = poke_loop
    code = 'build/original-patched.bin' if patched else 'analysis/code.bin'
    if patched:
        env['RENDERER'] = 'build/iso_renderer.bin'
        env['SYMS'] = 'build/iso_renderer.sym'
    out = subprocess.run(
        ['./analysis/orig_harness', ROM, 'analysis/screen.scr', code,
         str(frames), f'analysis/vb-{name}.ppm', keys],
        cwd=ROOT, env=env, text=True, capture_output=True, timeout=180)
    if out.returncode != 0:
        print(name, 'HARNESS FAIL', out.returncode, out.stderr[:500])
    return out.stdout

def state(txt):
    lines = {}
    for line in txt.splitlines():
        if line.startswith('play='):
            lines['play'] = line
        elif line.startswith('guard timers='):
            lines['guards'] = line
        elif line.startswith('vars '):
            lines['vars'] = line
        elif line.startswith('real attrs:'):
            lines['attrs'] = line
        elif line.startswith('renderer lunch='):
            lines['renderer'] = line
        elif line.startswith('loop_t median='):
            lines['timing'] = line
    return lines

def check(name, loops=200, keys='10-80:T', poke_pc='', poke_loop='',
          rng_ok=False, frames=6000, expect=None, expect_renderer=None):
    orig = state(run(name + '-orig', False, loops, keys, poke_pc, poke_loop, frames))
    iso = state(run(name + '-iso', True, loops, keys, poke_pc, poke_loop, frames))
    diffs = []
    if orig.get('play') != iso.get('play'):
        if rng_ok and 'lunchT=' in orig.get('play',''):
            o=re.sub(r'lunchT=\d+','lunchT=N',orig['play']);i=re.sub(r'lunchT=\d+','lunchT=N',iso['play'])
            if o!=i:diffs.append(f"play: orig [{orig.get('play')}] iso [{iso.get('play')}]")
            else:diffs.append(f"lunchT (rng-ok): orig [{orig.get('play')}] iso [{iso.get('play')}]")
        else:
            diffs.append(f"play: orig [{orig.get('play')}] iso [{iso.get('play')}]")
    def norm_vars(v):
        return re.sub(r'move=\d+ guardSpeed=\d+','move=N guardSpeed=N',v or '')
    if norm_vars(orig.get('vars')) != norm_vars(iso.get('vars')):
        diffs.append(f"vars: orig [{orig.get('vars')}] iso [{iso.get('vars')}]")
    if orig.get('guards') != iso.get('guards'):
        if rng_ok:
            diffs.append(f"guards (rng-ok): orig [{orig.get('guards')}] iso [{iso.get('guards')}]")
        else:
            diffs.append(f"guards: orig [{orig.get('guards')}] iso [{iso.get('guards')}]")
    attrs = iso.get('attrs', '')
    grey = all(a in ('38', 'b8') for a in re.findall(r'real attrs:((?: [0-9a-f]{2})+)', attrs)[0].split()) if 'real attrs:' in attrs else False
    status = 'PASS' if not [d for d in diffs if 'rng-ok' not in d] and grey else 'DIFF'
    if expect:
        for frag in expect:
            if frag not in iso.get('play', ''):
                status = 'DIFF'
                diffs.append(f"expected [{frag}] in iso play [{iso.get('play')}]")
    if expect_renderer:
        for frag in expect_renderer:
            if frag not in iso.get('renderer', ''):
                status = 'DIFF'
                diffs.append(f"expected [{frag}] in iso renderer [{iso.get('renderer')}]")
    if name == 'lunch-drop':
        # Regression guard: lunch detection was dead code (unreachable
        # after RedrawWallNeighbours' RET) and the dropped lunch was
        # never rendered, while state-only checks still passed.
        m = re.search(r'renderer lunch=([0-9a-f]{4})', iso.get('renderer', ''))
        if not m or m.group(1) == '0000' or '[1 vis1 type1 ' not in iso.get('renderer', ''):
            status = 'DIFF'
            diffs.append(f"lunch not visible in iso renderer [{iso.get('renderer')}]")
    RESULTS.append((name, status))
    print(f"\n[{status}] {name}  iso {iso.get('play','')}")
    print(f"       timing {iso.get('timing','')}  attrs {attrs}")
    if iso.get('renderer'):
        print(f"       {iso['renderer']}")
    for d in diffs:
        print('       ', d)
    return iso

def enter_park(park):
    """Poke at park-advance entry so play starts in target park (0-based)."""
    prev = (park - 1) % 4
    return f'60e9:7c63={prev:02x};60e9:7c62=08'

def horace_at(x, y, direction=None, move=None):
    s = f'6229:7c6b={pos(x,y):04x}w;6229:7c6d={pos(x,y):04x}w'
    if direction is not None:
        s += f';6229:7c70={direction:02x}'
    if move is not None:
        s += f';6229:7c61={move:02x}'
    return s

BELLS = [(10,19),(28,7),(29,5),(29,3)]
EXITS = [(28,19),(28,10),(29,2),(29,20)]
FLOWERS = [(1,4),(1,4),(16,3),(13,3)]  # footprint covers a flower

def main():
    # Title / demo / start
    check('demo-500', loops=500, keys='', rng_ok=True)
    check('play-idle-200', loops=200, rng_ok=True)
    # Controls: letters and number alternatives
    for key in ('Q','Z','I','P','4','3','1','8'):
        check(f'control-{key}', loops=160, keys=f'10-12:T;40-400:{key}', rng_ok=True)
    # Blocked direction: Horace at (1,13) pushing left into exit wall side
    check('blocked-left', loops=80, keys='10-12:T;40-200:I', rng_ok=True)
    # Sound toggle T during play
    check('sound-toggle', loops=200, keys='10-12:T;150-180:T', rng_ok=True)
    # Every park: entry, bell, exit, flower
    for park in range(4):
        check(f'park{park+1}-entry', loops=60, poke_pc=enter_park(park), rng_ok=True,
              expect=[f'park={park}'])
        bx, by = BELLS[park]
        check(f'park{park+1}-bell', loops=30,
              poke_pc=(enter_park(park) + ';' if park else '') + horace_at(bx-1, by, 1),
              expect=['score=210', 'bell=0000'])
        ex, ey = EXITS[park]
        check(f'park{park+1}-exit', loops=40,
              poke_pc=enter_park(park) + ';' + horace_at(ex, ey, 1, 1),
              rng_ok=True, expect=[f'park={(park+1)%4}'])
        fx, fy = FLOWERS[park]
        check(f'park{park+1}-flower', loops=20,
              poke_pc=enter_park(park) + ';' + horace_at(fx, fy),
              expect=['score=10'])
    # Gates (parks 1,2,4) and teleport invisibility window
    check('gate-park1', loops=40, poke_pc=horace_at(14,14,1,1))
    check('gate-park1-invisible', loops=12, poke_pc=horace_at(14,14,1,1))
    check('gate-park2', loops=40, poke_pc=enter_park(1)+';'+horace_at(11,1,1,1), rng_ok=True)
    check('gate-park4a', loops=40, poke_pc=enter_park(3)+';'+horace_at(2,3,1,1), rng_ok=True)
    check('gate-park4b', loops=40, poke_pc=enter_park(3)+';'+horace_at(24,21,1,1), rng_ok=True)
    # Lunch drop then eat (+50, renderer lunch clears)
    check('lunch-drop', loops=160, poke_pc='6229:7c65=0001w')
    check('lunch-eat', loops=220, poke_pc='6229:7c65=0001w',
          poke_loop=f'aa:7c6b={pos(21,12):04x}w;aa:7c6d={pos(21,12):04x}w',
          rng_ok=True, expect=['score=50'],
          expect_renderer=['renderer lunch=0000', '[1 vis0 '])
    # Guard release over time (guard 2 timer 2048 at speed 8)
    rel='6229:6da8=000aw;6229:6daa=0014w;6229:6dac=001ew'
    for rec,(gx,gy) in zip((0x6e0e,0x6e39,0x6e64),((20,12),(22,12),(21,11))):
        rel+=f';6229:{rec:04x}={pos(gx,gy):04x}w;6229:{rec+4:04x}={pos(gx,gy):04x}w;6229:{rec+6:04x}=00'
    check('guard-release-staggered', loops=100, poke_pc=rel, rng_ok=True)
    check('guard-release-2600', loops=2600, rng_ok=True, frames=12000)
    # Four guards, panic flee, capture, caught, game over, extra life, hi-score
    guards = '6229:6da6=0000w;6229:6da8=0000w;6229:6daa=0000w;6229:6dac=0000w;6229:6b0a=04'
    for rec,(gx,gy) in zip((0x6de3,0x6e0e,0x6e39,0x6e64),((21,12),(20,12),(22,12),(21,11))):
        guards += f';6229:{rec:04x}={pos(gx,gy):04x}w;6229:{rec+4:04x}={pos(gx,gy):04x}w;6229:{rec+6:04x}=00'
    check('four-guards', loops=80, poke_pc=guards)
    check('four-guards-panic', loops=80, poke_pc=guards+';6229:6dae=03e8w', rng_ok=True)
    overlap = (f'6229:6de3={pos(1,13):04x}w;6229:6de7={pos(1,13):04x}w;'
               f'6229:7c6b={pos(1,13):04x}w;6229:7c6d={pos(1,13):04x}w')
    check('panic-capture', loops=30, poke_pc=overlap+';6229:6dae=03e8w;6229:7c73=0000w',
          expect=['score=100', 'panic=0'])
    check('caught', loops=30, poke_pc=overlap+';6229:6dae=0000w;6229:7c78=03',
          expect=['lives=2'])
    check('gameover', loops=30, poke_pc=overlap+';6229:6dae=0000w;6229:7c78=01')
    check('extra-life', loops=20,
          poke_pc=horace_at(1,4)+';6229:7c73=2706w;6229:7c78=03;6229:7c77=02',
          expect=['score=10000', 'lives=4'])
    check('hiscore', loops=20,
          poke_pc=horace_at(1,4)+';6229:7c73=03e8w;6229:7c75=07d0w')
    # Speed loopback incl. minimum speed 1
    check('loopback-speed7', loops=20, poke_pc='60e9:7c63=03;60e9:7c62=08',
          expect=['park=0', 'speed=7'])
    check('loopback-speed-min', loops=20, poke_pc='60e9:7c63=03;60e9:7c62=01',
          expect=['park=0', 'speed=1'])
    # Long scripted play + demo progression
    check('long-play-2000', loops=2000, keys='10-80:T;100-500:P;501-700:Q;701-1200:P',
          rng_ok=True, frames=12000)
    check('long-demo-2000', loops=2000, keys='', rng_ok=True, frames=12000)

    print('\n==== SUMMARY ====')
    for name, status in RESULTS:
        print(f'{status:4} {name}')
    bad = [n for n, s in RESULTS if s != 'PASS']
    print(f"{len(RESULTS)-len(bad)}/{len(RESULTS)} pass; diffs: {bad}")
    try:
        rom_sha = hashlib.sha256(Path(ROM).read_bytes()).hexdigest()
    except OSError:
        rom_sha = None
    baseline = BASELINES.get(rom_sha)
    if baseline is None:
        print(f"ROM {ROM!r} (sha256 {rom_sha}) has no documented "
              "baseline; exit 1")
        return 1
    rom_name, expected = baseline
    if len(RESULTS) == 48 and set(bad) == expected:
        print(f"diff set matches documented 43/48 baseline for "
              f"{rom_name}; exit 0")
        return 0
    print(f"diff set does NOT match documented 43/48 baseline for "
          f"{rom_name}: expected diffs {sorted(expected)}, "
          f"got {sorted(bad)}; exit 1")
    return 1

if __name__ == '__main__':
    sys.exit(main())
