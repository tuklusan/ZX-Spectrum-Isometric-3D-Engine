PASMO ?= pasmo
ROM ?= 48.rom
ORIGINAL ?= HungryHorace.tzx
# ORIGINAL (and ROM, where used) may contain spaces: escaped for
# prerequisites, quoted in recipes.  PASMO is a command or path
# without spaces.
empty :=
space := $(empty) $(empty)
ORIGINAL_PREREQ := $(subst $(space),\ ,$(ORIGINAL))

all: build/hungry-horace-isometric-48k.tap build/hungry-horace-isometric-48k.sna

# Build inputs extracted/generated from the user-supplied original
# tape; never committed (see README "Building").
# Note: make_backgrounds.py also rewrites the park stream-address
# operands in adapter/hungry_horace_hooks.asm in place.
analysis/code.bin analysis/screen.scr: tools/extract_original.py $(ORIGINAL_PREREQ) FORCE
	python3 tools/extract_original.py "$(ORIGINAL)"

src/backgrounds.bin: analysis/code.bin tools/make_backgrounds.py
	python3 tools/make_backgrounds.py

build/iso_renderer.bin build/iso_renderer.sym: src/iso_renderer.asm src/backgrounds.bin $(wildcard ../../engine/*.asm adapter/*.asm)
	mkdir -p build
	$(PASMO) src/iso_renderer.asm build/iso_renderer.bin build/iso_renderer.sym

build/original-patched.bin: analysis/code.bin build/iso_renderer.sym tools/make_patched.py
	python3 tools/make_patched.py

build/hungry-horace-isometric-48k.tap build/hungry-horace-isometric-48k.sna: build/original-patched.bin build/iso_renderer.bin analysis/screen.scr tools/make_tap.py
	python3 tools/make_tap.py

analysis/orig_harness: tools/orig_harness.c
	gcc -O2 -o analysis/orig_harness tools/orig_harness.c -lz80ex

test: all analysis/orig_harness
	RENDERER=build/iso_renderer.bin ./analysis/orig_harness "$(ROM)" analysis/screen.scr build/original-patched.bin 900 analysis/iso-play.ppm "10-12:ANY;100-500:P;501-700:Q;701-900:P"

clean:
	rm -f build/iso_renderer.bin build/iso_renderer.sym build/original-patched.bin
	rm -f build/hungry-horace-isometric-48k.tap build/hungry-horace-isometric-48k.sna
	rm -f analysis/code.bin analysis/screen.scr analysis/orig_harness
	rm -f analysis/*.ppm
	rm -f src/backgrounds.bin
	-rmdir analysis 2>/dev/null

FORCE:
.PHONY: all test clean FORCE
