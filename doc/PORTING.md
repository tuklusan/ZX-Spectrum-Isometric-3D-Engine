# Porting Another 2D Spectrum Game to Isometric 3D

For the full agent workflow (principles, traps, acceptance,
delivery), see `../AGENTS.md`. The rendering is the easy part. The work is reverse-engineering where
the host game keeps its state. Hungry Horace took: disassembly,
variable identification, renderer + intro hooks, 34 rendering patches.

## 1. Reverse-engineer the host

- Extract code block, load address, entry point from the tape/snapshot.
- Disassemble; find the main loop and its call order.
- Identify: entity position/direction/animation variables, tile map or
  screen-as-collision-map, sprite tables and formats, scene/level
  draw routine, delay/wait routine, HUD printing, sound.
- Decode position encoding (Hungry Horace used Spectrum bitmap-address
  offsets; `PosToChar` converts those to char cells).

## 2. Shadow screen

Patch gameplay screen writes from `$4000/$5800` to a shadow screen
(e.g. `$8000/$9800`) so original logic — including collision/scoring
that reads screen attributes — runs unchanged. Keep title/HUD flashes
on the real screen if they are presentation-only, converting colours
as needed. Watch for routines that take position offsets rather than
bitmap addresses (Hungry Horace attribute-address hook).

## 3. Hooks

Patch call sites, not logic:

- Scene draw → adapter scene hook (decompress isometric background).
- Per-frame delay/sound call → adapter frame hook (`RenderDynamic`,
  then original code).
- Delay loop → delay hook (subtract `IsoCostUnits`).
- Special sequences (caught, game over) → render once, then original.
- Address-translation routines → shadow/real base selection.

## 4. Adapter

Copy `adapter_template.asm`; implement `BuildObjects`, `UpdateTiles`,
`StateChecksum`, `UpdateHud`, `AdapterExtraSprites`,
`AdapterSpriteIndex`. Read host variables; never write them except
where the original code itself would.

## 5. Backgrounds

Pre-render each scene's isometric background offline from the host
tile map (reference: `tools/make_backgrounds.py`), RLE-compress, and
embed. Drawing a full isometric scene on a 3.5MHz Z80 takes tens of
frames; decompression is a fraction of that.

## 6. Intro screen

Replace any flashing banner/title art with the standard centred
credit text in VGA 8x8 font (`engine/iso_intro.asm` +
`engine/vga_font.asm`): "<Game> 3D", concept line, verified
original credits, engine credits, start prompt. Preserve title
music/attract/start behaviour and timing (cycle padding). Full
standard and traps: `../AGENTS.md`.

## 7. Regression audit

Run host original vs port headlessly at equal main-loop counts across
deterministic scenarios: controls, scene transitions, scoring,
collisions, panic/special states, game over, long play/demo. Compare
headline state exactly; screenshot every scene; verify attributes.
Expect long-run RNG divergence from timing — that is not a logic break
if short deterministic scenarios match.

## 8. Timing calibration

Measure loop-period median/mean/p95 original vs port. Calibrate
`IsoCostUnits` values (unchanged/HUD/changed) so median period
matches. Accept mean spikes on multi-sprite movement frames and
scene transitions; disclose them.

## Status (2026-12-20)

Hungry Horace 3D current build (intro-screen update
2026-12-20); current TAP SHA-256
`8ebe2f754fe646a5cfedb8d2dc81cdddf85e4ebb65fb85eb3a0ff803661a8eaa`
(VGA-font credit intro, BORDCR border fix). Delivery tape in
Google Drive folder `muse.ai`; source/docs/tests in this repo
on `main` only. Known limitations: isometric view smaller than
2D, greyscale only, no true foreground occlusion. To convert
another game, follow `AGENTS.md` at the repo root.
