; ----------------------------------------------------------------------------
; Engine callbacks: BuildObjects, StateChecksum, UpdateHud,
; AdapterExtraSprites, AdapterSpriteIndex.
;
; Original variables (printer-buffer area, as original):
;   $5B00 hi-score, $5B02 score, $5B04 human col,row,
;   $5B06 lives, $5B07 time, $5B08 energy col,row,
;   $5B0A alien count, $5B0B alien col,row pairs (10 slots),
;   $5C81 energy pulse char ($92-$95), $5C82 level (max aliens),
;   $5CB0 flags (bit0 powered, bit1 kill pending deposit,
;   bit2 all aliens spawned), $5CB1 dead aliens deposited.
; Shadow attributes: wall $20, alien $45, energy $46, human $47.
; An entity is drawn exactly when the original draws it: aliens and
; the energy block are included only while their shadow attribute
; shows them (spawned-but-inactive aliens and the not-yet-drawn
; energy block stay invisible, as in the original).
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
        LD HL,0
        LD DE,$5B00
        LD B,32
SCSum1:
        LD A,(DE)
        INC DE
        XOR L
        LD L,A
        ADD HL,HL
        DJNZ SCSum1
        LD A,($5C81)
        XOR L
        LD L,A
        LD A,($5C82)
        XOR H
        LD H,A
        LD A,($5CB0)
        XOR L
        LD L,A
        LD A,($5CB1)
        XOR H
        LD H,A
        LD (StateSum),HL
        RET

SetAddSprite:                   ; A = sprite index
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

; ShadowAttr: B=col, C=row -> HL = shadow attribute address.
; Preserves BC, DE, IX, IY.
ShadowAttr:
        PUSH BC
        LD H,0
        LD L,C
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,B
        LD E,A
        LD D,0
        ADD HL,DE
        LD DE,SHADOW_ATTR
        ADD HL,DE
        POP BC
        RET

BuildObjects:
        LD HL,OBJ_CUR
        LD DE,OBJ_CUR+1
        LD BC,191
        LD (HL),0
        LDIR
        LD A,12
        LD (ObjCurCount),A
        LD A,$38
        LD (AddAttr),A
        ; slot 0: human
        XOR A
        LD (AddSlot),A
        LD (AddType),A
        LD A,($5B04)
        ADD A,2
        LD (AddX),A
        LD A,($5B05)
        ADD A,2
        LD (AddY),A
        LD A,($5CB0)
        AND 1
        CALL SetAddSprite       ; 0 normal, 1 powered (ring)
        CALL AddObject
        ; slot 1: energy block, only while shadow shows it
        LD A,($5B08)
        LD B,A
        LD A,($5B09)
        LD C,A
        CALL ShadowAttr
        LD A,(HL)
        CP $46
        JR NZ,BOAliens
        LD A,1
        LD (AddSlot),A
        LD (AddType),A
        LD A,($5B08)
        ADD A,2
        LD (AddX),A
        LD A,($5B09)
        ADD A,2
        LD (AddY),A
        LD A,($5C81)
        SUB $92
        AND 3
        ADD A,2
        CALL SetAddSprite
        CALL AddObject
BOAliens:
        LD IX,$5B0B
        XOR A
        LD (AlienIdx),A
BOAlienLoop:
        LD A,(IX+0)
        LD B,A
        LD A,(IX+1)
        LD C,A
        OR B
        JR Z,BOAlienNext        ; empty slot
        LD A,B
        CP 31
        JR NC,BOAlienNext
        LD A,C
        CP 23
        JR NC,BOAlienNext
        CALL ShadowAttr
        LD A,(HL)
        CP $45
        JR NZ,BOAlienNext       ; not drawn by original (inactive)
        LD A,(AlienIdx)
        ADD A,2
        LD (AddSlot),A
        LD (AddType),A
        LD A,B
        ADD A,2
        LD (AddX),A
        LD A,C
        ADD A,2
        LD (AddY),A
        LD A,6
        CALL SetAddSprite
        PUSH IX
        PUSH BC
        CALL AddObject
        POP BC
        POP IX
BOAlienNext:
        INC IX
        INC IX
        LD A,(AlienIdx)
        INC A
        LD (AlienIdx),A
        CP 10
        JR C,BOAlienLoop
        ; count changed objects vs previous frame (delay calibration)
        XOR A
        LD (ChangedCount),A
        LD IX,OBJ_CUR
        LD IY,OBJ_PREV
        LD B,12
BOCountLoop:
        PUSH BC
        LD A,(IY+0)
        CP (IX+0)
        JR NZ,BOCountChanged
        LD A,(IY+2)
        CP (IX+2)
        JR NZ,BOCountChanged
        LD A,(IY+3)
        CP (IX+3)
        JR NZ,BOCountChanged
        LD A,(IY+5)
        CP (IX+5)
        JR NZ,BOCountChanged
        LD A,(IY+6)
        CP (IX+6)
        JR Z,BOCountNext
BOCountChanged:
        LD A,(ChangedCount)
        INC A
        LD (ChangedCount),A
BOCountNext:
        LD DE,16
        ADD IX,DE
        ADD IY,DE
        POP BC
        DJNZ BOCountLoop
        RET
AlienIdx:       DB 0
ChangedCount:   DB 0

; ----------------------------------------------------------------------------
; HUD: copy shadow row 0 (SC/LI/TI/HI) and row 23 (deposited dead
; aliens) to the real display, greyscale, when their values change.
UpdateHud:
        LD A,(HudForce)
        OR A
        JR NZ,UHCkValues
        LD HL,($5B02)
        LD DE,(PrevScore)
        OR A
        SBC HL,DE
        JR NZ,UHCkValues
        LD HL,($5B00)
        LD DE,(PrevHi)
        OR A
        SBC HL,DE
        JR NZ,UHCkValues
        LD A,($5B06)
        LD B,A
        LD A,(PrevLives)
        CP B
        JR NZ,UHCkValues
        LD A,($5B07)
        LD B,A
        LD A,(PrevTime)
        CP B
        JR NZ,UHCkValues
        LD A,($5CB1)
        LD B,A
        LD A,(PrevDead)
        CP B
        RET Z
UHCkValues:
        XOR A
        LD (HudForce),A
        LD HL,($5B02)
        LD (PrevScore),HL
        LD HL,($5B00)
        LD (PrevHi),HL
        LD A,($5B06)
        LD (PrevLives),A
        LD A,($5B07)
        LD (PrevTime),A
        LD A,($5CB1)
        LD (PrevDead),A
        ; row 0 bitmap
        LD HL,SHADOW_BMP
        LD DE,$4000
        CALL CopyCharRow
        ; row 23 bitmap (shadow $90E0 -> real $50E0)
        LD HL,$90E0
        LD DE,$50E0
        CALL CopyCharRow
        ; greyscale attributes for both rows
        LD HL,$5800
        CALL AttrCharRow
        LD HL,$5800+23*32
        JP AttrCharRow
CopyCharRow:                    ; HL=src, DE=dst, 8 pixel rows x 32
        LD B,8
CCRRow:
        PUSH BC
        PUSH HL
        PUSH DE
        LD BC,32
        LDIR
        POP DE
        POP HL
        POP BC
        INC H
        INC D
        DJNZ CCRRow
        RET
AttrCharRow:
        LD B,32
        LD A,$38
ACRRow:
        LD (HL),A
        INC HL
        DJNZ ACRRow
        RET
