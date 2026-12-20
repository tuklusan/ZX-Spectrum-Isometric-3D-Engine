PASMO ?= pasmo
ROM ?= /usr/share/spectrum-roms/opense.rom

all: build/hungry-horace-isometric-48k.tap build/hungry-horace-isometric-48k.sna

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
	RENDERER=build/iso_renderer.bin ./analysis/orig_harness $(ROM) analysis/screen.scr build/original-patched.bin 900 analysis/iso-play.ppm "10-12:ANY;100-500:P;501-700:Q;701-900:P"

clean:
	rm -f build/iso_renderer.bin build/iso_renderer.sym build/original-patched.bin
	rm -f build/hungry-horace-isometric-48k.tap build/hungry-horace-isometric-48k.sna
