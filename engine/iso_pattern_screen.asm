; PatternBlit: PatPtr/PatLeft/PatTop/PatRows/PatMode.
; PatMode=0: fast OR; pattern is phase-0 rows (2 bytes/row)
; followed by pre-shifted phase-4 rows (3 bytes/row).
; PatMode<>0: slow clear-only; reads phase-0 rows only, shifts
; at runtime for phase 4, clears pattern bits (AND complement).
; No slow OR mode exists: PBApply's OR branch needs PatMode=0,
; which PatternBlit never dispatches to the slow path.
PatternBlit:
        LD A,(PatMode)
        OR A
        JP NZ,PatternBlitSlow
        LD A,(PatTop)
        LD C,A
        LD A,(PatLeft)
        LD B,A
        CALL ScreenAddr
        PUSH HL
        POP IX                  ; IX = destination
        LD HL,(PatPtr)
        LD A,(PatRows)
        LD (PatRow),A
        LD A,(PatLeft)
        AND 7
        JR NZ,PBFast4
PBFast0:
        LD A,(IX+0)
        OR (HL)
        LD (IX+0),A
        INC HL
        LD A,(IX+1)
        OR (HL)
        LD (IX+1),A
        INC HL
        CALL PBDownLine
        LD A,(PatRow)
        DEC A
        LD (PatRow),A
        JR NZ,PBFast0
        RET
PBFast4:
        LD A,(PatRows)
        SLA A
        LD E,A
        LD D,0
        ADD HL,DE               ; HL = phase-4 pattern
PBFast4Row:
        LD A,(IX+0)
        OR (HL)
        LD (IX+0),A
        INC HL
        LD A,(IX+1)
        OR (HL)
        LD (IX+1),A
        INC HL
        LD A,(IX+2)
        OR (HL)
        LD (IX+2),A
        INC HL
        CALL PBDownLine
        LD A,(PatRow)
        DEC A
        LD (PatRow),A
        JR NZ,PBFast4Row
        RET
PBDownLine:                     ; IX = dest, move to next pixel row
        PUSH HL
        PUSH IX
        POP HL
        INC H
        LD A,H
        AND 7
        JR NZ,PBDone
        LD A,L
        ADD A,32
        LD L,A
        JR C,PBDone
        LD A,H
        SUB 8
        LD H,A
PBDone:
        PUSH HL
        POP IX
        POP HL
        RET
PatternBlitSlow:
        XOR A
        LD (PatRow),A
PBRow:
        LD A,(PatTop)
        LD B,A
        LD A,(PatRow)
        ADD A,B
        LD C,A
        LD A,(PatLeft)
        LD B,A
        CALL ScreenAddr
        LD (PatDest),HL
        LD A,(PatRow)
        SLA A
        LD E,A
        LD D,0
        LD HL,(PatPtr)
        ADD HL,DE
        LD A,(HL)
        LD (SprByte0),A
        INC HL
        LD A,(HL)
        LD (SprByte1),A
        LD HL,(PatDest)
        LD A,(PatLeft)
        AND 7
        JR NZ,PBPhase4
        LD A,(SprByte0)
        CALL PBApply
        INC HL
        LD A,(SprByte1)
        CALL PBApply
        JR PBNext
PBPhase4:
        LD A,(SprByte0)
        SRL A
        SRL A
        SRL A
        SRL A
        CALL PBApply
        INC HL
        LD A,(SprByte0)
        SLA A
        SLA A
        SLA A
        SLA A
        LD B,A
        LD A,(SprByte1)
        SRL A
        SRL A
        SRL A
        SRL A
        OR B
        CALL PBApply
        INC HL
        LD A,(SprByte1)
        SLA A
        SLA A
        SLA A
        SLA A
        CALL PBApply
PBNext:
        LD A,(PatRow)
        INC A
        LD (PatRow),A
        LD B,A
        LD A,(PatRows)
        CP B
        JP NZ,PBRow
        RET
PBApply:
        PUSH BC
        LD B,A
        LD A,(PatMode)
        OR A
        JR NZ,PBClear
        LD A,B
        OR (HL)
        LD (HL),A
        POP BC
        RET
PBClear:
        LD A,B
        CPL
        AND (HL)
        LD (HL),A
        POP BC
        RET

; ----------------------------------------------------------------------------
ScreenAddr:                     ; B=x pix, C=y pix, DestBase set -> HL
                                ; DestBase must be page-aligned
                                ; (only its high byte is used)
        LD A,C
        SRL A
        SRL A
        SRL A
        AND $18
        LD H,A
        LD A,C
        AND 7
        OR H
        LD H,A
        LD A,(DestBase+1)
        ADD A,H
        LD H,A
        LD A,C
        SLA A
        SLA A
        AND $E0
        LD L,A
        LD A,B
        SRL A
        SRL A
        SRL A
        OR L
        LD L,A
        RET

SetAttrPix:                     ; A=attr, B=x pix, C=y pix, DestAttr set
        PUSH AF
        PUSH DE
        LD A,C
        SRL A
        SRL A
        SRL A
        LD H,0
        LD L,A
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,B
        SRL A
        SRL A
        SRL A
        LD E,A
        LD D,0
        ADD HL,DE
        LD DE,(DestAttr)
        ADD HL,DE
        POP DE
        POP AF
        LD (HL),A
        RET

