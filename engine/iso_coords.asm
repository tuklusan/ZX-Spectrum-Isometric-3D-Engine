TileIndex:                      ; B=x C=y -> HL=TILE_STATE+y*32+x
        LD H,0
        LD L,C
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD E,B
        LD D,0
        ADD HL,DE
        LD DE,TILE_STATE
        ADD HL,DE
        RET

PosToChar:                      ; HL=pos -> B=char x, C=char y
        LD A,L
        AND 31
        LD B,A
        LD A,H
        ADD A,$40
        SRA A
        SRA A
        SRA A
        AND 3
        SLA A
        SLA A
        SLA A                   ; ((H+$40)>>3 & 3) * 8
        LD C,A
        LD A,L
        SRA A
        SRA A
        SRA A
        SRA A
        SRA A
        AND 7
        ADD A,C
        LD C,A
        RET

