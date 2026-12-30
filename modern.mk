# Modern arm-none-eabi GCC/AAPCS build rules for fireemblem8-starter.

MODERN_CONFIG ?= release
MODERN_ABI := aapcs
MODERN_ROM_SIZE ?= 16M
MODERN_TEXT_SHIFT ?= 0

ifeq (,$(filter $(MODERN_CONFIG),debug release))
  $(error modern.mk: unsupported MODERN_CONFIG '$(MODERN_CONFIG)'; expected debug or release)
endif

ifeq ($(MODERN_ROM_SIZE),16M)
  MODERN_ROM_SIZE_BYTES := 0x01000000
  MODERN_PAD_TO := 0x09000000
else ifeq ($(MODERN_ROM_SIZE),32M)
  MODERN_ROM_SIZE_BYTES := 0x02000000
  MODERN_PAD_TO := 0x0A000000
else
  $(error modern.mk: unsupported MODERN_ROM_SIZE '$(MODERN_ROM_SIZE)'; expected 16M or 32M)
endif

MODERN_TOOLCHAIN_ROOT ?=
MODERN_BINUTILS_DIR ?=

ifeq ($(origin MODERN_NEWLIB_INCLUDE),undefined)
  ifneq ($(wildcard /usr/include/newlib/stdlib.h),)
    MODERN_NEWLIB_INCLUDE := /usr/include/newlib
  else
    MODERN_NEWLIB_INCLUDE :=
  endif
endif

ifeq ($(MODERN_TOOLCHAIN_ROOT),)
  MODERN_CC ?= $(PREFIX)gcc$(EXE)
  MODERN_LD ?= $(PREFIX)ld$(EXE)
  MODERN_OBJCOPY ?= $(PREFIX)objcopy$(EXE)
  MODERN_OBJDUMP ?= $(PREFIX)objdump$(EXE)
  MODERN_READELF ?= $(PREFIX)readelf$(EXE)
  MODERN_NM ?= $(PREFIX)nm$(EXE)
  MODERN_SIZE ?= $(PREFIX)size$(EXE)
else
  MODERN_CC ?= $(MODERN_TOOLCHAIN_ROOT)/bin/$(PREFIX)gcc$(EXE)
  MODERN_LD ?= $(MODERN_TOOLCHAIN_ROOT)/bin/$(PREFIX)ld$(EXE)
  MODERN_OBJCOPY ?= $(MODERN_TOOLCHAIN_ROOT)/bin/$(PREFIX)objcopy$(EXE)
  MODERN_OBJDUMP ?= $(MODERN_TOOLCHAIN_ROOT)/bin/$(PREFIX)objdump$(EXE)
  MODERN_READELF ?= $(MODERN_TOOLCHAIN_ROOT)/bin/$(PREFIX)readelf$(EXE)
  MODERN_NM ?= $(MODERN_TOOLCHAIN_ROOT)/bin/$(PREFIX)nm$(EXE)
  MODERN_SIZE ?= $(MODERN_TOOLCHAIN_ROOT)/bin/$(PREFIX)size$(EXE)
endif

MODERN_BINUTILS_FLAG = $(if $(MODERN_BINUTILS_DIR),"-B$(MODERN_BINUTILS_DIR)/")
MODERN_NEWLIB_FLAG = $(if $(MODERN_NEWLIB_INCLUDE),-isystem "$(MODERN_NEWLIB_INCLUDE)")
MODERN_DRIVER_FLAGS := $(MODERN_BINUTILS_FLAG) $(MODERN_NEWLIB_FLAG)

MODERN_ARCH_FLAGS := -mcpu=arm7tdmi -mthumb -mthumb-interwork
MODERN_LANGUAGE_FLAGS := -std=gnu11 -fgnu89-inline
MODERN_RUNTIME_FLAGS := \
	-ffreestanding -fno-builtin -fno-common \
	-fno-pic -fno-pie \
	-fno-unwind-tables -fno-asynchronous-unwind-tables
MODERN_LAYOUT_FLAGS := \
	-fno-function-sections -fno-data-sections \
	-fno-merge-constants -fno-merge-all-constants
MODERN_DATA_LAYOUT_FLAGS := -fno-toplevel-reorder
MODERN_BANIM_OVERLAY_LAYOUT_FLAGS := -fno-toplevel-reorder
MODERN_DEFINE_FLAGS := -DMODERN=1 -DNONMATCHING=1 -DBUGFIX=1

ifneq ($(FE8_ITEM_ID_CAP),)
MODERN_DEFINE_FLAGS += -DFE8_ITEM_ID_CAP=$(FE8_ITEM_ID_CAP)
endif
ifeq ($(GENERATED_DATA_CHAPTEROBJECTIVES_ENABLED),1)
MODERN_DEFINE_FLAGS += -DFE8_CHAPTER_OBJECTIVES_ENABLED=1
endif

MODERN_INCLUDE_FLAGS := -Iinclude -I.
ifeq ($(EXPANSION_STARTER_CONTENT),1)
MODERN_INCLUDE_FLAGS += -I$(GENERATED_DATA_OUT_DIR)
endif

MODERN_WARNING_FLAGS := \
	-Wall -Wextra \
	-Werror=strict-prototypes \
	-Werror=implicit-function-declaration \
	-Werror=incompatible-pointer-types

ifeq ($(MODERN_CONFIG),debug)
  MODERN_CONFIG_FLAGS := -Og -g
else
  MODERN_CONFIG_FLAGS := -O2 -g0 -DNDEBUG
endif

MODERN_CFLAGS := \
	$(MODERN_DRIVER_FLAGS) \
	$(MODERN_ARCH_FLAGS) \
	$(MODERN_LANGUAGE_FLAGS) \
	$(MODERN_RUNTIME_FLAGS) \
	$(MODERN_LAYOUT_FLAGS) \
	$(MODERN_DEFINE_FLAGS) \
	$(MODERN_INCLUDE_FLAGS) \
	$(MODERN_WARNING_FLAGS) \
	$(MODERN_CONFIG_FLAGS)

MODERN_ASFLAGS := \
	$(MODERN_DRIVER_FLAGS) \
	$(MODERN_ARCH_FLAGS) \
	$(MODERN_INCLUDE_FLAGS) \
	-Wa,--defsym,FE8_EXPANSION_HQ_MIXER=$(EXPANSION_HQ_MIXER)

MODERN_BUILD_ROOT ?= build
MODERN_OUTPUT_DIR := $(MODERN_BUILD_ROOT)/$(MODERN_CONFIG)
MODERN_GENERATED_DIR := $(MODERN_OUTPUT_DIR)/generated
MODERN_BUILD_METADATA_JSON := $(MODERN_GENERATED_DIR)/expansion_build_metadata.json
MODERN_COMPILE_SETTINGS := $(MODERN_GENERATED_DIR)/compile_settings.txt

MODERN_ELF_LINK_DIR := $(MODERN_OUTPUT_DIR)/link
MODERN_ELF_OBJECTS_LST := $(MODERN_ELF_LINK_DIR)/objects.lst
MODERN_ELF_LINK_SETTINGS := $(MODERN_ELF_LINK_DIR)/settings.txt
MODERN_ELF := $(MODERN_OUTPUT_DIR)/$(ROM_NAME).elf
MODERN_MAP := $(MODERN_OUTPUT_DIR)/$(ROM_NAME).map
MODERN_ROM := $(MODERN_OUTPUT_DIR)/$(ROM_NAME).gba
MODERN_BUDGET_JSON := $(MODERN_OUTPUT_DIR)/linker-budget.json

MODERN_CLEAN_LDSCRIPT := linker/expansion.ld
MODERN_CLEAN_IWRAM := linker/iwram.ld
MODERN_ELF_BANIM_SYM := $(BANIM_OBJECT).sym.o

MODERN_PREPROC ?= $(PREPROC)
MODERN_SCANINC ?= $(SCANINC)
MODERN_EXPANSION_CONFIG_TOOL := scripts/modernize/expansion_config.py
MODERN_ROM_HEADER_FINALIZER := scripts/modernize/finalize_rom_header.py
MODERN_ROM_HEADER_VERIFIER := scripts/modernize/verify_rom_header.py

# --- Configuration & ROM identity resolution --------------------------------
MODERN_EXPLICIT_ORIGIN = command line environment environment override
MODERN_EXPLICIT_ROM_TITLE_FLAG = $(if $(filter $(MODERN_EXPLICIT_ORIGIN),$(origin EXPANSION_ROM_TITLE)),1,0)
MODERN_EXPLICIT_ROM_GAME_CODE_FLAG = $(if $(filter $(MODERN_EXPLICIT_ORIGIN),$(origin EXPANSION_ROM_GAME_CODE)),1,0)
MODERN_EXPLICIT_DISABLE_AUTOSAVE_FLAG = $(if $(or $(filter 1,$(FE8_AUTOTOOLS_DISABLE_AUTOSAVE_EXPLICIT)),$(filter $(MODERN_EXPLICIT_ORIGIN),$(origin EXPANSION_DISABLE_AUTOSAVE))),1,0)
MODERN_EXPLICIT_FLASHCART_SAFE_HEADER_FLAG = $(if $(or $(filter 1,$(FE8_AUTOTOOLS_FLASHCART_SAFE_HEADER_EXPLICIT)),$(filter $(MODERN_EXPLICIT_ORIGIN),$(origin EXPANSION_FLASHCART_SAFE_HEADER))),1,0)
MODERN_EXPLICIT_UNIT_STAT_DEBUG_MENU_FLAG = $(if $(or $(filter 1,$(FE8_AUTOTOOLS_UNIT_STAT_DEBUG_MENU_EXPLICIT)),$(filter $(MODERN_EXPLICIT_ORIGIN),$(origin EXPANSION_UNIT_STAT_DEBUG_MENU))),1,0)

MODERN_CONFIG_COMMON_ARGS = \
	--config-mk config.mk \
	--config "$(MODERN_CONFIG)" \
	--abi "$(MODERN_ABI)" \
	--rom-size "$(MODERN_ROM_SIZE)" \
	--text-shift "$(MODERN_TEXT_SHIFT)" \
	--build-id "$(EXPANSION_BUILD_ID)" \
	--version-major "$(EXPANSION_VERSION_MAJOR)" \
	--version-minor "$(EXPANSION_VERSION_MINOR)" \
	--version-patch "$(EXPANSION_VERSION_PATCH)" \
	--title "$(EXPANSION_ROM_TITLE)" \
	--game-code "$(EXPANSION_ROM_GAME_CODE)" \
	--maker-code "$(EXPANSION_ROM_MAKER_CODE)" \
	--revision "$(EXPANSION_ROM_REVISION)" \
	--enabled-locales "$(EXPANSION_ENABLED_LOCALES)" \
	--default-locale "$(EXPANSION_DEFAULT_LOCALE)" \
	--pseudo-locale "$(EXPANSION_PSEUDO_LOCALE)" \
	--mechanics-hooks "$(EXPANSION_MECHANICS_HOOKS)" \
	--mechanics-sample "$(EXPANSION_MECHANICS_SAMPLE)" \
	--danger-overlay-menu "$(EXPANSION_DANGER_OVERLAY_MENU)" \
	--blue-phase-delegate "$(EXPANSION_BLUE_PHASE_DELEGATE)" \
	--starter-content "$(EXPANSION_STARTER_CONTENT)" \
	--aoe-reference "$(EXPANSION_AOE_REFERENCE)" \
	--custom-spell-effects "$(EXPANSION_CUSTOM_SPELL_EFFECTS)" \
	--asset-manifest "$(ASSET_MANIFEST)" \
	--localized-text-auto-wrap "$(EXPANSION_LOCALIZED_TEXT_AUTO_WRAP)" \
	--casual-mode "$(EXPANSION_CASUAL_MODE)" \
	--hq-mixer "$(EXPANSION_HQ_MIXER)" \
	--autoplay-strategies "$(EXPANSION_AUTOPLAY_STRATEGIES)" \
	--autoplay-planner "$(EXPANSION_AUTOPLAY_PLANNER)" \
	--disable-autosave "$(EXPANSION_DISABLE_AUTOSAVE)" \
	--flashcart-safe-header "$(EXPANSION_FLASHCART_SAFE_HEADER)" \
	--ezflash-omega "$(EXPANSION_EZFLASH_OMEGA)" \
	--unit-stat-debug-menu "$(EXPANSION_UNIT_STAT_DEBUG_MENU)" \
	--muzaipixel-fallback "$(EXPANSION_MUZAIPIXEL_FALLBACK)" \
	--explicit-rom-title "$(MODERN_EXPLICIT_ROM_TITLE_FLAG)" \
	--explicit-rom-game-code "$(MODERN_EXPLICIT_ROM_GAME_CODE_FLAG)" \
	--explicit-disable-autosave "$(MODERN_EXPLICIT_DISABLE_AUTOSAVE_FLAG)" \
	--explicit-flashcart-safe-header "$(MODERN_EXPLICIT_FLASHCART_SAFE_HEADER_FLAG)" \
	--explicit-unit-stat-debug-menu "$(MODERN_EXPLICIT_UNIT_STAT_DEBUG_MENU_FLAG)" \
	--bgm-continuation-policy "$(EXPANSION_BGM_CONTINUATION_POLICY)" \
	--item-id-cap "$(FE8_ITEM_ID_CAP)" \
	--save-compat-epoch "$(EXPANSION_SAVE_COMPAT_EPOCH)"

MODERN_CLEAN_GOALS := clean clean_fast clean_tools distclean tools
ifeq (,$(filter $(MODERN_CLEAN_GOALS),$(MAKECMDGOALS)))
  MODERN_EXPANSION_CONFIG_RESOLVE := $(shell $(PYTHON) "$(MODERN_EXPANSION_CONFIG_TOOL)" resolve $(MODERN_CONFIG_COMMON_ARGS) 2>&1)
  ifneq ($(.SHELLSTATUS),0)
    $(error $(MODERN_EXPANSION_CONFIG_RESOLVE))
  endif
  modern_config_value = $(strip $(patsubst $(1)=%,%,$(filter $(1)=%,$(MODERN_EXPANSION_CONFIG_RESOLVE))))
  MODERN_BUILD_COMMIT := $(call modern_config_value,MODERN_BUILD_COMMIT)
  MODERN_CONFIG_FINGERPRINT := $(call modern_config_value,MODERN_CONFIG_FINGERPRINT)
  MODERN_VERSION_STRING := $(call modern_config_value,MODERN_VERSION_STRING)
  MODERN_SAVE_COMPAT_EPOCH := $(call modern_config_value,MODERN_SAVE_COMPAT_EPOCH)
  MODERN_EXPANSION_ENABLED_LOCALE_MASK := $(call modern_config_value,MODERN_EXPANSION_ENABLED_LOCALE_MASK)
  MODERN_EXPANSION_DEFAULT_LOCALE_ID := $(call modern_config_value,MODERN_EXPANSION_DEFAULT_LOCALE_ID)
  MODERN_EXPANSION_PSEUDO_LOCALE_ENABLED := $(call modern_config_value,MODERN_EXPANSION_PSEUDO_LOCALE_ENABLED)
  MODERN_EXPANSION_AOE_REFERENCE := $(call modern_config_value,MODERN_EXPANSION_AOE_REFERENCE)
  MODERN_EXPANSION_CUSTOM_SPELL_EFFECTS := $(call modern_config_value,MODERN_EXPANSION_CUSTOM_SPELL_EFFECTS)
  MODERN_EXPANSION_CASUAL_MODE := $(call modern_config_value,MODERN_EXPANSION_CASUAL_MODE)
  MODERN_EXPANSION_HQ_MIXER := $(call modern_config_value,MODERN_EXPANSION_HQ_MIXER)
  MODERN_EXPANSION_AUTOPLAY_STRATEGIES := $(call modern_config_value,MODERN_EXPANSION_AUTOPLAY_STRATEGIES)
  MODERN_EXPANSION_AUTOPLAY_PLANNER := $(call modern_config_value,MODERN_EXPANSION_AUTOPLAY_PLANNER)
  MODERN_EXPANSION_DISABLE_AUTOSAVE := $(call modern_config_value,MODERN_EXPANSION_DISABLE_AUTOSAVE)
  MODERN_EXPANSION_FLASHCART_SAFE_HEADER := $(call modern_config_value,MODERN_EXPANSION_FLASHCART_SAFE_HEADER)
  MODERN_EXPANSION_EZFLASH_OMEGA := $(call modern_config_value,MODERN_EXPANSION_EZFLASH_OMEGA)
  MODERN_EXPANSION_UNIT_STAT_DEBUG_MENU := $(call modern_config_value,MODERN_EXPANSION_UNIT_STAT_DEBUG_MENU)
  MODERN_EXPANSION_MUZAIPIXEL_FALLBACK := $(call modern_config_value,MODERN_EXPANSION_MUZAIPIXEL_FALLBACK)
  MODERN_EXPANSION_ROM_TITLE_MASKED := $(call modern_config_value,MODERN_EXPANSION_ROM_TITLE_MASKED)
  MODERN_EXPANSION_ROM_GAME_CODE_MASKED := $(call modern_config_value,MODERN_EXPANSION_ROM_GAME_CODE_MASKED)
  MODERN_EXPANSION_ROM_TITLE := $(if $(filter 1,$(MODERN_EXPANSION_ROM_TITLE_MASKED)),FE8EXPANSION,$(EXPANSION_ROM_TITLE))
  MODERN_EXPANSION_ROM_GAME_CODE := $(if $(filter 1,$(MODERN_EXPANSION_ROM_GAME_CODE_MASKED)),BE8X,$(EXPANSION_ROM_GAME_CODE))
  MODERN_EXPANSION_BGM_CONTINUATION_POLICY := $(call modern_config_value,MODERN_EXPANSION_BGM_CONTINUATION_POLICY)
  MODERN_EXPANSION_BGM_CONTINUATION_POLICY_ID := $(if $(filter preserve,$(MODERN_EXPANSION_BGM_CONTINUATION_POLICY)),0,$(if $(filter resume,$(MODERN_EXPANSION_BGM_CONTINUATION_POLICY)),1,2))

  MODERN_CFLAGS += \
	-DFE8_EXPANSION_VERSION_MAJOR=$(EXPANSION_VERSION_MAJOR) \
	-DFE8_EXPANSION_VERSION_MINOR=$(EXPANSION_VERSION_MINOR) \
	-DFE8_EXPANSION_VERSION_PATCH=$(EXPANSION_VERSION_PATCH) \
	-DFE8_EXPANSION_VERSION_STRING='"$(MODERN_VERSION_STRING)"' \
	-DFE8_EXPANSION_BUILD_COMMIT='"$(MODERN_BUILD_COMMIT)"' \
	-DFE8_EXPANSION_CONFIG_FINGERPRINT='"$(MODERN_CONFIG_FINGERPRINT)"' \
	-DFE8_EXPANSION_CONFIG_PRESET='"$(MODERN_CONFIG)"' \
	-DFE8_EXPANSION_ABI='"$(MODERN_ABI)"' \
	-DFE8_EXPANSION_ROM_TITLE='"$(MODERN_EXPANSION_ROM_TITLE)"' \
	-DFE8_EXPANSION_ROM_GAME_CODE='"$(MODERN_EXPANSION_ROM_GAME_CODE)"' \
	-DFE8_EXPANSION_ROM_MAKER_CODE='"$(EXPANSION_ROM_MAKER_CODE)"' \
	-DFE8_EXPANSION_ROM_REVISION=$(EXPANSION_ROM_REVISION) \
	-DFE8_EXPANSION_ROM_SIZE_BYTES=$(MODERN_ROM_SIZE_BYTES) \
	-DFE8_EXPANSION_SAVE_COMPAT_EPOCH=$(MODERN_SAVE_COMPAT_EPOCH) \
	-DFE8_EXPANSION_ENABLED_LOCALE_MASK=$(MODERN_EXPANSION_ENABLED_LOCALE_MASK)u \
	-DFE8_EXPANSION_DEFAULT_LOCALE_ID=$(MODERN_EXPANSION_DEFAULT_LOCALE_ID) \
	-DFE8_EXPANSION_PSEUDO_LOCALE_ENABLED=$(MODERN_EXPANSION_PSEUDO_LOCALE_ENABLED) \
	-DFE8_EXPANSION_MECHANICS_HOOKS=$(EXPANSION_MECHANICS_HOOKS) \
	-DFE8_EXPANSION_MECHANICS_SAMPLE=$(EXPANSION_MECHANICS_SAMPLE) \
	-DFE8_EXPANSION_DANGER_OVERLAY_MENU=$(EXPANSION_DANGER_OVERLAY_MENU) \
	-DFE8_EXPANSION_BLUE_PHASE_DELEGATE=$(EXPANSION_BLUE_PHASE_DELEGATE) \
	-DFE8_EXPANSION_STARTER_CONTENT=$(EXPANSION_STARTER_CONTENT) \
	-DFE8_EXPANSION_AOE_REFERENCE=$(MODERN_EXPANSION_AOE_REFERENCE) \
	-DFE8_EXPANSION_CUSTOM_SPELL_EFFECTS=$(MODERN_EXPANSION_CUSTOM_SPELL_EFFECTS) \
	-DFE8_EXPANSION_LOCALIZED_TEXT_AUTO_WRAP=$(EXPANSION_LOCALIZED_TEXT_AUTO_WRAP) \
	-DFE8_EXPANSION_CASUAL_MODE=$(MODERN_EXPANSION_CASUAL_MODE) \
	-DFE8_EXPANSION_HQ_MIXER=$(MODERN_EXPANSION_HQ_MIXER) \
	-DFE8_EXPANSION_AUTOPLAY_STRATEGIES=$(MODERN_EXPANSION_AUTOPLAY_STRATEGIES) \
	-DFE8_EXPANSION_AUTOPLAY_PLANNER=$(MODERN_EXPANSION_AUTOPLAY_PLANNER) \
	-DFE8_EXPANSION_AUTOPLAY_PLANNER_SCENARIO_ID=$(EXPANSION_AUTOPLAY_PLANNER_SCENARIO_ID) \
	-DFE8_EXPANSION_DISABLE_AUTOSAVE=$(MODERN_EXPANSION_DISABLE_AUTOSAVE) \
	-DFE8_EXPANSION_FLASHCART_SAFE_HEADER=$(MODERN_EXPANSION_FLASHCART_SAFE_HEADER) \
	-DFE8_EXPANSION_EZFLASH_OMEGA=$(MODERN_EXPANSION_EZFLASH_OMEGA) \
	-DFE8_EXPANSION_UNIT_STAT_DEBUG_MENU=$(MODERN_EXPANSION_UNIT_STAT_DEBUG_MENU) \
	-DFE8_EXPANSION_MUZAIPIXEL_FALLBACK=$(MODERN_EXPANSION_MUZAIPIXEL_FALLBACK) \
	-DFE8_EXPANSION_BGM_CONTINUATION_POLICY=$(MODERN_EXPANSION_BGM_CONTINUATION_POLICY_ID) \
	-DFE8_EXPANSION_MODERN_BUILD=1
endif

# --- Expansion UI localization (texts/expansion/) ---------------------------
MODERN_LOCALIZATION_GENERATED_DIR := $(MODERN_BUILD_ROOT)/expansion-localization/generated
MODERN_LOCALIZATION_CATALOG_C := $(MODERN_LOCALIZATION_GENERATED_DIR)/expansion_locale_catalog.c
MODERN_LOCALIZATION_MSG_IDS_H := $(MODERN_LOCALIZATION_GENERATED_DIR)/expansion_msg_ids.h
MODERN_LOCALIZATION_BUDGET_JSON := $(MODERN_LOCALIZATION_GENERATED_DIR)/budget.json
MODERN_CFLAGS += -I$(MODERN_LOCALIZATION_GENERATED_DIR)

# --- Lightweight project-owned game-text localization (Decision 1A) ---------
MODERN_ENABLED_LOCALE_WORDS := $(subst $(comma), ,$(EXPANSION_ENABLED_LOCALES))
MODERN_GAME_LOCALE_LIST := $(filter ja zh-Hans fr de es it,$(MODERN_ENABLED_LOCALE_WORDS))
MODERN_GAME_LOCALIZATION_CATALOG_LOCALES := $(subst $(space),$(comma),$(strip $(MODERN_GAME_LOCALE_LIST)))
MODERN_GAME_LOCALIZATION_GENERATED_DIR := $(MODERN_OUTPUT_DIR)/game-localization/generated
MODERN_GAME_LOCALIZATION_CONFIG_H := $(MODERN_GAME_LOCALIZATION_GENERATED_DIR)/localized_game_text_data.h
MODERN_GAME_LOCALIZATION_DECLARATIONS_H := $(MODERN_GAME_LOCALIZATION_GENERATED_DIR)/game_localization_declarations.h
MODERN_GAME_LOCALIZATION_HEADER := $(MODERN_GAME_LOCALIZATION_GENERATED_DIR)/game_localization_catalog.h
MODERN_GAME_LOCALIZATION_C := $(MODERN_GAME_LOCALIZATION_GENERATED_DIR)/game_localization_catalog.c
ifneq ($(strip $(MODERN_GAME_LOCALIZATION_CATALOG_LOCALES)),)
  MODERN_CFLAGS += -I$(MODERN_GAME_LOCALIZATION_GENERATED_DIR)
endif

# --- BGM registry -----------------------------------------------------------
MODERN_BGM_REGISTRY_JSON := src/data/bgm_registry.json
MODERN_BGM_REGISTRY_SCRIPT := scripts/modernize/bgm_registry.py
MODERN_BGM_REGISTRY_C := src/expansion_bgm_data.c

# --- Source & object discovery ----------------------------------------------
MODERN_ALL_C_SOURCES := $(wildcard src/*.c)
ifeq (,$(findstring src/msg_data.c,$(MODERN_ALL_C_SOURCES)))
  MODERN_ALL_C_SOURCES += src/msg_data.c
endif
ifeq (,$(findstring $(MODERN_BGM_REGISTRY_C),$(MODERN_ALL_C_SOURCES)))
  MODERN_ALL_C_SOURCES += $(MODERN_BGM_REGISTRY_C)
endif
MODERN_ALL_C_SOURCES := $(filter-out $(GENERATED_DATA_LINKED_HAND_SOURCES),$(MODERN_ALL_C_SOURCES))

MODERN_ALL_DATA_C_SOURCES := $(wildcard \
	src/data/*.c \
	src/data/mapanim/*.c \
	src/data/menu/*.c \
	src/data/ending/*.c \
	src/data/worldmap/*.c \
	src/data/ui/*.c)

MODERN_ALL_ASM_SOURCES := \
	src/rom_header.s \
	src/crt0.s \
	src/m4a_1.s \
	src/libagbsyscall.s \
	asm/arm.s \
	asm/arm_call.s \
	asm/fe6sio.s
ifeq ($(EXPANSION_HQ_MIXER),1)
  MODERN_ALL_ASM_SOURCES += src/m4a_hq_mixer.s
endif

MODERN_ALL_C_OBJECTS := $(addprefix $(MODERN_OUTPUT_DIR)/,$(MODERN_ALL_C_SOURCES:.c=.o))
MODERN_ALL_C_OBJECTS += $(addprefix $(MODERN_OUTPUT_DIR)/,$(GENERATED_DATA_LINKED_HAND_SOURCES:.c=.o))
MODERN_ALL_C_OBJECTS += \
	$(MODERN_OUTPUT_DIR)/src/events_u-ch2units.o \
	$(MODERN_OUTPUT_DIR)/src/events_t-ch2traps.o \
	$(MODERN_OUTPUT_DIR)/src/events_sh-ch2shops.o \
	$(MODERN_OUTPUT_DIR)/src/events_i-ch2eventlists.o \
	$(MODERN_OUTPUT_DIR)/src/expansion_chapter_objectives-data.o \
	$(MODERN_OUTPUT_DIR)/src/expansion_autoplay_strategies-data.o \
	$(MODERN_OUTPUT_DIR)/src/data_t-terrainstats.o \
	$(MODERN_OUTPUT_DIR)/src/data_t-movecost.o \
	$(MODERN_OUTPUT_DIR)/src/bmb-weapontriangle.o \
	$(MODERN_OUTPUT_DIR)/src/expansion_locale-catalog.o \
	$(MODERN_OUTPUT_DIR)/src/expansion_ui_presentation_manifest.o
ifneq ($(strip $(MODERN_GAME_LOCALIZATION_CATALOG_LOCALES)),)
  MODERN_ALL_C_OBJECTS += $(MODERN_OUTPUT_DIR)/src/localized_game_text-catalog.o
endif

MODERN_UI_PRESENTATION_MANIFEST_C := $(GENERATED_DATA_OUT_DIR)/expansion_ui_presentation_manifest.c

MODERN_ALL_DATA_PRE := $(addprefix $(MODERN_OUTPUT_DIR)/,$(MODERN_ALL_DATA_C_SOURCES:.c=.pre.c))
MODERN_ALL_DATA_OBJECTS := $(addprefix $(MODERN_OUTPUT_DIR)/,$(MODERN_ALL_DATA_C_SOURCES:.c=.o))
MODERN_ALL_ASM_OBJECTS := $(addprefix $(MODERN_OUTPUT_DIR)/,$(MODERN_ALL_ASM_SOURCES:.s=.o))
MODERN_ALL_OBJECTS := $(MODERN_ALL_C_OBJECTS) $(MODERN_ALL_DATA_OBJECTS) $(MODERN_ALL_ASM_OBJECTS)
MODERN_ALL_DEPS := $(MODERN_ALL_C_OBJECTS:.o=.d) $(MODERN_ALL_DATA_OBJECTS:.o=.d) $(MODERN_ALL_ASM_OBJECTS:.o=.d)

MODERN_ALL_DATA_ASSET_DEPS := $(addprefix $(MODERN_OUTPUT_DIR)/,$(MODERN_ALL_DATA_C_SOURCES:.c=.assets.d))
MODERN_ALL_C_HEADER_DEPS := $(addprefix $(MODERN_OUTPUT_DIR)/,$(MODERN_ALL_C_SOURCES:.c=.headers.d))

# --- Optional ccache acceleration -------------------------------------------
MODERN_DETECTED_CCACHE := $(shell command -v ccache 2>/dev/null)
MODERN_CC_LAUNCHER ?= $(MODERN_DETECTED_CCACHE)
MODERN_CCACHE_ENV := CCACHE_NOHASHDIR=1 CCACHE_NOCPP2=1 CCACHE_SLOPPINESS=include_file_mtime,include_file_ctime CCACHE_COMPILERCHECK=content

define modern_compile_c
@set -e
$(if $(strip $(MODERN_CC_LAUNCHER)),$(MODERN_CCACHE_ENV) "$(MODERN_CC_LAUNCHER)",) "$(MODERN_CC)" $(MODERN_CFLAGS) -MMD -MP -MF "$(@:.o=.d).tmp" -MQ "$@" -c "$<" -o "$@"
@mv -f "$(@:.o=.d).tmp" "$(@:.o=.d)"
endef

define modern_compile_asm
@set -e
"$(MODERN_CC)" $(MODERN_ASFLAGS) -Wa,--MD,"$(@:.o=.d).tmp" -c "$<" -o "$@"
@mv -f "$(@:.o=.d).tmp" "$(@:.o=.d)"
endef

# --- Toolchain check --------------------------------------------------------
.PHONY: toolchain-check
toolchain-check:
	@set -eu; \
	command -v "$(MODERN_CC)" >/dev/null 2>&1 || { \
		printf 'error: ARM compiler not found: %s\nInstall gcc-arm-none-eabi or set MODERN_TOOLCHAIN_ROOT.\n' "$(MODERN_CC)" >&2; \
		exit 1; \
	}; \
	printf '#include "global.h"\n' | \
		"$(MODERN_CC)" $(MODERN_DRIVER_FLAGS) $(MODERN_ARCH_FLAGS) $(MODERN_LANGUAGE_FLAGS) \
		$(MODERN_DEFINE_FLAGS) $(MODERN_INCLUDE_FLAGS) -fsyntax-only -x c - || { \
		printf 'error: ARM compiler cannot parse include/global.h (check libnewlib-arm-none-eabi).\n' >&2; \
		exit 1; \
	}

# --- Metadata & settings stamps ---------------------------------------------
.PHONY: FORCE_MODERN_BUILD_METADATA FORCE_MODERN_COMPILE_SETTINGS FORCE_MODERN_ELF_LINK_SETTINGS
FORCE_MODERN_BUILD_METADATA:
FORCE_MODERN_COMPILE_SETTINGS:
FORCE_MODERN_ELF_LINK_SETTINGS:

$(MODERN_BUILD_METADATA_JSON): FORCE_MODERN_BUILD_METADATA
	@mkdir -p "$(@D)"
	@$(PYTHON) "$(MODERN_EXPANSION_CONFIG_TOOL)" generate $(MODERN_CONFIG_COMMON_ARGS) --output-dir "$(MODERN_GENERATED_DIR)" >/dev/null

$(MODERN_COMPILE_SETTINGS): FORCE_MODERN_COMPILE_SETTINGS
	@mkdir -p "$(@D)"
	@{ \
		printf '%s\n' \
			'version=$(MODERN_VERSION_STRING)' \
			'commit=$(MODERN_BUILD_COMMIT)' \
			'fingerprint=$(MODERN_CONFIG_FINGERPRINT)' \
			'config=$(MODERN_CONFIG)' \
			'rom_title=$(MODERN_EXPANSION_ROM_TITLE)' \
			'rom_game_code=$(MODERN_EXPANSION_ROM_GAME_CODE)' \
			'rom_maker_code=$(EXPANSION_ROM_MAKER_CODE)' \
			'rom_revision=$(EXPANSION_ROM_REVISION)' \
			'rom_size=$(MODERN_ROM_SIZE_BYTES)' \
			'save_epoch=$(MODERN_SAVE_COMPAT_EPOCH)' \
			'locales=$(MODERN_EXPANSION_ENABLED_LOCALE_MASK):$(MODERN_EXPANSION_DEFAULT_LOCALE_ID):$(MODERN_EXPANSION_PSEUDO_LOCALE_ENABLED):$(MODERN_GAME_LOCALIZATION_CATALOG_LOCALES)' \
			'flags=$(EXPANSION_MECHANICS_HOOKS):$(EXPANSION_MECHANICS_SAMPLE):$(EXPANSION_DANGER_OVERLAY_MENU):$(EXPANSION_BLUE_PHASE_DELEGATE):$(EXPANSION_STARTER_CONTENT):$(MODERN_EXPANSION_AOE_REFERENCE):$(MODERN_EXPANSION_CUSTOM_SPELL_EFFECTS):$(MODERN_EXPANSION_CASUAL_MODE):$(MODERN_EXPANSION_HQ_MIXER):$(MODERN_EXPANSION_AUTOPLAY_STRATEGIES):$(MODERN_EXPANSION_AUTOPLAY_PLANNER):$(MODERN_EXPANSION_DISABLE_AUTOSAVE):$(MODERN_EXPANSION_FLASHCART_SAFE_HEADER):$(MODERN_EXPANSION_EZFLASH_OMEGA):$(MODERN_EXPANSION_UNIT_STAT_DEBUG_MENU):$(MODERN_EXPANSION_MUZAIPIXEL_FALLBACK):$(MODERN_EXPANSION_BGM_CONTINUATION_POLICY):$(FE8_ITEM_ID_CAP):$(EXPANSION_LOCALIZED_TEXT_AUTO_WRAP)'; \
	} > "$@.tmp"
	@if [ ! -f "$@" ] || ! cmp -s "$@.tmp" "$@"; then mv -f "$@.tmp" "$@"; else rm -f "$@.tmp"; fi

$(MODERN_ELF_LINK_SETTINGS): FORCE_MODERN_ELF_LINK_SETTINGS
	@mkdir -p "$(@D)"
	@printf 'rom_size=%s\ntext_shift=%s\nhq_mixer=%s\n' \
		'$(MODERN_ROM_SIZE_BYTES)' '$(MODERN_TEXT_SHIFT)' '$(EXPANSION_HQ_MIXER)' > "$@.tmp"
	@if [ ! -f "$@" ] || ! cmp -s "$@.tmp" "$@"; then mv -f "$@.tmp" "$@"; else rm -f "$@.tmp"; fi

$(MODERN_ALL_C_OBJECTS) $(MODERN_ALL_DATA_OBJECTS) $(MODERN_OUTPUT_DIR)/src/m4a_1.o: $(MODERN_COMPILE_SETTINGS)
ifeq ($(EXPANSION_HQ_MIXER),1)
$(MODERN_OUTPUT_DIR)/src/m4a_hq_mixer.o: $(MODERN_COMPILE_SETTINGS)
endif

# --- Generated catalog & BGM rules ------------------------------------------
$(MODERN_BGM_REGISTRY_C): $(MODERN_BGM_REGISTRY_JSON) $(MODERN_BGM_REGISTRY_SCRIPT) \
		include/expansion_bgm.h include/constants/songs.h include/id_space.h src/eventinfo.c
	$(PYTHON) $(MODERN_BGM_REGISTRY_SCRIPT) generate

$(MODERN_LOCALIZATION_CATALOG_C) $(MODERN_LOCALIZATION_MSG_IDS_H) $(MODERN_LOCALIZATION_BUDGET_JSON) &: \
		texts/expansion/registry.json $(wildcard texts/expansion/catalog.*.json) \
		scripts/localization/schema.py scripts/localization/catalog.py \
		scripts/localization/generate.py scripts/localization/pseudo.py scripts/localization/cli.py
	@mkdir -p "$(MODERN_LOCALIZATION_GENERATED_DIR)"
	@$(PYTHON) -m scripts.localization.cli generate --out-dir "$(MODERN_LOCALIZATION_GENERATED_DIR)"

expansion_msg_ids.h: $(MODERN_LOCALIZATION_MSG_IDS_H) ;
$(MODERN_ALL_C_OBJECTS) $(MODERN_ALL_DATA_OBJECTS): $(MODERN_LOCALIZATION_MSG_IDS_H)
$(MODERN_OUTPUT_DIR)/src/expansion_locale-catalog.o: $(MODERN_LOCALIZATION_CATALOG_C) $(MODERN_LOCALIZATION_MSG_IDS_H)
	@mkdir -p "$(@D)"
	$(modern_compile_c)

$(MODERN_UI_PRESENTATION_MANIFEST_C): src/data/ui_presentation.json \
		scripts/generated_data/ui_presentation/schema.py scripts/generated_data/registry.py \
		texts/expansion/registry.json $(wildcard texts/expansion/catalog.*.json)
	@mkdir -p "$(@D)"
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table ui_presentation --out-dir $(GENERATED_DATA_OUT_DIR)

$(MODERN_OUTPUT_DIR)/src/expansion_ui_presentation_manifest.o: $(MODERN_UI_PRESENTATION_MANIFEST_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)

ifneq ($(strip $(MODERN_GAME_LOCALIZATION_CATALOG_LOCALES)),)
$(MODERN_GAME_LOCALIZATION_CONFIG_H) $(MODERN_GAME_LOCALIZATION_DECLARATIONS_H) \
$(MODERN_GAME_LOCALIZATION_HEADER) $(MODERN_GAME_LOCALIZATION_C) &: \
		$(TEXT_SRC) $(TEXT_DEFS) $(TEXT_HEADER) \
		$(wildcard texts/locales/catalog.*.json) \
		scripts/localization/starter_game_catalog.py \
		scripts/texttools/textprocess.py scripts/texttools/multilang_codec/codec.py
	@mkdir -p "$(MODERN_GAME_LOCALIZATION_GENERATED_DIR)"
	$(PYTHON) scripts/localization/starter_game_catalog.py generate \
		--english-texts "$(TEXT_MAIN)" \
		--english-definitions "$(TEXT_DEFS)" \
		--target-header "$(TEXT_HEADER)" \
		--catalogs-dir texts/locales \
		--enabled-locales "$(MODERN_GAME_LOCALIZATION_CATALOG_LOCALES)" \
		--out-dir "$(MODERN_GAME_LOCALIZATION_GENERATED_DIR)"

game_localization_declarations.h: $(MODERN_GAME_LOCALIZATION_DECLARATIONS_H) ;
game_localization_catalog.h: $(MODERN_GAME_LOCALIZATION_HEADER) ;
localized_game_text_data.h: $(MODERN_GAME_LOCALIZATION_CONFIG_H) ;

$(MODERN_OUTPUT_DIR)/src/localized_game_text.o: $(MODERN_GAME_LOCALIZATION_CONFIG_H) $(MODERN_GAME_LOCALIZATION_DECLARATIONS_H)
$(MODERN_OUTPUT_DIR)/src/localized_game_text-catalog.o: $(MODERN_GAME_LOCALIZATION_C) $(MODERN_GAME_LOCALIZATION_CONFIG_H) $(MODERN_GAME_LOCALIZATION_HEADER)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
else
game_localization_declarations.h: ;
game_localization_catalog.h: ;
localized_game_text_data.h: ;
endif

# --- Compile rules ----------------------------------------------------------
$(MODERN_OUTPUT_DIR)/%.o: %.c
	@mkdir -p "$(@D)"
	$(modern_compile_c)

$(MODERN_OUTPUT_DIR)/%.o: %.s
	@mkdir -p "$(@D)"
	$(modern_compile_asm)

define GENERATED_DATA_MODERN_OVERRIDE_RULES
$(MODERN_OUTPUT_DIR)/src/data_$(1).o: $(GENERATED_DATA_OUT_DIR)/data_$(1).c
	@mkdir -p $$(@D)
	$$(modern_compile_c)
endef
$(foreach t,$(GENERATED_DATA_LINKED_TABLES),$(eval $(call GENERATED_DATA_MODERN_OVERRIDE_RULES,$(t))))

ifeq ($(EXPANSION_STARTER_CONTENT),1)
$(MODERN_OUTPUT_DIR)/src/expansion_starter_content.o: $(GENERATED_DATA_CONTENT_TEXT_HEADER)
$(notdir $(GENERATED_DATA_CONTENT_TEXT_HEADER)): $(GENERATED_DATA_CONTENT_TEXT_HEADER) ;
endif

$(MODERN_OUTPUT_DIR)/src/events_u-ch2units.o: $(GENERATED_DATA_CH2_UNITS_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/events_t-ch2traps.o: $(GENERATED_DATA_CH2_TRAPS_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/events_sh-ch2shops.o: $(GENERATED_DATA_CH2_SHOPS_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/events_i-ch2eventlists.o: $(GENERATED_DATA_CH2_EVENTLISTS_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/expansion_chapter_objectives-data.o: $(GENERATED_DATA_CHAPTEROBJECTIVES_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/expansion_autoplay_strategies-data.o: $(GENERATED_DATA_AUTOPLAYSTRATEGIES_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/data_t-terrainstats.o: $(GENERATED_DATA_TERRAINSTATS_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/data_t-movecost.o: $(GENERATED_DATA_MOVECOST_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)
$(MODERN_OUTPUT_DIR)/src/bmb-weapontriangle.o: $(GENERATED_DATA_WEAPONTRIANGLE_C)
	@mkdir -p "$(@D)"
	$(modern_compile_c)

# Special section/layout flags required by the engine ABI
# agb_sram.c subtracts adjacent function addresses when copying routines into IWRAM.
$(MODERN_OUTPUT_DIR)/src/agb_sram.o: MODERN_CFLAGS += -fdata-sections -fno-toplevel-reorder -fno-reorder-functions
$(MODERN_OUTPUT_DIR)/src/action_semantics.o \
$(MODERN_OUTPUT_DIR)/src/expansion_autoplay_planner.o: MODERN_CFLAGS += -Os
$(MODERN_OUTPUT_DIR)/src/m4a.o: MODERN_CFLAGS += -fdata-sections
$(MODERN_OUTPUT_DIR)/src/bmshop.o: MODERN_CFLAGS += -fdata-sections
$(MODERN_ALL_DATA_OBJECTS): MODERN_CFLAGS += $(MODERN_DATA_LAYOUT_FLAGS)
$(MODERN_OUTPUT_DIR)/src/banim-ekrbattle.o: MODERN_CFLAGS += $(MODERN_BANIM_OVERLAY_LAYOUT_FLAGS)

# Preprocessed data C sources (INCBIN_U8 / INCBIN_U16)
$(MODERN_ALL_DATA_PRE): $(MODERN_OUTPUT_DIR)/%.pre.c: %.c $(MODERN_PREPROC)
	@mkdir -p "$(@D)"
	"$(MODERN_PREPROC)" $(MODERN_PREPROC_FLAGS) "$<" > "$@" || { rm -f "$@"; exit 1; }

$(MODERN_ALL_DATA_OBJECTS): $(MODERN_OUTPUT_DIR)/%.o: $(MODERN_OUTPUT_DIR)/%.pre.c
	@mkdir -p "$(@D)"
	$(modern_compile_c)

# Parallel-safe lock wrapper for multi-target FETSATOOL rules
MODERN_FETSATOOL_REAL := $(FETSATOOL)
MODERN_FETSATOOL_LOCK := sh -c '\
	real="$$1"; inputs="$$2"; shift 2; \
	src="$$1"; out1="$$2"; out2="$$3"; \
	lockdir="$$out1.fetsalock.d"; \
	pidfile="$$lockdir/pid"; \
	while ! mkdir "$$lockdir" 2>/dev/null; do \
		lockpid=$$(cat "$$pidfile" 2>/dev/null || true); \
		if [ -n "$$lockpid" ] && ! kill -0 "$$lockpid" 2>/dev/null; then \
			rm -f "$$pidfile" 2>/dev/null; rmdir "$$lockdir" 2>/dev/null; continue; \
		fi; \
		sleep 0.2; \
	done; \
	printf "%s\n" "$$$$" > "$$pidfile"; \
	trap "rm -f \"$$pidfile\"; rmdir \"$$lockdir\" 2>/dev/null" EXIT INT TERM; \
	fresh=1; \
	for input in "$$src" $$inputs; do \
		case "$$input" in "$$out1"|"$$out2") continue ;; esac; \
		if [ ! -e "$$input" ] || [ ! "$$out1" -nt "$$input" ] || [ ! "$$out2" -nt "$$input" ]; then fresh=0; break; fi; \
	done; \
	[ "$$fresh" = 1 ] && exit 0; \
	"$$real" "$$@"' _
FETSATOOL = $(MODERN_FETSATOOL_LOCK) $(MODERN_FETSATOOL_REAL) "$(strip $^)"

# Automatic scaninc INCBIN dependency bootstrap for data C files
$(MODERN_ALL_DATA_ASSET_DEPS): $(MODERN_OUTPUT_DIR)/%.assets.d: %.c $(MODERN_SCANINC)
	@mkdir -p "$(@D)"
	@set -eu; \
	assets=$$("$(MODERN_SCANINC)" -I include -I "" "$<"); \
	fetsa_pairs=$$(printf '%s\n' "$$assets" | sed -n -E 's/^(.*)\.fetsa([1-4])\.bin(\.lz)?$$/\1.fetsa\2.bin:\1.feimg\2.bin/p' | sort -u); \
	lz_raw_siblings=$$(printf '%s\n' "$$assets" | sed -n -E 's/^(.*\.(feimg|fetsa)[1-4]\.bin)\.lz$$/\1/p' | sort -u); \
	{ \
		if [ -n "$$lz_raw_siblings" ]; then \
			printf '%s: |' "$(MODERN_OUTPUT_DIR)/$*.pre.c"; \
			printf '%s\n' "$$lz_raw_siblings" | while IFS= read -r raw; do \
				[ -n "$$raw" ] || continue; \
				printf ' %s' "$$raw"; \
			done; \
			printf '\n'; \
		fi; \
		printf '%s: %s' "$(MODERN_OUTPUT_DIR)/$*.pre.c" "$<"; \
		printf '%s\n' "$$assets" | while IFS= read -r asset; do \
			[ -n "$$asset" ] || continue; \
			printf ' %s' "$$asset"; \
		done; \
		printf '\n'; \
		if [ -n "$$fetsa_pairs" ]; then \
			printf '%s\n' "$$fetsa_pairs" | while IFS=: read -r fetsa_raw feimg_raw; do \
				[ -n "$$fetsa_raw" ] || continue; \
				printf '%s: %s\n' "$$fetsa_raw" "$$feimg_raw"; \
			done; \
		fi; \
	} > "$@.tmp"
	@mv -f "$@.tmp" "$@"

# Automatic generated-header bootstrap for ordinary C files (-MM -MG)
MODERN_GENERATED_HEADER_BASENAME_RE := custom_spell_effect_generated\.h|custom_spell_effect_runtime_test\.h|custom_spell_effect_data\.inc|custom_spell_effect_spellassoc\.inc|banim_runtime_symbols\.h|banim_data_entries\.inc|banim_defs\.h|banim_runtime_test_defs\.h|banim_defs\.inc|portrait_data\.inc|portrait_components\.inc|portrait_components\.h|expansion_msg_ids\.h|game_localization_declarations\.h|game_localization_catalog\.h|localized_game_text_data\.h
$(MODERN_ALL_C_HEADER_DEPS): $(MODERN_OUTPUT_DIR)/%.headers.d: %.c | toolchain-check
	@mkdir -p "$(@D)"
	@"$(MODERN_CC)" $(MODERN_DRIVER_FLAGS) $(MODERN_DEFINE_FLAGS) $(MODERN_INCLUDE_FLAGS) \
		-MM -MG -MT "$(MODERN_OUTPUT_DIR)/$*.o" -MF "$@.tmp" "$<"
	@sed -E 's/(^|[[:space:]])($(MODERN_GENERATED_HEADER_BASENAME_RE))([[:space:]]|$$)/\1\3/g' "$@.tmp" > "$@.tmp2"
	@rm -f "$@.tmp"
	@mv -f "$@.tmp2" "$@"

ifeq (,$(filter $(MODERN_CLEAN_GOALS),$(MAKECMDGOALS)))
include $(MODERN_ALL_DATA_ASSET_DEPS)
include $(MODERN_ALL_C_HEADER_DEPS)
endif

# --- Link & ROM packaging ---------------------------------------------------
MODERN_LIBGCC_DIR = $(shell p=$$("$(MODERN_CC)" $(MODERN_BINUTILS_FLAG) $(MODERN_ARCH_FLAGS) -print-libgcc-file-name 2>/dev/null) && dirname "$$p")
MODERN_NEWLIB_LIB ?=
ifeq ($(MODERN_NEWLIB_LIB),)
  MODERN_LIBC_DIR = $(shell p=$$("$(MODERN_CC)" $(MODERN_BINUTILS_FLAG) $(MODERN_ARCH_FLAGS) -print-file-name=libc.a 2>/dev/null) && dirname "$$p")
else
  MODERN_LIBC_DIR = $(MODERN_NEWLIB_LIB)
endif

$(MODERN_ELF_OBJECTS_LST): $(MODERN_ALL_OBJECTS) $(STATIC_ASM_OBJECTS) $(MID_OBJECTS) $(BANIM_OBJECT)
	@mkdir -p "$(@D)"
	@printf '%s\n' $(sort $(MODERN_ALL_OBJECTS) $(STATIC_ASM_OBJECTS) $(MID_OBJECTS) $(BANIM_OBJECT)) > "$@.tmp"
	@if [ ! -f "$@" ] || ! cmp -s "$@.tmp" "$@"; then mv -f "$@.tmp" "$@"; else rm -f "$@.tmp"; fi

$(MODERN_ELF): $(MODERN_ELF_OBJECTS_LST) $(MODERN_ELF_LINK_SETTINGS) $(MODERN_ALL_OBJECTS) $(STATIC_ASM_OBJECTS) $(MID_OBJECTS) $(BANIM_OBJECT) $(MODERN_CLEAN_LDSCRIPT) $(MODERN_CLEAN_IWRAM) $(MODERN_COMPILE_SETTINGS) | toolchain-check
	@set -eu; \
	if [ ! -f "$(MODERN_ELF_BANIM_SYM)" ]; then $(MAKE) -B "$(BANIM_OBJECT)"; fi; \
	libgcc_dir="$(MODERN_LIBGCC_DIR)"; \
	libc_dir="$(MODERN_LIBC_DIR)"; \
	test -d "$$libgcc_dir" || { echo "error: cannot discover libgcc directory" >&2; exit 1; }; \
	test -d "$$libc_dir" || { echo "error: cannot discover newlib libc directory" >&2; exit 1; }; \
	"$(PYTHON)" scripts/arm_compressing_linker.py \
		--lock-output "$(BANIM_OBJECT)" -- "$(MODERN_LD)" \
		--orphan-handling=error \
		--defsym=__rom_size=$(MODERN_ROM_SIZE_BYTES) \
		--defsym=__text_shift=$(MODERN_TEXT_SHIFT) \
		--defsym=__hq_mixer_enabled=$(EXPANSION_HQ_MIXER) \
		-T "$(MODERN_CLEAN_LDSCRIPT)" \
		-Map "$(MODERN_MAP)" \
		@"$(MODERN_ELF_OBJECTS_LST)" \
		-R "$(MODERN_ELF_BANIM_SYM)" \
		-L "$$libgcc_dir" \
		-L "$$libc_dir" \
		-o "$@" \
		-lc -lnosys -lgcc
	@printf 'Linked ELF: %s\n' "$@"

$(MODERN_ROM): $(MODERN_ELF) $(MODERN_BUILD_METADATA_JSON)
	@mkdir -p "$(@D)"
	"$(MODERN_OBJCOPY)" --strip-debug -O binary --pad-to $(MODERN_PAD_TO) --gap-fill=0xff "$<" "$@"
	@if ! "$(PYTHON)" "$(MODERN_ROM_HEADER_FINALIZER)" --metadata-json "$(MODERN_BUILD_METADATA_JSON)" "$@"; then rm -f "$@"; exit 1; fi
	@if ! "$(PYTHON)" "$(MODERN_ROM_HEADER_VERIFIER)" --size "$(MODERN_ROM_SIZE)" --metadata-json "$(MODERN_BUILD_METADATA_JSON)" "$@"; then rm -f "$@"; exit 1; fi
	@printf 'Built ROM: %s (config=%s size=%s)\n' "$@" "$(MODERN_CONFIG)" "$(MODERN_ROM_SIZE)"

.PHONY: expansion-modern-rom budget-check
expansion-modern-rom: $(MODERN_ROM)

budget-check: $(MODERN_ELF)
	READELF="$(MODERN_READELF)" "$(PYTHON)" scripts/linker_report/budget.py \
		--map "$(MODERN_MAP)" \
		--elf "$(MODERN_ELF)" \
		--output "$(MODERN_BUDGET_JSON)" \
		--validate-elf \
		--require-positive-headroom ewram \
		--require-positive-headroom iwram

-include $(wildcard $(sort $(MODERN_ALL_DEPS)))
