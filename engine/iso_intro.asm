; ============================================================================
; Optional intro-screen helper (opt-in: include only in ports that use it;
; Hungry Horace keeps its own adapter copy and is unaffected).
;
; Draws caller-positioned credit text in the VGA 8x8 font
; (vga_font.asm, include it anywhere in your assembly); the
; helper does not centre lines itself.  Greyscale: caller
; clears the real screen and sets attributes (e.g. $38 black
; on white/grey) first; IsoIntroDraw itself writes bitmap
; only, and hardcodes the bitmap at $4000 (it ignores
; ISO_SCREEN_BMP), so it suits only the standard screen.
;
;   LD HL,IntroText
;   CALL IsoIntroDraw
;
; Text table format, one record per line, terminated by $FF:
;   DB row, col, "TEXT", 0        ; row 0-23, col 0-31 (char cells)
;   DB $FF
; Centre a line of length L at col = (32-L)/2.
;
; Standard text (see AGENTS.md): "<Game> 3D", concept line, verified
; original credits, engine credits, start prompt.  Preserve the host
; game's title music / attract / start-key behaviour and timing: hook
; only the banner/title draw, re-enter the original title loop, and
; pad draw + per-iteration time to the original cycle counts.
;
; Clobbers AF, BC, DE, HL.  Preserves IX, IY and shadow registers.
; ============================================================================

IsoIntroDraw:
IIDLine:
        LD A,(HL)
        CP $FF
        RET Z
        LD C,A                  ; row
        INC HL
        LD B,(HL)               ; column
        INC HL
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
        LD E,A                  ; DE = screen address of line start
IIDChar:
        LD A,(HL)
        INC HL
        AND A
        JR Z,IIDLine
        PUSH HL
        PUSH DE
        LD H,0
        LD L,A
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD BC,IsoVgaFont-256    ; ASCII 32 base, char*8 offset
        ADD HL,BC
        LD B,8
IIDRow:
        LD A,(HL)
        LD (DE),A
        INC HL
        INC D
        DJNZ IIDRow
        POP DE
        POP HL
        INC E
        JR IIDChar
