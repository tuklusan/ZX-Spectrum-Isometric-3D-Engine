; UFO isometric renderer: generic engine + UFO adapter.
; See ../../doc/API.md (from games/ufo/) for the engine contract.  No engine files
; are modified for this port.
        INCLUDE "adapter/ufo_config.asm"
        INCLUDE "adapter/ufo_hooks.asm"
        INCLUDE "adapter/ufo_objects.asm"
        INCLUDE "../../engine/iso_decompress_cache.asm"
        INCLUDE "../../engine/iso_render_dynamic.asm"
        INCLUDE "adapter/ufo_tiles.asm"
        INCLUDE "../../engine/iso_coords.asm"
        INCLUDE "../../engine/iso_objects_sprites.asm"
        INCLUDE "../../engine/iso_pattern_screen.asm"
        INCLUDE "../../engine/iso_intro.asm"
        INCLUDE "adapter/ufo_data.asm"
