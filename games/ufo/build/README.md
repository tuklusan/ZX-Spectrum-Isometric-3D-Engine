# Build outputs

Binaries are not committed to git.
`make ORIGINAL=/path/to/UFO.tap` in `games/ufo/` writes here:

- `iso_renderer.bin` / `.sym` — generic engine + UFO adapter
- `ufo-code-patched.bin` — original code, 17 rendering patches
- `patches.txt` — human-readable patch list
- `ufo-isometric-48k.tap` — delivery tape
- `audit-shots/` — paired-audit screenshots (PPM, from `make test`)

`make clean` removes all of the above. Binary outputs are
not committed to git (see root `.gitignore`).
