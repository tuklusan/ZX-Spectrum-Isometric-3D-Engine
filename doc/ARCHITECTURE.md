# ZX Spectrum isometric 3D engine architecture

The engine converts a 2D ZX Spectrum game to isometric 3D by
changing only its rendering. Original game logic runs
unmodified, writing its 2D screen to a shadow screen. A
game-specific adapter reads entity, tile and HUD state from
that shadow screen and the game's state variables, and supplies
object lists and tile changes to the generic engine. The engine
diffs each frame against the previous one, restores changed
rectangles from a static isometric background buffer
(pre-rendered offline or built at runtime), and redraws changed
objects in depth order with masked-OR sprite drawing onto the
real display.

## From original 2D logic to the isometric display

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

Game logic, AI, scoring, sound and timing constants stay
original; the adapter and engine sit between that logic and the
display, so a conversion needs hooks and state reading rather
than a rewrite of the game.

## Renderer cost and original timing

Where the host has a delay/wait loop with headroom, renderer
cost is charged against it. A host with no delay loop, or one
already exhausted, runs slower than the original by the
renderer cost, which the adapter must measure and disclose
(Zebbedy, a BASIC game with no delay loop, has a ~25% lower
frame rate in stage 1). The charging contract itself is in the
[engine API timing model](API.md#renderer-timing-model).

For the exact contract an adapter must meet, see the
[ZX Spectrum isometric 3D engine API](API.md); for the human
step-by-step process, the
[guide to porting a 2D Spectrum game](PORTING.md); and for
converting a supplied tape with an AI agent, the
[agent conversion workflow](../AGENTS.md). The reference
implementation is
[Hungry Horace 3D](../games/hungry-horace/).
