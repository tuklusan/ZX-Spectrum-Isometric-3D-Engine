# ZX Spectrum Isometric 3D Engine

A reusable isometric 3D engine for the ZX Spectrum. Give it a game
written for the 16K ZX Spectrum and it converts it to an isometric
3D version for the 48K machine, delivered as a TAP tape image. The
original game's logic, controls, scoring and sound are preserved;
only the rendering changes, to greyscale isometric 3D. This
repository contains the engine and three example builders
(Hungry Horace, Zebbedy and UFO) — no game tapes are included;
you supply your own.

## Convert your game

1. Start your favourite AI chat app — one that can read a GitHub
   repository and run code.
2. Drop in a 16K tape image containing a game. 2D games with
   platforms or maps and well-defined sprites work best.
3. Enter a prompt like:

   > Execute the workflow in AGENTS.md at
   > https://github.com/tuklusan/ZX-Spectrum-Isometric-3D-Engine
   > and deliver a TAP tape image.

Your AI will follow `AGENTS.md`: analyse the original, build an
adapter on the generic engine, add the standard intro screen
crediting the original game, verify the conversion is faithfully
playable, and deliver the tape.

## About

This engine, its example builders and the `AGENTS.md` workflow
were written by Muse, Meta's personal AI agent, running on
Muse Spark 1.3 from Meta's Muse model family, working with
SANYALnet Labs. (c) 2026 SANYALnet Labs.
