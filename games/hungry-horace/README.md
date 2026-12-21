# Hungry Horace 3D — ZX Spectrum 48K isometric conversion

Hungry Horace 3D is a faithful isometric conversion of Hungry
Horace, the 1982 ZX Spectrum game by William Tang, (c) 1982 Beam
Software, published by Psion. This is not a remake or an
inspired-by game: the original 1982 code, from the tape the
builder supplies, runs at its original addresses and makes every
gameplay decision, preserving the four parks, Horace, guards and
their AI/release timers, bell and panic behaviour, lunch
dropping, flowers, gates/teleports, exits, scoring, extra lives,
demo/attract mode, sounds and keyboard handling. Only the
rendering is redirected, to a greyscale isometric park in which
the original sprite bitmaps are billboarded and wall tiles become
raised isometric hedge segments.

![Hungry Horace on the ZX Spectrum, original 2D left and isometric 3D conversion right, across all four parks](../../screenshots/hungry-horace-hero.gif)

## Build

Requirements: `make`, `pasmo` (Makefile `PASMO`, default
`pasmo` on `PATH`) and `python3`, and for verification `gcc`
with libz80ex (audit harness), the Fuse emulator
(screenshots), and a 48K Spectrum ROM you
supply (`ROM=/path/to/48.rom`). See `../../AGENTS.md`
Toolchain.

Build inputs not in this repo (distribution constraints):
`analysis/code.bin`, `analysis/screen.scr` and generated
`src/backgrounds.bin`. Supply your own exact original Hungry
Horace tape (standard-speed `.tap` or `.tzx`) and the builder
extracts/generates them. Note what the builder does and does
not verify: `tools/extract_original.py` checks each tape
block's checksum (self-consistency) and matches the two CODE
blocks by header type, length and load address only (block
names are not checked), and `tools/make_patched.py` asserts the
original screen-destination operands and greyscale constants
it overwrites (including the `$07` AND colour-mask operands at
`$675F`/`$67F7`), but not the hook call sites' original operands
or the rest of the code. A different revision with the same
block layout and those operands would therefore still be
patched; the expected tape hash below is only
produced from the exact original.

```sh
cd games/hungry-horace
make ORIGINAL=/path/to/HungryHorace.tzx   # TAP + SNA in build/
make test ORIGINAL=/path/to/HungryHorace.tzx ROM=/path/to/48.rom
```

Defaults if the arguments are omitted: `ORIGINAL=HungryHorace.tzx`
and `ROM=48.rom` in this directory. `make test` is a 900-frame
smoke run, not the paired audit; the paired audits are
`tools/audit.py` (print-only scenario runs for manual
comparison, no assertions) and
`tools/audit_visual_behavior.py` (48-scenario asserting visual
audit, exemptions in its docstring), both run as below with
`ROM=` set.

Building from your supplied original tape writes:

- `build/hungry-horace-isometric-48k.tap` — 48K tape image. BASIC loader
  loads the original loading screen, patched original code at `$5FB5`,
  renderer/background data at `$9B00`, then `RANDOMIZE USR 24576`.
- `build/hungry-horace-isometric-48k.sna` — 48K snapshot starting at
  `$6000` for instant emulator loading.

The built tape necessarily contains the original game; do not
redistribute it or the extracted original data. Building from
the original tape as above produces
`hungry-horace-isometric-48k.tap` with SHA-256
`05535f0a537967d15ee072b2e85c6974e0ceb6491f4ae1d69d25d21a234a0d78`
(40,658 bytes; VGA-font credit intro, BORDCR border fix,
2026-12-21 lunch dead-code fix, exact `IsoDelay` arithmetic,
exit-arrow phase-4 pattern and `ObjCurCount` fixes). The tape
is not in this repo.

`tools/extract_original.py` reads a standard-speed `.tap`/`.tzx`,
verifies block checksums, and extracts the loading screen
(CODE 6912 at `$4000`) and game code (CODE 8267 at `$5FB5`);
`tools/make_backgrounds.py` then generates the four pre-drawn
greyscale isometric park backgrounds from the original park
maps into `src/backgrounds.bin` — and, because the compressed
stream lengths set the park stream addresses, it also rewrites
the four `LD HL` stream-address operands in
`adapter/hungry_horace_hooks.asm` (`DBPark0`-`DBPark2` and the
park-4 load) in place. That rewrite is part of the build: with
the exact original it reproduces the committed operands
unchanged, but if stream lengths ever change, expect a dirty
working tree in that file and commit the new operands with
the change that caused them; do not hand-edit those operands.
`make analysis/orig_harness` then
`ROM=/path/to/48.rom python3 tools/audit.py` reruns the original-vs-port scenario audit. New ports follow
`../../AGENTS.md`.

## Controls

The original controls, unchanged:

- `Q` up, `Z` down, `I` left, `P` right
- Number-key alternatives from the original: `4` up, `3` down,
  `1` left, `8` right
- `T` toggles the original sound/border behaviour
- Any key at the title starts play; demo mode runs after the title
  timeout, as in the original. There is no pause, as in the original.

## Timing and audit results

Measurements from 2026-12-12 (pre-intro build) and the current
build's re-run on 2026-12-21:

Literal cycle-for-cycle identity is impossible once a different
renderer draws a different picture, so the port preserves the original
main-loop period instead: renderer work is charged against the
original delay routine, which is shortened by the estimated renderer
cost. Headless libz80ex harness measurements (OpenSE ROM), stopping
after the same number of original main-loop iterations:

- Scripted play, 2,000 loops: original median loop 32,929 T-states,
  mean gameplay loop 34,543; isometric port median 33,016 (+0.3%),
  mean 39,845 (+15%). End state matched: park 1, lives 3, score 50,
  same Horace position and lunch timer. The mean is pulled up by
  movement/animation frames where several 16x16 sprites are restored
  and redrawn; ordinary loops are cycle-close.
- Four guards released, 80 loops: original median 57,666, mean
  63,114; port median 58,352 (+1.2%), mean 73,289 (+16%). Guard
  positions/directions matched exactly. With four active guards the
  original delay count is almost exhausted, so renderer work cannot
  be fully charged against it.
- Park transitions remain slower than the original (background
  decompression, first-park sprite-cache build and display copy).

Scenario audit, original vs port at the same loop count (state matched
unless noted):

- Bell: Horace reaching the cell adjacent to the park-1 bell scored
  210, cleared the bell and set panic to 996 in both; the guard used
  the original panic sprite.
- Multiple guards: all four released guards moved and rendered;
  positions/directions matched.
- Park loopback: advancing from park 4 returned to park 1 and
  decremented speed 8 -> 7 in both.
- Exit and gate: park 1 exit advanced to park 2; gate teleport moved
  Horace to the original destination in both.
- Scoring: flower 10; panic guard capture 100 with guards reset and
  stunned; extra life at 10,000. Lunch/fruit dropping is original
  logic and the dropped lunch is now rendered (see below).
- Caught/game over: lives 3 -> 2 and play resumed; lives 1 -> game
  over and demo/title flow, in both.

Bugs found by this audit and fixed: dropped lunch was never rendered
(previous-object count was never set, and — found 2026-12-21, after
that fix — the lunch detection/eating code in `UpdateTiles` was
unreachable dead code, sitting after `RedrawWallNeighbours`' `RET`;
it is now restructured so the flower scan falls through to lunch
detection, with `RedrawWallNeighbours` moved to the end of the
adapter file, and the audit asserts the dropped lunch is a visible
renderer object); sprite-cache addressing wrapped
for sprite index >= 4, garbling most Horace/guard/bell frames; exact
stun/teleport timers in the render checksum caused full redraws every
loop. Animation frames now update when the original animation frame
bits change, not only on movement. Later rendering fixes:
park draw forces a full dynamic redraw (stale previous objects could
leave the bell undrawn), neighbour redraw uses exact rectangle
overlap (a 20px threshold missed 24px-wide phase-4 sprite rectangles,
erasing bell/fruit until their next frame), and sprites use masked
OR over hedges. Bell placement verified: park 1 setup word $106A =
char (10,19) in both original and port; its raised sprite against the
hedge north of it makes it look further back than its footprint.

The measurements in this section are from the 2026-12-12
pre-intro build (OpenSE ROM, as noted above). The expanded
visual/behavioural audit (`tools/audit_visual_behavior.py`,
48 paired original-vs-port scenarios at equal loop counts)
on that pre-intro build covered: demo,
play start, Q/Z/I/P and 4/3/1/8 controls, blocked direction, sound
toggle, entry/bell/exit/flower in all four parks, gates in parks
1/2/4, teleport invisibility, lunch drop and eat (+50), staggered
guard release, four guards and panic, panic capture, caught, game
over, extra life, hi-score, speed loopback including minimum speed,
and 2,000-loop scripted play/demo; 46/48 matched exactly on
headline state on that pre-intro build. That is not the current
build's result under either ROM. Current build (VGA-font intro
plus the 2026-12-21 lunch dead-code fix and the 2026-12-21
`IsoDelay` exact-arithmetic, exit-arrow phase-4 pattern and
`ObjCurCount` fixes, tape SHA-256 in Build above), re-run
2026-12-21 (twice, stable) with
`make analysis/orig_harness` then
`ROM=/path/to/48.rom python3 tools/audit_visual_behavior.py`:
**43/48 with the supplied original 48K ROM** (the ROM
`../../AGENTS.md` mandates for verification), diffs
`park2-bell`, `guard-release-2600`, `caught`,
`long-play-2000`, `long-demo-2000`; **43/48 with the OpenSE
ROM**, diffs `demo-500`, `guard-release-2600`, `caught`,
`long-play-2000`, `long-demo-2000`. In `park2-bell` under the
original ROM the headline state matches (score 210, bell
cleared, panic 996) and only the first guard's record
(position/direction) differs — a timing/RNG-class difference
that the OpenSE ROM's different timing does not trigger;
conversely `demo-500` diverges only under OpenSE, the same
long-run timing/RNG class. The other diffs are the known
classes: `caught` is a sound-mask difference from T-key frame
alignment, and `guard-release-2600`/`long-play-2000`/
`long-demo-2000` are long-run guard-RNG divergence. Always
name the ROM when quoting this audit; the two ROMs give the
same count with different diff sets. The audit script exits 0
only when the diff set exactly matches the documented 43/48
baseline for the ROM used (identified by the ROM file's
SHA-256); any unexpected diff, missing expected diff,
different scenario count or unrecognised ROM exits 1, so a
regression cannot pass silently. Visual checks: all four
parks, demo/play/panic/lunch/caught/game-over scenes inspected,
including the dropped lunch visible in the park-1 lunch-drop
screenshot; the audit script itself asserts greyscale real
attributes and that lunch-drop shows a visible type-1 renderer
object (slot 1, `IsoLunchPos` set) which lunch-eat clears. A foreground-
hedge occlusion redraw was tried and rejected: it cost enough
renderer time to disturb long-run timing/input alignment, so depth
remains masked-OR billboarding.

## How the conversion works

Only the rendering is redirected:

- Original gameplay screen writes go to a shadow Spectrum screen at
  `$8000` (bitmap) / `$9800` (attributes), so the original collision,
  tile, sprite save-under and scoring code sees exactly the 2D screen
  it expects.
- A new isometric renderer at `$9B00` reads the original variables and
  shadow state and draws the real display at `$4000` / `$5800`.
- Horace, guards, bell and lunch are the original 16x16 sprite bitmaps,
  billboarded into the isometric park. Wall tiles become raised
  isometric hedge segments according to the original tile types;
  flowers, exits and gate openings are drawn at their original cells.
- Everything is greyscale: hedges are checkerboard-dithered black on
  grey with a solid top edge, and Horace, guards, bell, lunch, flowers,
  exits, gates, HUD and title are solid black on grey. Hedge pattern
  columns are mostly 8 pixels thick vertically (half Horace's
  16-pixel height), with thinner/thicker columns at segment ends and
  corners (2-12 pixels across the six tile patterns); the 13-row
  pattern bounding box is the isometric slope. The loading screen bitmap is original
  with attributes converted to black/grey/white. Caught and game-over
  flashes use the Spectrum flash bit in black/grey.

The renderer is split into a reusable engine (`../../engine/`,
see `../../doc/API.md` and `../../doc/PORTING.md`) and the
Hungry Horace adapter (`adapter/`). Other 2D Spectrum games can reuse the engine
by writing an adapter: configuration, object/tile/HUD callbacks,
sprite-index mapping, and scene/frame/delay hooks. The SNA sets
BORDCR to BORDER 7 like the TAP loader, so the ROM beeper border
stays white instead of flashing black/white against the game
sound writes.

### Exact patches to the original binary

`tools/make_patched.py` changes only rendering destinations and hooks:

- Gameplay bitmap operands `$4000 -> $8000` at operand addresses
  `$6141 $6150 $616A $6213 $656C $65C8 $6BDA $6C24 $6C6C $6CC6`
- Gameplay bitmap operands `$4007 -> $8007` at `$6196 $65F3 $6749`
- HUD attribute flash operand `$5800 -> $9800` at `$6184`
- `$6146` park draw call -> `IsoParkDraw`
- `$624A` delay/bell-sound call -> `IsoFrame` (renders, then jumps to
  the original delay/sound routine)
- `$69CC` delay-loop call -> `IsoDelay` (subtracts the estimated
  renderer cost from the original delay count, where the count
  has headroom; busy frames can still run long, see Timing and audit results)
- `$6766` caught-sequence Horace draw -> `IsoCaught`
- Title route, two steps: `$604C` intro/banner draw ->
  `CALL IsoTitle; JP $6086` (centred VGA-font credit text), then
  `$6086` (the removed flashing attribute cycle's entry, also
  the title loop's return point) -> `CALL IsoTitleDelay;
  JP $60AA`, padding each title-loop iteration for the removed
  flashing attribute cycles; original title music/attract/key
  loop then runs from `$60AA` unchanged
- `$6C0F` attribute-address routine -> `IsoAttrAddr`, which maps
  gameplay position offsets and the shadow bitmap to shadow attributes
  `$9800`, while the title screen's real bitmap address still maps to
  real attributes `$5800`
- Greyscale attribute constants: title clear `$6024` `$3F -> $38`;
  caught/game-over colour-cycle masks at `$675F $67F7`
  (`AND $07`, asserted by the builder) become `AND 0`, and their `OR $38` operands at `$6761 $67F9` become
  `OR $B8` (black/grey flash). The title colour cycle itself is
  skipped by the intro hook above

Changed bytes: 30 rendering bytes, plus 12 intro bytes
(`CALL IsoTitle; JP $6086` at `$604C`, `CALL IsoTitleDelay;
JP $60AA` at `$6086`).
No park data, sprite data, AI, movement, scoring, sound or timing
constants are changed.

### Memory map

- `$4000-$57FF` real bitmap, `$5800-$5AFF` real attributes
- `$5FB5-$7FFF` original code/data/variables, entry `$6000`
- `$8000-$97FF` shadow bitmap, `$9800-$9AFF` shadow attributes
- `$9B00-$AF1D` isometric renderer code/data (free gap `$AF1E-$AFFF`, 226 bytes)
- `$B000-$C7FF` static isometric background bitmap
- `$C800-$CAFF` static isometric background attributes
- `$CB00-$CDFF` renderer tile-state copy of the current park
- `$CE00/$CF00` previous/current dynamic object lists
- `$CF80/$CFA0` converted lunch sprites
- `$D000-$D7FF` pre-shifted original sprite cache
- `$D800-$F9C8` RLE-compressed greyscale isometric park backgrounds
- `$F9C9-$FACF` intro credit text
- `$FAD0-$FDCF` VGA 8x8 intro font (ASCII 32-127, 768 bytes; bit-reversed)
- `$FDD0-$FFFF` free (560 bytes, largest contiguous free block;
  ~1,138 bytes total including buffer slack)

## Known limitations

- Horace, guards and lunch are drawn with masked OR, so dithered
  hedges show through transparent sprite pixels instead of being
  blanked by the sprite rectangle. The bell also uses masked OR (rectangle clearing ate into hedges) so
  it stands out from hedges. There is no colour clash: every gameplay
  attribute is black/grey ($38, or $B8 while flashing).
- The isometric view is smaller than the original 2D park because the
  full 32x24 park is fitted into the display with the HUD.
- Park-transition pause is longer than the original (see Timing and audit results).
- Demo-mode HUD text can appear inverted while the original HUD
  attribute flash is active; that flash behaviour comes from the
  original code.

## Original credits

Original game by William Tang, (c) 1982 Beam Software,
published by Psion. Those rights remain their owners'; this
builder and its adapter are covered by the repository
[LICENSE](../../LICENSE). Intro text uses the VGA 8x8 font from
tuklusan/font8x8 (Daniel Hepper font8x8, IBM public domain VGA
glyphs via Marcel Sondaar; public domain).

Other conversions: [Zebbedy 3D](../zebbedy/README.md) · [UFO 3D](../ufo/README.md) · [ZX Spectrum Isometric 3D Engine](../../README.md)
