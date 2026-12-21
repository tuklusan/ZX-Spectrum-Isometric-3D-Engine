# UFO 3D — ZX Spectrum 48K isometric conversion

UFO 3D is a faithful isometric conversion of UFO, the ZX
Spectrum game by Julian Wood, (c) 1984 Julian Wood, published
as a type-in in *Your Computer* in December 1984. The original
game logic, data, scoring, controls, sound and timing
constants run unchanged, preserving the human, the chasing
aliens, the pulsing energy block and the deposit-the-dead-alien
scoring as each screen adds an alien, up to ten. Only the
rendering changes: the 2x2 wall blocks become raised
checkerboard-dithered isometric terraces and the original 8x8
UDG bitmaps, scaled x2, are billboarded over them, greyscale
only.

![UFO on the ZX Spectrum, original 2D left and isometric 3D conversion right, across levels 1 to 5](../../screenshots/ufo-hero.gif)

## Build

```
cd games/ufo
make ORIGINAL=/path/to/UFO.tap
make test ORIGINAL=/path/to/UFO.tap ROM=/path/to/48.rom
```

Defaults if the arguments are omitted: `ORIGINAL=UFO.tap` and
`ROM=48.rom` in this directory. `make test` runs the paired
audit. Toolchain, font provenance, rights, tape-distribution
and Hungry Horace protection follow
[`../../AGENTS.md`](../../AGENTS.md) and the
[Hungry Horace 3D README](../hungry-horace/README.md); no
engine code was changed for this port (the 2026-12-21
`SortPasses` fix is documentation/template only), and Hungry
Horace and Zebbedy were rebuilt and re-audited after their own
2026-12-21 adapter fixes (see their READMEs for current
hashes and audit baselines).

The builder needs the exact original UFO tape (block
checksums and layout asserted); it accepts `.tap` and standard-speed
`.tzx`, but the paired audit (`make test`) parses TAP blocks,
so audit with the `.tap` form (2,182 bytes, SHA-256
`88226d21485d335d4cb3f5e0ed8f7bccf5699646b0c3a944796420780c236611`).
Building produces `build/ufo-isometric-48k.tap`, 6,555 bytes,
SHA-256 `024caac548428226e4097d93eaad85f73e4385faf1bcb20e081cc25a87a9d6f3`.
The tape is not in this repo.

## Controls

The original keys: **6** left, **7** right, **8** up, **9**
down, **0** halt (waits for another key), **SPACE** to play.
Collide with the energy block (embedded in a wall) to gain the
power to kill one alien; the powered human is ringed in the
port (the original gives no visual powered indication). After
a kill, go to the bottom row and press down to deposit the
dead alien; deposited aliens are shown along the bottom edge
and score a bonus when the timer reaches zero. Each screen
adds an alien, up to ten.

## Timing and audit results

Acceptance results (2026-12-20; re-run 2026-12-21 after the
scene-count fix, 14/14 again):

Paired audit (`tools/audit.py`, headless libz80ex harness with
the original 48K ROM, equal player-step counts by key-read
entries at $6276, loop-aligned scripted keys, forced RNG seed):
**14/14 scenarios ok**, repeated fresh with zero defects.
Scenarios (all 14, by their `tools/audit.py` names): no-input,
move-right, right-edge, left-blocked, up-corridor,
up-wall-blocked, down-no-deposit, energy-pickup, kill-deposit,
death, game-over, time-up-level2, level5-aliens and long-play
(300 steps). In strict
scenarios (all but game-over, whose shadow diff is
reported-not-failed; see the audit docstring) the port shadow
screen matches the original real screen byte-for-byte (bitmap
and attributes) and headline state
(score/lives/time/human/energy/alien slots/flags/deposited)
matches exactly in every scenario. Real-display attributes are only `$38` and the
border is white. The 0=HALT key was also exercised manually on
both versions (frame-timed keys).

Screenshots inspected in the harness: intro, gameplay (terraces,
human, alien, pulsing energy, HUD), powered ring, kill/deposit
(deposited alien on the bottom edge), level-5 aliens, time-up
level 2, death, GAME OVER text over the scene, long play.

Timing (player-step period): no-input original median
133,358 T-states (26.20 steps/s), port median 136,799
(25.54 steps/s, +2.6%); moving right original median 168,861
(20.69/s), port 172,304 (20.28/s, +2.0%); 300-step long play
original median 152,175 (22.96/s), port 152,536 (22.91/s,
+0.2%). Mean/p95 are higher in the port on scene transitions
(death/time-up background rebuild + copy) and in the level-5
scenario (median 160,923 vs 133,358, 21.71 vs 26.20 steps/s)
where five aliens move; controls are sampled once per step
exactly as the original and the game remains human-playable at
close to the original pace.

## How the conversion works

The 2x2 wall blocks become raised checkerboard-dithered
isometric terraces (east = screen down-right, south = screen
down-left), and the human, the chasing aliens and the pulsing
energy block are the original 8x8 UDG bitmaps scaled x2 and
billboarded over them. Greyscale only (black/grey/white,
attribute `$38` everywhere on the real display, white border).

The standard VGA-font intro (`../../engine/iso_intro.asm` +
`../../engine/vga_font.asm`, opt-in) replaces the title banner
on the real display, then re-enters the original title loop:
its colour-cycling checkerboard banner draws into the shadow
screen while the original beeps and SPACE start control run
with their original timing. The controls line, sound sweep and
start tune are likewise the original code.

UFO is entirely machine code: a BASIC loader (`UFO`, 469 bytes,
no autostart) that animates "UFO IS LOADING", loads CODE `c`
24500,1663 and calls `RANDOMIZE USR 25807` ($64CF). The port
keeps the original code running and redirects its rendering,
mirroring the Hungry Horace shadow-screen method:

### Patches and shadow-screen hooks

* A new autostart loader CLEARs 24499, sets BORDER/PAPER 7,
  INK 0, loads the patched original code and the renderer at
  $9B00, and calls the original entry $64CF.
* 17 patches to the original code block (asserted byte-for-byte
  by `tools/make_patched.py`, listed in `build/patches.txt`):
  nine screen-write destinations redirected to the shadow screen
  at $8000/$9800 (CLS, print-char, set-print-position,
  get-attribute collision reads, wall/border/bottom attributes),
  two border values blue -> white (greyscale), and six hooks:
  five call-operand redirects (title -> intro + original title
  loop, draw-field -> scene hook, tune -> render-then-tune,
  read-keys/move -> move-then-render, print GAME OVER ->
  greyscale copy) plus the 3-byte `LD BC,5121` delay setup
  replaced by `CALL DelayHook`. No logic, data, scoring, sound or timing
  constants are altered.
* The adapter (`adapter/`) reads the original variables
  ($5B00-$5B1F score/human/lives/time/energy/aliens, $5CB0
  flags, $5CB1 deposited count) and the shadow screen, builds
  the terrace background from the shadow wall attributes
  ($20 cells), and feeds objects to the generic engine. Aliens
  and the energy block are drawn exactly when the original draws
  them (shadow attribute $45/$46), so spawned-but-inactive
  aliens stay invisible as in the original. Eating the energy
  block turns its wall cell into a passable hole: that terrace
  is erased from the background and neighbouring wall cells are
  redrawn. The HUD row (SC/LI/TI/HI) and the deposited-alien
  bottom row are copied from the shadow, greyscale.
* Renderer cost is charged against the original 5121-iteration
  delay loop (engine `IsoCostUnits` plus an adapter allowance
  scaled by the number of changed objects), preserving the
  original loop period.

`tools/make_patched.py` regenerates the patched code from the
user-supplied original tape (.tap or .tzx), verifies every tape
block checksum, asserts the full BASIC and code block headers
(full 10-byte names `UFO`/`c` space-padded; BASIC 469 bytes,
autostart field 0, program length 433; code 24500,1663 with
header word 32768) and every patched byte.

### Memory map

```
$4000-$57FF real bitmap          $5800-$5AFF real attributes
$5B00-$5B1F original game variables (score/human/aliens...)
$5FB3       original stack top (below the code, as original)
$5FB4-$6632 original UFO code (17 rendering patches only;
24500 + 1663 - 1 = $6632)
$6633-$7FFF free (6,605 bytes, largest contiguous block)
$8000-$97FF shadow bitmap        $9800-$9AFF shadow attributes
$9B00-$AD8A renderer (4,747 bytes: code, patterns, intro, font)
$AD8B-$BFFF free (4,725 bytes)
$C000-$D7FF isometric background bitmap
$D800-$DAFF background attributes
$DB00-$DDFF tile-state area (engine layout, unused by adapter)
$DE00-$DEBF previous objects     $DF00-$DFBF current objects
$E000-$E22F sprite cache (7 x 80)
$E800-$E8DF sprite table built at setup from the original UDGs
$E8E0-$FFFF free (5,920 bytes)
```

Total free in the three gaps above: 17,250 bytes
(6,605 + 4,725 + 5,920).

## Known limitations

* Energy/alien spawn randomness is seeded from the Spectrum
  FRAMES bytes at entry, so positions differ between runs
  (original load timing vs port intro timing), exactly as
  between two original loads. The audit forces the seed for
  deterministic paired comparison.
* The powered-human ring is a rendering addition: the original
  shows no visual difference when powered. No logic changes.
* GAME OVER is copied greyscale without the original flashing
  attribute; the title banner's colour cycling happens in the
  shadow screen while the greyscale intro is displayed, with
  the original beeps and SPACE start preserved.
* Audio (beeps and tunes) code and constants are unchanged but
  were not audibly verified headlessly; renderer time is
  charged against the delay loop, so beep spacing is close to
  the original.
* Not verified on real hardware; verified in the headless
  harness with the original 48K ROM.
* Note: the terrace pattern copied from the Zebbedy adapter
  was missing one phase-4 row in `TerracePat0` (37 of 40
  bytes), which shifted phase-4 terrace bottoms up a row and
  left stray checker pixels. This port's copy is corrected;
  Zebbedy itself was not changed for that pattern (its current
  tape hash (in its README) reflects only the later 2026-12-21
  `ObjCurCount`/scene-count and HUD-sync fixes) and may want the same one-row
  fix in a separate delivery.

## Original credits

UFO by Julian Wood, (c) 1984 Julian Wood, published as a
type-in in *Your Computer*, December 1984, pages 135-137.
Credits verified from the tape title screen ("(c)Julian Wood
1984"), the magazine listing text supplied with the tape
(`YC8412w412135UFO.TXT` in the supplied `UFO.zip`, which also
contains unrelated ZX81 BASIC HiRes and Digger items), the
magazine contents page (UFO, page 135, Julian Wood) and the
World of Spectrum quick list (UFO, 1984, Your Computer, maze,
16K). Those rights remain their owners'; this builder and its
adapter are covered by the repository [LICENSE](../../LICENSE).
Intro font source `tuklusan/font8x8`, fork of Daniel Hepper's
font8x8; IBM public-domain VGA glyphs via Marcel Sondaar.

Other conversions: [Hungry Horace 3D](../hungry-horace/README.md) · [Zebbedy 3D](../zebbedy/README.md) · [ZX Spectrum Isometric 3D Engine](../../README.md)
