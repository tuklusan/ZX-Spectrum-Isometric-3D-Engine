; ----------------------------------------------------------------------------
StateChecksum:
        LD HL,0
        LD A,(V_HORACE_POS)
        ADD A,L
        LD L,A
        LD A,(V_HORACE_POS+1)
        ADD A,H
        LD H,A
        LD A,(V_HORACE_DIR)
        SLA A
        SLA A
        SLA A
        SLA A
        ADD A,L
        LD L,A
        LD A,(V_EXIT_TMR)
        OR A
        JR Z,SCExitDone
        LD A,H
        XOR $A5
        LD H,A
SCExitDone:
        LD A,(V_HORACE_ANIM)
        AND $10
        ADD A,L
        LD L,A
        LD A,(V_BELL_ANIM)
        AND $38
        ADD A,H
        LD H,A
        LD A,(V_BELL_POS)
        ADD A,L
        LD L,A
        LD A,(V_BELL_POS+1)
        ADD A,H
        LD H,A
        LD A,(V_PANIC)
        OR A
        JR Z,SCGuards
        LD A,H
        XOR $5A
        LD H,A
SCGuards:
        LD B,4
        LD IX,$6DE3
        LD IY,V_GUARD_TMR
SCGuardLoop:
        PUSH BC
        LD A,(IY+0)
        OR (IY+1)
        JR Z,SCGuardActive
        LD A,L
        XOR $A5
        LD L,A
        JR SCGuardNext
SCGuardActive:
        LD A,(IX+0)
        ADD A,L
        LD L,A
        LD A,(IX+1)
        ADD A,H
        LD H,A
        LD A,(IX+2)
        SLA A
        SLA A
        SLA A
        SLA A
        SLA A
        ADD A,L
        LD L,A
        LD A,(IX+3)
        AND $28
        ADD A,L
        LD L,A
        LD A,(IX+6)
        OR A
        JR Z,SCGuardNext
        LD A,H
        XOR $3C
        LD H,A
SCGuardNext:
        LD DE,43
        ADD IX,DE
        INC IY
        INC IY
        POP BC
        DJNZ SCGuardLoop
        LD A,(IsoLunchPos)
        ADD A,L
        LD L,A
        LD A,(IsoLunchPos+1)
        ADD A,H
        LD H,A
        LD (StateSum),HL
        RET

UpdateHud:
        LD A,(HudForce)
        OR A
        JR NZ,UHCopy
        LD HL,(V_SCORE)
        LD DE,(PrevScore)
        XOR A
        SBC HL,DE
        JR NZ,UHCopy
        LD HL,(V_HISCORE)
        LD DE,(PrevHi)
        XOR A
        SBC HL,DE
        JR NZ,UHCopy
        LD A,(V_LIVES)
        LD B,A
        LD A,(PrevLives)
        CP B
        JR NZ,UHCopy
        LD A,(V_PLAY)
        LD B,A
        LD A,(PrevPlay)
        CP B
        RET Z
UHCopy:
        LD HL,(IsoCostUnits)
        LD BC,150
        ADD HL,BC
        LD (IsoCostUnits),HL
        XOR A
        LD (HudScoreDirty),A
        LD (HudLivesDirty),A
        LD HL,(V_SCORE)
        LD DE,(PrevScore)
        XOR A
        SBC HL,DE
        JR Z,UHHiCheck
        LD A,1
        LD (HudScoreDirty),A
UHHiCheck:
        LD HL,(V_HISCORE)
        LD DE,(PrevHi)
        XOR A
        SBC HL,DE
        JR Z,UHLivesCheck
        LD A,1
        LD (HudScoreDirty),A
UHLivesCheck:
        LD A,(V_LIVES)
        LD B,A
        LD A,(PrevLives)
        CP B
        JR Z,UHFullCheck
        LD A,1
        LD (HudLivesDirty),A
UHFullCheck:
        LD A,(HudForce)
        LD (HudFull),A
        LD A,(V_PLAY)
        LD B,A
        LD A,(PrevPlay)
        CP B
        JR Z,UHFullSet
        LD A,1
        LD (HudFull),A
UHFullSet:
        XOR A
        LD (HudForce),A
        LD HL,(V_SCORE)
        LD (PrevScore),HL
        LD HL,(V_HISCORE)
        LD (PrevHi),HL
        LD A,(V_LIVES)
        LD (PrevLives),A
        LD A,(V_PLAY)
        LD (PrevPlay),A
        ; copy shadow HUD bitmap rows 0..7 to real screen and background
        LD A,(HudFull)
        OR A
        JR Z,UHPartial
        LD HL,$8000
        LD (HudSrc),HL
        LD HL,$4000
        LD (HudDst),HL
        LD B,8
UHRow:
        PUSH BC
        LD HL,(HudSrc)
        LD DE,(HudDst)
        LD BC,32
        LDIR
        LD HL,(HudSrc)
        LD DE,(HudDst)
        LD BC,BG_BMP-$4000
        EX DE,HL
        ADD HL,BC
        EX DE,HL
        LD BC,32
        LDIR
        LD HL,(HudSrc)
        LD BC,256
        ADD HL,BC
        LD (HudSrc),HL
        LD HL,(HudDst)
        LD BC,256
        ADD HL,BC
        LD (HudDst),HL
        POP BC
        DJNZ UHRow
        JR UHDone
UHPartial:
        LD HL,$8000
        LD (HudSrc),HL
        LD HL,$4000
        LD (HudDst),HL
        LD B,8
UHPartialRow:
        PUSH BC
        LD A,(HudLivesDirty)
        OR A
        JR Z,UHPartialScore
        LD HL,(HudSrc)
        LD BC,7
        ADD HL,BC
        LD A,(HL)
        LD HL,(HudDst)
        ADD HL,BC
        LD (HL),A
        LD BC,BG_BMP-$4000
        ADD HL,BC
        LD (HL),A
UHPartialScore:
        LD A,(HudScoreDirty)
        OR A
        JR Z,UHPartialNext
        LD HL,(HudSrc)
        LD BC,15
        ADD HL,BC
        LD DE,(HudDst)
        EX DE,HL
        ADD HL,BC
        EX DE,HL
        PUSH HL
        PUSH DE
        LD BC,16
        LDIR
        POP DE
        POP HL
        LD BC,BG_BMP-$4000
        EX DE,HL
        ADD HL,BC
        EX DE,HL
        LD BC,16
        LDIR
UHPartialNext:
        LD HL,(HudSrc)
        LD BC,256
        ADD HL,BC
        LD (HudSrc),HL
        LD HL,(HudDst)
        LD BC,256
        ADD HL,BC
        LD (HudDst),HL
        POP BC
        DJNZ UHPartialRow
UHDone:
        ; HUD attributes: force greyscale $38, preserving flash bit
        LD HL,$9800
        LD DE,$5800
        LD B,32
UHAttr:
        LD A,(HL)
        AND $80
        OR $38
        LD (DE),A
        INC HL
        INC DE
        DJNZ UHAttr
        LD HL,$5800
        LD DE,BG_ATTR
        LD BC,32
        LDIR
        RET

; ----------------------------------------------------------------------------
; Flower eating / lunch detection, driven by original state.
UpdateTiles:
        ; Horace footprint: eat flowers in tile state
        LD HL,(V_HORACE_POS)
        CALL PosToChar          ; B=x C=y
        LD A,B
        LD (TmpX),A
        LD A,C
        LD (TmpY),A
        LD B,2
UTDY:
        PUSH BC
        LD B,2
UTDX:
        PUSH BC
        LD A,(TmpX)
        LD B,A
        LD A,(TmpY)
        LD C,A
        CALL TileIndex          ; HL = tile state ptr
        LD A,(HL)
        CP 2
        JR NZ,UTNext
        LD (HL),0
        LD A,1
        LD (IsoEraseBlank),A
        LD A,(TmpX)
        LD (IsoX),A
        LD A,(TmpY)
        LD (IsoY),A
        PUSH BC
        LD HL,BG_BMP
        LD (DestBase),HL
        LD HL,BG_ATTR
        LD (DestAttr),HL
        CALL DrawStaticCell
        CALL RedrawWallNeighbours
        POP BC
        LD A,1
        LD (ForceDynamic),A     ; force dynamic redraw
UTNext:
        LD A,(TmpX)
        INC A
        LD (TmpX),A
        POP BC
        DJNZ UTDX
        LD A,(TmpX)
        SUB 2
        LD (TmpX),A
        LD A,(TmpY)
        INC A
        LD (TmpY),A
        POP BC
        DJNZ UTDY
        ; fall through to lunch detection below;
        ; RedrawWallNeighbours is a subroutine at the end of
        ; this file (it must not sit between here and the lunch
        ; code: its RET made lunch detection unreachable)
        ; lunch eaten? Horace footprint overlaps lunch footprint
        LD HL,(IsoLunchPos)
        LD A,H
        OR L
        JR Z,UTDetectLunch
        CALL PosToChar
        LD A,B
        LD (LunchX),A
        LD A,C
        LD (LunchY),A
        LD HL,(V_HORACE_POS)
        CALL PosToChar
        LD A,B
        LD HL,LunchX
        SUB (HL)
        JR NC,UTAbsX
        NEG
UTAbsX:
        CP 2
        JR NC,UTDetectLunch
        LD A,C
        LD HL,LunchY
        SUB (HL)
        JR NC,UTAbsY
        NEG
UTAbsY:
        CP 2
        JR NC,UTDetectLunch
        LD HL,0
        LD (IsoLunchPos),HL
        LD A,1
        LD (ForceDynamic),A
UTDetectLunch:
        LD HL,(IsoLunchPos)
        LD A,H
        OR L
        RET NZ
        ; a guard that moved may have revealed lunch in shadow attributes
        LD A,(ObjPrevCount)
        CP 8
        RET NC                  ; no valid previous objects yet
        LD B,A
        OR A
        RET Z
        LD IX,OBJ_PREV
UTGuardLoop:
        PUSH BC
        LD A,(IX+1)
        CP 2
        JP NZ,UTGuardNext
        ; Bell shares lunch attribute $3A: a guard leaving the
        ; bell must not be detected as revealing lunch there
        ; (maze 3 corruption SW of bell after guard leaves).
        LD HL,(V_BELL_POS)
        LD A,H
        OR L
        JR Z,UTCheckLunch
        CALL PosToChar          ; B=bell x C=bell y
        LD A,(IX+2)
        SUB B
        JR NC,UTBellAbsX
        NEG
UTBellAbsX:
        CP 2
        JR NC,UTCheckLunch
        LD A,(IX+3)
        SUB C
        JR NC,UTBellAbsY
        NEG
UTBellAbsY:
        CP 2
        JP C,UTGuardNext
UTCheckLunch:
        ; check shadow attr footprint at previous guard char pos
        LD A,(IX+3)             ; y
        LD H,0
        LD L,A
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL               ; y*32
        LD A,(IX+2)
        LD E,A
        LD D,0
        ADD HL,DE
        LD DE,$9800
        ADD HL,DE
        LD A,(HL)
        CP $3A
        JR Z,UTFoundLunch
        INC HL
        LD A,(HL)
        CP $3A
        JR Z,UTFoundLunch
        LD DE,31
        ADD HL,DE
        LD A,(HL)
        CP $3A
        JR Z,UTFoundLunch
        INC HL
        LD A,(HL)
        CP $3A
        JP NZ,UTGuardNext
UTFoundLunch:
        ; encode lunch pos from previous guard char coords
        LD A,(IX+3)
        AND $18
        LD H,A
        LD A,(IX+3)
        AND 7
        SLA A
        SLA A
        SLA A
        SLA A
        SLA A
        OR (IX+2)
        LD L,A
        LD (IsoLunchPos),HL
        ; choose lunch frame by comparing shadow bitmap first cell
        LD DE,$8000
        ADD HL,DE
        LD DE,$7C7D
        LD B,8
UTCmp:
        LD A,(DE)
        CP (HL)
        JR NZ,UTLunch1
        INC HL
        INC DE
        DJNZ UTCmp
        LD HL,LUNCH_SPR0
        JR UTLunchSet
UTLunch1:
        LD HL,LUNCH_SPR1
UTLunchSet:
        LD (IsoLunchSprite),HL
        LD A,1
        LD (ForceDynamic),A
        POP BC
        RET
UTGuardNext:
        LD DE,16
        ADD IX,DE
        POP BC
        DEC B
        JP NZ,UTGuardLoop
        RET

; Redraw wall cells around eaten flower (TmpX/TmpY) into BG:
; clearing the flower cross can remove hedge pixels it overlapped
; (maze 3 bell path), so restore neighbouring hedge segments.
RedrawWallNeighbours:
        LD A,(TmpY)
        DEC A
        LD (NeighY),A
        LD B,3
RWNRow:
        PUSH BC
        LD A,(TmpX)
        DEC A
        LD (NeighX),A
        LD B,3
RWNCol:
        PUSH BC
        LD A,(NeighX)
        CP 32
        JR NC,RWNNext
        LD A,(NeighY)
        CP 24
        JR NC,RWNNext
        LD A,(NeighX)
        LD B,A
        LD A,(NeighY)
        LD C,A
        CALL TileIndex
        LD A,(HL)
        OR A
        JR Z,RWNNext
        CP 2
        JR Z,RWNNext
        CP 3
        JR Z,RWNNext
        CP 9
        JR Z,RWNNext
        LD A,(NeighX)
        LD (IsoX),A
        LD A,(NeighY)
        LD (IsoY),A
        LD HL,BG_BMP
        LD (DestBase),HL
        LD HL,BG_ATTR
        LD (DestAttr),HL
        CALL DrawStaticCell
RWNNext:
        LD A,(NeighX)
        INC A
        LD (NeighX),A
        POP BC
        DJNZ RWNCol
        LD A,(NeighY)
        INC A
        LD (NeighY),A
        POP BC
        DJNZ RWNRow
        RET
