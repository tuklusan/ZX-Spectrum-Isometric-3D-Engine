; ----------------------------------------------------------------------------
; Engine callbacks: BuildObjects, StateChecksum, UpdateHud,
; AdapterExtraSprites, AdapterSpriteIndex.
AdapterExtraSprites:
        RET
AdapterSpriteIndex:             ; HL = sprite table ptr -> HL = index
        LD DE,ISO_SPRITE_TABLE
        XOR A
        SBC HL,DE
        SRL H
        RR L
        SRL H
        RR L
        SRL H
        RR L
        SRL H
        RR L
        SRL H
        RR L
        RET

StateChecksum:
        LD HL,(StateSum)
        INC HL
        LD (StateSum),HL
        RET

; AddSpriteIndex: A = sprite index -> (AddSprite) = table pointer
SetAddSprite:
        SLA A
        SLA A
        SLA A
        SLA A
        SLA A
        LD L,A
        LD H,0
        LD DE,ISO_SPRITE_TABLE
        ADD HL,DE
        LD (AddSprite),HL
        RET

BuildObjects:
        LD HL,OBJ_CUR
        LD DE,OBJ_CUR+1
        LD BC,127
        LD (HL),0
        LDIR
        LD A,ISO_MAX_OBJECTS
        LD (ObjCurCount),A
        LD A,$38
        LD (AddAttr),A
        ; bell + hammer at (0,0); strike glyph if shadow attr bright
        XOR A
        LD (AddSlot),A
        LD (AddType),A
        LD (AddX),A
        LD (AddY),A
        LD B,1
        LD C,0
        CALL ShadowAttrAddr
        LD A,(HL)
        BIT 6,A
        LD A,2
        JR Z,BOBell
        LD A,3
BOBell:
        CALL SetAddSprite
        CALL AddObject
        ; player at (x,y)
        LD A,(V_X)
        CP 31
        JR NC,BOEnemy
        LD (AddX),A
        LD A,(V_Y)
        CP 22
        JR NC,BOEnemy
        LD (AddY),A
        LD A,1
        LD (AddSlot),A
        LD (AddType),A
        ; death-flash sprite if shadow TL glyph is UDG c (row0=$03)
        LD A,(V_X)
        LD B,A
        LD A,(V_Y)
        LD C,A
        CALL ShadowBmpAddr
        LD A,(HL)
        CP 3
        LD A,0
        JR NZ,BOPlayer
        LD A,1
BOPlayer:
        CALL SetAddSprite
        CALL AddObject
BOEnemy:
        LD A,(V_ST)
        CP 2
        JR Z,BOUfo
        CP 3
        JR Z,BORobot
        CP 4
        JR Z,BOAlien
        RET
BOUfo:
        LD A,(V_C)
        CP 29
        RET NC
        LD (AddX),A
        LD A,(V_E)
        CP 22
        RET NC
        LD (AddY),A
        LD A,2
        LD (AddSlot),A
        LD (AddType),A
        LD A,4
        CALL SetAddSprite
        CALL AddObject
        LD A,(V_C)
        ADD A,2
        LD (AddX),A
        LD A,3
        LD (AddSlot),A
        LD A,5
        CALL SetAddSprite
        JP AddObject
BORobot:
        LD A,(V_C)
        CP 29
        RET NC
        LD (AddX),A
        LD A,(V_E)
        CP 22
        RET NC
        LD (AddY),A
        LD A,2
        LD (AddSlot),A
        LD (AddType),A
        LD A,(V_A)
        CP 1
        LD A,6
        JR Z,BORobotL
        LD A,7
BORobotL:
        CALL SetAddSprite
        CALL AddObject
        LD A,(V_C)
        ADD A,2
        LD (AddX),A
        LD A,3
        LD (AddSlot),A
        LD A,8
        CALL SetAddSprite
        JP AddObject
BOAlien:
        LD A,(V_E)
        CP 22
        RET NC
        LD (AddY),A
        LD A,15
        LD (AddX),A
        LD A,2
        LD (AddSlot),A
        LD (AddType),A
        LD A,9
        CALL SetAddSprite
        JP AddObject

; ----------------------------------------------------------------------------
; HUD: copy shadow row 21 (SCORE/HISCORE/MEN) to real row 22 when it
; changes; copy shadow GAME OVER segment (row 10) when present.
UpdateHud:
        LD A,(HudForce)
        OR A
        JR NZ,UHValues
        ; Compare the shadow HUD bitmap itself against the last
        ; copied bytes (HudPrev), not sc/hi/men: BASIC prints the
        ; HUD before that loop's scoring updates sc, so a
        ; variable-change trigger copies stale digits and then
        ; suppresses the corrected copy (displayed score lagged
        ; one step).  Bitmap comparison catches the corrected
        ; digits on the next frame.
        LD HL,$90A0
        LD IX,HudPrev
        LD B,8
UHCheckRow:
        PUSH BC
        PUSH HL
        LD B,32
UHCheckByte:
        LD A,(HL)
        CP (IX+0)
        JR NZ,UHChanged
        INC HL
        INC IX
        DJNZ UHCheckByte
        POP HL
        POP BC
        INC H
        DJNZ UHCheckRow
        JR UHGameOver
UHChanged:
        POP HL
        POP BC
UHValues:
        LD HL,(V_SC)
        LD (PrevSc),HL
        LD HL,(V_HI)
        LD (PrevHi),HL
        LD A,(V_MEN)
        LD (PrevMen),A
UHCopy:
        XOR A
        LD (HudForce),A
        LD HL,$90A0
        LD DE,$50C0             ; real row 22
        LD IX,HudPrev
        LD B,8
UHCopyRow:
        PUSH BC
        PUSH HL
        PUSH DE
        LD B,32
UHCopyByte:
        LD A,(HL)
        LD (DE),A
        LD (IX+0),A
        INC HL
        INC DE
        INC IX
        DJNZ UHCopyByte
        POP DE
        POP HL
        POP BC
        INC H
        INC D
        DJNZ UHCopyRow
        ; HUD attributes greyscale, separator row 21 blank
        LD HL,$5800+22*32
        LD B,32
        LD A,$38
UHAttr:
        LD (HL),A
        INC HL
        DJNZ UHAttr
        LD HL,$5800+21*32
        LD B,32
UHAttr2:
        LD (HL),A
        INC HL
        DJNZ UHAttr2
        LD HL,$50A0             ; real row 21 bitmap
        LD B,8
UHClearRow:
        PUSH BC
        PUSH HL
        LD B,32
        XOR A
UHClearByte:
        LD (HL),A
        INC HL
        DJNZ UHClearByte
        POP HL
        POP BC
        INC H
        DJNZ UHClearRow
UHGameOver:
        LD A,(V_MEN)
        OR A
        JR Z,UHGOScan
        LD A,(PrevGameOver)
        OR A
        RET Z
UHGOScan:
        LD HL,$884A             ; shadow row 10 col 10
        LD A,8
        LD (TmpX),A
        XOR A
        LD C,A
UHGOScanRow:
        PUSH HL
        LD B,12
UHGOScanByte:
        LD A,(HL)
        OR C
        LD C,A
        INC HL
        DJNZ UHGOScanByte
        POP HL
        INC H
        LD A,(TmpX)
        DEC A
        LD (TmpX),A
        JR NZ,UHGOScanRow
        LD A,C
        OR A
        JR Z,UHGOClear
        LD HL,$884A
        LD DE,$484A             ; real row 10 col 10
        LD B,8
UHGOCopyRow:
        PUSH BC
        PUSH HL
        PUSH DE
        LD BC,12
        LDIR
        POP DE
        POP HL
        POP BC
        INC H
        INC D
        DJNZ UHGOCopyRow
        LD HL,$5800+10*32+10
        LD B,12
        LD A,$38
UHGOAttr:
        LD (HL),A
        INC HL
        DJNZ UHGOAttr
        LD A,1
        LD (PrevGameOver),A
        RET
UHGOClear:
        LD A,(PrevGameOver)
        OR A
        RET Z
        XOR A
        LD (PrevGameOver),A
        LD A,80
        LD (RectL),A
        LD (RectT),A
        LD A,96
        LD (RectW),A
        LD A,8
        LD (RectH),A
        JP RectCopyBG
