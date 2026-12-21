# Architecture

Original game logic runs unmodified, writing its 2D screen to a
shadow screen. A game adapter reads entity/tile/HUD state and
supplies object lists and tile changes to the generic engine.
The engine diffs frames, restores changed rectangles from a
static isometric background buffer (pre-rendered offline or
built at runtime), and redraws changed objects
in depth order with masked-OR sprite drawing. Renderer cost is
charged against the host game's delay loop.

See `API.md` for the contract, `PORTING.md` for the process,
and `../AGENTS.md` for the agent conversion workflow.
Reference implementation: `../games/hungry-horace/`.
