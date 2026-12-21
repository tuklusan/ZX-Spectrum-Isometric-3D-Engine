; ----------------------------------------------------------------------------
; Patterns: 9-bit masks, two bytes per row, left = centre-4.
FloorFill:
        DB $08,$00, $3E,$00, $FF,$80, $3E,$00, $08,$00
        DB $00,$80,$00,$03,$E0,$00,$0F,$F8,$00,$03,$E0,$00,$00,$80,$00
FloorOutline:
        DB $00,$00, $22,$00, $80,$80, $22,$00, $08,$00
        DB $00,$00,$00,$02,$20,$00,$08,$08,$00,$02,$20,$00,$00,$80,$00
FlowerPattern:
        DB $00,$00, $08,$00, $1C,$00, $08,$00, $00,$00
        DB $00,$00,$00,$00,$80,$00,$01,$C0,$00,$00,$80,$00,$00,$00,$00
; Entry/exit arrow pointing east in isometric space:
; direction of travel is screen down-right (+4,+2.5 per cell)
ExitPattern:
        DB $C0,$00,$60,$00,$31,$00,$19,$80,$0F,$80,$07,$80,$03,$80
        DB $0C,$00,$00,$06,$00,$00,$03,$10,$00,$01,$98,$00,$00,$F8,$00,$00,$78,$00,$00,$38,$00
; Hedge patterns: isometric segment masks, mostly 8 px vertical
; thickness per occupied column (2-12 px at ends/corners),
; checkerboard dithered, top edge solid.
; 13-row bounding box is the isometric slope. E/O = top-row parity.
WallPatternPtrsE:
        DW 0,WallPat1E,0,0,WallPat4E,WallPat5E,WallPat6E,WallPat7E,WallPat8E
WallPatternPtrsO:
        DW 0,WallPat1O,0,0,WallPat4O,WallPat5O,WallPat6O,WallPat7O,WallPat8O
WallPat1E:
        DB $C0,$00,$70,$00,$A8,$00,$56,$00,$AB,$00,$55,$80,$AA,$80,$55,$00,$2A,$80,$05,$00,$02,$80,$01,$00,$00,$80
        DB $0C,$00,$00,$07,$00,$00,$0A,$80,$00,$05,$60,$00,$0A,$B0,$00,$05,$58,$00,$0A,$A8,$00,$05,$50,$00,$02,$A8,$00,$00,$50,$00,$00,$28,$00,$00,$10,$00,$00,$08,$00
WallPat1O:
        DB $C0,$00,$B0,$00,$58,$00,$AE,$00,$55,$00,$AA,$80,$55,$00,$AA,$80,$15,$00,$0A,$80,$05,$00,$00,$80,$00,$00
        DB $0C,$00,$00,$0B,$00,$00,$05,$80,$00,$0A,$E0,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$01,$50,$00,$00,$A8,$00,$00,$50,$00,$00,$08,$00,$00,$00,$00
WallPat4E:
        DB $03,$80,$05,$00,$1A,$80,$35,$00,$EA,$80,$55,$00,$AA,$80,$55,$00,$A8,$00,$50,$00,$A0,$00,$40,$00,$00,$00
        DB $00,$38,$00,$00,$50,$00,$01,$A8,$00,$03,$50,$00,$0E,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$80,$00,$05,$00,$00,$0A,$00,$00,$04,$00,$00,$00,$00,$00
WallPat4O:
        DB $03,$80,$06,$80,$1D,$00,$2A,$80,$D5,$00,$AA,$80,$55,$00,$AA,$80,$54,$00,$A8,$00,$40,$00,$80,$00,$00,$00
        DB $00,$38,$00,$00,$68,$00,$01,$D0,$00,$02,$A8,$00,$0D,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$40,$00,$0A,$80,$00,$04,$00,$00,$08,$00,$00,$00,$00,$00
WallPat5E:
        DB $00,$00,$00,$00,$08,$00,$30,$00,$EE,$00,$55,$80,$AA,$80,$55,$00,$AA,$80,$55,$00,$A2,$80,$41,$00,$00,$80
        DB $00,$00,$00,$00,$00,$00,$00,$80,$00,$03,$00,$00,$0E,$E0,$00,$05,$58,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$28,$00,$04,$10,$00,$00,$08,$00
WallPat5O:
        DB $00,$00,$00,$00,$08,$00,$38,$00,$D6,$00,$AB,$80,$55,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$82,$80,$00,$00
        DB $00,$00,$00,$00,$00,$00,$00,$80,$00,$03,$80,$00,$0D,$60,$00,$0A,$B8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$08,$28,$00,$00,$00,$00
WallPat6E:
        DB $C0,$00,$70,$00,$A8,$00,$50,$00,$A8,$00,$50,$00,$A8,$00,$50,$00,$A8,$00,$50,$00,$A0,$00,$00,$00,$00,$00
        DB $0C,$00,$00,$07,$00,$00,$0A,$80,$00,$05,$00,$00,$0A,$80,$00,$05,$00,$00,$0A,$80,$00,$05,$00,$00,$0A,$80,$00,$05,$00,$00,$0A,$00,$00,$00,$00,$00,$00,$00,$00
WallPat6O:
        DB $C0,$00,$B0,$00,$58,$00,$A8,$00,$50,$00,$A8,$00,$50,$00,$A8,$00,$50,$00,$A8,$00,$40,$00,$80,$00,$00,$00
        DB $0C,$00,$00,$0B,$00,$00,$05,$80,$00,$0A,$80,$00,$05,$00,$00,$0A,$80,$00,$05,$00,$00,$0A,$80,$00,$05,$00,$00,$0A,$80,$00,$04,$00,$00,$08,$00,$00,$00,$00,$00
WallPat7E:
        DB $01,$80,$03,$00,$0E,$80,$15,$00,$0A,$80,$05,$00,$0A,$80,$05,$00,$0A,$80,$05,$00,$02,$80,$00,$00,$00,$00
        DB $00,$18,$00,$00,$30,$00,$00,$E8,$00,$01,$50,$00,$00,$A8,$00,$00,$50,$00,$00,$A8,$00,$00,$50,$00,$00,$A8,$00,$00,$50,$00,$00,$28,$00,$00,$00,$00,$00,$00,$00
WallPat7O:
        DB $01,$80,$02,$80,$0D,$00,$1A,$80,$15,$00,$0A,$80,$05,$00,$0A,$80,$05,$00,$0A,$80,$01,$00,$00,$80,$00,$00
        DB $00,$18,$00,$00,$28,$00,$00,$D0,$00,$01,$A8,$00,$01,$50,$00,$00,$A8,$00,$00,$50,$00,$00,$A8,$00,$00,$50,$00,$00,$A8,$00,$00,$10,$00,$00,$08,$00,$00,$00,$00
WallPat8E:
        DB $C1,$80,$73,$00,$AE,$80,$55,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$2A,$00,$04,$00,$00,$00,$00,$00,$00,$00
        DB $0C,$18,$00,$07,$30,$00,$0A,$E8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$02,$A0,$00,$00,$40,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
WallPat8O:
        DB $C1,$80,$B2,$80,$5D,$00,$AA,$80,$55,$00,$AA,$80,$55,$00,$AA,$80,$14,$00,$08,$00,$00,$00,$00,$00,$00,$00
        DB $0C,$18,$00,$0B,$28,$00,$05,$D0,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$05,$50,$00,$0A,$A8,$00,$01,$40,$00,$00,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
MaskTable:
        DB $00,$01,$02,$03,$04,$07,$06,$07,$08,$0F,$0E,$0F,$0C,$0F,$0E,$0F
        DB $10,$1F,$1E,$1F,$1C,$1F,$1E,$1F,$18,$1F,$1E,$1F,$1C,$1F,$1E,$1F
        DB $20,$3F,$3E,$3F,$3C,$3F,$3E,$3F,$38,$3F,$3E,$3F,$3C,$3F,$3E,$3F
        DB $30,$3F,$3E,$3F,$3C,$3F,$3E,$3F,$38,$3F,$3E,$3F,$3C,$3F,$3E,$3F
        DB $40,$7F,$7E,$7F,$7C,$7F,$7E,$7F,$78,$7F,$7E,$7F,$7C,$7F,$7E,$7F
        DB $70,$7F,$7E,$7F,$7C,$7F,$7E,$7F,$78,$7F,$7E,$7F,$7C,$7F,$7E,$7F
        DB $60,$7F,$7E,$7F,$7C,$7F,$7E,$7F,$78,$7F,$7E,$7F,$7C,$7F,$7E,$7F
        DB $70,$7F,$7E,$7F,$7C,$7F,$7E,$7F,$78,$7F,$7E,$7F,$7C,$7F,$7E,$7F
        DB $80,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
        DB $F0,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
        DB $E0,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
        DB $F0,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
        DB $C0,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
        DB $F0,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
        DB $E0,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
        DB $F0,$FF,$FE,$FF,$FC,$FF,$FE,$FF,$F8,$FF,$FE,$FF,$FC,$FF,$FE,$FF
IsoParkPtr:     DW 0
DestBase:       DW $4000
DestAttr:       DW $5800
IsoSum:         DB 0
IsoX:           DB 0
IsoY:           DB 0
IsoSX:          DB 0
IsoSY:          DB 0
CellTile:       DB 0
PatPtr:         DW 0
PatLeft:        DB 0
PatTop:         DB 0
PatRows:        DB 0
PatMode:        DB 0
PatRow:         DB 0
PatDest:        DW 0
SprDest:        DW 0
SprByte0:       DB 0
SprByte1:       DB 0
SprMask0:       DB 0
SprMask1:       DB 0
SprBytes:       DS 3
SprMasks:       DS 3
SprSrcPtr:      DW 0
SprMaskPtr:     DW 0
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
GuardIdx:       DB 0
GuardRec:       DW 0
GuardAnim:      DB 0
GuardDir:       DB 0
SortPasses:     DB 0
TmpX:           DB 0
NeighX:         DB 0
NeighY:         DB 0
TmpY:           DB 0
LunchX:         DB 0
LunchY:         DB 0
IsoLunchPos:    DW 0
IsoLunchSprite: DW LUNCH_SPR0
IsoCostUnits:   DW 0
HudForce:       DB 1
ForceDynamic:   DB 0
StateSum:       DW 0
PrevStateSum:   DW $FFFF
IsoEraseBlank:  DB 0
HudRow:         DB 0
HudSrc:         DW 0
HudFull:        DB 0
HudScoreDirty:  DB 0
HudLivesDirty:  DB 0
SpriteCacheBuilt: DB 0
CacheSrc:       DW 0
CacheDst:       DW 0
HudDst:         DW 0
PrevScore:      DW 0
PrevHi:         DW 0
PrevLives:      DB 0
PrevPlay:       DB 0

IsoRendererEnd:
        DS $D800-$
BackgroundData:
        INCBIN "src/backgrounds.bin"
; Intro credit text lives after the compressed backgrounds in
; otherwise-free top memory, keeping renderer code below BG_BMP.
TitleText:
        DB 2,8,"HUNGRY HORACE 3D",0
        DB 4,1,"A 3D isometric concept of the",0
        DB 5,5,"original Hungry Horace",0
        DB 7,1,"Original game by William Tang",0
        DB 8,5,"(c) 1982 Beam Software",0
        DB 9,7,"Published by Psion",0
        DB 11,0,"ZX Spectrum Isometric 3D Engine",0
        DB 12,6,"developed by Muse AI",0
        DB 13,4,"(c) 2026 SANYALnet Labs",0
        DB 16,5,"PRESS ANY KEY TO START",0
        DB $FF
        INCLUDE "adapter/hungry_horace_font.asm"
IsoTitleEnd:
        END
