; ============================================================================
; Zebbedy isometric 3D adapter (48K).
;
; The original game is mostly ZX Spectrum BASIC (Vincent & Peter Li,
; Your Computer, May 1984, p.156) plus a 160-byte machine-code helper
; at 32000 that scrolls the platform rows and animates UDGs.
; Faithful method, mirroring Hungry Horace:
;   * Original BASIC logic, data, scoring, controls, sound and timing
;     constants run unchanged.  Only rendering destinations/hooks are
;     patched (see README.md for the exact patch list).
;   * The ROM "S" channel output routine is replaced at setup so every
;     BASIC PRINT draws into a shadow screen at $8000/$9800 instead of
;     the real display.  SCREEN$/ATTR reads in the original listing are
;     replaced by USR calls that read the same shadow screen, and the
;     platform-scroll machine code is patched to scroll the shadow.
;   * This adapter reads the original BASIC variables and shadow
;     screen, feeds objects/tile changes to the generic engine, which
;     paints the real display greyscale isometric.
;   * No engine code is changed for this port (Hungry Horace
;     protection: rebuilt and re-audited after its own 2026-12-21
;     adapter fixes; see its README for the current hash).
;
; Memory map:
;   $4000-$57FF real bitmap, $5800-$5AFF real attributes
;   $5CCB-~$6B00 BASIC program/variables/workspace, stack below 32000
;   $7D00-$7D9F original ZEBCODE (scroll operands patched to shadow)
;   $7F80-$7FFF original UDG-animation scratch (16K addresses; on 48K
;               it writes empty RAM and is preserved as-is)
;   $8000-$97FF shadow bitmap, $9800-$9AFF shadow attributes
;   $9B00-$B7B3 this renderer (7,348 bytes: code, patterns, intro, font)
;   $B7B4-$BFFF free gap (2,124 bytes)
;   $C000-$D7FF isometric background bitmap
;   $D800-$DAFF isometric background attributes
;   $DB00-$DDFF tile-state area (engine layout; hole masks in data)
;   $DE00-$DE7F previous object list, $DF00-$DF7F current (8 slots)
;   $E000-$E31F pre-shifted sprite cache (10 sprites x 80)
;   $E800-$E93F sprite table built at setup from the original UDGs
;   $E940-$FF57 free (5,656 bytes, largest block), $FF58-$FFFF UDGs
; Entry points (called from the patched BASIC by USR):
;   39680 intro+setup, 39683 frame, 39686 clear-scene (CLS),
;   39689/39692 SCREEN$ below x/x+1, 39695/39698 SCREEN$ above x/x+1,
;   39701 ATTR(y,x-1), 39704 ATTR(y,x+2),
;   39707 ATTR(y+1,x-1), 39710 ATTR(y+1,x+2)
; ============================================================================

        ORG $9B00

BG_BMP      EQU $C000
BG_ATTR     EQU $D800
TILE_STATE  EQU $DB00
OBJ_PREV    EQU $DE00
OBJ_CUR     EQU $DF00

SHADOW_BMP  EQU $8000
SHADOW_ATTR EQU $9800

; Generic engine configuration (see ../../doc/API.md from games/zebbedy/)
ISO_MAX_OBJECTS   EQU 8
ISO_OBJECT_SIZE   EQU 16
ISO_SPRITE_CACHE  EQU $E000
ISO_SPRITE_TABLE  EQU $E800
ISO_SPRITE_COUNT  EQU 10
ISO_SCREEN_BMP    EQU $4000
ISO_SCREEN_ATTR   EQU $5800
ISO_ORIGIN_X      EQU 124
ISO_ORIGIN_Y      EQU 26
