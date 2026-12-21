; Hungry Horace isometric renderer: generic engine + HH adapter.
; See ../../doc/API.md (from games/hungry-horace/) for the engine contract.
        INCLUDE "adapter/hungry_horace_config.asm"
        INCLUDE "adapter/hungry_horace_hooks.asm"
        INCLUDE "../../engine/iso_decompress_cache.asm"
        INCLUDE "adapter/hungry_horace_frame.asm"
        INCLUDE "../../engine/iso_render_dynamic.asm"
        INCLUDE "adapter/hungry_horace_state.asm"
        INCLUDE "../../engine/iso_coords.asm"
        INCLUDE "adapter/hungry_horace_objects.asm"
        INCLUDE "../../engine/iso_objects_sprites.asm"
        INCLUDE "adapter/hungry_horace_tiles.asm"
        INCLUDE "../../engine/iso_pattern_screen.asm"
        INCLUDE "adapter/hungry_horace_data.asm"
