# Architecture

Original game logic runs unmodified, writing its 2D screen to a
shadow screen. A game adapter reads entity/tile/HUD state and
supplies object lists and tile changes to the generic engine.
The engine diffs frames, restores changed rectangles from a
pre-rendered isometric background, and redraws changed objects
in depth order with masked-OR sprite drawing. Renderer cost is
charged against the host game's delay loop.

See `API.md` for the contract, `PORTING.md` for the process,
and `../AGENTS.md` for the agent conversion workflow.
Reference implementation: `games/hungry-horace/`.


## Status (2026-12-20)

Hungry Horace 3D current build (intro-screen update
2026-12-20); current TAP SHA-256
`8ebe2f754fe646a5cfedb8d2dc81cdddf85e4ebb65fb85eb3a0ff803661a8eaa`
(VGA-font credit intro, BORDCR border fix). Delivery tape in
Google Drive folder `muse.ai`; source/docs/tests in this repo
on `main` only. Known limitations: isometric view smaller than
2D, greyscale only, no true foreground occlusion. To convert
another game, follow `AGENTS.md` at the repo root.
