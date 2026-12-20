# Isometric 3D Engine (ZX Spectrum)

Generic isometric renderer extracted from the faithful Hungry Horace
48K port, for converting other 2D Spectrum games to isometric 3D
without touching their logic.

- `../AGENTS.md` — workflow for an AI agent converting a
  user-supplied tape to isometric 3D with this engine.
- `../doc/API.md` — engine contract: configuration, object
  format, entry points, adapter callbacks, host obligations,
  timing model.
- `../doc/PORTING.md` — step-by-step guide to porting another
  2D game.
- `adapter_template.asm` — skeleton adapter.
- `iso_*.asm` — engine core (decompress/cache, frame renderer,
  coordinates, objects/sprites, pattern/screen).
- `iso_intro.asm` + `vga_font.asm` — optional standard intro
  screen helper (centred VGA 8x8 credit text, opt-in include).
- Reference adapter: `games/hungry-horace/adapter/` (Hungry Horace,
  classic modules).

## Status (2026-12-20)

Hungry Horace 3D current build (intro-screen update
2026-12-20); current TAP SHA-256
`8ebe2f754fe646a5cfedb8d2dc81cdddf85e4ebb65fb85eb3a0ff803661a8eaa`
(VGA-font credit intro, BORDCR border fix). Delivery tape in
Google Drive folder `muse.ai`; source/docs/tests in this repo
on `main` only. Known limitations: isometric view smaller than
2D, greyscale only, no true foreground occlusion. To convert
another game, follow `AGENTS.md` at the repo root.
