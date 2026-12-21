PASMO ?= pasmo
ORIGINAL ?= Zebbedy.tap

all: build/zebbedy-isometric-48k.tap

build/iso_renderer.bin build/iso_renderer.sym: src/iso_renderer.asm $(wildcard adapter/*.asm ../../engine/*.asm)
	mkdir -p build
	$(PASMO) src/iso_renderer.asm build/iso_renderer.bin build/iso_renderer.sym

build/modified-basic.bin build/graphics.bin build/zebcode-patched.bin build/patches.txt build/basic-proglen.txt: tools/make_patched.py $(ORIGINAL) FORCE
	mkdir -p build
	python3 tools/make_patched.py $(ORIGINAL)

build/zebbedy-isometric-48k.tap: build/iso_renderer.bin build/modified-basic.bin build/graphics.bin build/zebcode-patched.bin build/basic-proglen.txt tools/make_tap.py
	python3 tools/make_tap.py

test: all
	python3 tools/audit.py $(ORIGINAL) build/zebbedy-isometric-48k.tap

clean:
	rm -f build/iso_renderer.bin build/iso_renderer.sym
	rm -f build/modified-basic.bin build/graphics.bin build/zebcode-patched.bin
	rm -f build/patches.txt build/basic-proglen.txt
	rm -f build/zebbedy-isometric-48k.tap

FORCE:
.PHONY: all test clean FORCE
