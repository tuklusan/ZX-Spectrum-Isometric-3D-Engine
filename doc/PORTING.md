# Porting a 2D ZX Spectrum game to isometric 3D

The human step-by-step process for converting another 2D
Spectrum game with this engine. For the full agent workflow
(principles, traps, acceptance, delivery), see the
[AI-agent conversion workflow](../AGENTS.md); for how the
pieces fit together, the
[engine architecture](ARCHITECTURE.md); and for the exact
adapter contract, the [engine API](API.md).

The rendering is the easy part. The work is reverse-engineering
where the host game keeps its state. Hungry Horace took:
disassembly, variable identification, renderer + intro hooks,
30 rendering bytes + 12 intro bytes.

## 1. Reverse-engineer the host Spectrum game

- Extract code block, load address, entry point from the tape.
- Disassemble; find the main loop and its call order.
- Identify: entity position/direction/animation variables, tile map or
  screen-as-collision-map, sprite tables and formats, scene/level
  draw routine, delay/wait routine, HUD printing, sound.
- Decode position encoding (Hungry Horace used Spectrum bitmap-address
  offsets; `PosToChar` converts those to char cells).

## 2. Give the original logic a shadow screen

Patch gameplay screen writes from `$4000/$5800` to a shadow screen
(e.g. `$8000/$9800`) so original logic — including collision/scoring
that reads screen attributes — runs unchanged. Presentation on
the real screen is greyscale: standard credit intro instead of
any flashing banner, black/grey HUD (see the
[agent conversion workflow](../AGENTS.md)).
Watch for routines that take position offsets rather than
bitmap addresses (Hungry Horace attribute-address hook).

## 3. Hook rendering into the host game

Patch call sites, not logic:

- Scene draw → adapter scene hook (build/decompress the static
  isometric background buffer).
- Per-frame delay/sound call → adapter frame hook (`RenderDynamic`,
  then original code).
- Delay loop, if the host has one → delay hook (subtract
  `IsoCostUnits`). No delay loop (e.g. a BASIC host) means no
  charging: the port runs slower, which must be measured and
  disclosed.
- Special sequences (caught, game over) → render once, then original.
- Address-translation routines → shadow/real base selection.

## 4. Write the game adapter

Copy the [adapter template](../engine/adapter_template.asm);
implement `BuildObjects`, `UpdateTiles`,
`StateChecksum`, `UpdateHud`, `AdapterExtraSprites`,
`AdapterSpriteIndex`. Read host variables; never write them except
where the original code itself would.

## 5. Build the isometric backgrounds

Either pre-render each scene's isometric background offline from
the host tile map (reference: the
[Hungry Horace background builder](../games/hungry-horace/tools/make_backgrounds.py)),
RLE-compress and embed — drawing a full isometric scene on a 3.5MHz Z80
takes tens of frames, decompression a fraction of that — or
build the background buffer at runtime from the shadow screen,
as the Zebbedy/UFO adapters do for generated/scrolling scenes.

## 6. Add the standard isometric 3D intro screen

Replace any flashing banner/title art with the standard centred
credit text in VGA 8x8 font (the
[intro screen helper](../engine/iso_intro.asm) and
[VGA font](../engine/vga_font.asm)): "<Game> 3D", concept line,
verified original credits, engine credits, start prompt.
Preserve title music/attract/start behaviour and timing (cycle
padding). Full standard and traps: the
[agent conversion workflow](../AGENTS.md).

## 7. Run the regression audit (original vs port)

Run host original vs port headlessly at equal main-loop counts across
deterministic scenarios: controls, scene transitions, scoring,
collisions, panic/special states, game over, long play/demo. Compare
headline state exactly; screenshot every scene; verify attributes.
Expect long-run RNG divergence from timing — that is not a logic break
if short deterministic scenarios match.

## 8. Calibrate timing against the original game

Measure loop-period median/mean/p95 original vs port. Where a
host delay loop can absorb the renderer cost, calibrate
`IsoCostUnits` values (unchanged/HUD/changed, plus the
checksum-changed/no-object-changed case, which the engine
charges 0 for — see the
[engine API timing model](API.md#renderer-timing-model)) so
median period matches. Where it cannot (no delay loop, or a
count already exhausted on busy frames), the port will run slower; measure by how much and
disclose it rather than claiming the ~1% median target.
Accept mean spikes on multi-sprite movement frames and scene
transitions; disclose them.
