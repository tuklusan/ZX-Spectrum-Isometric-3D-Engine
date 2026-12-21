; ----------------------------------------------------------------------------
; Background terraces and tile updates (UpdateTiles).
; Every shadow wall cell (attribute $20) becomes a raised
; checkerboard-dithered isometric terrace.  The only wall change in
; play is the energy block being eaten: its cell was a wall, becomes
; a passable hole, and a new energy block appears in another wall.
; That is detected by the energy position changing; the old cell's
; terrace is erased from the background, neighbouring wall cells
; whose patterns overlap it are redrawn, and the cell rectangle is
; copied to the screen.

BuildBackground:
        LD HL,BG_BMP
        LD DE,BG_BMP+1
        LD BC,6143
        LD (HL),0
        LDIR
        LD HL,BG_ATTR
        LD DE,BG_ATTR+1
        LD BC,767
        LD (HL),$38
        LDIR
        LD HL,BG_BMP
        LD (DestBase),HL
        XOR A
        LD (TmpRow),A
BBRow:
        XOR A
        LD (TmpCol),A
BBCol:
        LD A,(TmpCol)
        LD B,A
        LD A,(TmpRow)
        LD C,A
        CALL ShadowAttr
        LD A,(HL)
        CP $20
        JR NZ,BBNext
        CALL DrawTerraceCell
BBNext:
        LD A,(TmpCol)
        INC A
        LD (TmpCol),A
        CP 32
        JR C,BBCol
        LD A,(TmpRow)
        INC A
        LD (TmpRow),A
        CP 24
        JR C,BBRow
        RET

CopyBackground:
        LD HL,BG_BMP
        LD DE,$4000
        LD BC,6144
        LDIR
        LD HL,BG_ATTR
        LD DE,$5800
        LD BC,768
        LDIR
        RET

UpdateTiles:
        LD A,(PrevEnergyKnown)
        OR A
        JP Z,UTStore
        LD A,($5B08)
        LD B,A
        LD A,(PrevEnergyCol)
        CP B
        JR NZ,UTChanged
        LD A,($5B09)
        LD B,A
        LD A,(PrevEnergyRow)
        CP B
        JP Z,UTStore
UTChanged:
        ; energy eaten: old wall cell is now a passable hole
        LD A,(PrevEnergyCol)
        LD (HoleCol),A
        LD (TmpCol),A
        LD A,(PrevEnergyRow)
        LD (HoleRow),A
        LD (TmpRow),A
        LD HL,BG_BMP
        LD (DestBase),HL
        LD A,1
        LD (BlitMode),A
        CALL TerraceBlit        ; erase terrace pattern in BG
        ; redraw neighbouring wall cells overlapping the hole
        LD A,$FF
        LD (NeighDY),A
UTNeighRow:
        LD A,$FF
        LD (NeighDX),A
UTNeighCol:
        LD A,(NeighDX)
        LD B,A
        LD A,(NeighDY)
        OR B
        JP Z,UTNeighNext        ; centre cell
        LD A,(HoleCol)
        LD B,A
        LD A,(NeighDX)
        ADD A,B
        CP 32
        JP NC,UTNeighNext
        LD (TmpCol),A
        LD A,(HoleRow)
        LD B,A
        LD A,(NeighDY)
        ADD A,B
        CP 24
        JP NC,UTNeighNext
        LD (TmpRow),A
        LD A,(TmpCol)
        LD B,A
        LD A,(TmpRow)
        LD C,A
        CALL ShadowAttr
        LD A,(HL)
        CP $20
        JR Z,UTNeighDraw
        ; new energy cell is a wall under the energy sprite
        LD A,(TmpCol)
        LD B,A
        LD A,($5B08)
        CP B
        JP NZ,UTNeighNext
        LD A,(TmpRow)
        LD B,A
        LD A,($5B09)
        CP B
        JP NZ,UTNeighNext
UTNeighDraw:
        LD HL,BG_BMP
        LD (DestBase),HL
        CALL DrawTerraceCell
UTNeighNext:
        LD A,(NeighDX)
        INC A
        LD (NeighDX),A
        CP 2
        JR C,UTNeighCol
        LD A,(NeighDY)
        INC A
        LD (NeighDY),A
        CP 2
        JR C,UTNeighRow
        LD A,(HoleCol)
        LD (TmpCol),A
        LD A,(HoleRow)
        LD (TmpRow),A
        CALL FastCellCopy
        LD A,1
        LD (ForceDynamic),A
UTStore:
        LD A,($5B08)
        LD (PrevEnergyCol),A
        LD A,($5B09)
        LD (PrevEnergyRow),A
        LD A,1
        LD (PrevEnergyKnown),A
        RET

; CentreCalc: TmpCol/TmpRow -> TmpSX/TmpSY, matching AddObject at
; (col+2,row+2): sx = 124 + (col-row)*4,
; sy = 28 + (col+row+4)*2 + (col+row+4)/2.
; Preserves IX/IY; clobbers AF,BC.
CentreCalc:
        LD A,(TmpCol)
        LD B,A
        LD A,(TmpRow)
        LD C,A
        LD A,B
        SUB C
        SLA A
        SLA A
        ADD A,124
        LD (TmpSX),A
        LD A,B
        ADD A,C
        ADD A,4
        LD B,A
        SLA A
        ADD A,28
        LD C,A
        LD A,B
        SRL A
        ADD A,C
        LD (TmpSY),A
        RET

DrawTerraceCell:                ; TmpCol/TmpRow, DestBase preset
        XOR A
        LD (BlitMode),A
        JP TerraceBlit

; TerraceBlit: one terrace cell pattern (9x8) into DestBase;
; BlitMode 0 = OR (draw), 1 = AND-NOT (erase, CPL pattern ANDed
; with destination).  Blit copied from the Zebbedy terraces, but
; the pattern here is corrected: TerracePat0 is the full 40 bytes
; (8 phase-0 rows x 2 + 8 phase-4 rows x 3), where Zebbedy's
; TerracePat0 is 37 bytes, missing one phase-4 row (see README).
TerraceBlit:
        CALL CentreCalc
        LD A,(TmpSX)
        SUB 4
        LD (PatLeft),A
        LD B,A
        LD A,(TmpSY)
        SUB 2
        LD C,A
        CALL ScreenAddr
        LD A,(TmpSY)
        AND 1
        LD DE,TerracePat0
        JR Z,TBPat
        LD DE,TerracePat1
TBPat:
        LD A,(PatLeft)
        AND 7
        JR NZ,TBPhase4
        LD A,(BlitMode)
        OR A
        JR NZ,TBAnd0
        LD B,8
TBOr0:
        LD A,(DE)
        OR (HL)
        LD (HL),A
        INC DE
        INC HL
        LD A,(DE)
        OR (HL)
        LD (HL),A
        INC DE
        DEC HL
        CALL TBDown
        DJNZ TBOr0
        RET
TBAnd0:
        LD B,8
TBAnd0Loop:
        LD A,(DE)
        CPL
        AND (HL)
        LD (HL),A
        INC DE
        INC HL
        LD A,(DE)
        CPL
        AND (HL)
        LD (HL),A
        INC DE
        DEC HL
        CALL TBDown
        DJNZ TBAnd0Loop
        RET
TBPhase4:
        PUSH HL
        LD HL,16
        ADD HL,DE
        EX DE,HL
        POP HL
        LD A,(BlitMode)
        OR A
        JR NZ,TBAnd4
        LD B,8
TBOr4:
        LD A,(DE)
        OR (HL)
        LD (HL),A
        INC DE
        INC HL
        LD A,(DE)
        OR (HL)
        LD (HL),A
        INC DE
        INC HL
        LD A,(DE)
        OR (HL)
        LD (HL),A
        INC DE
        DEC HL
        DEC HL
        CALL TBDown
        DJNZ TBOr4
        RET
TBAnd4:
        LD B,8
TBAnd4Loop:
        LD A,(DE)
        CPL
        AND (HL)
        LD (HL),A
        INC DE
        INC HL
        LD A,(DE)
        CPL
        AND (HL)
        LD (HL),A
        INC DE
        INC HL
        LD A,(DE)
        CPL
        AND (HL)
        LD (HL),A
        INC DE
        DEC HL
        DEC HL
        CALL TBDown
        DJNZ TBAnd4Loop
        RET
TBDown:                         ; HL = bitmap addr, next pixel row
        INC H
        LD A,H
        AND 7
        RET NZ
        LD A,L
        ADD A,32
        LD L,A
        RET C
        LD A,H
        SUB 8
        LD H,A
        RET

HoleCol:        DB 0
HoleRow:        DB 0
NeighDX:        DB 0
NeighDY:        DB 0
CellMask0:      DB 0
CellMask1:      DB 0

; FastCellCopy: copy terrace cell rect (9x8) BG -> screen, masked.
; TmpCol/TmpRow set.  Preserves IX/IY.
FastCellCopy:
        CALL CentreCalc
        LD A,(TmpSX)
        SUB 4
        LD B,A
        AND 7
        JR NZ,FCCPhase4
        LD A,$FF
        LD (CellMask0),A
        LD A,$80
        LD (CellMask1),A
        JR FCCAddr
FCCPhase4:
        LD A,$0F
        LD (CellMask0),A
        LD A,$F8
        LD (CellMask1),A
FCCAddr:
        LD A,(TmpSY)
        SUB 2
        LD C,A
        LD HL,BG_BMP
        LD (DestBase),HL
        PUSH BC
        CALL ScreenAddr
        POP BC
        PUSH HL
        LD HL,$4000
        LD (DestBase),HL
        CALL ScreenAddr
        EX DE,HL
        POP HL
        LD B,8
FCCRow:
        PUSH BC
        LD A,(CellMask0)
        CALL FCCByte
        INC HL
        INC DE
        LD A,(CellMask1)
        CALL FCCByte
        DEC HL
        DEC DE
        CALL TBDown
        EX DE,HL
        CALL TBDown
        EX DE,HL
        POP BC
        DJNZ FCCRow
        RET
FCCByte:                        ; A=mask, HL=src, DE=dst
        LD C,A
        LD A,(HL)
        AND C
        LD B,A
        LD A,C
        CPL
        LD C,A
        LD A,(DE)
        AND C
        OR B
        LD (DE),A
        RET
