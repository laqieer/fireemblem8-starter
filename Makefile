# fireemblem8-starter — Modern arm-none-eabi GCC/AAPCS GBA game template

.DEFAULT_GOAL := all

ifeq ($(OS),Windows_NT)
  EXE := .exe
else
  EXE :=
endif

UNAME := $(shell uname)
TOOLCHAIN ?= $(DEVKITARM)
PREFIX ?= arm-none-eabi-
export PATH := $(TOOLCHAIN)/bin:$(PATH)

ifeq ($(UNAME),Darwin)
  SHELL := env PATH=$(PATH) /bin/bash
endif

comma := ,
empty :=
space := $(empty) $(empty)

AS      := $(PREFIX)as$(EXE)
LD      := $(PREFIX)ld$(EXE)
OBJCOPY := $(PREFIX)objcopy$(EXE)
PYTHON  ?= python3
ASFLAGS := -mcpu=arm7tdmi -mthumb-interwork -I include

# Host asset/build tools (auto-built on demand if missing)
BIN2C      := tools/bin2c/bin2c$(EXE)
GBAGFX     := tools/gbagfx/gbagfx$(EXE)
SCANINC    := tools/scaninc/scaninc$(EXE)
AIF2PCM    := tools/aif2pcm/aif2pcm$(EXE)
MID2AGB    := tools/mid2agb/mid2agb$(EXE)
TEXTENCODE := tools/textencode/textencode$(EXE)
JSONPROC   := tools/jsonproc/jsonproc$(EXE)
PREPROC    := tools/preproc/preproc$(EXE)
FETSATOOL  := scripts/gfxtools/tsa_generator.py
TMAP2TSA   := scripts/tmap2tsa.py
MARTOMAP   := scripts/mar_to_map.py
PAL2GBAPAL := $(GBAGFX)

# Optional local untracked override fragment (config.local.mk)
LOCAL_CONFIG_MK ?= config.local.mk
-include $(wildcard $(LOCAL_CONFIG_MK))
include config.mk

export FE8_ITEM_ID_CAP

DATA_SRC_SUBDIR := src/data
SAMPLE_SUBDIR := sound/direct_sound_samples
MID_SUBDIR := sound/songs/midi
MAP_LAYOUT_SUBDIR := graphics/map/layout
DEPS_DIR := .dep
BANIM_OBJECT := banim/data_banim.o
AUTO_GEN_TARGETS :=

include generated_data.mk
include localization.mk

# Static non-C assembly (map/ui/worldmap data and sound tables) and MIDI songs
DATA_SRC_S_FILES := $(wildcard \
	src/data/map/*.s \
	src/data/unit_icon/*.s \
	src/data/banim/*.s \
	src/data/mapanim/*.s \
	src/data/menu/*.s \
	src/data/ending/*.s \
	src/data/worldmap/*.s \
	src/data/ui/*.s)
SOUND_S_FILES := $(wildcard sound/*.s sound/songs/*.s sound/songs/mml/*.s sound/voicegroups/*.s)
STATIC_ASM_OBJECTS := $(DATA_SRC_S_FILES:.s=.o) $(SOUND_S_FILES:.s=.o)
MID_FILES := $(wildcard $(MID_SUBDIR)/*.mid)
MID_OBJECTS := $(MID_FILES:.mid=.o)

include modern.mk
include assets.mk

# --- Primary author-facing targets ------------------------------------------
.PHONY: all release debug check tools clean_fast clean distclean FORCE

all: release

release: tools
	+$(MAKE) --no-print-directory expansion-modern-rom MODERN_CONFIG=release

debug: tools
	+$(MAKE) --no-print-directory expansion-modern-rom MODERN_CONFIG=debug

check: tools
	+$(MAKE) --no-print-directory expansion-modern-rom budget-check MODERN_CONFIG=release
	@if [ -d .git ] && git rev-parse --verify HEAD >/dev/null 2>&1; then \
		$(PYTHON) scripts/artifact_guard.py --revision HEAD; \
	fi
	@printf 'All starter build & sanity checks passed.\n'

tools:
	@$(MAKE) -f make_tools.mk

FORCE:

# Auto-build individual host tools when missing on a clean checkout
$(BIN2C):
	@$(MAKE) -C tools/bin2c
$(GBAGFX):
	@$(MAKE) -C tools/gbagfx
$(SCANINC):
	@$(MAKE) -C tools/scaninc
$(AIF2PCM):
	@$(MAKE) -C tools/aif2pcm
$(MID2AGB):
	@$(MAKE) -C tools/mid2agb
$(TEXTENCODE):
	@$(MAKE) -C tools/textencode
$(JSONPROC):
	@$(MAKE) -C tools/jsonproc
$(PREPROC):
	@$(MAKE) -C tools/preproc

# --- Text table processing (texts/texts.txt -> src/msg_data.c + msg.h) ------
TEXT_DIR := texts
TEXT_TOOLS := scripts/texttools
TEXT_PROCESS := $(PYTHON) $(TEXT_TOOLS)/textprocess.py
TEXT_MAIN := $(TEXT_DIR)/texts.txt
TEXT_DEFS := $(TEXT_DIR)/textdefs.txt
TEXT_SRC  := $(TEXT_MAIN) $(shell find $(TEXT_DIR) -maxdepth 2 -type f -name "*.txt")
TEXT_HEADER := include/constants/msg.h
MSG_LIST    := src/msg_data.c
TEXT_STAMP  := $(DEPS_DIR)/textprocess.stamp
TEXT_INPUTS := $(TEXT_SRC) $(TEXT_DEFS) $(TEXT_TOOLS)/textprocess.py $(TEXT_TOOLS)/huffman.py

$(MSG_LIST) $(TEXT_HEADER) $(TEXT_STAMP) &: $(TEXT_INPUTS)
	@mkdir -p "$(DEPS_DIR)"
	$(TEXT_PROCESS) "$(TEXT_MAIN)" "$(TEXT_DEFS)" "$(MSG_LIST)" "$(TEXT_HEADER)" utf8 --grammar native
	@touch "$(TEXT_STAMP)"

# --- Graphics, audio, map, and JSON asset rules -----------------------------
include graphics_file_rules.mk
include graphics/banim/assets/img/banim_img_rules.mk
include songs.mk
include json_data_rules.mk

%.s: ;
%.png: ;
%.pal: ;
%.aif: ;

%.1bpp: %.png | $(GBAGFX) ; $(GBAGFX) $< $@
%.4bpp: %.png | $(GBAGFX) ; $(GBAGFX) $< $@
%.8bpp: %.png | $(GBAGFX) ; $(GBAGFX) $< $@
%.gbapal: %.pal | $(GBAGFX) ; $(PAL2GBAPAL) $< $@
%.gbapal: %.png | $(GBAGFX) ; $(GBAGFX) $< $@
%.lz: % | $(GBAGFX) ; $(GBAGFX) $< $@ $(LZ_FLAGS)
graphics/banim/dragonfx/Img_DemonLightSprites_087A5BA4.4bpp.lz: LZ_FLAGS := -mindist 3
graphics/banim/dragonfx/Img_DemonLightSprites_087A5E9C.4bpp.lz: LZ_FLAGS := -mindist 3
graphics/misc/opinfo_letter/%.4bpp.lz: LZ_FLAGS := -mindist 2
graphics/banim/misc/Tsa_080E1184.tsa.lz: LZ_FLAGS := -mindist 1
graphics/misc/Img_PlayerRankFog.4bpp.lz: LZ_FLAGS := -mindist 2
graphics/titlescreen/title_dragon_foreground.map.bin.lz: LZ_FLAGS := -mindist 1
%.rl: % | $(GBAGFX) ; $(GBAGFX) $< $@
%.fk: % ; ./scripts/compressor.py $< fk
%.bin: %.mar ; $(MARTOMAP) $< $@
sound/%.bin: sound/%.aif | $(AIF2PCM) ; $(AIF2PCM) $< $@
%.lz: $(MAP_LAYOUT_SUBDIR)/%.bin | $(GBAGFX) ; $(GBAGFX) $< $@

%.4bpp.h: %.4bpp | $(BIN2C)
	$(BIN2C) $< $(subst .,_,$(notdir $<)) | sed 's/^const //' > $@

%.feimg1.bin %.fetsa1.bin: %.png
	$(FETSATOOL) $< $*.feimg1.bin $*.fetsa1.bin
%.feimg2.bin %.fetsa2.bin: %.png
	$(FETSATOOL) $< $*.feimg2.bin $*.fetsa2.bin
%.feimg3.bin %.fetsa3.bin: %.png
	$(FETSATOOL) $< $*.feimg3.bin $*.fetsa3.bin
%.feimg4.bin %.fetsa4.bin: %.png
	$(FETSATOOL) $< $*.feimg4.bin $*.fetsa4.bin

# Battle animation packing
$(BANIM_OBJECT): $(shell $(PYTHON) scripts/arm_compressing_linker.py -t linker_script_banim.txt -m) $(ASSET_BANIM_COMBINED_LINKER_SCRIPT) $(GBAGFX)
	$(PYTHON) scripts/arm_compressing_linker.py -o $@ -t $(ASSET_BANIM_COMBINED_LINKER_SCRIPT) -b 0x8c02000 -l $(LD) --objcopy $(OBJCOPY) -c ./scripts/compressor.py

%_modes.bin: %_motion.o
	$(OBJCOPY) -O binary -j .data.modes $< $@
%_oam_l.bin: %_motion.o
	$(OBJCOPY) -O binary -j .data.oam_l $< $@
%_oam_r.bin: %_motion.o
	$(OBJCOPY) -O binary -j .data.oam_r $< $@

graphics/map/%.bin: graphics/map/%.S graphics/map/tile_config.inc
	$(AS) $(ASFLAGS) -g $< -o $(@:.bin=.o)
	$(OBJCOPY) -O binary $(@:.bin=.o) $@

# Assemble static data & sound .s files with scaninc asset dependency tracking
ifeq (,$(filter $(MODERN_CLEAN_GOALS),$(MAKECMDGOALS)))
src/data/%.o: data_dep = $(shell [ -x "$(SCANINC)" ] && "$(SCANINC)" -I include -I "" $(patsubst %.o,%.s,$@))
sound/%.o:    data_dep = $(shell [ -x "$(SCANINC)" ] && "$(SCANINC)" -I include -I "" $(patsubst %.o,%.s,$@))
banim/%.o:    data_dep = $(shell [ -x "$(SCANINC)" ] && "$(SCANINC)" -I include -I "" $(patsubst %.o,%.s,$@))
endif

.SECONDEXPANSION:
$(STATIC_ASM_OBJECTS): %.o: %.s $(SCANINC) $$(data_dep)
	$(AS) $(ASFLAGS) -g $< -o $@

banim/%.o: banim/%.s $(SCANINC) $$(data_dep)
	$(AS) $(ASFLAGS) -g $< -o $@

# Clean targets
CLEAN_DIRS := $(DEPS_DIR) $(MODERN_BUILD_ROOT)
CLEAN_BINS := graphics/statscreen/*.bin $(SAMPLE_SUBDIR)/*.bin $(MAP_LAYOUT_SUBDIR)/*.bin graphics/map/*TileConfiguration*.bin $(AUTO_GEN_TARGETS)
CLEAN_SONGS := $(MID_SUBDIR)/*.s

clean_fast:
	$(RM) -rf $(CLEAN_DIRS)
	$(RM) -f $(CLEAN_BINS) $(CLEAN_SONGS) $(MSG_LIST) $(STATIC_ASM_OBJECTS) $(MID_OBJECTS) graphics/*.h
	@find . \( -iname '*.o' -o -iname '*.obj' -o -iname '*.feimg*.bin' -o -iname '*.fetsa*.bin' -o -iname '*.1bpp' -o -iname '*.4bpp' -o -iname '*.8bpp' -o -iname '*.gbapal' -o -iname '*.lz' -o -iname '*.fk' \) -not -path './banim/*' -delete

clean: clean_fast
	$(RM) -f banim/*.bin banim/*.o banim/*.lz banim/*.bak

distclean: clean
	$(RM) -f "$(LOCAL_CONFIG_MK)"

.SECONDARY:
