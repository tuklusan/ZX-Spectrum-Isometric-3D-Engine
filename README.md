# ZX Spectrum Isometric 3D Engine

A reusable isometric 3D engine for the ZX Spectrum. Point an AI
coding agent at this repository with a game written for the 16K
ZX Spectrum, and it will attempt to convert it to an isometric 3D
version for the 48K machine, delivered as a TAP tape image file.
The conversion keeps the original game's logic, controls,
scoring and sound code as closely as the hardware allows and
changes the rendering to greyscale isometric 3D; exact
equivalence is not guaranteed — the intro may add a start press,
unverified credit lines are omitted, and speed, sound spacing
and randomness can diverge, especially if the original has no
delay loop to charge rendering against. This repository
contains the engine and three example builders (Hungry Horace,
Zebbedy and UFO) — no game tapes are included; you supply your own.

## Convert your game

1. Start your favourite AI coding agent in a Linux or macOS
   environment — one with a filesystem, Git, web access for
   credit checks, screenshot inspection, and the ability to
   clone this repository, install and run the tools in
   `AGENTS.md` (`make`, `python3`, `pasmo` to build;
   `gcc` + libz80ex and the Fuse emulator to verify), and
   give you back a file.
2. Drop in a 16K tape image containing a game, plus the 48K
   Spectrum ROM image from the Fuse emulator distribution:
   download it from https://fuse-emulator.sourceforge.net/,
   extract `48.rom`, and upload that file to your AI chat
   app alongside the tape
   (needed for verification; this repository includes no
   ROM). Tile- or grid-based 2D games with a map and
   well-defined sprites work best; standard-speed `.tap` and
   `.tzx` images are accepted for conversion.
3. Enter a prompt like:

   > Clone https://github.com/tuklusan/ZX-Spectrum-Isometric-3D-Engine,
   > execute the workflow in its AGENTS.md on the tape I supplied
   > (using the 48K ROM image I supplied for verification), and
   > deliver the converted game as a TAP tape image file.

Your AI is instructed by `AGENTS.md` to analyse the original,
build an adapter on the generic engine, add the standard intro
screen crediting the original game, verify the conversion is
faithfully playable, and deliver the tape as a file. Not every
game converts — the workflow says so plainly if yours doesn't fit.

## API

An adapter defines the engine's configuration (object slots
and size, sprite table, count and cache,
screen/background/tile/object buffers, projection origin) and
its required state variables, then
implements callbacks — `BuildObjects`, `UpdateTiles`,
`StateChecksum`, `UpdateHud`, `AdapterExtraSprites`,
sprite-index mapping — plus scene, frame and delay hooks. Each
frame `RenderDynamic` updates the HUD, checks the adapter's
state checksum, and — unless forced — skips object rendering
when unchanged; otherwise it diffs visible/x/y/sprite-pointer
per fixed 16-byte object slot, restores changed rectangles
from the static isometric background buffer (pre-rendered
offline or built at runtime), and redraws changed and
overlapping 16x16 sprites in depth order, masked-OR over the
background. `EngineDecompress` unpacks RLE backgrounds for
the engine's contiguous buffer layout, `BuildSpriteCache`
pre-shifts sprites, and the optional-include `IsoIntroDraw`
helper (with `vga_font.asm`) draws the standard credit intro
from caller-supplied centred text records. Full contract:
`doc/API.md`.

## About

This project's engine is an attempt at separating out the
reusable engine from the for-fun parent experiment,
[Manic Miner 3D](https://github.com/tuklusan/Manic-Miner-3D).

This engine, its tooling, documentation, example builders and
the `AGENTS.md` workflow were written by Muse, Meta's
personal AI agent, running on
Muse Spark 1.3 from Meta's Muse model family, working with
SANYALnet Labs. (c) 2026 SANYALnet Labs. Licensed under the
[MIT License](LICENSE); original games, tapes, ROMs and
third-party tools are not covered and remain their owners';
the VGA font glyphs are public domain.
