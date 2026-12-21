# ZX Spectrum Isometric 3D Engine

![Hungry Horace on the ZX Spectrum, original 2D left and isometric 3D conversion right, across all four parks](screenshots/hungry-horace-hero.gif)

A reusable Z80 isometric 3D engine for the Sinclair ZX Spectrum.
Point an AI coding agent at this repository with a 16K-era ZX
Spectrum game tape, and it will attempt to convert the 2D
original to an isometric 3D version for the 48K machine,
delivered as a TAP tape image file. The conversion keeps the
original game's logic, controls, scoring and sound code as
closely as the hardware allows and changes the rendering to
greyscale isometric 3D; exact equivalence is not guaranteed —
the intro may add a start press, unverified credit lines are
omitted, and speed, sound spacing and randomness can diverge,
especially if the original has no delay loop to charge rendering
against. This repository contains the engine and three example
builders ([Hungry Horace](games/hungry-horace/),
[Zebbedy](games/zebbedy/) and [UFO](games/ufo/)) — no game tapes
are included; you supply your own.

## Convert a ZX Spectrum game to isometric 3D

1. Start your favourite AI coding agent in a Linux or macOS
   environment — one with a filesystem, Git, web access for
   credit checks, screenshot inspection, and the ability to
   clone this repository, install and run the tools in the
   [AGENTS.md conversion workflow](AGENTS.md) (`make`, `python3`
   and `pasmo` to build; `gcc` + libz80ex and the Fuse emulator
   to verify), and give you back a file.
2. Drop in a tape image of a 16K-era game, plus the 48K Spectrum
   ROM image from the
   [Fuse emulator distribution](https://fuse-emulator.sourceforge.net/):
   download it there, extract `48.rom`, and upload that file to
   your AI chat app alongside the tape (needed for verification;
   this repository includes no ROM). Tile- or grid-based 2D
   games with a map and well-defined sprites work best, supplied
   as standard-speed `.tap` or `.tzx` tape images.
3. Enter a prompt like:

   > Clone https://github.com/tuklusan/ZX-Spectrum-Isometric-3D-Engine,
   > execute the workflow in its AGENTS.md on the tape I supplied
   > (using the 48K ROM image I supplied for verification), and
   > deliver the converted game as a TAP tape image file.

Your AI is instructed by [AGENTS.md](AGENTS.md) to analyse the
original, build an adapter on the generic engine, add the
standard intro screen crediting the original game, verify the
conversion is faithfully playable, and deliver the tape as a
file. Not every game converts — the workflow says so plainly if
yours doesn't fit.

![Zebbedy on the ZX Spectrum, original 2D left and isometric 3D conversion right, across all four stages](screenshots/zebbedy-hero.gif)

## Z80 engine API

A game-specific adapter defines the engine configuration and
state variables, then implements callbacks (`BuildObjects`,
`UpdateTiles`, `StateChecksum`, `UpdateHud`,
`AdapterExtraSprites`, sprite-index mapping) plus scene and
frame hooks, and a delay hook where the host game has a delay
loop to charge renderer cost against. Each frame,
`RenderDynamic` updates the HUD, skips object rendering when
the adapter checksum is unchanged, and otherwise redraws
changed 16x16 sprites in depth order, masked-OR over a static
isometric background. `EngineDecompress` unpacks RLE
backgrounds, `BuildSpriteCache` pre-shifts sprites, and the
optional `IsoIntroDraw` helper draws the standard credit intro
from caller-supplied text records. Full contract:
[ZX Spectrum isometric 3D engine API](doc/API.md).

![UFO on the ZX Spectrum, original 2D left and isometric 3D conversion right, across levels 1 to 5](screenshots/ufo-hero.gif)

## About and license

This project's engine is an attempt at separating out the
reusable engine from the for-fun parent experiment,
[Manic Miner 3D](https://github.com/tuklusan/Manic-Miner-3D).

This engine, its tooling, documentation, example builders and
the `AGENTS.md` workflow were written by Muse, Meta's personal
AI agent, running on Muse Spark 1.3 from Meta's Muse model
family, working with SANYALnet Labs. (c) 2026 SANYALnet Labs.
Licensed under the [MIT License](LICENSE); original games,
tapes, ROMs and third-party tools are not covered and remain
their owners'; the VGA font glyphs are public domain.
