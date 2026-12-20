; ----------------------------------------------------------------------------
DrawStaticCell:                 ; IsoX/IsoY set, DestBase/DestAttr set
        LD A,(IsoX)
        LD B,A
        LD A,(IsoY)
        LD C,A
        CALL TileIndex
        LD A,(HL)
        LD (CellTile),A
        OR A
        JR NZ,DSCentre
        LD A,(IsoEraseBlank)
        OR A
        RET Z
DSCentre:
        ; centre sx = 124+(x-y)*4, sy = 26+(x+y)*2+(x+y)/2
        LD A,(IsoX)
        LD B,A
        LD A,(IsoY)
        LD C,A
        LD A,B
        SUB C
        SLA A
        SLA A
        ADD A,124
        LD (IsoSX),A
        LD A,B
        ADD A,C
        LD B,A
        SLA A
        ADD A,26
        LD C,A
        LD A,B
        SRL A
        ADD A,C
        LD (IsoSY),A
        LD A,(CellTile)
        OR A
        JP Z,DSCFloor
        CP 2
        JP Z,DSCFlower
        CP 3
        JP Z,DSCExit
        CP 9
        JP Z,DSCGate
        ; wall segment, pattern selected by original tile type
        LD A,(IsoSX)
        SUB 4
        LD (PatLeft),A
        LD A,(IsoSY)
        SUB 9
        LD (PatTop),A
        LD A,(CellTile)
        SLA A
        LD E,A
        LD D,0
        LD HL,WallPatternPtrsE
        LD A,(PatTop)
        AND 1
        JR Z,DSCWallPtr
        LD HL,WallPatternPtrsO
DSCWallPtr:
        ADD HL,DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        EX DE,HL
        LD (PatPtr),HL
        LD A,13
        LD (PatRows),A
        XOR A
        LD (PatMode),A
        CALL PatternBlit
        LD A,(IsoSX)
        LD B,A
        LD A,(IsoSY)
        SUB 6
        LD C,A
        LD A,$38
        CALL SetAttrPix
        RET
DSCFlower:
        LD HL,FlowerPattern
        CALL DSCOverlay
        LD A,(IsoSX)
        LD B,A
        LD A,(IsoSY)
        LD C,A
        LD A,$38
        CALL SetAttrPix
        RET
DSCExit:
        LD A,(IsoY)
        OR A
        JR Z,DSCExitDraw
        DEC A
        LD C,A
        LD A,(IsoX)
        LD B,A
        CALL TileIndex
        LD A,(HL)
        CP 3
        RET Z                   ; one arrow per exit pair
DSCExitDraw:
        LD HL,ExitPattern
        LD (PatPtr),HL
        LD A,(IsoSX)
        SUB 4
        LD (PatLeft),A
        LD A,(IsoSY)
        SUB 3
        LD (PatTop),A
        LD A,7
        LD (PatRows),A
        XOR A
        LD (PatMode),A
        JP PatternBlit
DSCGate:
        RET                     ; blank opening, as original
DSCFloor:
        LD A,(IsoEraseBlank)
        OR A
        RET Z
        XOR A
        LD (IsoEraseBlank),A
        JP DSCDrawFloor
DSCDrawFloor:
        ; Eaten flower: clear only the flower cross pixels.
        ; Clearing a floor diamond here erased adjacent hedge
        ; segments in the static background (park 2 bell path),
        ; corrupting every later rectangle restore from it.
        LD A,(IsoSX)
        SUB 4
        LD (PatLeft),A
        LD A,(IsoSY)
        SUB 2
        LD (PatTop),A
        LD HL,FlowerPattern
        LD (PatPtr),HL
        LD A,5
        LD (PatRows),A
        LD A,1
        LD (PatMode),A
        JP PatternBlit
DSCOverlay:                     ; HL = pattern
        LD (PatPtr),HL
        LD A,(IsoSX)
        SUB 4
        LD (PatLeft),A
        LD A,(IsoSY)
        SUB 2
        LD (PatTop),A
        LD A,5
        LD (PatRows),A
        XOR A
        LD (PatMode),A
        JP PatternBlit

