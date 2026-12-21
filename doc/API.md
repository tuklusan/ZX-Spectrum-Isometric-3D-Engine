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
constants stay original. Where the host has a delay/wait loop
with headroom, renderer cost is charged against it (see Timing
model); a host with no delay loop, or one already exhausted,
runs slower than the original by the renderer cost, which the
adapter must measure and disclose (Zebbedy, a BASIC game with
no delay loop, is ~21% slower in stage 1).

## Files

| File | Role |
|---|---|
| `iso_decompress_cache.asm` | RLE background decompressor, pre-shifted sprite cache builder |
| `iso_render_dynamic.asm` | Frame renderer: change detection, restore, neighbour marking, depth-ordered redraw |
| `iso_coords.asm` | Tile indexing, Spectrum position-offset → char coords |
| `iso_objects_sprites.asm` | Object construction/sort/compare, rectangle restore, masked-OR sprite draw |
| `iso_pattern_screen.asm` | Pattern blit (0/4px phase), screen/attribute address helpers |
| `adapter_template.asm` | Skeleton adapter with every required callback |
| `iso_intro.asm` | Optional intro-screen helper: caller-positioned credit text (opt-in) |
| `vga_font.asm` | VGA 8x8 font for the intro helper (IBM public domain) |

Docs: `../AGENTS.md` (agent conversion workflow), `API.md` (this
document), `PORTING.md`, `ARCHITECTURE.md`, and
`../engine/README.md` (file index) (all paths in this
document are relative to `doc/` unless stated).

The Hungry Horace adapter lives in `../games/hungry-horace/adapter/` and is the reference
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
ISO_SCREEN_BMP    EQU $4000    ; bitmap bases: page-aligned, see below
ISO_SCREEN_ATTR   EQU $5800
ISO_ORIGIN_X      EQU 124      ; projection origin (see below)
ISO_ORIGIN_Y      EQU 26
BG_BMP            EQU $B000    ; static background bitmap (6144)
BG_ATTR           EQU $C800    ; static background attributes (768)
TILE_STATE        EQU $CB00    ; adapter tile-map copy (768)
OBJ_PREV          EQU $CE00    ; previous object list
OBJ_CUR           EQU $CF00    ; current object list
```

Bitmap bases must be 256-byte page-aligned (low byte `$00`):
`ISO_SCREEN_BMP`, `BG_BMP` and any `DestBase` value. The
engine's `ScreenAddr` uses only the high byte of `DestBase`
(`DestBase+1`) when forming a Spectrum-layout bitmap address,
so a non-page-aligned base would silently draw at the wrong
page. Attribute bases (`ISO_SCREEN_ATTR`, `BG_ATTR`,
`DestAttr`) are added in full and need no alignment.

Memory needed: shadow screen (6912), renderer code/data,
6912 background, 768 tile state, `ISO_MAX_OBJECTS*16*2` object
lists, sprite table (32/sprite) and `sprites*80` cache, plus
compressed backgrounds and intro font (768) + text. On a 48K
Spectrum with a 16K original game this fits comfortably above
the original code.

## Projection

World is a 32×24 grid of character cells. Cell `(x,y)` centre:

```
sx = ISO_ORIGIN_X + (x - y) * 4
sy = ISO_ORIGIN_Y + (x + y) * 2 + (x + y) / 2
```

East (+x) is screen down-right; south (+y) is screen down-left.
A 16×16 sprite anchored at cell `(x,y)` is drawn with
`left = sx - 8`, `top = sy + 2 - 15` (see `AddObject`).
Sprite left phase is 0 or 4 pixels provided `ISO_ORIGIN_X` is
a multiple of 4, which is why the cache stores exactly two
phases per sprite. `ISO_MAX_OBJECTS` must be 1-15.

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
| +11 | attribute column (computed: `(left+4)/8`) |
| +12 | attribute row (computed: `(top+4)/8`) |
| +13 | attribute width (hardcoded 2 by `AddObject`) |
| +14 | attribute height (hardcoded 2 by `AddObject`) |
| +15 | changed/marked flag (engine) |

Adapter fills fixed slots via `AddObject` using
`AddSlot/AddType/AddX/AddY/AddSprite/AddAttr`. Slot identity must
be stable frame to frame and unused slots must be cleared
(visible=0) before filling; `RenderDynamic` does not sort the
list — it selects changed/overlapping objects by depth when
redrawing. (`SortObjects` exists for adapters that need a
depth-sorted list, but the frame renderer does not call it.)
Limits: `ISO_OBJECT_SIZE` must be 16 (strides are hardcoded),
`ISO_MAX_OBJECTS` 1-15 (slot offset is 8-bit slot*16),
`ISO_SPRITE_COUNT` at least 1.

## Engine entry points

- `EngineDecompress` — HL = RLE stream → 6912 bytes at
  `BG_BMP`, ending at `$CB00`; requires the
  `BG_BMP=$B000`/`BG_ATTR=$C800`/`TILE_STATE=$CB00` contiguous
  layout (other layouts need their own decompressor, as the
  runtime-background ports use).
  RLE: control 0..127 = literal run of n+1 bytes; 128..255 = repeat
  next byte n-125 times. Backgrounds are pre-rendered offline
  (see `../games/hungry-horace/tools/make_backgrounds.py`).
- `BuildSpriteCache` — builds pre-shifted cache from
  `ISO_SPRITE_TABLE`/`ISO_SPRITE_COUNT`, then calls adapter callback
  `AdapterExtraSprites`. Idempotent (built flag).
- `CacheOneSprite` — cache one 32-byte cell-major 16×16 sprite from
  `(CacheSrc)` to `(CacheDst)`, advancing `CacheDst` by 80.
- `RenderDynamic` — one frame: calls `UpdateHud`, then
  `StateChecksum`; if `(StateSum)` is unchanged and
  `ForceDynamic=0`, skips object rendering (+80 cost units).
  Otherwise adapter callbacks build objects and report
  tile changes, the engine diffs visible/x/y/sprite-pointer
  per fixed slot, restores changed previous rectangles from
  the background, and redraws changed plus overlapping
  neighbour objects in depth order (+1200). Third case:
  checksum changed but no object slot changed (and
  `ForceDynamic=0`) — `PrevStateSum` still advances to the new
  checksum and `ForceDynamic` is cleared, but the engine adds
  no cost units of its own (any HUD charge from `UpdateHud`
  still stands) and `OBJ_PREV` is not re-saved, so the next
  changed frame still diffs against the older object list.
  Sets/adds `IsoCostUnits` for delay compensation.
- `IsoIntroDraw` (optional include, `iso_intro.asm` +
  `vga_font.asm`) — HL = text table (`DB row,col,"TEXT",0`
  records, `$FF` terminated); draws the supplied text records
  in the VGA 8x8 font. Caller clears screen/attributes first
  and supplies the row/col values (centred, per the standard
  in `../AGENTS.md`); the helper does not centre text itself.
  It also hardcodes the real bitmap at `$4000` and ignores
  `ISO_SCREEN_BMP`, so it only suits ports whose display is
  the standard screen.
- `PatternBlit` — draws a 16px-wide pattern (`PatPtr`,
  `PatLeft`, `PatTop`, `PatRows`) into the bitmap at
  `DestBase`, at 0/4px phase. `PatMode=0` is the fast OR
  path: pattern data is phase-0 rows (2 bytes/row) followed
  by pre-shifted phase-4 rows (3 bytes/row), ORed over the
  destination. Any nonzero `PatMode` is the slow clear-only
  path: it reads only the phase-0 rows, shifts at runtime
  for phase 4, and clears (`AND` complement) the pattern
  bits from the destination. There is no slow OR mode — the
  OR branch inside the slow path's `PBApply` is unreachable,
  because `PatternBlit` dispatches every nonzero `PatMode`
  to the slow path and `PBApply` ORs only when `PatMode=0`.
- `AddObject`, `SortObjects`, `ObjectsChanged`, `RestoreRect`,
  `DrawSprite`, `ScreenAddr`, `SetAttrPix`,
  `TileIndex`, `PosToChar`, `DownLineHL` — see source headers.

## Adapter callbacks (adapter must provide)

- `BuildObjects` — clear unused slots, set `ObjCurCount`
  (the example ports set it to `ISO_MAX_OBJECTS`, the slot
  count `RenderDynamic` scans), then fill fixed object
  slots from host game state (stable slot identity).
- `UpdateTiles` — detect tile changes (eaten items, dropped items),
  redraw affected background cells, set `ForceDynamic` if needed.
- `StateChecksum` — cheap hash of visible state, stored in
  `(StateSum)`; unchanged checksum (with `ForceDynamic=0`)
  skips the whole frame render (major timing saving).
- `UpdateHud` — copy/transform HUD from shadow screen if changed.
- `AdapterExtraSprites` — cache sprites not in the main table
  (or plain `RET`).
- `AdapterSpriteIndex` — HL = sprite source pointer → HL = cache
  index. `DrawSprite` pushes IX (object) and IY (destination)
  around this call, so the callback may clobber IX/IY.
  That saving is local to this callback: the engine as a
  whole clobbers IX/IY (and other registers), so scene/frame/
  delay hooks must preserve the host game's IX/IY and shadow
  registers across the whole engine call (see `../AGENTS.md`
  traps).
- Scene/level draw hook — build the static background buffer
  (pre-rendered RLE via `EngineDecompress` for the contiguous
  Hungry Horace layout, or built at runtime as Zebbedy/UFO
  do), copy background to screen, reset object state
  (`ObjPrevCount=ObjCurCount=0`, clear `OBJ_PREV`), set
  `ForceDynamic=1`.
- Frame hook — call `RenderDynamic` once per host main-loop
  iteration, then run the host's original delay/sound code.
- Delay hook — where the host has a delay loop, subtract
  `IsoCostUnits` from its count; return immediately if nothing
  remains (never call a decrement-first delay loop with BC=0).
  Hosts without a delay loop have no delay hook and simply run
  slower; say so in the port's README with measured rates.

## Required adapter state variables

The engine references adapter-defined variables; define all of
these in adapter data (see `../engine/adapter_template.asm` for
the full list with sizes): `AddSlot/AddType/AddX/AddY/AddAttr/
AddSprite` (AddObject inputs), `ObjCurCount/ObjPrevCount`,
`ForceDynamic`, `StateSum/PrevStateSum`,
`IsoCostUnits`, `SpriteCacheBuilt`, `CacheSrc/CacheDst`,
`DestBase/DestAttr`, `PatPtr/PatLeft/PatTop/PatRows/PatMode/
PatRow/PatDest` (if `iso_pattern_screen.asm` is included),
`SprByte0/SprByte1`, `SprSrcPtr`, `RectRow`, `AnyChanged`,
`BestDepth/BestObj`, `TmpPtr`, and `SortPasses`.
`SortPasses` is required whenever `iso_objects_sprites.asm`
is included, because that file always assembles `SortObjects`
(which references it), even if the adapter never calls
`SortObjects`. `HudForce` is not engine-required:
it is an adapter convention the example ports use to force a
HUD redraw from their own `UpdateHud`; define it only if your
adapter uses it.

## Host game obligations

1. A per-frame hook point in the main loop.
2. A scene-draw hook point (level/park draw).
3. Readable entity state: positions, directions, animation, visibility.
4. A tile map or shadow screen the adapter can diff.
5. 16×16 sprites (cell-major 32-byte format, or adapter conversion).
6. A delay/wait routine to charge rendering against (optional;
   without one, or without headroom in it, the port runs slower
   than the original and that must be disclosed, not hidden).
7. Free memory for engine + background + cache (see Configuration).

Typical integration patches only screen-write destinations (to a
shadow screen) and a handful of call sites. Hungry Horace needed
30 rendering bytes plus 12 intro bytes.

## Timing model

`RenderDynamic` adds to `IsoCostUnits` in host delay-loop
units: checksum-unchanged frame +80, changed-object frame
+1200, and checksum-changed-but-no-object-changed frame +0
(see `RenderDynamic` above; `PrevStateSum` advances and
`OBJ_PREV` is not re-saved in that case). Any
HUD charge is adapter-defined (Hungry Horace adds 150), so
totals can be 230/1350, or 150 in the third case when the
HUD charge applies. Calibrate per host. Where the host delay
loop has headroom, the delay hook subtracts the total from the
original delay count, preserving the original loop period as
closely as practical; where it does not (no delay loop, or a
count already near exhaustion on busy frames), the uncharged
remainder lengthens the loop and the port runs slower on those
frames. Literal cycle identity is impossible with a different
renderer; median loop period within ~1% is achievable only
when the delay loop can absorb the renderer cost.

## Limitations

- Billboard sprites, masked-OR over background: no true foreground
  occlusion (tried; timing cost rejected it).
- 32×24 cell world, 16×16 sprites, 0/4px phases — other geometries
  need projection/cache changes.
- Static background buffers are pre-rendered offline per
  scene or built at runtime; `EngineDecompress` only covers
  the contiguous `$B000/$C800/$CB00` layout.
- Attribute rectangle per sprite is a single byte value.
