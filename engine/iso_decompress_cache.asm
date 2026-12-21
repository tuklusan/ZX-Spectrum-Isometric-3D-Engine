; EngineDecompress: HL = RLE stream -> BG_BMP..$CB00 (6912 bytes;
; requires BG_BMP=$B000, BG_ATTR=$C800, TILE_STATE=$CB00 layout)
; RLE: control 0..127 literal run (n+1); 128..255 repeat next byte (n-125)
EngineDecompress:
        LD DE,BG_BMP
DBLoop:
        LD A,D
        CP $CB                  ; dest end $CB00 (tile state)
        RET Z
        LD A,(HL)
        INC HL
        BIT 7,A
        JR NZ,DBRepeat
        INC A
        LD B,0
        LD C,A
        LDIR
        JR DBLoop
DBRepeat:
        SUB 125
        LD B,A
        LD A,(HL)
        INC HL
DBRepeatLoop:
        LD (DE),A
        INC DE
        DJNZ DBRepeatLoop
        JR DBLoop

BuildSpriteCache:
        LD A,(SpriteCacheBuilt)
        OR A
        RET NZ
        LD A,1
        LD (SpriteCacheBuilt),A
        LD HL,ISO_SPRITE_TABLE
        LD (CacheSrc),HL
        LD HL,ISO_SPRITE_CACHE
        LD (CacheDst),HL
        LD B,ISO_SPRITE_COUNT
BSCSprite:
        PUSH BC
        CALL CacheOneSprite
        LD HL,(CacheSrc)
        LD BC,32
        ADD HL,BC
        LD (CacheSrc),HL
        POP BC
        DJNZ BSCSprite
        JP AdapterExtraSprites   ; adapter caches any non-table sprites
CacheOneSprite:
        ; phase 0: 16 rows x 2 bytes
        XOR A
        LD (RectRow),A
COSRow0:
        CALL CacheRowBytes
        LD HL,(CacheDst)
        LD A,(SprByte0)
        LD (HL),A
        INC HL
        LD A,(SprByte1)
        LD (HL),A
        INC HL
        LD (CacheDst),HL
        LD A,(RectRow)
        INC A
        LD (RectRow),A
        CP 16
        JR C,COSRow0
        ; phase 4: 16 rows x 3 bytes
        XOR A
        LD (RectRow),A
COSRow4:
        CALL CacheRowBytes
        LD HL,(CacheDst)
        LD A,(SprByte0)
        SRL A
        SRL A
        SRL A
        SRL A
        LD (HL),A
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
        LD (HL),A
        INC HL
        LD A,(SprByte1)
        SLA A
        SLA A
        SLA A
        SLA A
        LD (HL),A
        INC HL
        LD (CacheDst),HL
        LD A,(RectRow)
        INC A
        LD (RectRow),A
        CP 16
        JR C,COSRow4
        RET
CacheRowBytes:
        LD A,(RectRow)
        CP 8
        JR C,CRBTop
        SUB 8
        ADD A,16
CRBTop:
        LD E,A
        LD D,0
        LD HL,(CacheSrc)
        ADD HL,DE
        LD A,(HL)
        LD (SprByte0),A
        LD DE,8
        ADD HL,DE
        LD A,(HL)
        LD (SprByte1),A
        RET

