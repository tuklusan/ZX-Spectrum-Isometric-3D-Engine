; ============================================================================
; Isometric renderer for the faithful Hungry Horace 48K port.
;
; The original 1982 code runs unmodified in logic: it is patched only so
; that its 2D screen writes go to a shadow screen at $8000/$9800 instead
; of the real display, and seven sites are hooked:
;   $6146 park draw   -> IsoParkDraw (build isometric background)
;   $624A delay/sound -> IsoFrame    (render dynamic objects, then delay)
;   $69CC delay loop  -> IsoDelay    (subtract renderer time from delay)
;   $6766 caught draw -> IsoCaught   (render during caught sequence)
;   $6C0F attr addr   -> IsoAttrAddr (real vs shadow attribute base)
;   $604C intro       -> IsoTitle    (centred credit text, no banner;
;                                     then JP $6086, the second step)
;   $6086 title loop  -> IsoTitleDelay (pad for removed flashing
;                                     attribute cycle; then JP $60AA)
; Entity positions, directions, animation, panic, bell, lunch, score and
; lives are read from the original variables; sprites are the original
; 16x16 bitmaps, billboarded into the isometric park.
;
; Memory: renderer $9B00-$AF20, background bitmap $B000, background
; attributes $C800, tile state $CB00, object lists $CE00/$CF00,
; sprite cache $D000, compressed park backgrounds $D800-$F9C8,
; intro credit text $F9C9-$FACF, VGA 8x8 font $FAD0-$FDCF,
; free $FDD0-$FFFF (560 bytes).
; ============================================================================

        ORG $9B00

BG_BMP      EQU $B000
BG_ATTR     EQU $C800
TILE_STATE  EQU $CB00
OBJ_PREV    EQU $CE00
OBJ_CUR     EQU $CF00
LUNCH_SPR0  EQU $CF80
LUNCH_SPR1  EQU $CFA0

; original variables
V_PLAY      EQU $6B0B
V_GUARD_TMR EQU $6DA6
V_PANIC     EQU $6DAE
V_HORACE_POS EQU $7C6B
V_HORACE_NEXT EQU $7C6D
V_HORACE_DIR EQU $7C70
V_HORACE_ANIM EQU $7C72
V_SCORE     EQU $7C73
V_HISCORE   EQU $7C75
V_LIVES     EQU $7C78
V_EXIT_TMR  EQU $7C79
V_PARK      EQU $7C63
V_BELL_POS  EQU $7CC4
V_BELL_ANIM EQU $7CC6


; Generic engine configuration (see ../../doc/API.md from games/hungry-horace/)
ISO_MAX_OBJECTS   EQU 7
ISO_OBJECT_SIZE   EQU 16
ISO_SPRITE_CACHE  EQU $D000
ISO_SPRITE_TABLE  EQU $7CC7
ISO_SPRITE_COUNT  EQU 22
ISO_SCREEN_BMP    EQU $4000
ISO_SCREEN_ATTR   EQU $5800
ISO_ORIGIN_X      EQU 124
ISO_ORIGIN_Y      EQU 26
