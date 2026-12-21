; Zebbedy isometric renderer: generic engine + Zebbedy adapter.
; See ../../doc/API.md (from games/zebbedy/) for the engine contract.  No engine files
; are modified for this port.
        INCLUDE "adapter/zebbedy_config.asm"
        INCLUDE "adapter/zebbedy_hooks.asm"
        INCLUDE "../../engine/iso_decompress_cache.asm"
        INCLUDE "adapter/zebbedy_objects.asm"
        INCLUDE "../../engine/iso_render_dynamic.asm"
        INCLUDE "adapter/zebbedy_tiles.asm"
        INCLUDE "../../engine/iso_coords.asm"
        INCLUDE "../../engine/iso_objects_sprites.asm"
        INCLUDE "../../engine/iso_pattern_screen.asm"
        INCLUDE "../../engine/iso_intro.asm"
        INCLUDE "adapter/zebbedy_data.asm"
