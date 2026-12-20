# Isometric 3D Engine for ZX Spectrum Games

Reusable isometric renderer plus its reference port, Hungry
Horace 3D. Original 2D game logic runs unchanged; an adapter
feeds entity state to the generic engine, which paints the
real display.

**Project status: Hungry Horace 3D intro screen updated 2026-12-20.**
This repo contains only the generic isometric engine and the
Hungry Horace 3D reference port.

## Layout

```
.
├── AGENTS.md               workflow: convert a tape to isometric 3D
├── doc/                    API, porting guide, architecture
├── engine/                 generic isometric engine (Z80)
└── games/
    └── hungry-horace/      reference adapter
        └── src/ adapter/ tools/ build/
```

## Reference port

- **Hungry Horace 3D** (48K): faithful parks/guards/Horace/bell/
  gameplay, greyscale isometric rendering, 8px dithered hedges.
  Current build includes the updated intro screen.
  Current TAP SHA-256
  `8ebe2f754fe646a5cfedb8d2dc81cdddf85e4ebb65fb85eb3a0ff803661a8eaa`.

Delivery tape is in Google Drive folder `muse.ai`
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
