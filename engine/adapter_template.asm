; ============================================================================
; Adapter template for the generic isometric engine (see API.md).
; Copy this file, set configuration, implement every callback, then
; include engine files in your main assembly in this order:
;   config, adapter hooks, iso_decompress_cache, adapter frame,
;   iso_render_dynamic, adapter state, iso_coords, adapter objects,
;   iso_objects_sprites, adapter tiles, iso_pattern_screen, adapter data
; ============================================================================

; --- Configuration (adjust addresses/counts to host game) -------------------
;        ORG $9B00
;BG_BMP            EQU $B000
;BG_ATTR           EQU $C800
;TILE_STATE        EQU $CB00
;OBJ_PREV          EQU $CE00
;OBJ_CUR           EQU $CF00
;ISO_MAX_OBJECTS   EQU 7
;ISO_OBJECT_SIZE   EQU 16
;ISO_SPRITE_CACHE  EQU $D000
;ISO_SPRITE_TABLE  EQU $0000    ; contiguous 32-byte 16x16 sprites
;ISO_SPRITE_COUNT  EQU 0
;ISO_SCREEN_BMP    EQU $4000
;ISO_SCREEN_ATTR   EQU $5800
;ISO_ORIGIN_X      EQU 124
;ISO_ORIGIN_Y      EQU 26

; --- Required adapter callbacks ---------------------------------------------
; BuildObjects: fill OBJ_CUR slots from host state via AddObject.
;   Set AddSlot/AddType/AddX/AddY/AddSprite/AddAttr per object,
;   set ObjCurCount. Invisible objects: skip or visible=0.
;BuildObjects:
;        RET

; UpdateTiles: detect tile-map changes vs TILE_STATE copy, redraw
;   background cells, set ForceDynamic=1 when objects must redraw.
;UpdateTiles:
;        RET

; StateChecksum: HL = cheap hash of all visible host state.
;   Unchanged checksum skips frame render entirely.
;StateChecksum:
;        LD HL,0
;        RET

; UpdateHud: copy HUD from shadow screen to real screen if changed.
;UpdateHud:
;        RET

; AdapterExtraSprites: cache non-table sprites via CacheOneSprite.
;AdapterExtraSprites:
;        RET

; AdapterSpriteIndex: HL = sprite source ptr -> HL = cache index.
;AdapterSpriteIndex:
;        RET

; --- Required adapter hooks ---------------------------------------------------
; SceneDrawHook: select RLE background stream in HL, CALL
;   EngineDecompress, copy BG_BMP/BG_ATTR to screen, clear OBJ_PREV,
;   ObjPrevCount=ObjCurCount=0, ForceDynamic=1, HudForce=1.
; FrameHook: CALL RenderDynamic, then jump to host delay/sound code.
; DelayHook: BC = host delay count; subtract (IsoCostUnits);
;   RET immediately if <= 0, else jump to host delay loop.
