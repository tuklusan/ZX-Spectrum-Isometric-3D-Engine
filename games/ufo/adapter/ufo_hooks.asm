; ----------------------------------------------------------------------------
; Hooks patched into the original code (five call-operand
; redirects plus LD BC,5121 -> CALL DelayHook; no logic).
; Original addresses: title $6117, scene draw $604D, music $621A,
; delay $6540, key read/player move $6276, print string $600C.

; IntroHook replaces the CALL $6117 (title) operand at $64E6
; (call instruction at $64E5).  Draws the standard
; VGA-font intro on the real screen, builds sprites, then re-enters
; the original title loop, which draws its checkerboard UFO banner
; into the shadow screen while cycling its colour attribute, beeping
; and waiting for SPACE exactly as the original (start control,
; sound and timing preserved; the real display stays greyscale).
IntroHook:
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        LD A,(SpriteCacheBuilt)
        OR A
        JR NZ,IHDraw
        CALL BuildSprites
        CALL BuildSpriteCache
IHDraw:
        LD HL,$4000
        LD DE,$4001
        LD BC,6143
        LD (HL),0
        LDIR
        LD HL,$5800
        LD DE,$5801
        LD BC,767
        LD (HL),$38
        LDIR
        LD HL,IntroText
        CALL IsoIntroDraw
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        JP $6117                ; original title loop (RETs to caller)

; SceneHook replaces CALL $604D (draw playfield/HUD) at $6511.
SceneHook:
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        CALL $604D              ; original field/HUD into shadow
        CALL BuildBackground
        CALL CopyBackground
        LD HL,OBJ_PREV
        LD DE,OBJ_PREV+1
        LD BC,191
        LD (HL),0
        LDIR
        XOR A
        LD (ObjCurCount),A
        LD (ObjPrevCount),A
        LD (PrevEnergyKnown),A
        LD (IsoCostUnits),A
        LD (IsoCostUnits+1),A
        LD A,1
        LD (ForceDynamic),A
        LD (HudForce),A
        LD HL,$FFFF
        LD (PrevStateSum),HL
        CALL UpdateHud
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        RET

; PreMusicHook replaces CALL $621A (tune) at $652F, after the player
; is placed and drawn in the shadow.  Renders one frame so the human
; is visible during the tune, as in the original, then plays it.
; IX holds the tune table pointer and must be preserved.
PreMusicHook:
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        XOR A
        LD (IsoCostUnits),A
        LD (IsoCostUnits+1),A
        CALL RenderDynamic
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        JP $621A                ; original tune player

; FrameKeysHook replaces CALL $6276 (read keys, move human) at $6548.
; Original movement first (including the 0=HALT wait), then render.
FrameKeysHook:
        CALL $6276
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        XOR A
        LD (IsoCostUnits),A
        LD (IsoCostUnits+1),A
        CALL RenderDynamic
        ; calibrate: engine charges 1200 units for a changed frame;
        ; add adapter cost (HUD/tiles/object build, 12-slot scan)
        ; measured in audit so loop period matches the original
        LD HL,(IsoCostUnits)
        LD A,H
        CP 4
        JR C,FHKDone            ; unchanged frame: 80 units is enough
        LD DE,400
        ADD HL,DE
        LD A,(ChangedCount)
        OR A
        JR Z,FHKStore
        LD B,A
        LD DE,300
FHKPerObject:
        ADD HL,DE
        DJNZ FHKPerObject
FHKStore:
        LD (IsoCostUnits),HL
FHKDone:
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        RET

; DelayHook replaces LD BC,5121 at $6540.  Charges renderer cost
; (in delay-loop iterations, ~26 T-states each) against the original
; delay so the main-loop period matches the original.  Never enters
; the decrement-first loop with BC=0.
DelayHook:
        LD HL,5121
        LD DE,(IsoCostUnits)
        XOR A
        LD (IsoCostUnits),A
        LD (IsoCostUnits+1),A
        AND A
        SBC HL,DE
        JR C,DHSkip
        LD A,H
        OR L
        JR Z,DHSkip
        LD B,H
        LD C,L
        RET                     ; return into original delay loop $6543
DHSkip:
        POP HL                  ; discard return into delay loop
        JP $6548                ; continue at key read

; GameOverHook replaces CALL $600C (print string) at $6595 for the
; GAME OVER text.  Original prints into the shadow; copy the text
; greyscale onto the real display over the isometric scene.
GameOverHook:
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        CALL $600C              ; original print into shadow
        LD A,1
        LD (HudForce),A
        CALL UpdateHud          ; final score/hi-score row
        LD HL,$8029             ; shadow row 1, col 9
        LD DE,$4029             ; real row 1, col 9
        LD B,8
GOCopyRow:
        PUSH BC
        PUSH HL
        PUSH DE
        LD BC,13
        LDIR
        POP DE
        POP HL
        POP BC
        INC H
        INC D
        DJNZ GOCopyRow
        LD HL,$5800+32+9
        LD B,13
        LD A,$38
GOAttr:
        LD (HL),A
        INC HL
        DJNZ GOAttr
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        RET

; ----------------------------------------------------------------------------
; BuildSprites: scale the original 8x8 UDGs x2 into the 16x16
; cell-major sprite table.  Sprite order: 0 human, 1 human powered
; (ring marker: the original gives no visual powered indication, the
; ring makes the one-kill charge readable), 2-5 energy pulse frames,
; 6 alien.  Glyph indices are UDG offsets (char $90 = index 0).
BuildSprites:
        LD HL,SpriteDefs
        LD DE,ISO_SPRITE_TABLE
        LD B,ISO_SPRITE_COUNT
BSLoop:
        PUSH BC
        LD A,(HL)
        INC HL
        PUSH HL
        PUSH DE
        LD L,A
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD BC,($5C7B)           ; UDG base (set by original entry)
        ADD HL,BC               ; HL = glyph
        POP DE                  ; DE = dest sprite
        PUSH DE
        XOR A
        CALL BuildQuad          ; TL: rows 0-3, left nibble
        POP DE
        PUSH HL
        LD HL,8
        ADD HL,DE
        EX DE,HL
        POP HL
        PUSH DE
        LD A,1
        CALL BuildQuad          ; TR: rows 0-3, right nibble
        POP DE
        PUSH HL
        LD HL,8
        ADD HL,DE
        EX DE,HL
        POP HL
        PUSH DE
        PUSH HL
        LD BC,4
        ADD HL,BC
        XOR A
        CALL BuildQuad          ; BL: rows 4-7, left nibble
        POP HL
        POP DE
        PUSH HL
        LD HL,8
        ADD HL,DE
        EX DE,HL
        POP HL
        PUSH DE
        LD BC,4
        ADD HL,BC
        LD A,1
        CALL BuildQuad          ; BR: rows 4-7, right nibble
        POP DE
        LD HL,8
        ADD HL,DE
        EX DE,HL                ; DE = next sprite
        POP HL
        POP BC
        DJNZ BSLoop
        ; powered ring on sprite 1
        LD HL,ISO_SPRITE_TABLE+32
        LD (HL),$FF             ; TL top row
        LD HL,ISO_SPRITE_TABLE+32+8
        LD (HL),$FF             ; TR top row
        LD HL,ISO_SPRITE_TABLE+32+23
        LD (HL),$FF             ; BL bottom row
        LD HL,ISO_SPRITE_TABLE+32+31
        LD (HL),$FF             ; BR bottom row
        LD B,8
        LD HL,ISO_SPRITE_TABLE+32
BSRingL:
        LD A,(HL)
        OR $80
        LD (HL),A
        INC HL
        DJNZ BSRingL
        LD B,8
        LD HL,ISO_SPRITE_TABLE+32+16
BSRingL2:
        LD A,(HL)
        OR $80
        LD (HL),A
        INC HL
        DJNZ BSRingL2
        LD B,8
        LD HL,ISO_SPRITE_TABLE+32+8
BSRingR:
        LD A,(HL)
        OR $01
        LD (HL),A
        INC HL
        DJNZ BSRingR
        LD B,8
        LD HL,ISO_SPRITE_TABLE+32+24
BSRingR2:
        LD A,(HL)
        OR $01
        LD (HL),A
        INC HL
        DJNZ BSRingR2
        RET

; BuildQuad: HL = glyph rows, DE = dest quadrant, A = 0 left / 1 right
; nibble.  Writes 8 dest rows (each source row duplicated), advancing
; DE by 8.  Preserves HL (glyph base) and IX/IY.
BuildQuad:
        LD (QuadSide),A
        PUSH HL
        LD B,4
BQRow:
        PUSH BC
        LD A,(HL)
        INC HL
        PUSH HL
        LD B,A
        LD A,(QuadSide)
        OR A
        LD A,B
        JR NZ,BQRight
        SRL A
        SRL A
        SRL A
        SRL A
        JR BQExpand
BQRight:
        AND $0F
BQExpand:
        LD L,A
        LD H,0
        LD BC,ExpandTable
        ADD HL,BC
        LD A,(HL)
        LD (DE),A
        INC DE
        LD (DE),A
        INC DE
        POP HL
        POP BC
        DJNZ BQRow
        POP HL
        RET
QuadSide:       DB 0
ExpandTable:    DB $00,$03,$0C,$0F,$30,$33,$3C,$3F
                DB $C0,$C3,$CC,$CF,$F0,$F3,$FC,$FF
SpriteDefs:     DB 1,1,2,3,4,5,6
