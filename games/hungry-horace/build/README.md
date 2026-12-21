# Hungry Horace 3D build outputs

Contents of this directory after building (see
[../README.md](../README.md)):

- `iso_renderer.bin` / `.sym` — generic engine + HH adapter
- `original-patched.bin` — original code, rendering patches
- `hungry-horace-isometric-48k.tap` — delivery tape
- `hungry-horace-isometric-48k.sna` — 48K snapshot

Related generated files elsewhere: `../analysis/code.bin`,
`../analysis/screen.scr` (extracted original data),
`../analysis/orig_harness` (audit harness binary),
`../analysis/*.ppm` (audit screenshots), and
`../src/backgrounds.bin` (compressed park backgrounds).

`make clean` removes all of the above. Binary outputs are
not committed to git (see root `.gitignore`).
