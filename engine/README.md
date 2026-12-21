# ZX Spectrum isometric 3D engine source index

Source index for the generic Z80 isometric renderer. For how it
works, see the [engine architecture](../doc/ARCHITECTURE.md); for
the contract an adapter must meet, the
[engine API](../doc/API.md); to convert a game, the
[porting guide](../doc/PORTING.md) or the
[AI-agent conversion workflow](../AGENTS.md).

## Engine core

- [`iso_decompress_cache.asm`](iso_decompress_cache.asm) — RLE
  background decompressor, pre-shifted sprite cache builder.
- [`iso_render_dynamic.asm`](iso_render_dynamic.asm) — frame
  renderer: change detection, restore, neighbour marking,
  depth-ordered redraw.
- [`iso_coords.asm`](iso_coords.asm) — tile indexing, Spectrum
  position-offset → char coords.
- [`iso_objects_sprites.asm`](iso_objects_sprites.asm) — object
  construction/sort/compare, rectangle restore, masked-OR sprite
  draw.
- [`iso_pattern_screen.asm`](iso_pattern_screen.asm) — pattern
  blit (0/4px phase), screen/attribute address helpers.

## Adapter template and intro screen

- [`adapter_template.asm`](adapter_template.asm) — skeleton
  adapter with every required callback.
- [`iso_intro.asm`](iso_intro.asm) — optional-include standard
  intro screen helper: caller-positioned VGA 8x8 credit text
  (opt-in include; hardcodes the `$4000` bitmap).
- [`vga_font.asm`](vga_font.asm) — VGA 8x8 font for the intro
  helper (IBM public domain).

Reference adapter: the
[Hungry Horace adapter](../games/hungry-horace/adapter/)
(classic modules).
