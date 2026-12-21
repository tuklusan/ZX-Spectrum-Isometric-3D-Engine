# ZX Spectrum Isometric 3D Engine

![Hungry Horace gameplay side by side: original 2D on the left, isometric 3D conversion on the right, across all four parks](screenshots/hungry-horace-hero.gif)

A reusable isometric 3D engine for the ZX Spectrum. Point an AI
coding agent at this repository with a 16K-era ZX Spectrum game,
and it will attempt to convert it to an isometric 3D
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
2. Drop in a tape image of a 16K-era game, plus the 48K
   Spectrum ROM image from the Fuse emulator distribution:
   download it from https://fuse-emulator.sourceforge.net/,
   extract `48.rom`, and upload that file to your AI chat
   app alongside the tape
   (needed for verification; this repository includes no
   ROM). Tile- or grid-based 2D games with a map and
   well-defined sprites work best. Standard-speed `.tap`/`.tzx`
   images are the conversion input in general, but individual
   example builders may accept only one format, and a supplied
   original may itself need a 48K machine to load — see each
   builder's README.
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

An adapter defines the engine configuration and state
variables, then implements callbacks (`BuildObjects`,
`UpdateTiles`, `StateChecksum`, `UpdateHud`,
`AdapterExtraSprites`, sprite-index mapping) plus scene,
frame hook, and a delay hook where the host has a delay loop
to charge renderer cost against. Each frame `RenderDynamic` updates
the HUD, skips object rendering when the adapter checksum is
unchanged, and otherwise redraws changed 16x16 sprites in
depth order, masked-OR over a static isometric background.
`EngineDecompress` unpacks RLE backgrounds, `BuildSpriteCache`
pre-shifts sprites, and the optional `IsoIntroDraw` helper
draws the standard credit intro from caller-supplied text
records. Full contract: `doc/API.md`.

![Zebbedy gameplay side by side: original 2D on the left, isometric 3D conversion on the right, across all four stages](screenshots/zebbedy-hero.gif)

![UFO gameplay side by side: original 2D on the left, isometric 3D conversion on the right, across levels 1 to 5](screenshots/ufo-hero.gif)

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
