# Zebbedy 3D — ZX Spectrum 48K isometric conversion

Zebbedy 3D is a faithful isometric conversion of Zebbedy, the
ZX Spectrum game by Vincent and Peter Li, (c) 1983 Vincent &
Peter Li, published as a type-in in *Your Computer* in May 1984.
The original game logic, data, scoring, controls, sound and
timing constants run unchanged, preserving the seven platform
rows, their scrolling two-cell holes, the player, bell/hammer,
UFO, robot and alien with beams across the four stages. Only the
rendering changes: the platform rows become raised
checkerboard-dithered isometric terraces and the original UDG
bitmaps are billboarded over them, greyscale only.

![Zebbedy on the ZX Spectrum, original 2D left and isometric 3D conversion right, across all four stages](../../screenshots/zebbedy-hero.gif)

## Build

```
cd games/zebbedy
make ORIGINAL=/path/to/Zebbedy.tap
make test ORIGINAL=/path/to/Zebbedy.tap ROM=/path/to/48.rom
```

Defaults if the arguments are omitted: `ORIGINAL=Zebbedy.tap`
and `ROM=48.rom` in this directory. `make test` runs the
paired audit. Toolchain, font provenance, rights,
tape-distribution and Hungry Horace protection follow
[`../../AGENTS.md`](../../AGENTS.md) and the
[Hungry Horace 3D README](../hungry-horace/README.md); no
`engine/` files were changed for this port (the 2026-12-21
`SortPasses` fix is documentation/template only), so Hungry
Horace keeps its existing code path and its documented audit
baseline.

The builder needs the exact original Zebbedy `.tap` (block
checksums, names, sizes and load addresses are asserted;
`.tzx` is not accepted by this builder). Note the original tape loads its GRAPHICS/UDG block
at 65368 (`$FF58`), so the supplied original itself needs a
48K machine to load, even though the game is a 16K-era
type-in. Building produces `build/zebbedy-isometric-48k.tap`,
11,605 bytes, SHA-256
`6188c811b58815054173e9c215eb587f660e215c1129de9bded32d80261fb0bd`.
The tape is not in this repo.

## Controls

The original keys: **1** left, **2** right, **0** jump. Five
men; 50 points per jump; 500 points and the next stage for
ringing the bell at the top. The original has no title screen,
attract mode or title music (it autostarts straight into the
game), so the standard VGA-font intro
(`../../engine/iso_intro.asm` + `../../engine/vga_font.asm`,
opt-in) waits for a press-any-key, then the original setup
runs.

## Timing and audit results

Acceptance results (2026-12-20; re-run 2026-12-21 after the
HUD-sync fix, 12/12 again):

Paired audit (`tools/audit.py`, headless libz80ex harness,
equal main-loop counts by scroll-routine entries, loop-aligned
scripted keys): **12/12 scenarios ok**, repeated fresh with
zero defects. Scenarios: no-input, move left/right, wrap,
jump, jump-hold, bell -> stage 2, stage 2 UFO, stage 3 robot,
stage 4 alien/beams, death, 300-loop long play. Outside the
exemptions in the audit docstring (platform-row hole cells in
every scenario; shadow diffs reported-not-failed in the RNG
scenarios jump/jump-hold/stage3/stage4; variables compared
only in compare_vars scenarios, excluding q and, in jump,
men), the port shadow screen matches the original real
screen byte-for-byte (bitmap rows 0-21 and attributes) and
headline variables match exactly. Real-display attributes
in rows 0-21 are only `$38` (greyscale).

Screenshots inspected in the harness: intro, stage 1 gameplay
(terraces, holes, bell/hammer, player, HUD), bell strike,
stage 2 UFO, stage 3 robot, stage 4 alien + diagonal beams,
death/game-over (GAME OVER text over terraces, INPUT prompt
on the real lower screen). Fuse autoload/key injection was
flaky in this environment (tape did not autoload, synthetic
LOAD keystrokes mistyped), so visual inspection is from the
headless harness, which boots the original 48K ROM.

Timing (main-loop period, stage 1, no input, 60 loops):
original median 514,012 T-states (6.80 fps); port median
682,989 T-states (5.12 fps), mean 686,550, p95 694,424
(2026-12-21 re-measurement after the HUD-sync fix).
The original BASIC loop has no delay loop to charge renderer
cost against, so in stage 1 the port's loop period is about
33% longer than the original's (682,989 vs 514,012 T-states),
i.e. its frame rate is about 25% lower (5.12 vs 6.80 fps;
stage 2: 4.40 -> 3.61 fps; stage 3: 3.28 -> 2.81 fps;
stage 4: 3.03 -> 2.50 fps; death sequences dominate mean/p95
in both). Controls are sampled once per loop exactly as the
original, and the game remains human-playable at the
original's already leisurely pace, but it is not within the
~1% median target in `AGENTS.md`; that target assumes a host
delay loop, which Zebbedy does not have.

## How the conversion works

The seven platform rows become raised checkerboard-dithered
isometric terraces (east = screen down-right, south = screen
down-left), the two-cell holes scroll along them with the
original machine code, and the player, bell/hammer, UFO
(stage 2), robot (stage 3) and alien with beams (stage 4) are
the original UDG bitmaps billboarded over the terraces.
Greyscale only (black/grey/white, attribute `$38` everywhere
in the play area).

Zebbedy is mostly BASIC (`ZEBBEDY`, autostart 10, 3,634 bytes)
plus `GRAPHICS` CODE 65368,168 (21 UDGs) and `ZEBCODE`
CODE 32000,160 (platform-row scroller + UDG animation). The
port keeps the original BASIC running and redirects its
rendering, mirroring the Hungry Horace shadow-screen method:

### Patches and shadow-screen hooks

* Loader lines 1-3 (autostart 1) CLEAR 31999, set
  BORDER/PAPER/INK 0 (the original `ATTR_P`, so shadow blank
  attributes match the original CLS exactly), LOAD the
  renderer, GRAPHICS and patched ZEBCODE, run intro+setup,
  then GO TO 40. Original line 30 (LOAD/CLEAR) becomes a REM.
* At setup the ROM "S" channel output routine is replaced by
  adapter's `ChannelOut`, so every BASIC `PRINT` draws
  into a shadow screen at `$8000`/`$9800`, implementing the
  subset of ROM PRINT the game uses (AT, INK/PAPER 0-7,
  FLASH/BRIGHT/INVERSE 0/1, CR, comma, backspace; ROM font,
  block graphics and UDGs). It is not full ROM PRINT
  semantics: no scrolling, OVER's parameter is consumed and
  ignored, TAB (unused by the game, like OVER) takes its
  column from the second parameter byte AND 31, and INK/PAPER
  above 7 are ignored. The INPUT prompt still uses
  the lower-screen channel and appears on the real display.
* `SCREEN$`/`ATTR` reads (lines 140, 150, 260, 270, 380, 390,
  440, 460) become USR calls reading the same shadow screen,
  so fall/jump/enemy/beam collision logic sees exactly the 2D
  screen it expects.
* Line 610 `CLS` becomes a USR that clears the shadow scene.
* Frame-renderer USR calls are inserted at the end of each
  main-loop branch (lines 40, 220, 290, 410, 520, 550, 590)
  and in the bell-strike (120) and death fall/flash (530, 540)
  sequences. No logic statements are altered.
* ZEBCODE: six scroll-destination operands are patched
  `+$4000` so platform rows scroll in the shadow screen
  (`$4040/$40BF/$4800/$487F/$48C0/$503F` ->
  `$8040/$80BF/$8800/$887F/$88C0/$903F`). Everything else,
  including the UDG-animation writes to 16K UDG addresses
  (`$7F80-$7FFF`, empty RAM on a 48K, so enemy animation is
  invisible exactly as on a real 48K original), is preserved
  byte-for-byte. GRAPHICS is unchanged.
* The adapter (`adapter/`) reads the original BASIC variables
  and shadow screen, builds the terrace background from the
  shadow platform rows (holes are random and scroll; changed
  cells are updated exactly each frame), and feeds objects to
  the generic engine.

`tools/make_patched.py` regenerates the modified BASIC and
patched ZEBCODE from the user-supplied original tape, verifies
every tape block checksum, and asserts the BASIC/GRAPHICS/
ZEBCODE block names, lengths and load addresses and every
scroll operand; the full
patch list is written to `build/patches.txt` (30 patches).

### Memory map

```
$4000-$57FF real bitmap          $5800-$5AFF real attributes
$5CCB-~$6B00 BASIC program/variables/workspace, stack < 32000
$7D00-$7D9F original ZEBCODE (scroll operands -> shadow)
$7F80-$7FFF original UDG-animation scratch (preserved, avoided)
$8000-$97FF shadow bitmap        $9800-$9AFF shadow attributes
$9B00-$B7B0 renderer (7,345 bytes: code, patterns, intro, font)
$B7B1-$BFFF free (2,127 bytes)
$C000-$D7FF isometric background bitmap
$D800-$DAFF background attributes
$DB00-$DDFF tile-state area (engine layout)
$DE00-$DE7F previous objects     $DF00-$DF7F current objects
$E000-$E31F sprite cache (10 x 80)
$E800-$E93F sprite table (built from original UDGs)
$E940-$FF57 free (5,656 bytes, largest contiguous block)
$FF58-$FFFF original UDGs (GRAPHICS)
```

Total free in the two gaps: 7,783 bytes. Entry points called
from patched BASIC by USR: 39680 intro+setup, 39683 frame,
39686 clear scene, 39689/39692 SCREEN$ below, 39695/39698
SCREEN$ above, 39701/39704/39707/39710 ATTR reads.

## Known limitations

* Hole positions and enemy randomness are seeded from the
  Spectrum FRAMES/RND state at setup, so they differ between
  runs (original load timing vs port intro key-press timing),
  exactly as between two original loads. Death/enemy-collision
  timing therefore diverges in long or lethal scenarios; short
  deterministic scenarios match exactly.
* Alien beams are drawn for the whole frame; the original
  prints, checks and erases them within one BASIC iteration,
  so they are only briefly visible there. Collision logic is
  the original ATTR check on the shadow screen.
* GAME OVER is copied greyscale without the original FLASH;
  the INPUT prompt/cursor on the real lower screen keep their
  original white-on-black/flashing-cursor attributes.
  Declining another try (`N`) goes to original line 9999; its
  error report is printed through the shadow channel and is
  not visible, as with any post-setup BASIC error.
* The 48K UDG-animation bug is preserved: enemy UDGs do not
  animate on a 48K, in the port exactly as in the original.
* Jump at the top row away from the bell is suicidal in both
  versions (original `SCREEN$(-1,x)` behaviour); the port's
  shadow read treats above-screen as space and the original
  fall/death logic then runs.
* Audio (BEEP) code and constants are unchanged but were not
  audibly verified headlessly; renderer time lengthens the
  gaps between beeps in proportion to the loop slowdown.
* Not verified on real hardware; verified in the headless
  harness with the original 48K ROM. Fuse visual check was
  attempted but autoload/key injection failed in this
  environment.
* Intro centring exception: unlike the standard in
  `../../AGENTS.md`, several shipped intro lines are not
  exactly centred (e.g. the title at column 10 for a
  10-character line, "Peter Li" at column 10 for 8
  characters). The tape is deliberately left unchanged —
  recentring would change its hash — so this port is a
  documented exception to the centred-intro standard until
  a future delivery chooses to fix it.
* Known visual defect (found during the UFO port, not yet
  fixed here): the terrace pattern `TerracePat0` is missing
  one phase-4 row (37 of 40 bytes), which shifts phase-4
  terrace bottoms up a row and leaves stray checker pixels.
  Gameplay logic is unaffected; the UFO adapter's copy of the
  pattern is corrected.

## Original credits

Zebbedy by Vincent and Peter Li, (c) 1983 Vincent & Peter Li,
published as a type-in in *Your Computer*, May 1984, page 156.
Credits verified from the tape BASIC REM
(`RESET VINCENT & PETER LI(LEE),1983`), the magazine listing
text supplied with the tape, Spectrum Computing (release
1984/May, type-in from *Your Computer* v.4 #5) and the Sinclair
Library catalogue (Vincent Li and Peter Li, p.156). Those
rights remain their owners'; this builder and its adapter are
covered by the repository [LICENSE](../../LICENSE). Intro font
source `tuklusan/font8x8`, fork of Daniel Hepper's font8x8;
IBM public-domain VGA glyphs via Marcel Sondaar.

Other conversions: [Hungry Horace 3D](../hungry-horace/README.md) · [UFO 3D](../ufo/README.md) · [ZX Spectrum Isometric 3D Engine](../../README.md)
