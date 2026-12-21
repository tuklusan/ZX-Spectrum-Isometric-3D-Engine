; ----------------------------------------------------------------------------
; IsoAttrAddr: replacement for original $6C0F.
; In: HL = bitmap address or entity position offset. Out: HL' = attr addr.
; Gameplay inputs are shadow bitmap ($8000+) or position offsets
; ($0000-$17FF), both mapping to shadow attributes $9800.  Only the
; title screen passes a real bitmap address ($50C0), mapping to $5800.
IsoAttrAddr:
        PUSH HL
        EXX
        POP HL
        LD A,H
        AND $18
        RRCA
        RRCA
        RRCA
        ADD A,$58
        BIT 6,H
        JR NZ,IAAReal
        ADD A,$40
IAAReal:
        LD H,A
        EXX
        RET

; ----------------------------------------------------------------------------
; IsoParkDraw: replacement call for original park draw at $6146.
; In: HL = park map, DE = $8000 shadow, BC = 768.
IsoParkDraw:
        LD (IsoParkPtr),HL
        CALL $6B75              ; original park draw into shadow screen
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
        ; copy park map to tile state
        LD HL,(IsoParkPtr)
        LD DE,TILE_STATE
        LD BC,768
        LDIR
        ; convert lunch sprites (save-under format) to plain 32-byte sprites
        LD HL,$7C7C
        LD DE,LUNCH_SPR0
        CALL ConvertLunch
        LD HL,$7CA0
        LD DE,LUNCH_SPR1
        CALL ConvertLunch
        CALL BuildSpriteCache
        ; decompress pre-drawn isometric background for this park
        CALL DecompressBackground
        ; copy background to real screen
        LD HL,BG_BMP
        LD DE,$4000
        LD BC,6144
        LDIR
        LD HL,BG_ATTR
        LD DE,$5800
        LD BC,768
        LDIR
        ; reset dynamic state; background copy erased all objects,
        ; so previous-object state is invalid and first frame redraws all
        XOR A
        LD (ObjPrevCount),A
        LD (ObjCurCount),A
        LD HL,OBJ_PREV
        LD DE,OBJ_PREV+1
        LD BC,111
        LD (HL),0
        LDIR
        LD A,1
        LD (ForceDynamic),A
        LD HL,0
        LD (IsoLunchPos),HL
        LD (IsoCostUnits),HL
        LD A,1
        LD (HudForce),A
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
        RET


; Adapter: select compressed background stream for current park
DecompressBackground:
        LD A,(IsoParkPtr+1)
        CP $72
        JR Z,DBPark0
        CP $6F
        JR Z,DBPark1
        CP $75
        JR Z,DBPark2
        LD HL,$F1AA             ; park 4
        JP EngineDecompress
DBPark0:
        LD HL,$D800             ; park 1
        JP EngineDecompress
DBPark1:
        LD HL,$E023             ; park 2
        JP EngineDecompress
DBPark2:
        LD HL,$E893             ; park 3
        JP EngineDecompress

; ----------------------------------------------------------------------------
; IsoTitle: replacement intro screen (hooked at original $604C,
; which then jumps to $6086).  The original flashing banner
; bitmaps and attribute colour cycle are skipped: $6086 is hooked
; to IsoTitleDelay and then jumps to $60AA, from where the
; original title loop (music sweep $6A77, attract timer,
; press-any-key) runs unchanged.  Simple centred text in
; VGA 8x8 font (tuklusan/font8x8, IBM public domain VGA glyphs),
; greyscale attributes ($38, set by the original clear).
IsoTitle:
        LD HL,TitleText
ITLine:
        LD A,(HL)
        CP $FF
        JR Z,ITDone
        LD C,A                  ; row
        INC HL
        LD B,(HL)               ; column
        INC HL
        ; screen address: $4000 | (row & $18)<<8 | (row&7)<<5 | col
        LD A,C
        AND $18
        OR $40
        LD D,A
        LD A,C
        AND 7
        RRCA
        RRCA
        RRCA
        OR B
        LD E,A
ITChar:
        LD A,(HL)
        INC HL
        AND A
        JP Z,ITLine
        PUSH HL
        PUSH DE
        LD H,0
        LD L,A
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD BC,VgaFont-256       ; VGA font, ASCII 32 base (char*8 offset)
        ADD HL,BC
        LD B,8
ITRow:
        LD A,(HL)
        LD (DE),A
        INC HL
        INC D
        DJNZ ITRow
        POP DE
        POP HL
        INC E
        JP ITChar
ITDone:
        ; Pad to the original banner+text draw duration (~68,100 T)
        ; so title music/key/RNG alignment is unchanged.
        LD BC,2619
ITPad:
        DEC BC
        LD A,B
        OR C
        JR NZ,ITPad
        RET


; IsoTitleDelay: hooked at $6086 (reached first via the $604C
; intro patch's JP $6086, then as the title loop's return point);
; pad each title-loop iteration by the cycle count of the removed
; flashing attribute cycles (~6,820 T), preserving the original
; title music tempo, attract timing and RNG/key alignment.  The
; patch at $6086 then jumps to $60AA.
IsoTitleDelay:
        LD BC,262
ITDLoop:
        DEC BC
        LD A,B
        OR C
        JR NZ,ITDLoop
        RET
