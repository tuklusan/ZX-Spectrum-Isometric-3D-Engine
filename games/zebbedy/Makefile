PASMO ?= pasmo
ROM ?= 48.rom
ORIGINAL ?= Zebbedy.tap
# audit.py reads ROM from the environment; export the make
# variable so `make test ROM=/path/to/48.rom` reaches it.
export ROM
# ORIGINAL (and ROM, where used) may contain spaces: escaped for
# prerequisites, quoted in recipes.  PASMO is a command or path
# without spaces.
empty :=
space := $(empty) $(empty)
ORIGINAL_PREREQ := $(subst $(space),\ ,$(ORIGINAL))

all: build/zebbedy-isometric-48k.tap

build/iso_renderer.bin build/iso_renderer.sym: src/iso_renderer.asm $(wildcard adapter/*.asm ../../engine/*.asm)
	mkdir -p build
	$(PASMO) src/iso_renderer.asm build/iso_renderer.bin build/iso_renderer.sym

build/modified-basic.bin build/graphics.bin build/zebcode-patched.bin build/patches.txt build/basic-proglen.txt: tools/make_patched.py $(ORIGINAL_PREREQ) FORCE
	mkdir -p build
	python3 tools/make_patched.py "$(ORIGINAL)"

build/zebbedy-isometric-48k.tap: build/iso_renderer.bin build/modified-basic.bin build/graphics.bin build/zebcode-patched.bin build/basic-proglen.txt tools/make_tap.py
	python3 tools/make_tap.py

test: all
	python3 tools/audit.py "$(ORIGINAL)" build/zebbedy-isometric-48k.tap

clean:
	rm -f build/iso_renderer.bin build/iso_renderer.sym
	rm -f build/modified-basic.bin build/graphics.bin build/zebcode-patched.bin
	rm -f build/patches.txt build/basic-proglen.txt
	rm -f build/zebbedy-isometric-48k.tap
	rm -rf build/audit-shots

FORCE:
.PHONY: all test clean FORCE
