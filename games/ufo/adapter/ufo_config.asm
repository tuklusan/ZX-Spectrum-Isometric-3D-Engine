; ============================================================================
; UFO isometric 3D adapter (48K).
;
; Original: UFO by Julian Wood, (c) 1984 Julian Wood, published as a
; type-in in Your Computer, December 1984, pages 135-137 (16K Spectrum,
; entirely machine code).  Credits verified from the tape title screen
; ("(c)Julian Wood 1984"), the magazine listing text supplied with the
; tape, and the magazine contents page.
;
; Faithful method, mirroring Hungry Horace:
;   * Original machine-code logic, data, scoring, controls, sound and
;     timing constants run unchanged.  Only rendering destinations and
;     a handful of hooks are patched in (17 patches, see README.md
;     and build/patches.txt).
;   * Gameplay screen writes are redirected to a shadow screen at
;     $8000/$9800, so the original collision/scoring code that reads
;     screen attributes (walls $20, alien $45, energy $46, player $47)
;     sees exactly the 2D screen it expects.
;   * This adapter reads the original variables and shadow screen,
;     feeds objects/tile changes to the generic engine, which paints
;     the real display greyscale isometric.  Wall blocks (2x2 cells)
;     become raised checkerboard-dithered terraces; the human, aliens
;     and the pulsing energy block are the original 8x8 UDG bitmaps
;     scaled x2 and billboarded over them.  East (+x) is screen
;     down-right, south (+y) is screen down-left.
;   * No engine code is changed for this port (Hungry Horace and
;     Zebbedy were rebuilt/re-audited after their own 2026-12-21
;     adapter fixes; see their READMEs for current hashes).
;
; Memory map:
;   $4000-$57FF real bitmap          $5800-$5AFF real attributes
;   $5B00-$5B1F original game variables (score/player/aliens...)
;   $5FB3       original stack top (below the code, as original)
;   $5FB4-$6632 original UFO code (rendering patches only)
;   $6633-$7FFF free (6,605 bytes, largest contiguous block)
;   $8000-$97FF shadow bitmap        $9800-$9AFF shadow attributes
;   $9B00-      this renderer (code, patterns, intro, font)
;   $C000-$D7FF isometric background bitmap
;   $D800-$DAFF background attributes
;   $DB00-$DDFF tile-state area (engine layout, unused by adapter)
;   $DE00-$DEBF previous object list (12 slots)
;   $DF00-$DFBF current object list
;   $E000-$E22F pre-shifted sprite cache (7 sprites x 80)
;   $E800-$E8DF sprite table built at setup from the original UDGs
; Entry is the original $64CF (25807); hooks are patched call operands (plus LD BC,5121 -> CALL).
; ============================================================================

        ORG $9B00

BG_BMP      EQU $C000
BG_ATTR     EQU $D800
TILE_STATE  EQU $DB00
OBJ_PREV    EQU $DE00
OBJ_CUR     EQU $DF00

SHADOW_BMP  EQU $8000
SHADOW_ATTR EQU $9800

; Generic engine configuration (see ../../doc/API.md from
; games/ufo/).  Objects are
; fed at (col+2,row+2) so the playfield sits below the HUD row;
; projection origin is the standard 124/26 (objects offset +2).
ISO_MAX_OBJECTS   EQU 12
ISO_OBJECT_SIZE   EQU 16
ISO_SPRITE_CACHE  EQU $E000
ISO_SPRITE_TABLE  EQU $E800
ISO_SPRITE_COUNT  EQU 7
ISO_SCREEN_BMP    EQU $4000
ISO_SCREEN_ATTR   EQU $5800
ISO_ORIGIN_X      EQU 124
ISO_ORIGIN_Y      EQU 26
