; ----------------------------------------------------------------------------
; Patterns: 9-bit masks, phase-0 rows (2 bytes) then phase-4 rows
; (3 bytes), as required by engine PatternBlit fast mode.
; Terrace cell: diamond top (solid), checkerboard-dithered body/side,
; solid bottom edge.  Two dither parities for screen checkerboard.
TerracePat0:
        DB $18,$00,$55,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$AA,$80,$FF,$80,$01,$80,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0F,$F8,$00
TerracePat1:
        DB $18,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$FF,$80,$01,$80,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0F,$F8,$00
; Beam dash segment: east in world = screen down-right.
BeamPat:
        DB $F0,$00,$3E,$00,$07,$80,$0F,$00,$00,$03,$E0,$00,$00,$78,$00

PlatformRows:
        DB 2,5,8,11,14,17,20

; Sprite compositions from original UDGs (a=0 .. u=20, 255=blank),
; cell-major TL,TR,BL,BR.  Built into ISO_SPRITE_TABLE at setup.
SpriteDefs:
        DB 0,1,2,3          ; 0 player
        DB 2,3,0,1          ; 1 player death-flash (inverted pair)
        DB 14,15,255,255    ; 2 bell + hammer
        DB 14,16,255,255    ; 3 bell + hammer strike
        DB 5,6,255,255      ; 4 UFO left
        DB 7,255,255,255    ; 5 UFO right
        DB 255,12,8,9       ; 6 robot left, top glyph m (a=1)
        DB 255,10,8,9       ; 7 robot left, top glyph k (a=-1)
        DB 255,255,10,255   ; 8 robot right
        DB 17,18,19,20      ; 9 alien

; Engine/adapter state (symbol names required by engine files)
DestBase:       DW $4000
DestAttr:       DW $5800
PatPtr:         DW 0
PatLeft:        DB 0
PatTop:         DB 0
PatRows:        DB 0
PatMode:        DB 0
PatRow:         DB 0
PatDest:        DW 0
SprByte0:       DB 0
SprByte1:       DB 0
SprSrcPtr:      DW 0
RectRow:        DB 0
ObjCurCount:    DB 0
ObjPrevCount:   DB 0
AddType:        DB 0
AddSlot:        DB 0
AnyChanged:     DB 0
BestDepth:      DB 0
BestObj:        DW 0
TmpPtr:         DW 0
AddX:           DB 0
AddY:           DB 0
AddAttr:        DB 0
AddSprite:      DW 0
SortPasses:     DB 0
IsoCostUnits:   DW 0
ForceDynamic:   DB 0
StateSum:       DW 0
PrevStateSum:   DW $FFFF
SpriteCacheBuilt: DB 0
CacheSrc:       DW 0
CacheDst:       DW 0

; Shadow-print channel state
ShRow:          DB 0
ShCol:          DB 0
ShAttr:         DB 7
ShCtrl:         DB 0        ; pending control code, 0=none
ShCtrlN:        DB 0        ; params remaining
ShCtrlP1:       DB 0
ShInverse:      DB 0

; Original BASIC variables read by the adapter (signed bytes)
V_X:            DB 0
V_Y:            DB 0
V_C:            DB 0
V_E:            DB 0
V_ST:           DB 1
V_A:            DB 0
V_T:            DB 0
V_J:            DB 0
V_SC:           DW 0
V_HI:           DW 0
V_MEN:          DB 5
PrevSc:         DW $FFFF
PrevHi:         DW $FFFF
PrevMen:        DB 255

; Scene/background state
BgDirty:        DB 1
PrevHoles:      DS 28       ; 7 rows x 32-bit platform-present masks
CurHoles:       DS 28
HudPrev:        DS 256      ; previous shadow HUD row bitmap
HudForce:       DB 1
PrevGameOver:   DB 0
BeamPrevRow:    DB 255
BeamPrevL:      DB 0
BeamPrevR:      DB 0
RectL:          DB 0
RectT:          DB 0
RectW:          DB 0
RectH:          DB 0
TmpX:           DB 0
TmpY:           DB 0
TmpRow:         DB 0
TmpCol:         DB 0
TmpMin:         DB 0
TmpMax:         DB 0
FramePad:       DW 0

; IntroText columns as shipped: several lines are not exactly
; centred (documented exception in README; recentring would
; change the delivery tape hash, so do not "fix" casually).
IntroText:
        DB 2,10,"ZEBBEDY 3D",0
        DB 4,1,"A 3D isometric concept of the",0
        DB 5,8,"original Zebbedy",0
        DB 7,1,"Original game by Vincent and",0
        DB 8,10,"Peter Li",0
        DB 9,4,"(c) 1983 Vincent & Peter Li",0
        DB 10,3,"Published by Your Computer",0
        DB 11,6,"May 1984, page 156",0
        DB 13,0,"ZX Spectrum Isometric 3D Engine",0
        DB 14,6,"developed by Muse AI",0
        DB 15,4,"(c) 2026 SANYALnet Labs",0
        DB 17,5,"1 LEFT  2 RIGHT  0 JUMP",0
        DB 19,5,"PRESS ANY KEY TO START",0
        DB $FF

        INCLUDE "../../engine/vga_font.asm"
IsoRendererEnd:
        END
