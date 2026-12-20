; ----------------------------------------------------------------------------
; Patterns: 9-bit masks, phase-0 rows (2 bytes) then phase-4 rows
; (3 bytes), as required by engine PatternBlit fast mode.
; Terrace cell: diamond top, checkerboard-dithered body/side, solid
; bottom edge.  Two dither parities for the screen checkerboard.
TerracePat0:
        DB $18,$00,$55,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$AA,$80,$FF,$80,$01,$80,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$0F,$F8,$00
TerracePat1:
        DB $18,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$FF,$80,$01,$80,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0F,$F8,$00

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

; Adapter state
HudForce:       DB 1
PrevScore:      DW $FFFF
PrevHi:         DW $FFFF
PrevLives:      DB 255
PrevTime:       DB 255
PrevDead:       DB 255
PrevEnergyKnown: DB 0
PrevEnergyCol:  DB 0
PrevEnergyRow:  DB 0
TmpCol:         DB 0
TmpRow:         DB 0
TmpSX:          DB 0
TmpSY:          DB 0
BlitMode:       DB 0

IntroText:
        DB 1,13,"UFO 3D",0
        DB 3,1,"A 3D isometric concept of the",0
        DB 4,10,"original UFO",0
        DB 6,2,"Original game by Julian Wood",0
        DB 7,6,"(c) 1984 Julian Wood",0
        DB 8,3,"Published by Your Computer",0
        DB 9,2,"December 1984, pages 135-137",0
        DB 11,0,"ZX Spectrum Isometric 3D Engine",0
        DB 12,6,"developed by Muse AI",0
        DB 13,4,"(c) 2026 SANYALnet Labs",0
        DB 15,1,"6 LEFT  7 RIGHT  8 UP  9 DOWN",0
        DB 16,13,"0 HALT",0
        DB 18,6,"PRESS SPACE TO PLAY",0
        DB $FF

        INCLUDE "../../engine/vga_font.asm"
IsoRendererEnd:
        END
