# Build outputs

Binaries are delivered as files (Google Drive folder `muse.ai`),
not committed to git. `make ORIGINAL=/path/to/UFO.tap` writes here:

- `iso_renderer.bin` / `.sym` — generic engine + UFO adapter
- `ufo-code-patched.bin` — original code, 17 rendering patches
- `patches.txt` — human-readable patch list
- `ufo-isometric-48k.tap` — delivery tape
- `ufo-isometric-48k.png` — gameplay screenshot
- `audit-shots/` — paired-audit screenshots (PPM)
