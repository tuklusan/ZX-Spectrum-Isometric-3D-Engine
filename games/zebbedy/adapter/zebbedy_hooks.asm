; ----------------------------------------------------------------------------
; Entry points called from patched BASIC (fixed USR addresses).
        JP IntroSetup           ; 39680
        JP FrameHook            ; 39683
        JP ClearScene           ; 39686
        JP ScreenBelow0         ; 39689
        JP ScreenBelow1         ; 39692
        JP ScreenAbove0         ; 39695
        JP ScreenAbove1         ; 39698
        JP AttrYXm1             ; 39701
        JP AttrYXp2             ; 39704
        JP AttrYp1Xm1           ; 39707
        JP AttrYp1Xp2           ; 39710

; Timing pads (iterations of ~24T loop), calibrated in audit so the
; faster shadow PRINT / USR reads do not speed the game up.
SCREEN_PAD      EQU 0
ATTR_PAD        EQU 0

; ----------------------------------------------------------------------------
IntroSetup:
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        ; clear real screen, greyscale attributes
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
        CALL WaitNoKey
        CALL WaitAnyKey
        CALL WaitNoKey
        CALL SetupRenderer
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        RET

ScanKeys:                       ; Z if no key pressed
        LD BC,$FEFE
        CALL ScanRow
        RET NZ
        LD B,$FD
        CALL ScanRow
        RET NZ
        LD B,$FB
        CALL ScanRow
        RET NZ
        LD B,$F7
        CALL ScanRow
        RET NZ
        LD B,$EF
        CALL ScanRow
        RET NZ
        LD B,$DF
        CALL ScanRow
        RET NZ
        LD B,$BF
        CALL ScanRow
        RET NZ
        LD B,$7F
ScanRow:
        IN A,(C)
        AND $1F
        CP $1F
        RET
WaitNoKey:
        HALT
        CALL ScanKeys
        JR NZ,WaitNoKey
        RET
WaitAnyKey:
        HALT
        CALL ScanKeys
        JR Z,WaitAnyKey
        RET

SetupRenderer:
        ; patch ROM "S" channel output -> ChannelOut (shadow PRINT)
        LD HL,($5C4F)           ; CHANS
SRChanLoop:
        LD A,(HL)
        OR A
        JR Z,SRChanDone         ; end marker (should not happen)
        INC HL
        INC HL
        INC HL
        INC HL
        LD A,(HL)               ; channel letter
        CP 'S'
        JR Z,SRChanFound
        INC HL
        JR SRChanLoop
SRChanFound:
        DEC HL
        DEC HL
        DEC HL
        DEC HL
        LD DE,ChannelOut
        LD (HL),E
        INC HL
        LD (HL),D
SRChanDone:
        CALL BuildSprites
        CALL BuildSpriteCache
        JP ClearSceneState

BuildSprites:
        LD HL,SpriteDefs
        LD DE,ISO_SPRITE_TABLE
        LD B,ISO_SPRITE_COUNT
BSLoop:
        PUSH BC
        LD B,4
BSCell:
        PUSH BC
        LD A,(HL)
        INC HL
        PUSH HL
        CP 255
        JR Z,BSBlank
        LD L,A
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD BC,($5C7B)           ; UDG base
        ADD HL,BC
        LD BC,8
        LDIR
        JR BSCellDone
BSBlank:
        LD B,8
        XOR A
BSBlankLoop:
        LD (DE),A
        INC DE
        DJNZ BSBlankLoop
BSCellDone:
        POP HL
        POP BC
        DJNZ BSCell
        POP BC
        DJNZ BSLoop
        RET

; ----------------------------------------------------------------------------
ClearScene:                     ; replaces CLS in line 610
        PUSH AF
        PUSH BC
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        CALL ClearSceneState
        POP IY
        POP IX
        POP HL
        POP DE
        POP BC
        POP AF
        RET

ClearSceneState:
        LD HL,SHADOW_BMP
        LD DE,SHADOW_BMP+1
        LD BC,6143
        LD (HL),0
        LDIR
        LD A,($5C8D)            ; ATTR_P permanent attributes
        LD HL,SHADOW_ATTR
        LD DE,SHADOW_ATTR+1
        LD BC,767
        LD (HL),A
        LDIR
        XOR A
        LD (ObjCurCount),A
        LD (ObjPrevCount),A
        LD (ShRow),A
        LD (ShCol),A
        LD (ShCtrl),A
        LD (ShCtrlN),A
        LD (ShInverse),A
        LD (PrevGameOver),A
        LD (BeamPrevL),A
        LD (BeamPrevR),A
        LD A,255
        LD (BeamPrevRow),A
        LD A,($5C8D)
        LD (ShAttr),A
        LD A,1
        LD (BgDirty),A
        LD (HudForce),A
        LD (ForceDynamic),A
        LD HL,OBJ_PREV
        LD DE,OBJ_PREV+1
        LD BC,255
        LD (HL),0
        LDIR
        LD HL,$FFFF
        LD (PrevStateSum),HL
        RET

; ----------------------------------------------------------------------------
FrameHook:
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
        CALL ReadVars
        LD A,(BgDirty)
        OR A
        JR Z,FHBeam
        CALL BuildBackground
        LD HL,BG_BMP
        LD DE,$4000
        LD BC,6144
        LDIR
        LD HL,BG_ATTR
        LD DE,$5800
        LD BC,768
        LDIR
        XOR A
        LD (ObjCurCount),A
        LD (ObjPrevCount),A
        LD (BgDirty),A
        LD (BeamPrevL),A
        LD (BeamPrevR),A
        LD A,255
        LD (BeamPrevRow),A
        LD HL,OBJ_PREV
        LD DE,OBJ_PREV+1
        LD BC,127
        LD (HL),0
        LDIR
        LD A,1
        LD (ForceDynamic),A
        LD (HudForce),A
FHBeam:
        CALL BeamErase
        CALL RenderDynamic
        CALL BeamDraw
        CALL UpdateHud          ; GAME OVER/HUD on top of objects
        CALL FramePadLoop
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

FramePadLoop:
        LD A,(V_ST)
        DEC A
        CP 4
        RET NC
        SLA A
        LD E,A
        LD D,0
        LD HL,PadTable
        ADD HL,DE
        LD E,(HL)
        INC HL
        LD D,(HL)
        LD A,D
        OR E
        RET Z
FPLoop:
        DEC DE
        LD A,D
        OR E
        JR NZ,FPLoop
        RET
PadTable:
        DW 0,0,0,0              ; stages 1-4, calibrated in audit

; ----------------------------------------------------------------------------
; Read original BASIC variables x,y,c,e,a,t,j and st from VARS area.
ReadVars:
        XOR A
        LD (V_X),A
        LD (V_Y),A
        LD (V_C),A
        LD (V_E),A
        LD (V_A),A
        LD (V_T),A
        LD (V_J),A
        LD A,1
        LD (V_ST),A
        LD HL,($5C4B)           ; VARS
RVLoop:
        LD A,(HL)
        CP $80
        RET Z
        AND $E0
        CP $60
        JR Z,RVSingle
        CP $E0
        JR Z,RVFor
        CP $40
        JR Z,RVString
        CP $A0
        JR Z,RVMulti
        ; arrays ($80/$C0): length word follows
        INC HL
        LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        ADD HL,DE
        JR RVLoop
RVSingle:
        CALL StoreVar
        LD DE,6
        ADD HL,DE
        JR RVLoop
RVFor:
        CALL StoreVar
        LD DE,19
        ADD HL,DE
        JR RVLoop
RVString:
        INC HL
        LD E,(HL)
        INC HL
        LD D,(HL)
        INC HL
        ADD HL,DE
        JR RVLoop
RVMulti:
        PUSH HL
        LD A,(HL)
        INC HL
        LD B,(HL)               ; second name char (last | $80 if 2-letter)
        CP $B3                  ; s?
        JR NZ,RVMHi
        LD A,B
        CP $E3                  ; sc
        JR Z,RVMSc
        CP $F4                  ; st
        JR NZ,RVMDone
        INC HL
        INC HL
        INC HL
        LD A,(HL)
        LD (V_ST),A
        JR RVMDone
RVMSc:
        INC HL
        INC HL
        INC HL
        LD A,(HL)
        LD (V_SC),A
        INC HL
        LD A,(HL)
        LD (V_SC+1),A
        JR RVMDone
RVMHi:
        CP $A8                  ; h?
        JR NZ,RVMMen
        LD A,B
        CP $E9                  ; hi
        JR NZ,RVMDone
        INC HL
        INC HL
        INC HL
        LD A,(HL)
        LD (V_HI),A
        INC HL
        LD A,(HL)
        LD (V_HI+1),A
        JR RVMDone
RVMMen:
        CP $AD                  ; m?
        JR NZ,RVMDone
        LD A,B
        CP $65                  ; me...
        JR NZ,RVMDone
        INC HL
        LD A,(HL)
        CP $EE                  ; men
        JR NZ,RVMDone
        INC HL
        INC HL
        INC HL
        LD A,(HL)
        LD (V_MEN),A
RVMDone:
        POP HL
RVMultiSkip:
        INC HL
RVMultiSkip1:
        LD A,(HL)
        INC HL
        AND $80
        JR Z,RVMultiSkip1
        LD DE,5
        ADD HL,DE
        JP RVLoop

StoreVar:                       ; HL=type byte, FP at HL+1; preserves HL
        PUSH HL
        LD A,(HL)
        AND $1F                 ; letter code 1-26
        LD B,A
        INC HL
        INC HL
        INC HL
        LD A,(HL)               ; small-int low byte (signed)
        LD C,A
        LD A,B
        CP 24
        JR Z,SVX
        CP 25
        JR Z,SVY
        CP 3
        JR Z,SVC
        CP 5
        JR Z,SVE
        CP 1
        JR Z,SVA
        CP 20
        JR Z,SVT
        CP 10
        JR Z,SVJ
        POP HL
        RET
SVX:
        LD A,C
        LD (V_X),A
        POP HL
        RET
SVY:
        LD A,C
        LD (V_Y),A
        POP HL
        RET
SVC:
        LD A,C
        LD (V_C),A
        POP HL
        RET
SVE:
        LD A,C
        LD (V_E),A
        POP HL
        RET
SVA:
        LD A,C
        LD (V_A),A
        POP HL
        RET
SVT:
        LD A,C
        LD (V_T),A
        POP HL
        RET
SVJ:
        LD A,C
        LD (V_J),A
        POP HL
        RET

; ----------------------------------------------------------------------------
; Shadow address helpers: B=col, C=row -> HL
ShadowBmpAddr:
        LD A,C
        AND $18
        ADD A,$80
        LD H,A
        LD A,C
        AND 7
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,A
        ADD A,A
        OR B
        LD L,A
        RET
ShadowAttrAddr:
        LD H,0
        LD L,C
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD A,B
        ADD A,L
        LD L,A
        LD A,H
        ADC A,$98
        LD H,A
        RET

; USR replacements for SCREEN$/ATTR reads (return BC).
; ScreenBelow: BC=1 if shadow cell (y+2,x[+1]) is a space (hole).
ScreenBelow0:
        LD A,0
        JR ScreenBelow
ScreenBelow1:
        LD A,1
ScreenBelow:
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        LD (TmpCol),A
        CALL ReadVars
        LD A,(V_X)
        LD B,A
        LD A,(TmpCol)
        ADD A,B
        LD B,A
        LD A,(V_Y)
        ADD A,2
        LD C,A
        CALL ShadowBmpAddr
        INC H                   ; pixel row 1 (platform glyph row)
        LD A,(HL)
        OR A
        LD BC,0
        JR NZ,SBDone
        LD BC,1
SBDone:
        LD DE,SCREEN_PAD
        CALL PadDE
        POP IY
        POP IX
        POP HL
        POP DE
        RET
; ScreenAbove: BC=1 if shadow cell (y-1,x[+1]) is not a space.
ScreenAbove0:
        LD A,0
        JR ScreenAbove
ScreenAbove1:
        LD A,1
ScreenAbove:
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        LD (TmpCol),A
        CALL ReadVars
        LD A,(V_Y)
        OR A
        JR Z,SANone             ; y=0: see README (original check)
        LD A,(V_X)
        LD B,A
        LD A,(TmpCol)
        ADD A,B
        LD B,A
        LD A,(V_Y)
        DEC A
        LD C,A
        CALL ShadowBmpAddr
        INC H
        LD A,(HL)
        OR A
        LD BC,0
        JR Z,SADone
        LD BC,1
        JR SADone
SANone:
        LD BC,0
SADone:
        LD DE,SCREEN_PAD
        CALL PadDE
        POP IY
        POP IX
        POP HL
        POP DE
        RET

AttrYXm1:
        LD A,0
        JR AttrCommon
AttrYXp2:
        LD A,1
        JR AttrCommon
AttrYp1Xm1:
        LD A,2
        JR AttrCommon
AttrYp1Xp2:
        LD A,3
AttrCommon:
        PUSH DE
        PUSH HL
        PUSH IX
        PUSH IY
        LD (TmpCol),A
        CALL ReadVars
        LD A,(V_Y)
        LD C,A
        LD A,(TmpCol)
        BIT 1,A
        JR Z,ACRow
        INC C
ACRow:
        LD A,(V_X)
        LD B,A
        LD A,(TmpCol)
        BIT 0,A
        JR Z,ACLeft
        INC B
        INC B
        JR ACBounds
ACLeft:
        DEC B
ACBounds:
        LD A,B
        CP 32
        JR NC,ACZero            ; col -1/32: ATTR returns 0
        LD A,C
        CP 24
        JR NC,ACZero
        CALL ShadowAttrAddr
        LD A,(HL)
        LD C,A
        LD B,0
        JR ACDone
ACZero:
        LD BC,0
ACDone:
        LD DE,ATTR_PAD
        CALL PadDE
        POP IY
        POP IX
        POP HL
        POP DE
        RET

PadDE:
        LD A,D
        OR E
        RET Z
PadDELoop:
        DEC DE
        LD A,D
        OR E
        JR NZ,PadDELoop
        RET

; ----------------------------------------------------------------------------
; Shadow PRINT channel output.  A = character/control from ROM PRINT.
; Implements the subset of ROM upper-screen PRINT the game uses,
; into the shadow screen: printable ROM/block/UDG glyphs, AT,
; INK/PAPER 0-7, FLASH/BRIGHT/INVERSE 0/1, CR (temporary
; attributes reset to ATTR_P), comma and backspace, wrap at
; column 32.  It is not full ROM PRINT semantics: no scrolling
; (CR clamps at row 23, printing past row 23 is dropped), OVER's
; parameter is consumed and ignored, TAB takes its column from
; the second parameter byte AND 31 (see COParamTab), INK/PAPER
; values above 7 are ignored (no transparent/contrast), and
; other control codes are ignored.  OVER/TAB are unused by the
; game; the divergences above are outside what it prints.
ChannelOut:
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
        LD B,A                  ; B = char
        LD A,(ShCtrlN)
        OR A
        JP NZ,COParam
        LD A,B
        CP 32
        JP NC,COPrint
        CP 13
        JR Z,COCR
        CP 22
        JR Z,COAt
        CP 23
        JR Z,COTab
        CP 16
        JR C,COOther
        CP 22
        JR C,COCtrl1            ; 16-21 INK/PAPER/FLASH/BRIGHT/INV/OVER
COOther:
        CP 6
        JR Z,COComma
        CP 8
        JR Z,COBack
        JP CODone
COCR:
        XOR A
        LD (ShCol),A
        LD (ShInverse),A
        LD A,(ShRow)
        INC A
        CP 24
        JR C,COCRRow
        LD A,23
COCRRow:
        LD (ShRow),A
        LD A,($5C8D)            ; ATTR_P
        LD (ShAttr),A
        JP CODone
COAt:
        LD A,22
        LD (ShCtrl),A
        LD A,2
        LD (ShCtrlN),A
        JP CODone
COTab:
        LD A,23
        LD (ShCtrl),A
        LD A,2
        LD (ShCtrlN),A
        JP CODone
COCtrl1:
        LD (ShCtrl),A
        LD A,1
        LD (ShCtrlN),A
        JP CODone
COComma:
        LD A,(ShCol)
        ADD A,16
        AND $F0
        CP 32
        JR C,COCommaCol
        XOR A
        LD (ShCol),A
        LD A,(ShRow)
        INC A
        LD (ShRow),A
        JP CODone
COCommaCol:
        LD (ShCol),A
        JP CODone
COBack:
        LD A,(ShCol)
        OR A
        JR Z,CODone
        DEC A
        LD (ShCol),A
CODone:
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

COParam:
        DEC A
        LD (ShCtrlN),A
        LD A,(ShCtrl)
        CP 22
        JP Z,COParamAt
        CP 23
        JP Z,COParamTab
        CP 16
        JP Z,COInk
        CP 17
        JP Z,COPaper
        CP 18
        JP Z,COFlash
        CP 19
        JP Z,CObRight
        CP 20
        JP Z,COInverse
        JP CODone               ; OVER: not used by the game
COParamAt:
        LD A,(ShCtrlN)
        OR A
        JR NZ,COAtRow
        ; B = column, ShCtrlP1 = row; ROM PO-AT bounds (error 5)
        LD A,(ShCtrlP1)
        CP 22
        JR NC,COAtError
        LD A,B
        CP 32
        JR NC,COAtError
        LD A,(ShCtrlP1)
        LD (ShRow),A
        LD A,B
        LD (ShCol),A
        JP CODone
COAtRow:
        LD A,B
        LD (ShCtrlP1),A
        JP CODone
COAtError:
        RST 8
        DB 4                    ; 5 Out of screen, as ROM PRINT AT
COParamTab:
        LD A,(ShCtrlN)
        OR A
        JR NZ,CODone            ; first param (low byte) ignored;
                                ; column comes from the second
                                ; (high) byte below, AND 31
        LD A,B
        AND 31
        LD (ShCol),A
        JP CODone
COInk:
        LD A,B
        CP 8
        JR NC,CODone
        LD A,(ShAttr)
        AND $F8
        OR B
        LD (ShAttr),A
        JP CODone
COPaper:
        LD A,B
        CP 8
        JP NC,CODone
        SLA A
        SLA A
        SLA A
        LD B,A
        LD A,(ShAttr)
        AND $C7
        OR B
        LD (ShAttr),A
        JP CODone
COFlash:
        LD A,(ShAttr)
        RES 7,A
        BIT 0,B
        JP Z,COFlashSet
        SET 7,A
COFlashSet:
        LD (ShAttr),A
        JP CODone
CObRight:
        LD A,(ShAttr)
        RES 6,A
        BIT 0,B
        JP Z,CObRightSet
        SET 6,A
CObRightSet:
        LD (ShAttr),A
        JP CODone
COInverse:
        LD A,B
        AND 1
        LD (ShInverse),A
        JP CODone

COPrint:
        LD A,B
        LD (ShCtrlP1),A
        LD A,(ShCol)
        CP 32
        JR C,COPrintCol
        XOR A
        LD (ShCol),A
        LD A,(ShRow)
        INC A
        LD (ShRow),A
COPrintCol:
        LD A,(ShRow)
        CP 24
        JP NC,CODone
        ; glyph source -> HL (or block graphics flag)
        LD A,B
        CP 128
        JR C,COGlyphRom
        CP 144
        JR C,COGlyphBlock
        SUB 144
        LD L,A
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD DE,($5C7B)
        ADD HL,DE
        JR COGlyphReady
COGlyphRom:
        SUB 32
        LD L,A
        LD H,0
        ADD HL,HL
        ADD HL,HL
        ADD HL,HL
        LD DE,$3D00
        ADD HL,DE
        JR COGlyphReady
COGlyphBlock:
        LD HL,0                 ; marker: generate from B
COGlyphReady:
        PUSH HL
        LD A,(ShCol)
        LD B,A
        LD A,(ShRow)
        LD C,A
        CALL ShadowBmpAddr
        EX DE,HL                ; DE = shadow dest
        POP HL
        LD A,H
        OR L
        JR Z,COBlockRows
        LD B,8
COCopyRow:
        LD A,(HL)
        LD C,A
        LD A,(ShInverse)
        OR A
        JR Z,COCopyStore
        LD A,C
        CPL
        LD C,A
COCopyStore:
        LD A,C
        LD (DE),A
        INC HL
        INC D
        DJNZ COCopyRow
        JR COAttr
COBlockRows:
        ; B still holds char? B was overwritten with col above; the
        ; char was saved in ShCtrlP1 by COPrint entry path below.
        LD A,(ShCtrlP1)
        SUB 128
        LD C,A                  ; quadrant bits
        LD B,8
COBlockRow:
        PUSH DE
        XOR A
        LD A,B
        CP 5
        JR C,COBlockBottom
        BIT 1,C                 ; top-left
        JR Z,COBlockTR
        LD A,$F0
COBlockTR:
        BIT 0,C                 ; top-right
        JR Z,COBlockStore
        OR $0F
        JR COBlockStore
COBlockBottom:
        BIT 3,C                 ; bottom-left
        JR Z,COBlockBR
        LD A,$F0
COBlockBR:
        BIT 2,C                 ; bottom-right
        JR Z,COBlockStore
        OR $0F
COBlockStore:
        POP DE
        LD (DE),A
        INC D
        DJNZ COBlockRow
COAttr:
        LD A,(ShCol)
        LD B,A
        LD A,(ShRow)
        LD C,A
        CALL ShadowAttrAddr
        LD A,(ShAttr)
        LD (HL),A
        LD A,(ShCol)
        INC A
        LD (ShCol),A
        JP CODone
