; ============================================================================
; Adapter template for the generic isometric engine (see ../doc/API.md).
; Copy this file, set configuration, implement every callback, then
; include engine files in your main assembly in this order:
;   config, adapter hooks, iso_decompress_cache, adapter frame,
;   iso_render_dynamic, adapter state, iso_coords, adapter objects,
;   iso_objects_sprites, adapter tiles, iso_pattern_screen,
;   iso_intro + vga_font (optional intro), adapter data
; ============================================================================

; --- Configuration (adjust addresses/counts to host game) -------------------
;        ORG $9B00
;BG_BMP            EQU $B000    ; bitmap bases (BG_BMP,
;ISO_SCREEN_BMP, DestBase) must be 256-byte page-aligned:
;ScreenAddr uses only DestBase's high byte (see ../doc/API.md)
;BG_ATTR           EQU $C800
;TILE_STATE        EQU $CB00
;OBJ_PREV          EQU $CE00
;OBJ_CUR           EQU $CF00
;ISO_MAX_OBJECTS   EQU 7
;ISO_OBJECT_SIZE   EQU 16
;ISO_SPRITE_CACHE  EQU $D000
;ISO_SPRITE_TABLE  EQU $0000    ; contiguous 32-byte 16x16 sprites
;ISO_SPRITE_COUNT  EQU 1        ; must be >= 1 (DJNZ cache loop)
;ISO_SCREEN_BMP    EQU $4000
;ISO_SCREEN_ATTR   EQU $5800
;ISO_ORIGIN_X      EQU 124
;ISO_ORIGIN_Y      EQU 26

; --- Required adapter callbacks ---------------------------------------------
; BuildObjects: fill fixed OBJ_CUR slots from host state via
;   AddObject (slot identity must be stable frame to frame).
;   Clear OBJ_CUR (or set visible=0) for unused slots first;
;   set AddSlot/AddType/AddX/AddY/AddSprite/AddAttr per object
;   and ObjCurCount.
;BuildObjects:
;        RET

; UpdateTiles: detect tile-map changes vs TILE_STATE copy, redraw
;   background cells, set ForceDynamic=1 when objects must redraw.
;UpdateTiles:
;        RET

; StateChecksum: compute a cheap hash of all visible host
;   state and store it in (StateSum). Unchanged checksum (and
;   ForceDynamic=0) skips the frame render entirely.
;StateChecksum:
;        LD HL,0
;        LD (StateSum),HL
;        RET

; UpdateHud: copy HUD from shadow screen to real screen if changed.
;UpdateHud:
;        RET

; AdapterExtraSprites: cache non-table sprites via CacheOneSprite.
;AdapterExtraSprites:
;        RET

; AdapterSpriteIndex: HL = sprite source ptr -> HL = cache index.
;   DrawSprite saves IX/IY around this call, so it may clobber
;   them; scene/frame/delay hooks must still preserve the host
;   game's IX/IY and shadow registers across engine calls.
;AdapterSpriteIndex:
;        RET

; --- Required adapter state variables ---------------------------------------
; The engine references these; define them in adapter data:
;AddSlot/AddType/AddX/AddY/AddAttr: DB 0   ; AddObject inputs
;AddSprite:      DW 0
;ObjCurCount:    DB 0
;ObjPrevCount:   DB 0
;ForceDynamic:   DB 0        ; 1 = render despite unchanged checksum
;HudForce:       DB 1        ; adapter convention only (example
;                            ; ports force HUD redraw with it);
;                            ; not referenced by the engine
;StateSum:       DW 0
;PrevStateSum:   DW $FFFF
;IsoCostUnits:   DW 0        ; renderer cost for delay hook
;SpriteCacheBuilt: DB 0
;CacheSrc:       DW 0
;CacheDst:       DW 0
;DestBase:       DW $4000    ; pattern/screen destination bitmap
;                            ; (page-aligned, low byte $00)
;DestAttr:       DW $5800    ; pattern/screen destination attributes
;PatPtr:         DW 0        ; PatternBlit inputs (if included):
;PatLeft/PatTop/PatRows/PatRow: DB 0
;PatMode:        DB 0        ; 0 = fast OR, nonzero = slow clear-only
;PatDest:        DW 0
;SprByte0/SprByte1: DB 0     ; sprite cache/pattern row bytes
;SprSrcPtr:      DW 0        ; DrawSprite cache source pointer
;                            ; (plus any SprMask* your own
;                            ; adapter cache code uses)
;RectRow:        DB 0
;AnyChanged:     DB 0
;BestDepth:      DB 0
;BestObj:        DW 0
;TmpPtr:         DW 0
;SortPasses:     DB 0        ; required if iso_objects_sprites.asm
;                            ; is included (it always assembles
;                            ; SortObjects, which references it),
;                            ; even if SortObjects is never called

; --- Required adapter hooks ---------------------------------------------------
; SceneDrawHook: build the static background buffer (RLE stream
;   in HL + EngineDecompress for the $B000/$C800/$CB00 layout,
;   or runtime-built), copy BG_BMP/BG_ATTR to screen, clear OBJ_PREV,
;   ObjPrevCount=ObjCurCount=0, ForceDynamic=1 (and HudForce=1
;   if your adapter uses that convention).
; FrameHook: CALL RenderDynamic, then jump to host delay/sound code.
; DelayHook: BC = host delay count; subtract (IsoCostUnits);
;   RET immediately if <= 0, else jump to host delay loop.
