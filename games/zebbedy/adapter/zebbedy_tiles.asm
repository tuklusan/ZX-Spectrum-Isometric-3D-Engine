; ----------------------------------------------------------------------------
; Background terraces, hole updates (UpdateTiles), alien beams.
; Platform rows in the shadow screen become raised dithered isometric
; terraces; the two-cell holes scroll with the original machine code.

ComputeHoles:
        ; Platform cells are $EE, holes $00 in shadow pixel row 1 of each
        ; platform row.  Start from all-present and clear hole bits,
        ; finding zero bytes with CPIR (exactly two per scrolled row).
        XOR A
        LD (HoleIdx),A
CHRow:
        LD A,(HoleIdx)
        LD E,A
        LD D,0
        LD HL,PlatformRows
        ADD HL,DE
        LD C,(HL)               ; ShadowBmpAddr: B=col, C=row
        LD B,0
        CALL ShadowBmpAddr
        INC H                   ; pixel row 1
        PUSH HL
        LD A,(HoleIdx)
        SLA A
        SLA A
        LD E,A
        LD D,0
        LD HL,CurHoles
        ADD HL,DE
        LD (HL),$FF
        INC HL
        LD (HL),$FF
        INC HL
        LD (HL),$FF
        INC HL
        LD (HL),$FF
        POP HL
        LD BC,32
CHFind:
        XOR A
        CPIR
        JR NZ,CHRowDone
        ; match at col = 31-C (BC decremented past match)
        LD A,31
        SUB C
        PUSH HL
        PUSH BC
        LD B,A
        SRL A
        SRL A
        SRL A
        LD E,A
        LD D,0
        PUSH DE
        LD A,(HoleIdx)
        SLA A
        SLA A
        LD E,A
        LD D,0
        LD HL,CurHoles
        ADD HL,DE
        POP DE
        ADD HL,DE
        LD A,B
        AND 7
        LD E,A
        LD D,0
        PUSH HL
        LD HL,BitMaskTable
        ADD HL,DE
        LD A,(HL)
        CPL
        POP HL
        AND (HL)
        LD (HL),A
        POP BC
        POP HL
        LD A,B
        OR C
        JR NZ,CHFind
CHRowDone:
        LD A,(HoleIdx)
        INC A
        LD (HoleIdx),A
        CP 7
        JR C,CHRow
        RET
BitMaskTable:   DB 1,2,4,8,16,32,64,128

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
        CALL ComputeHoles
        LD HL,CurHoles
        LD DE,PrevHoles
        LD BC,28
        LDIR
        LD HL,BG_BMP
        LD (DestBase),HL
        XOR A
        LD (HoleIdx),A
BBRow:
        LD A,(HoleIdx)
        LD E,A
        LD D,0
        LD HL,PlatformRows
        ADD HL,DE
        LD A,(HL)
        LD (TmpRow),A
        XOR A
        LD (NeighCol),A
BBCol:
        LD A,(HoleIdx)
        LD B,A
        LD A,(NeighCol)
        LD C,A
        LD A,B
        LD B,C
        CALL PlatformBit
        JR Z,BBNext
        LD A,(NeighCol)
        LD (TmpCol),A
        CALL DrawTerraceCell
BBNext:
        LD A,(NeighCol)
        INC A
        LD (NeighCol),A
        CP 32
        JR C,BBCol
        LD A,(HoleIdx)
        INC A
        LD (HoleIdx),A
        CP 7
        JR C,BBRow
        RET

; ----------------------------------------------------------------------------
UpdateTiles:
        ; Exact changed-cell update: holes move one cell per frame, so
        ; per platform row one cell fills and one empties.  Update BG
        ; for those cells only (plus same-row neighbours whose pattern
        ; overlaps the erased cell), then copy each cell rect to screen.
        ; RenderDynamic then restores/redraws objects over the result.
        CALL ComputeHoles
        XOR A
        LD (HoleIdx),A
UTRow:
        LD A,(HoleIdx)
        SLA A
        SLA A
        LD E,A
        LD D,0
        LD HL,CurHoles
        ADD HL,DE
        PUSH HL
        POP IX
        LD HL,PrevHoles
        ADD HL,DE
        PUSH HL
        POP IY
        LD B,4
        PUSH IX
        PUSH IY
UTCompare:
        LD A,(IX+0)
        CP (IY+0)
        JR NZ,UTChanged
        INC IX
        INC IY
        DJNZ UTCompare
        POP IY
        POP IX
        JP UTNext
UTChanged:
        POP IY
        POP IX
        LD A,(HoleIdx)
        LD E,A
        LD D,0
        LD HL,PlatformRows
        ADD HL,DE
        LD A,(HL)
        LD (TmpRow),A
        XOR A
        LD (NeighCol),A         ; byte base column 0,8,16,24
UTByte:
        LD A,(IX+0)
        XOR (IY+0)
        JP Z,UTByteNext
        LD (UTXor),A
        LD A,(NeighCol)
        LD (UTBitCol),A
        LD A,1
        LD (TmpMask),A
UTBit:
        LD A,(UTXor)
        LD C,A
        LD A,(TmpMask)
        AND C
        JR Z,UTBitNext
        LD A,(UTBitCol)
        LD (NeighCol),A
        ; changed cell at NeighCol; present now?
        LD A,(IX+0)
        LD C,A
        LD A,(TmpMask)
        AND C
        JR NZ,UTFill
        ; cell became a hole: erase pattern in BG, redraw neighbours
        LD A,(NeighCol)
        LD (TmpCol),A
        LD HL,BG_BMP
        LD (DestBase),HL
        LD A,1
        LD (BlitMode),A
        CALL TerraceBlit
        LD A,(NeighCol)
        OR A
        JR Z,UTHoleRight
        DEC A
        LD B,A
        LD A,(HoleIdx)
        CALL PlatformBit
        JR Z,UTHoleRight
        LD A,(NeighCol)
        DEC A
        LD (TmpCol),A
        XOR A
        LD (BlitMode),A
        CALL TerraceBlit
UTHoleRight:
        LD A,(NeighCol)
        CP 31
        JR Z,UTCopyCell
        INC A
        LD B,A
        LD A,(HoleIdx)
        CALL PlatformBit
        JR Z,UTCopyCell
        LD A,(NeighCol)
        INC A
        LD (TmpCol),A
        XOR A
        LD (BlitMode),A
        CALL TerraceBlit
        JR UTCopyCell
UTFill:
        LD A,(NeighCol)
        LD (TmpCol),A
        LD HL,BG_BMP
        LD (DestBase),HL
        XOR A
        LD (BlitMode),A
        CALL TerraceBlit
UTCopyCell:
        LD A,(NeighCol)
        LD (TmpCol),A
        CALL FastCellCopy
UTBitNext:
        LD A,(UTBitCol)
        INC A
        LD (UTBitCol),A
        LD A,(TmpMask)
        SLA A
        LD (TmpMask),A
        JP NC,UTBit
        ; fall through to next byte; NeighCol = byte base
        LD A,(UTBitCol)
        SUB 8
        LD (NeighCol),A
UTByteNext:
        INC IX
        INC IY
        LD A,(NeighCol)
        ADD A,8
        LD (NeighCol),A
        CP 32
        JP C,UTByte
        ; Prev = Cur for this row
        LD A,(HoleIdx)
        SLA A
        SLA A
        LD E,A
        LD D,0
        LD HL,CurHoles
        ADD HL,DE
        PUSH HL
        LD HL,PrevHoles
        ADD HL,DE
        EX DE,HL
        POP HL
        LD BC,4
        LDIR
        LD A,1
        LD (ForceDynamic),A
UTNext:
        LD A,(HoleIdx)
        INC A
        LD (HoleIdx),A
        CP 7
        JP C,UTRow
        RET

RedrawNeighbours:
        LD HL,BG_BMP
        LD (DestBase),HL
        LD A,(HoleIdx)
        DEC A
        LD (NeighIdx),A
RNRow:
        LD A,(NeighIdx)
        CP 7
        JR NC,RNNextRow
        LD E,A
        LD D,0
        LD HL,PlatformRows
        ADD HL,DE
        LD A,(HL)
        LD (TmpRow),A
        ; column range depends on row offset (pattern overlap only)
        LD A,(NeighIdx)
        LD B,A
        LD A,(HoleIdx)
        CP B
        JR Z,RNSame
        JR C,RNFront            ; NeighIdx = HoleIdx+1
        LD A,(TmpMin)           ; back row: min-5 .. max-1
        SUB 5
        JR NC,RNStart1
        XOR A
RNStart1:
        LD (NeighCol),A
        LD A,(TmpMax)
        DEC A
        JR RNEndSet
RNSame:                         ; same row: min-2 .. max+2
        LD A,(TmpMin)
        SUB 2
        JR NC,RNStart2
        XOR A
RNStart2:
        LD (NeighCol),A
        LD A,(TmpMax)
        ADD A,2
        JR RNEndClamp
RNFront:                        ; front row: min+1 .. max+5
        LD A,(TmpMin)
        INC A
        LD (NeighCol),A
        LD A,(TmpMax)
        ADD A,5
RNEndClamp:
        CP 32
        JR C,RNEndSet
        LD A,31
RNEndSet:
        LD (NeighEnd),A
RNCol:
        LD A,(NeighIdx)
        LD B,A
        LD A,(NeighCol)
        LD C,A
        LD A,B
        LD B,C
        CALL PlatformBit
        JR Z,RNNextCol
        LD A,(NeighCol)
        LD (TmpCol),A
        CALL DrawTerraceCell
RNNextCol:
        LD A,(NeighCol)
        LD B,A
        LD A,(NeighEnd)
        CP B
        JR Z,RNNextRow
        LD A,B
        INC A
        LD (NeighCol),A
        JR RNCol
RNNextRow:
        LD A,(NeighIdx)
        INC A
        LD (NeighIdx),A
        LD B,A
        LD A,(HoleIdx)
        INC A
        CP B
        JP NC,RNRow
        RET

; ComputeRect: TmpMin/TmpMax cols, TmpRow -> RectL/T/W/H
ComputeRect:
        LD A,(TmpMin)
        LD B,A
        LD A,(TmpRow)
        LD C,A
        LD A,B
        SUB C
        SLA A
        SLA A
        ADD A,124
        SUB 7
        JR NC,CRLeft
        XOR A
CRLeft:
        LD (RectL),A
        LD A,(TmpMax)
        SUB C
        SLA A
        SLA A
        ADD A,124
        ADD A,7
        LD B,A
        LD A,(RectL)
        LD C,A
        LD A,B
        SUB C
        INC A
        LD (RectW),A
        LD A,(RectL)
        LD B,A
        LD A,(RectW)
        ADD A,B
        JR NC,CRWidthOk
        XOR A
        SUB B
        LD (RectW),A
CRWidthOk:
        LD A,(TmpMin)
        LD B,A
        LD A,(TmpRow)
        ADD A,B
        LD B,A
        SLA A
        ADD A,28
        LD C,A
        LD A,B
        SRL A
        ADD A,C
        SUB 4
        JR NC,CRTop
        XOR A
CRTop:
        LD (RectT),A
        LD A,(TmpMax)
        LD B,A
        LD A,(TmpRow)
        ADD A,B
        LD B,A
        SLA A
        ADD A,28
        LD C,A
        LD A,B
        SRL A
        ADD A,C
        ADD A,7
        LD B,A
        LD A,(RectT)
        LD C,A
        LD A,B
        SUB C
        INC A
        LD (RectH),A
        LD A,(RectT)
        LD B,A
        LD A,(RectH)
        ADD A,B
        CP 193
        JR C,CRDone
        LD A,192
        SUB B
        LD (RectH),A
CRDone:
        RET

; ----------------------------------------------------------------------------
RectSetup:
        LD A,(RectL)
        SRL A
        SRL A
        SRL A
        LD (RectByte0),A
        LD A,(RectL)
        LD B,A
        LD A,(RectW)
        ADD A,B
        DEC A
        LD (RectRight),A
        SRL A
        SRL A
        SRL A
        LD (RectByte1),A
        LD A,(RectL)
        AND 7
        LD B,A
        LD A,$FF
        JR Z,RSmask0
RSShift0:
        SRL A
        DJNZ RSShift0
RSmask0:
        LD (RectMask0),A
        LD A,(RectRight)
        AND 7
        LD B,A
        LD A,7
        SUB B
        LD B,A
        LD A,$FF
        JR Z,RSmask1
RSShift1:
        SLA A
        DJNZ RSShift1
RSmask1:
        LD (RectMask1),A
        LD A,(RectT)
        LD (RectY),A
        LD B,A
        LD A,(RectH)
        ADD A,B
        LD (RectYEnd),A
        RET

RectClearBG:
        CALL RectSetup
RCRow:
        LD A,(RectL)
        LD B,A
        LD A,(RectY)
        LD C,A
        LD HL,BG_BMP
        LD (DestBase),HL
        CALL ScreenAddr
        CALL RectRowClear
        LD A,(RectY)
        INC A
        LD (RectY),A
        LD B,A
        LD A,(RectYEnd)
        CP B
        JR NZ,RCRow
        RET
RectRowClear:
        LD A,(RectByte0)
        LD B,A
        LD A,(RectByte1)
        CP B
        JR Z,RRCSingle
        LD A,(RectMask0)
        CPL
        AND (HL)
        LD (HL),A
        INC HL
        INC B
RRCmid:
        LD A,(RectByte1)
        CP B
        JR Z,RRCLast
        LD (HL),0
        INC HL
        INC B
        JR RRCmid
RRCLast:
        LD A,(RectMask1)
        CPL
        AND (HL)
        LD (HL),A
        RET
RRCSingle:
        LD A,(RectMask0)
        LD B,A
        LD A,(RectMask1)
        AND B
        CPL
        AND (HL)
        LD (HL),A
        RET

RectCopyBG:
        CALL RectSetup
RCRRow:
        LD A,(RectL)
        LD B,A
        LD A,(RectY)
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
        CALL RectRowCopy
        LD A,(RectY)
        INC A
        LD (RectY),A
        LD B,A
        LD A,(RectYEnd)
        CP B
        JR NZ,RCRRow
        RET
RectRowCopy:
        LD A,(RectByte0)
        LD B,A
        LD A,(RectByte1)
        CP B
        JR Z,RRPSingle
        LD A,(RectMask0)
        CALL RectCopyByte
        INC HL
        INC DE
        INC B
RRPmid:
        LD A,(RectByte1)
        CP B
        JR Z,RRPLast
        LD A,(HL)
        LD (DE),A
        INC HL
        INC DE
        INC B
        JR RRPmid
RRPLast:
        LD A,(RectMask1)
        JP RectCopyByte
RRPSingle:
        LD A,(RectMask0)
        LD B,A
        LD A,(RectMask1)
        AND B
RectCopyByte:                   ; preserves BC (row byte counter)
        PUSH BC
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
        POP BC
        RET

; ----------------------------------------------------------------------------
BeamErase:
        LD A,(BeamPrevRow)
        CP 255
        RET Z
        LD (TmpRow),A
        LD A,(BeamPrevL)
        OR A
        JR Z,BEright
        LD A,3
        LD (TmpMin),A
        LD A,14
        LD (TmpMax),A
        CALL ComputeRect
        CALL RectCopyBG
BEright:
        LD A,(BeamPrevR)
        OR A
        JR Z,BEdone
        LD A,(BeamPrevRow)
        LD (TmpRow),A
        LD A,17
        LD (TmpMin),A
        LD A,28
        LD (TmpMax),A
        CALL ComputeRect
        CALL RectCopyBG
BEdone:
        XOR A
        LD (BeamPrevL),A
        LD (BeamPrevR),A
        LD A,255
        LD (BeamPrevRow),A
        RET

BeamDraw:
        LD A,(V_ST)
        CP 4
        RET NZ
        LD A,(V_J)
        INC A
        LD (BeamPrevRow),A
        LD (TmpRow),A
        XOR A
        LD (BeamPrevL),A
        LD (BeamPrevR),A
        LD A,(V_T)
        CP 1
        JR Z,BDleft
        CP 2
        JR NZ,BDrightCheck
BDleft:
        LD A,1
        LD (BeamPrevL),A
        LD B,3
        LD A,14
        CALL BeamSegment
BDrightCheck:
        LD A,(V_T)
        CP 0
        JR Z,BDright
        CP 2
        RET NZ
BDright:
        LD A,1
        LD (BeamPrevR),A
        LD B,17
        LD A,28
        JP BeamSegment
BeamSegment:
        LD (NeighEnd),A
        LD A,B
        LD (NeighCol),A
        LD HL,$4000
        LD (DestBase),HL
BDSegCol:
        LD A,(NeighCol)
        LD (TmpCol),A
        CALL CentreCalc
        LD A,(TmpSX)
        SUB 4
        LD (PatLeft),A
        LD A,(TmpSY)
        DEC A
        LD (PatTop),A
        LD HL,BeamPat
        LD (PatPtr),HL
        LD A,3
        LD (PatRows),A
        XOR A
        LD (PatMode),A
        CALL PatternBlit
        LD A,(NeighCol)
        LD B,A
        LD A,(NeighEnd)
        CP B
        RET Z
        LD A,B
        INC A
        LD (NeighCol),A
        JR BDSegCol

HoleIdx:        DB 0
NeighIdx:       DB 0
NeighCol:       DB 0
NeighEnd:       DB 0
TmpMask:        DB 0
UTXor:          DB 0
UTBitCol:       DB 0
CellMask0:      DB 0
CellMask1:      DB 0
TmpSX:          DB 0
TmpSY:          DB 0
RectByte0:      DB 0
RectByte1:      DB 0
RectRight:      DB 0
RectMask0:      DB 0
RectMask1:      DB 0
RectY:          DB 0
RectYEnd:       DB 0

; ----------------------------------------------------------------------------
; TerraceBlit: fast custom blit of one terrace cell pattern.
; TmpCol/TmpRow set, DestBase preset, BlitMode 0=OR 1=AND-NOT.
; (Engine PatternBlit is general; this is the hot path, 90+ blits/frame
; before optimisation, so it is adapter-local and unrolled by phase.)
BlitMode:       DB 0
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

; PlatformBit: A=row index 0..6, B=col 0..31 -> Z if hole, NZ if platform.
; Preserves BC, HL, IX, IY (callers keep hole-mask pointers in IX/IY).
PlatformBit:
        PUSH HL
        PUSH BC
        SLA A
        SLA A
        LD E,A
        LD D,0
        LD HL,CurHoles
        ADD HL,DE
        LD A,B
        SRL A
        SRL A
        SRL A
        LD E,A
        LD D,0
        ADD HL,DE
        LD A,B
        AND 7
        LD E,A
        LD D,0
        PUSH HL
        LD HL,BitMaskTable
        ADD HL,DE
        LD A,(HL)
        POP HL
        AND (HL)
        POP BC
        POP HL
        RET

DrawTerraceCell:                ; TmpCol/TmpRow, DestBase preset
        XOR A
        LD (BlitMode),A
        JP TerraceBlit

; CentreCalc: TmpCol/TmpRow -> TmpSX/TmpSY
;   sx = 124 + (col-row)*4 ; sy = 28 + (col+row)*2 + (col+row)/2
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
        LD B,A
        SLA A
        ADD A,28
        LD C,A
        LD A,B
        SRL A
        ADD A,C
        LD (TmpSY),A
        RET

; FastCellCopy: copy terrace cell rect (9x8) BG -> screen, masked merge.
; TmpCol/TmpRow set. Preserves IX/IY.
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
FCCByte:                        ; A=mask, HL=src, DE=dst; clobbers AF,BC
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
