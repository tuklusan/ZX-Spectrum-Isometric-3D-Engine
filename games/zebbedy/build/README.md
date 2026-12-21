# Build outputs

`make ORIGINAL=/path/to/Zebbedy.tap` in `games/zebbedy/`
writes here:

- `iso_renderer.bin` / `.sym` — generic engine + Zebbedy adapter
- `modified-basic.bin` — patched original BASIC
- `graphics.bin` — original GRAPHICS block, unchanged
- `zebcode-patched.bin` — original ZEBCODE, scroll operands patched
- `patches.txt` — human-readable patch list
- `basic-proglen.txt` — modified BASIC program length
- `zebbedy-isometric-48k.tap` — delivery tape
- `audit-shots/` — paired-audit screenshots (PPM, from `make test`)

`make clean` removes all of the above. Binary outputs are
not committed to git (see root `.gitignore`).
