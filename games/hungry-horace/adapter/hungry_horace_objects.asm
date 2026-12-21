; ----------------------------------------------------------------------------
BuildObjects:
        LD HL,OBJ_CUR
        LD DE,OBJ_CUR+1
        LD BC,111
        LD (HL),0
        LDIR
        LD A,ISO_MAX_OBJECTS
        LD (ObjCurCount),A
        ; bell
        LD HL,(V_BELL_POS)
        LD A,H
        OR L
        JP Z,BOLunch
        CALL PosToChar
        LD A,B
        LD (AddX),A
        LD A,C
        LD (AddY),A
        LD A,(V_BELL_ANIM)
        AND $38
        CP $1F
        JR C,BOBellFrame
        XOR $38
BOBellFrame:
        RLCA
        RLCA
        LD E,A
        LD D,0
        LD HL,$7F07
        ADD HL,DE
        LD (AddSprite),HL
        XOR A
        LD (AddType),A
        LD (AddSlot),A
        LD A,$38
        LD (AddAttr),A
        CALL AddObject
BOLunch:
        LD HL,(IsoLunchPos)
        LD A,H
        OR L
        JP Z,BOGuards
        CALL PosToChar
        LD A,B
        LD (AddX),A
        LD A,C
        LD (AddY),A
        LD HL,(IsoLunchSprite)
        LD (AddSprite),HL
        LD A,1
        LD (AddType),A
        LD (AddSlot),A
        LD A,$38
        LD (AddAttr),A
        CALL AddObject
BOGuards:
        XOR A
        LD (GuardIdx),A
BOGuardLoop:
        LD A,(GuardIdx)
        SLA A
        LD E,A
        LD D,0
        LD HL,V_GUARD_TMR
        ADD HL,DE
        LD A,(HL)
        INC HL
        OR (HL)
        JP NZ,BOGuardNext       ; not released yet
        LD A,(GuardIdx)
        SLA A
        LD E,A
        LD D,0
        LD HL,GuardRecords
        ADD HL,DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        EX DE,HL                ; HL = guard record
        LD (GuardRec),HL
        LD DE,6
        ADD HL,DE
        LD A,(HL)               ; stun timer
        OR A
        JP NZ,BOGuardNext
        LD HL,(GuardRec)
        LD E,(HL)
        INC HL
        LD D,(HL)
        EX DE,HL
        CALL PosToChar
        LD A,B
        LD (AddX),A
        LD A,C
        LD (AddY),A
        LD HL,(GuardRec)
        LD DE,3
        ADD HL,DE
        LD A,(HL)               ; anim
        LD (GuardAnim),A
        DEC HL
        LD A,(HL)               ; direction
        LD (GuardDir),A
        LD HL,(V_PANIC)
        LD A,H
        OR L
        JR Z,BOGuardNormal
        LD A,(GuardAnim)
        AND 8
        SLA A
        SLA A                   ; frame * 32
        LD E,A
        LD D,0
        LD HL,$7EC7
        ADD HL,DE
        JR BOGuardSprite
BOGuardNormal:
        LD A,(GuardAnim)
        AND $20
        JR Z,BOGuardFrame0
        LD HL,$7DC7
        JR BOGuardDir
BOGuardFrame0:
        LD HL,$7E47
BOGuardDir:
        LD A,(GuardDir)
        SLA A
        SLA A
        SLA A
        SLA A
        SLA A                   ; dir * 32
        LD E,A
        LD D,0
        ADD HL,DE
BOGuardSprite:
        LD (AddSprite),HL
        LD A,2
        LD (AddType),A
        LD A,(GuardIdx)
        ADD A,2
        LD (AddSlot),A
        LD A,$38
        LD (AddAttr),A
        CALL AddObject
BOGuardNext:
        LD A,(GuardIdx)
        INC A
        LD (GuardIdx),A
        CP 4
        JP C,BOGuardLoop
        ; Horace
        LD A,(V_EXIT_TMR)
        OR A
        RET NZ                  ; invisible while teleporting
        LD HL,(V_HORACE_POS)
        CALL PosToChar
        LD A,B
        LD (AddX),A
        LD A,C
        LD (AddY),A
        LD A,(V_HORACE_ANIM)
        AND $10
        JR Z,BOHoraceFrame0
        LD HL,$7CC7
        JR BOHoraceDir
BOHoraceFrame0:
        LD HL,$7D47
BOHoraceDir:
        LD A,(V_HORACE_DIR)
        AND 3
        SLA A
        SLA A
        SLA A
        SLA A
        SLA A
        LD E,A
        LD D,0
        ADD HL,DE
        LD (AddSprite),HL
        LD A,3
        LD (AddType),A
        LD A,6
        LD (AddSlot),A
        LD A,$38
        LD (AddAttr),A
        CALL AddObject
        RET

GuardRecords:
        DW $6DE3,$6E0E,$6E39,$6E64

