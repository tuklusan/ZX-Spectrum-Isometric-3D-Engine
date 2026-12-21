PASMO ?= pasmo
ORIGINAL ?= UFO.tap

all: build/ufo-isometric-48k.tap

build/iso_renderer.bin build/iso_renderer.sym: src/iso_renderer.asm $(wildcard adapter/*.asm ../../engine/*.asm)
	mkdir -p build
	$(PASMO) src/iso_renderer.asm build/iso_renderer.bin build/iso_renderer.sym

build/ufo-code-patched.bin build/patches.txt: tools/make_patched.py build/iso_renderer.sym $(ORIGINAL) FORCE
	python3 tools/make_patched.py $(ORIGINAL)

build/ufo-isometric-48k.tap: build/iso_renderer.bin build/ufo-code-patched.bin tools/make_tap.py
	python3 tools/make_tap.py

test: all
	python3 tools/audit.py $(ORIGINAL) build/ufo-isometric-48k.tap

clean:
	rm -f build/iso_renderer.bin build/iso_renderer.sym
	rm -f build/ufo-code-patched.bin build/patches.txt
	rm -f build/ufo-isometric-48k.tap

FORCE:
.PHONY: all test clean FORCE
