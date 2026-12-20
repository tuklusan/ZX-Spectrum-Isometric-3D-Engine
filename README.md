# Isometric 3D Engine for ZX Spectrum Games

Reusable isometric renderer plus its reference port, Hungry
Horace 3D. Original 2D game logic runs unchanged; an adapter
feeds entity state to the generic engine, which paints the
real display.

**Project status: UFO 3D added 2026-12-20.**
This repo contains the generic isometric engine, the Hungry
Horace 3D reference port, the Zebbedy 3D port, and the UFO 3D
port.

## Layout

```
.
├── AGENTS.md               workflow: convert a tape to isometric 3D
├── doc/                    API, porting guide, architecture
├── engine/                 generic isometric engine (Z80)
└── games/
    ├── hungry-horace/      reference adapter
    ├── zebbedy/            BASIC-game adapter (shadow PRINT)
    └── ufo/                machine-code adapter (shadow screen)
        └── src/ adapter/ tools/ build/
```

## Reference port

- **Hungry Horace 3D** (48K): faithful parks/guards/Horace/bell/
  gameplay, greyscale isometric rendering, 8px dithered hedges.
  Current build includes the updated intro screen.
  Current TAP SHA-256
  `8ebe2f754fe646a5cfedb8d2dc81cdddf85e4ebb65fb85eb3a0ff803661a8eaa`.

- **Zebbedy 3D** (48K): faithful BASIC logic/scoring/controls,
  greyscale isometric terraces with scrolling holes, bell,
  UFO/robot/alien stages. See `games/zebbedy/README.md`.
  Delivery tape `zebbedy-isometric-48k.tap` SHA-256
  `5377aab624034309981adb60009ca741c2b9f59c3b8d341f3fb825f0fe7ed78f`.

- **UFO 3D** (48K): faithful machine-code maze, greyscale
  isometric wall terraces, human/aliens/energy block. See
  `games/ufo/README.md`. Delivery tape `ufo-isometric-48k.tap`
  SHA-256 `9f989406ed2bf7d13a81c3a4ab81fad54f552e3b91fcdb656c3e0336d32b7a60`.

Delivery tapes are in Google Drive folder `muse.ai`
(binaries are not committed to GitHub). Source/docs/tests are
in this repo on `main` only.

## Project rule

Shared-engine changes must not break Hungry Horace 3D: no
engine change ships without rebuilding HH and re-running its
audit/scenes; prefer generic opt-in/configured engine paths so
HH keeps its existing code path; if HH hash/audit regresses,
revert or keep adapter-local and document divergence.

**Converting another game?** Clone/unzip this repo, give your AI
agent a tape and point it at `AGENTS.md` — it covers the faithful
method, standard VGA-font intro screen, traps and acceptance.

See `AGENTS.md`, `doc/API.md`, `doc/PORTING.md`,
`doc/ARCHITECTURE.md`.
