# AGENTS.md — Convert a ZX Spectrum tape to isometric 3D

You are an AI coding agent. The user has cloned/unzipped this repo
and provided an original ZX Spectrum game tape (`.tap`/`.tzx`/`.z80`
or similar). Your task: produce a faithful isometric 3D version for
the 48K Spectrum using the generic engine in `engine/`, following
this workflow. The reference implementation is
`games/hungry-horace/`; read `doc/API.md`, `doc/PORTING.md` and
`doc/ARCHITECTURE.md` before writing code.

## Non-negotiable principles

1. **Faithful port, not a remake.** Original game logic, data, AI,
   scoring, sound and timing constants run unchanged. Only
   rendering changes: 2D screen → isometric 3D. Do not invent
   levels, entities, rules or "improvements".
2. **Greyscale.** Black/grey/white only, checkerboard dithering for
   raised walls/hedges, solid black entities/HUD. No colour, no
   flashing banners.
3. **Acceptance = human-playable equivalence.** Same game, same
   feel, playable speed on a real 48K. Prove it (see Acceptance);
   never declare done from metrics alone — inspect actual gameplay
   screenshots.
4. **Distribution constraints.** Never commit the user's original
   tape, extracted original code/data, or final delivery tapes to
   this repo. Source, docs and tools only (UTF-8 text). Deliver
   tapes as files to the user, not via git.
5. **Hungry Horace protection.** Shared-engine changes must not
   break Hungry Horace 3D. Prefer generic opt-in/configured paths
   so HH keeps its existing code path. Before shipping any engine
   change, rebuild HH and re-run its audit/scenes; if its hash or
   audit regresses, revert or keep the change adapter-local and
   document the divergence.

## Workflow

### 1. Analyse the original
- Extract tape blocks: BASIC loader, loading screen, code block(s),
  load addresses, entry point, machine type (16K originals fit a
  48K with room for renderer + shadow screen + backgrounds).
- Disassemble the code block. Find: main loop and call order,
  entity position/direction/animation variables, tile map or
  screen-as-collision-map, sprite tables/formats, scene/level draw
  routine, delay/wait routine, HUD printing, sound, title/attract
  flow and start control.
- Decode position encoding (e.g. Hungry Horace uses Spectrum
  bitmap-address offsets; engine `PosToChar` converts those).
- Verify original credits factually (author, © year and holder,
  publisher) from the tape/title screen/inlay and reputable
  sources. Copyright holder and publisher are often different
  companies; do not guess.

### 2. Plan the memory map
48K RAM is `$4000-$FFFF`. Reserve: real screen `$4000/$5800`,
system variables/BASIC/stack, original code/data at its original
addresses, a shadow screen (bitmap+attributes, e.g.
`$8000/$9800`), renderer code, static background (6912),
tile-state copy (768), object lists, sprite cache (80/sprite),
compressed backgrounds, intro text+font (768). Confirm nothing
overlaps original data — a renderer placed inside game data is
the classic "game starts and immediately dies" bug. Report free
memory: largest contiguous block and total.

### 3. Shadow screen + hooks (patch destinations, not logic)
- Patch gameplay screen writes `$4000/$5800` → shadow screen, so
  original collision/scoring code that reads screen attributes
  sees exactly the 2D screen it expects. Keep a written list of
  every patched byte and why; the list should be small (HH: 34 rendering patches + intro).
- Hook call sites, not logic: scene draw → adapter scene hook;
  per-frame delay/sound call → frame hook (`RenderDynamic`, then
  original code); delay loop → delay hook (subtract
  `IsoCostUnits`; return immediately if nothing remains — never
  call a decrement-first delay loop with BC=0, it wraps to 65535);
  special sequences (caught/game over) → render once, then
  original; address-translation routines → shadow/real selection.
  Watch for routines that take position offsets, not bitmap
  addresses.

### 4. Adapter
Copy `engine/adapter_template.asm` into `games/<game>/adapter/`.
Implement every callback: `BuildObjects`, `UpdateTiles`,
`StateChecksum`, `UpdateHud`, `AdapterExtraSprites`,
`AdapterSpriteIndex`, plus scene/frame/delay hooks. Read host
variables; never write them except where original code would.
Sprites: original bitmaps, billboarded, masked-OR over background,
directional where the original has direction (sprites must point
along 3D travel direction: east = screen down-right, south =
screen down-left). Hazards/entities must be clearly visible and
distinguishable. Walls: raised dithered segments, continuous and
readable — too sparse reads as invisible, too dense as a black
mass; screenshot-test density at gameplay scale.

### 5. Backgrounds
Pre-render each scene's isometric background offline from the host
tile map (reference: `games/hungry-horace/tools/make_backgrounds.py`),
RLE-compress, embed; decompress at scene draw with
`EngineDecompress`. Drawing a full scene on a 3.5MHz Z80 takes
tens of frames; decompression is a fraction of that. If scenes
are generated at runtime (random mazes), build the background at
runtime in painter order (x+y) instead, during any original
preview/wait.

### 6. Intro screen (standard, every port)
Replace any flashing banner/title art with simple centred text in
the VGA 8x8 font, using the reusable helper
`engine/iso_intro.asm` + `engine/vga_font.asm` (opt-in include;
text table format is documented in the helper). Font source:
`tuklusan/font8x8`, IBM public-domain VGA glyphs — keep the
attribution comment. Text, adjusted per game:

```
        <Game Name> 3D

   A 3D isometric concept of the
   original <Game Name>

   Original game by <Author>
   (c) <Year> <Copyright Holder>
   Published by <Publisher>

   ZX Spectrum Isometric 3D Engine
   developed by Muse AI
   (c) 2026 SANYALnet Labs

      PRESS ANY KEY TO START
```

- Last line: `PRESS ANY KEY TO START`, or the original game's own
  start control if it differs (e.g. a specific key/coin).
- Greyscale attributes only, no flashing, no banner bitmaps.
- **Preserve title behaviour:** background music, attract/demo
  timer and start-key handling run as original. Hook only the
  banner/title draw, re-enter the original title loop, and pad
  draw + per-iteration time to the original cycle counts so music
  tempo and RNG/key alignment are unchanged.
- Omit an author/publisher line only if it cannot be verified;
  never invent credits.

### 7. Timing
Charge renderer cost against the host delay loop (`IsoCostUnits`:
unchanged ≈80, HUD ≈150, changed-object frame ≈1200 — calibrate
per host). Measure loop-period median/mean/p95, original vs port,
at equal main-loop counts. Target median within ~1%; disclose
mean spikes (multi-sprite frames, scene transitions). If frame
rate is not human-playable, optimise before delivering: checksum
skip, exact-overlap neighbour marking, smaller viewport,
alternate-frame rendering — in that order, re-measuring each time.

## Traps learned the hard way
- Preserve `IY` (`$5C3A`, BASIC/interrupt) and `IX` across every
  hook; preserve shadow registers (`EXX`, `EX AF,AF'`) — corrupting
  them breaks movement/AI in ways that look like random spins.
- Long `DI` renders delay keyboard sampling (`LAST_K`), causing
  apparent skids/late turns. Keep interrupts brief; never hold
  `DI` across a frame render.
- Logic may read the attribute map as its collision/tile map —
  those reads must follow the shadow screen, or movement breaks.
- Shared attribute markers: two entity types may share one
  attribute value (HH bell and lunch are both `$3A`); detection
  code must exclude the other type's footprint.
- 8-bit slot×16 overflow: object slot offsets need 16-bit math
  beyond 15 slots.
- Background copy must not erase the HUD; HUD redraw must not
  blank digits it does not own.
- Border: game sound writes set border bits; the ROM beeper
  (`$03B5`) takes border from `BORDCR` (`$5C48`). Snapshots/HTML
  must set `BORDCR` to the loader's BORDER value (e.g. `$38` for
  BORDER 7) or the border flashes black/white against game sound.
- Eaten-item erase must clear only the item glyph, not the floor
  diamond — erasing background corrupts later rectangle restores.
- Fuse/emulator key injection is flaky (symbol-shift quotes,
  speed keys); prefer headless harness + acceptance scripts, and
  screenshot-inspect in the emulator at the end.

## Acceptance (all required)
1. **Paired equivalence audit:** original vs port headlessly at
   equal main-loop counts, deterministic scenarios: title/demo,
   controls (all keys), blocked movement, every scene/level
   entry, scoring, collisions, special states (panic, teleport,
   caught, game over, extra life), long play/demo. Headline state
   must match exactly; long-run RNG divergence from timing is
   acceptable only if short deterministic scenarios match and it
   is disclosed.
2. **Visual inspection:** screenshots of intro, every scene,
   gameplay with all entity types, HUD, special sequences —
   actually look at them. Readable maze/walls, entities
   distinguishable, arrows/markers pointing along 3D travel,
   greyscale attributes only.
3. **Successive zero defects:** repeat acceptance fresh until
   consecutive passes find zero defects. Reproduce any user-
   reported defect scenario exactly, and generalise the fix
   across analogous scenes/entities/paths before claiming it
   covered.
4. **Human-playable:** measured frame/step rate vs original,
   controls responsive, no unexplained spins/deaths — every
   hazard that can kill the player must be visible.
5. **HH protection:** if `engine/` changed, HH rebuilt + audit
   re-run, hash/audit reported.

## Delivery
- New directory `games/<game>/` mirroring `games/hungry-horace/`:
  `src/`, `adapter/`, `tools/`, `build/` (README only; binaries
  delivered as files, not committed), `README.md` documenting
  analysis, patches, memory map, controls, timing/audit results,
  known limitations, credits and font attribution.
- Update root `README.md` layout/status and docs if the engine
  contract changed. Work on `main` only; no redundant branches.
- Report: tape size + SHA-256, audit result, frame rate vs
  original, free memory, known limitations/caveats, and anything
  not verified (e.g. audio not audibly checked headlessly).
