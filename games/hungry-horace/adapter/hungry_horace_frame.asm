ConvertLunch:                   ; HL=save-format sprite, DE=32-byte dest
        LD B,4
CLCell:
        INC HL                  ; skip attribute byte
        LD C,8
CLByte:
        LD A,(HL)
        LD (DE),A
        INC HL
        INC DE
        DEC C
        JR NZ,CLByte
        DJNZ CLCell
        RET

; ----------------------------------------------------------------------------
; IsoFrame: replacement call for original delay/sound at $624A.
IsoFrame:
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        EXX
        PUSH BC
        PUSH DE
        PUSH HL
        EXX
        CALL RenderDynamic
        EXX
        POP HL
        POP DE
        POP BC
        EXX
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        JP $69A4                ; original delay / bell sound

; IsoCaught: replacement call for Horace draw in caught sequence $6766.
IsoCaught:
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        EXX
        PUSH BC
        PUSH DE
        PUSH HL
        EXX
        CALL RenderDynamic
        EXX
        POP HL
        POP DE
        POP BC
        EXX
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        JP $6832                ; original Horace draw into shadow

; IsoDelay: replacement call for original delay loop at $69CC.
; BC = delay count. Subtract renderer cost (in delay-loop units).
IsoDelay:
        PUSH HL
        LD HL,(IsoCostUnits)
        LD A,H
        OR L
        JR Z,IDDone
        XOR A
        SBC HL,BC               ; HL = cost - delay
        JR NC,IDZero            ; cost >= delay: no delay left
        LD A,L
        NEG
        LD C,A
        LD A,H
        CPL
        LD B,A
        INC BC                  ; BC = delay - cost
        JR IDDone
IDZero:
        LD HL,0
        LD (IsoCostUnits),HL
        POP HL
        RET                     ; no delay left (BC=0 would wrap)
IDDone:
        LD HL,0
        LD (IsoCostUnits),HL
        POP HL
        JP $6B0C                ; original delay loop


; Adapter callback: cache converted lunch sprites after main table
AdapterExtraSprites:
        LD HL,LUNCH_SPR0
        LD (CacheSrc),HL
        CALL CacheOneSprite
        LD HL,LUNCH_SPR1
        LD (CacheSrc),HL
        CALL CacheOneSprite
        RET

; Adapter callback: HL = sprite source ptr -> HL = cache index
AdapterSpriteIndex:
        PUSH HL
        LD DE,LUNCH_SPR0
        XOR A
        SBC HL,DE
        POP HL
        JR NZ,ASI1
        LD HL,22
        RET
ASI1:
        PUSH HL
        LD DE,LUNCH_SPR1
        XOR A
        SBC HL,DE
        POP HL
        JR NZ,ASITable
        LD HL,23
        RET
ASITable:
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
