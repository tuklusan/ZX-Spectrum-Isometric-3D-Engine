# Isometric 3D Engine for ZX Spectrum 2D Games — API

A reusable Z80 isometric renderer extracted from the faithful Hungry
Horace 48K port. The host game keeps its original logic; an *adapter*
feeds entity state to this engine, which paints the real display.

## Architecture

```
original 2D game logic ──► shadow screen / state variables
                                  │  adapter reads state
                                  ▼
adapter (game-specific) ──► object list + tile changes
                                  │
                                  ▼
engine (generic) ──► diff vs previous frame, restore changed
                     rectangles from static background, redraw
                     changed objects in depth order, masked-OR
                                  │
                                  ▼
                          real display $4000/$5800
```

Only rendering changes. Game logic, AI, scoring, sound and timing
constants stay original. Renderer cost is charged against the host
game's delay/wait loop (see Delay compensation).

## Files

| File | Role |
|---|---|
| `iso_decompress_cache.asm` | RLE background decompressor, pre-shifted sprite cache builder |
| `iso_render_dynamic.asm` | Frame renderer: change detection, restore, neighbour marking, depth-ordered redraw |
| `iso_coords.asm` | Tile indexing, Spectrum position-offset → char coords |
| `iso_objects_sprites.asm` | Object construction/sort/compare, rectangle restore, masked-OR sprite draw |
| `iso_pattern_screen.asm` | Pattern blit (0/4px phase), screen/attribute address helpers |
| `adapter_template.asm` | Skeleton adapter with every required callback |
| `iso_intro.asm` | Optional intro-screen helper: centred credit text (opt-in) |
| `vga_font.asm` | VGA 8x8 font for the intro helper (IBM public domain) |

Docs: `../AGENTS.md` (agent conversion workflow), `API.md` (this
document), `PORTING.md`, `ARCHITECTURE.md`.

The Hungry Horace adapter lives in `games/hungry-horace/adapter/` and is the reference
implementation (classic modules). Shared-engine changes must not break Hungry Horace:
rebuild HH and re-run its audit/scenes before shipping; prefer
opt-in/configured paths so HH keeps its existing code path.

## Configuration (adapter must define before including engine)

```asm
ISO_MAX_OBJECTS   EQU 7        ; object slots (16 bytes each)
ISO_OBJECT_SIZE   EQU 16
ISO_SPRITE_CACHE  EQU $D000    ; 80 bytes per cached sprite
ISO_SPRITE_TABLE  EQU $7CC7    ; contiguous 32-byte 16x16 sprites
ISO_SPRITE_COUNT  EQU 22       ; sprites in table
ISO_SCREEN_BMP    EQU $4000
ISO_SCREEN_ATTR   EQU $5800
ISO_ORIGIN_X      EQU 124      ; projection origin (see below)
ISO_ORIGIN_Y      EQU 26
BG_BMP            EQU $B000    ; static background bitmap (6144)
BG_ATTR           EQU $C800    ; static background attributes (768)
TILE_STATE        EQU $CB00    ; adapter tile-map copy (768)
OBJ_PREV          EQU $CE00    ; previous object list
OBJ_CUR           EQU $CF00    ; current object list
```

Memory needed: engine code/data, 6912 background, 768 tile state,
`ISO_MAX_OBJECTS*16*2` object lists, `sprites*80` cache, plus
compressed backgrounds. On a 48K Spectrum with a 16K original game
this fits comfortably above the original code.

## Projection

World is a 32×24 grid of character cells. Cell `(x,y)` centre:

```
sx = ISO_ORIGIN_X + (x - y) * 4
sy = ISO_ORIGIN_Y + (x + y) * 2 + (x + y) / 2
```

East (+x) is screen down-right; south (+y) is screen down-left.
A 16×16 sprite anchored at cell `(x,y)` is drawn with
`left = sx - 8`, `top = sy + 2 - 15` (see `AddObject`).
Sprite left phase is therefore always 0 or 4 pixels, which is why
the cache stores exactly two phases per sprite.

## Object list format (16 bytes/slot)

| Offset | Field |
|---|---|
| +0 | visible (0/1) |
| +1 | type (adapter-defined) |
| +2 | char x |
| +3 | char y |
| +4 | depth = x+y (computed by `AddObject`) |
| +5..6 | sprite source pointer (adapter maps to cache index) |
| +7 | attribute byte for sprite rectangle |
| +8 | pixel left (computed) |
| +9 | pixel top (computed) |
| +10 | width bytes 2 or 3 (computed) |
| +11 | attribute column (computed) |
| +12 | attribute row (computed) |
| +13 | attribute width (computed) |
| +14 | attribute height (computed) |
| +15 | changed/marked flag (engine) |

Adapter fills slots via `AddObject` using `AddSlot/AddType/AddX/AddY/
AddSprite/AddAttr`, in any order; engine sorts by depth.

## Engine entry points

- `EngineDecompress` — HL = RLE stream → `BG_BMP..TILE_STATE`.
  RLE: control 0..127 = literal run of n+1 bytes; 128..255 = repeat
  next byte n-125 times. Backgrounds are pre-rendered offline
  (see `tools/make_backgrounds.py` in the Hungry Horace tree).
- `BuildSpriteCache` — builds pre-shifted cache from
  `ISO_SPRITE_TABLE`/`ISO_SPRITE_COUNT`, then calls adapter callback
  `AdapterExtraSprites`. Idempotent (built flag).
- `CacheOneSprite` — cache one 32-byte cell-major 16×16 sprite from
  `(CacheSrc)` to `(CacheDst)`, advancing `CacheDst` by 80.
- `RenderDynamic` — one frame: adapter callbacks build objects and
  report tile changes; engine diffs, restores, redraws. Sets
  `IsoCostUnits` for delay compensation.
- `IsoIntroDraw` (optional, `iso_intro.asm`) — HL = text table
  (`DB row,col,"TEXT",0` records, `$FF` terminated); draws centred
  credit text in the VGA 8x8 font. Caller clears screen/attributes
  first. See `AGENTS.md` for the standard intro text.
- `AddObject`, `SortObjects`, `ObjectsChanged`, `RestoreRect`,
  `DrawSprite`, `PatternBlit`, `ScreenAddr`, `SetAttrPix`,
  `TileIndex`, `PosToChar`, `DownLineHL` — see source headers.

## Adapter callbacks (adapter must provide)

- `BuildObjects` — fill object slots from host game state.
- `UpdateTiles` — detect tile changes (eaten items, dropped items),
  redraw affected background cells, set `ForceDynamic` if needed.
- `StateChecksum` — cheap hash of visible state; unchanged checksum
  skips the whole frame render (major timing saving).
- `UpdateHud` — copy/transform HUD from shadow screen if changed.
- `AdapterExtraSprites` — cache sprites not in the main table
  (or plain `RET`).
- `AdapterSpriteIndex` — HL = sprite source pointer → HL = cache
  index. Must preserve IX/IY if it uses them (engine saves them).
- Scene/level draw hook — select background stream, call
  `EngineDecompress`, copy background to screen, reset object state,
  set `ForceDynamic=1`.
- Frame hook — call `RenderDynamic` once per host main-loop
  iteration, then run the host's original delay/sound code.
- Delay hook — subtract `IsoCostUnits` from the host delay count;
  return immediately if nothing remains (never call a decrement-first
  delay loop with BC=0).

## Host game obligations

1. A per-frame hook point in the main loop.
2. A scene-draw hook point (level/park draw).
3. Readable entity state: positions, directions, animation, visibility.
4. A tile map or shadow screen the adapter can diff.
5. 16×16 sprites (cell-major 32-byte format, or adapter conversion).
6. A delay/wait routine to charge rendering against (optional but
   recommended for speed fidelity).
7. Free memory for engine + background + cache (see Configuration).

Typical integration patches only screen-write destinations (to a
shadow screen) and a handful of call sites. Hungry Horace needed
34 rendering patches plus intro hook.

## Timing model

`RenderDynamic` records `IsoCostUnits` in host delay-loop units:
unchanged frame ≈ 80, HUD copy ≈ 150, changed-object frame ≈ 1200
(calibrate per host). The delay hook subtracts this from the
original delay count, preserving original loop period as closely as
practical. Literal cycle identity is impossible with a different
renderer; median loop period within ~1% is achievable.

## Limitations

- Billboard sprites, masked-OR over background: no true foreground
  occlusion (tried; timing cost rejected it).
- 32×24 cell world, 16×16 sprites, 0/4px phases — other geometries
  need projection/cache changes.
- Static backgrounds are pre-rendered offline per scene.
- Attribute rectangle per sprite is a single byte value.

## Status (2026-12-20)

Hungry Horace 3D current build (intro-screen update
2026-12-20); current TAP SHA-256
`8ebe2f754fe646a5cfedb8d2dc81cdddf85e4ebb65fb85eb3a0ff803661a8eaa`
(VGA-font credit intro, BORDCR border fix). Delivery tape in
Google Drive folder `muse.ai`; source/docs/tests in this repo
on `main` only. Known limitations: isometric view smaller than
2D, greyscale only, no true foreground occlusion. To convert
another game, follow `AGENTS.md` at the repo root.
