# UFO 3D build outputs

Contents of this directory after building (see
[../README.md](../README.md)):

- `iso_renderer.bin` / `.sym` — generic engine + UFO adapter
- `ufo-code-patched.bin` — original code, 17 rendering patches
- `patches.txt` — human-readable patch list
- `ufo-isometric-48k.tap` — delivery tape
- `audit-shots/` — paired-audit screenshots (PPM)

`make clean` removes all of the above. Binary outputs are
not committed to git (see root `.gitignore`).
