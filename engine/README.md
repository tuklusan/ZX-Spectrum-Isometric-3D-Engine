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
- `iso_intro.asm` + `vga_font.asm` — optional-include standard intro
  screen helper (caller-positioned VGA 8x8 credit text, opt-in
  include; hardcodes the `$4000` bitmap).
- Reference adapter: `../games/hungry-horace/adapter/` (Hungry Horace,
  classic modules).
