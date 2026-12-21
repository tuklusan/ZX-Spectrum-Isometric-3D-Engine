AddObject:
        LD A,(AddSlot)
        SLA A
        SLA A
        SLA A
        SLA A
        LD E,A
        LD D,0
        LD IX,OBJ_CUR
        ADD IX,DE
        LD (IX+0),1
        LD A,(AddType)
        LD (IX+1),A
        LD A,(AddX)
        LD (IX+2),A
        LD A,(AddY)
        LD (IX+3),A
        ADD A,(IX+2)
        LD (IX+4),A             ; depth = x+y
        LD HL,(AddSprite)
        LD (IX+5),L
        LD (IX+6),H
        LD A,(AddAttr)
        LD (IX+7),A
        ; anchor sx = 124 + (x-y)*4, left = sx-8
        LD A,(AddX)
        LD B,A
        LD A,(AddY)
        LD C,A
        LD A,B
        SUB C
        SLA A
        SLA A
        ADD A,ISO_ORIGIN_X
        SUB 8
        LD (IX+8),A             ; left
        ; anchor sy = ISO_ORIGIN_Y+2 + (x+y)*2 + (x+y)/2, top = sy-15
        LD A,(IX+4)
        SLA A
        ADD A,ISO_ORIGIN_Y+2
        LD B,A
        LD A,(IX+4)
        SRL A
        ADD A,B
        SUB 15
        LD (IX+9),A             ; top
        ; width bytes / attr geometry
        LD A,(IX+8)
        AND 7
        JR Z,AOAligned
        LD (IX+10),3
        JR AOAttrX
AOAligned:
        LD (IX+10),2
AOAttrX:
        LD (IX+13),2
        LD (IX+14),2
        LD A,(IX+8)
        ADD A,4
        SRL A
        SRL A
        SRL A
        LD (IX+11),A
        LD A,(IX+9)
        ADD A,4
        SRL A
        SRL A
        SRL A
        LD (IX+12),A
        RET

SortObjects:                    ; bubble sort by depth ascending
        LD A,(ObjCurCount)
        CP 2
        RET C
        DEC A
        LD (SortPasses),A
SOPass:
        LD A,(SortPasses)
        LD B,A
        LD IX,OBJ_CUR
SOLoop:
        PUSH BC
        LD A,(IX+4)
        CP (IX+20)              ; next object depth (16+4)
        JR C,SONoSwap
        JR Z,SONoSwap
        LD B,16
SOSwap:
        LD A,(IX+0)
        LD C,(IX+16)
        LD (IX+0),C
        LD (IX+16),A
        INC IX
        DJNZ SOSwap
        LD DE,-16
        ADD IX,DE
SONoSwap:
        LD DE,16
        ADD IX,DE
        POP BC
        DJNZ SOLoop
        LD A,(SortPasses)
        DEC A
        LD (SortPasses),A
        JR NZ,SOPass
        RET

ObjectsChanged:                 ; Z if identical to previous
        LD A,(ForceDynamic)
        OR A
        JR Z,OCNormal
        XOR A
        LD (ForceDynamic),A
        OR 1
        RET
OCNormal:
        LD A,(ObjPrevCount)
        LD B,A
        LD A,(ObjCurCount)
        CP B
        JR NZ,OCChanged
        OR A
        RET Z
        SLA A
        SLA A
        SLA A
        SLA A
        LD B,A                  ; bytes to compare (whole structs)
        LD HL,OBJ_CUR
        LD DE,OBJ_PREV
OCLoop:
        LD A,(DE)
        CP (HL)
        JR NZ,OCChanged
        INC HL
        INC DE
        DJNZ OCLoop
        XOR A
        RET
OCChanged:
        OR 1
        RET

; ----------------------------------------------------------------------------
RestoreRect:                    ; IX = previous object
        LD A,(IX+0)
        OR A
        RET Z
        LD A,(IX+9)
        LD C,A
        LD B,(IX+8)
        LD HL,BG_BMP
        LD (DestBase),HL
        PUSH IX
        CALL ScreenAddr
        POP IX
        PUSH HL                 ; BG source
        LD A,(IX+9)
        LD C,A
        LD B,(IX+8)
        LD HL,ISO_SCREEN_BMP
        LD (DestBase),HL
        PUSH IX
        CALL ScreenAddr
        POP IX
        EX DE,HL                ; DE = real dest
        POP HL                  ; HL = BG source
        LD A,16
        LD (RectRow),A
RRRow:
        PUSH HL
        PUSH DE
        LD B,0
        LD C,(IX+10)
        LDIR
        POP DE
        POP HL
        CALL DownLineHL
        EX DE,HL
        CALL DownLineHL
        EX DE,HL
        LD A,(RectRow)
        DEC A
        LD (RectRow),A
        JR NZ,RRRow
        ; attributes
        LD A,(IX+12)
        LD H,0
        LD L,A
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,(IX+11)
        LD E,A
        LD D,0
        ADD HL,DE
        PUSH HL
        LD DE,BG_ATTR
        ADD HL,DE
        EX DE,HL
        POP HL
        LD BC,ISO_SCREEN_ATTR
        ADD HL,BC
        EX DE,HL                ; HL=BG attr, DE=real attr
        LD A,(IX+14)
        LD (RectRow),A
RRAttrRow:
        PUSH HL
        PUSH DE
        LD B,0
        LD C,(IX+13)
        LDIR
        POP DE
        POP HL
        LD BC,32
        ADD HL,BC
        EX DE,HL
        LD BC,32
        ADD HL,BC
        EX DE,HL
        LD A,(RectRow)
        DEC A
        LD (RectRow),A
        JR NZ,RRAttrRow
        RET

DownLineHL:                     ; HL = bitmap addr, next pixel row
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

; ----------------------------------------------------------------------------
DrawSprite:                     ; IX = current object
        ; attribute rectangle first
        LD A,(IX+12)
        LD H,0
        LD L,A
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,(IX+11)
        LD E,A
        LD D,0
        ADD HL,DE
        LD DE,ISO_SCREEN_ATTR
        ADD HL,DE
        LD A,(IX+14)
        LD (RectRow),A
DSAttrRow:
        PUSH HL
        LD B,(IX+13)
        LD A,(IX+7)
DSAttrCol:
        LD (HL),A
        INC HL
        DJNZ DSAttrCol
        POP HL
        LD BC,32
        ADD HL,BC
        LD A,(RectRow)
        DEC A
        LD (RectRow),A
        JR NZ,DSAttrRow
        ; bitmap rows from pre-shifted sprite cache
        LD A,(IX+9)
        LD C,A
        LD B,(IX+8)
        LD HL,ISO_SCREEN_BMP
        LD (DestBase),HL
        PUSH IX
        CALL ScreenAddr
        POP IX
        PUSH HL
        POP IY                  ; IY = destination
        ; cache index via adapter callback
        LD L,(IX+5)
        LD H,(IX+6)
        PUSH IX
        PUSH IY
        CALL AdapterSpriteIndex
        POP IY
        POP IX
        SLA L
        RL H
        SLA L
        RL H
        SLA L
        RL H
        SLA L
        RL H                    ; index*16
        PUSH HL
        SLA L
        RL H
        SLA L
        RL H                    ; index*64
        POP DE
        ADD HL,DE               ; index*80
        LD DE,ISO_SPRITE_CACHE
        ADD HL,DE
        LD A,(IX+8)
        AND 7
        JR Z,DSCacheReady
        LD DE,32
        ADD HL,DE
DSCacheReady:
        LD (SprSrcPtr),HL
        LD A,16
        LD (RectRow),A
DSRow:
        LD HL,(SprSrcPtr)
        LD A,(IX+8)
        AND 7
        JR NZ,DSPhase4
        ; masked OR for every object incl. bell: sprite black
        ; pixels over background, hedge dither preserved in
        ; transparent sprite pixels (no rectangle clearing)
        LD A,(IY+0)
        OR (HL)
        LD (IY+0),A
        INC HL
        LD A,(IY+1)
        OR (HL)
        LD (IY+1),A
        INC HL
        JR DSNextRow
DSPhase4:
        LD A,(IY+0)
        OR (HL)
        LD (IY+0),A
        INC HL
        LD A,(IY+1)
        OR (HL)
        LD (IY+1),A
        INC HL
        LD A,(IY+2)
        OR (HL)
        LD (IY+2),A
        INC HL
        JR DSNextRow
DSNextRow:
        LD (SprSrcPtr),HL
        PUSH IY
        POP HL
        CALL DownLineHL
        PUSH HL
        POP IY
        LD A,(RectRow)
        DEC A
        LD (RectRow),A
        JP NZ,DSRow
        RET

