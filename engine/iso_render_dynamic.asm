; ----------------------------------------------------------------------------
; RenderDynamic: one frame (see doc/API.md).  Cost added to
; IsoCostUnits: checksum unchanged +80; changed objects +1200;
; checksum changed but no object changed +0 (PrevStateSum still
; advances, ForceDynamic cleared, OBJ_PREV not re-saved).
RenderDynamic:
        CALL UpdateHud
        CALL StateChecksum
        LD A,(ForceDynamic)
        OR A
        JR NZ,RDBuild
        LD HL,(StateSum)
        LD DE,(PrevStateSum)
        XOR A
        SBC HL,DE
        JR NZ,RDBuild
        LD HL,(IsoCostUnits)
        LD BC,80
        ADD HL,BC
        LD (IsoCostUnits),HL
        RET
RDBuild:
        LD HL,(StateSum)
        LD (PrevStateSum),HL
        CALL UpdateTiles
        CALL BuildObjects
        ; determine changed slots (visible/x/y/sprite-pointer:
        ; bytes 0, 2, 3, 5, 6 of each 16-byte slot)
        XOR A
        LD (AnyChanged),A
        LD B,ISO_MAX_OBJECTS
        LD IX,OBJ_CUR
        LD IY,OBJ_PREV
RDCompare:
        PUSH BC
        LD A,(ForceDynamic)
        OR A
        JR NZ,RDChanged
        LD A,(IY+0)
        CP (IX+0)
        JR NZ,RDChanged
        LD A,(IY+2)
        CP (IX+2)
        JR NZ,RDChanged
        LD A,(IY+3)
        CP (IX+3)
        JR NZ,RDChanged
        LD A,(IY+5)
        CP (IX+5)
        JR NZ,RDChanged
        LD A,(IY+6)
        CP (IX+6)
        JR NZ,RDChanged
        XOR A
        LD (IX+15),A           ; unchanged
        JR RDNext
RDChanged:
        LD A,1
        LD (IX+15),A           ; changed
        LD (AnyChanged),A
RDNext:
        LD DE,16
        ADD IX,DE
        ADD IY,DE
        POP BC
        DJNZ RDCompare
        XOR A
        LD (ForceDynamic),A
        LD A,(AnyChanged)
        OR A
        RET Z
        ; restore previous rectangles of changed slots
        LD B,ISO_MAX_OBJECTS
        LD IX,OBJ_CUR
        LD IY,OBJ_PREV
RDRestore:
        PUSH BC
        LD A,(IX+15)
        OR A
        JR Z,RDRestoreNext
        PUSH IX
        PUSH IY
        POP IX                 ; IX = previous object
        CALL RestoreRect
        POP IX
RDRestoreNext:
        LD DE,16
        ADD IX,DE
        ADD IY,DE
        POP BC
        DJNZ RDRestore
        ; mark redraw set: changed visible objects plus neighbours
        LD B,ISO_MAX_OBJECTS
        LD IX,OBJ_CUR
RDMark:
        PUSH BC
        LD A,(IX+0)
        OR A
        JR Z,RDMarkNo
        LD A,(IX+15)
        OR A
        JR NZ,RDMarkYes
        ; neighbour of a changed previous rectangle?
        PUSH IX
        LD B,ISO_MAX_OBJECTS
        LD IY,OBJ_CUR
        LD HL,OBJ_PREV
        LD (TmpPtr),HL
RDNeigh:
        PUSH BC
        LD A,(IY+15)
        OR A
        JR Z,RDNeighNext
        LD HL,(TmpPtr)
        LD A,(HL)              ; prev visible
        OR A
        JR Z,RDNeighNext
        LD DE,8
        ADD HL,DE              ; prev left
        LD A,(IX+8)
        SUB (HL)               ; cur left - prev left
        JR C,RDNeighLeft
        ; cur at/right of prev: overlap if dx < prev rect width px
        LD B,A
        INC HL
        INC HL                 ; prev width bytes
        LD A,(HL)
        SLA A
        SLA A
        SLA A                  ; width px (16 or 24)
        CP B
        JR Z,RDNeighNext
        JR C,RDNeighNext
        DEC HL                 ; prev top
        JR RDNeighY
RDNeighLeft:
        NEG                    ; prev left - cur left
        LD B,A
        LD A,(IX+10)
        SLA A
        SLA A
        SLA A                  ; cur width px
        CP B
        JR Z,RDNeighNext
        JR C,RDNeighNext
        INC HL                 ; prev top
RDNeighY:
        LD A,(IX+9)
        SUB (HL)
        JR NC,RDAbsY
        NEG
RDAbsY:
        CP 16
        JR C,RDNeighYes
RDNeighNext:
        LD HL,(TmpPtr)
        LD DE,16
        ADD HL,DE
        LD (TmpPtr),HL
        LD DE,16
        ADD IY,DE
        POP BC
        DEC B
        JP NZ,RDNeigh
        POP IX
        JP RDMarkNo
RDNeighYes:
        POP BC
        POP IX
RDMarkYes:
        LD A,1
        LD (IX+15),A
        JR RDMarkNext
RDMarkNo:
        XOR A
        LD (IX+15),A
RDMarkNext:
        LD DE,16
        ADD IX,DE
        POP BC
        DEC B
        JP NZ,RDMark
        ; draw marked objects in depth order (selection over
        ; ISO_MAX_OBJECTS slots)
RDDrawSelect:
        LD A,255
        LD (BestDepth),A
        LD HL,0
        LD (BestObj),HL
        LD B,ISO_MAX_OBJECTS
        LD IX,OBJ_CUR
RDSelect:
        PUSH BC
        LD A,(IX+15)
        OR A
        JR Z,RDSelectNext
        LD A,(IX+4)
        LD B,A
        LD A,(BestDepth)
        CP B
        JR C,RDSelectNext
        JR Z,RDSelectNext
        LD A,B
        LD (BestDepth),A
        PUSH IX
        POP HL
        LD (BestObj),HL
RDSelectNext:
        LD DE,16
        ADD IX,DE
        POP BC
        DJNZ RDSelect
        LD HL,(BestObj)
        LD A,H
        OR L
        JR Z,RDSave
        PUSH HL
        POP IX
        XOR A
        LD (IX+15),A
        CALL DrawSprite
        JR RDDrawSelect
RDSave:
        LD A,ISO_MAX_OBJECTS
        LD (ObjPrevCount),A
        LD HL,OBJ_CUR
        LD DE,OBJ_PREV
        LD BC,ISO_MAX_OBJECTS*ISO_OBJECT_SIZE
        LDIR
        LD HL,(IsoCostUnits)
        LD BC,1200
        ADD HL,BC
        LD (IsoCostUnits),HL
        RET

