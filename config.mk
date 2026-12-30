# Project configuration and GBA ROM identity.
#
# Edit these values to brand your game project. Every setting below is
# validated by scripts/modernize/expansion_config.py before compilation and
# embedded into the GBA ROM header and ExpansionMetadata record.
#
# One-off overrides work on the command line, e.g.:
#   make MODERN_ROM_SIZE=32M EXPANSION_ENABLED_LOCALES=en,zh-Hans

# --- Output filename stem (build/release/$(ROM_NAME).gba) -------------------
ROM_NAME ?= fe8-starter

# --- Project semantic version (each component 0..255) -----------------------
EXPANSION_VERSION_MAJOR ?= 0
EXPANSION_VERSION_MINOR ?= 1
EXPANSION_VERSION_PATCH ?= 0

# --- GBA cartridge header identity ------------------------------------------
# Defaults use a non-vanilla title and game code to identify your project and
# avoid flashcart kernels (such as EZ-FLASH OMEGA) patching vanilla FE8 offsets.
#   EXPANSION_ROM_TITLE      -- up to 12 printable-ASCII bytes (NUL-padded).
#   EXPANSION_ROM_GAME_CODE  -- exactly 4 printable-ASCII bytes.
#   EXPANSION_ROM_MAKER_CODE -- exactly 2 printable-ASCII bytes.
#   EXPANSION_ROM_REVISION   -- integer in [0, 255].
EXPANSION_ROM_TITLE      ?= FE8STARTER
EXPANSION_ROM_GAME_CODE  ?= B8SX
EXPANSION_ROM_MAKER_CODE ?= 01
EXPANSION_ROM_REVISION   ?= 0

# Optional explicit 4..40 hex build commit override (empty -> git rev-parse HEAD).
EXPANSION_BUILD_ID ?=

# --- Save-format compatibility epoch (0..65535) -----------------------------
# Bump this ONLY when your changes make existing SRAM saves incompatible
# (e.g. changing save struct layout or permanent flag semantics).
EXPANSION_SAVE_COMPAT_EPOCH ?= 2

# --- Localization -----------------------------------------------------------
# Comma-separated locales: must include "en". Supported real locales:
#   en, ja, zh-Hans, fr, de, es, it (plus qps-ploc pseudo-locale).
# Enabling any real non-English locale requires MODERN_ROM_SIZE=32M.
EXPANSION_ENABLED_LOCALES ?= en
EXPANSION_DEFAULT_LOCALE  ?= en
EXPANSION_PSEUDO_LOCALE   ?= 0

# --- Optional feature flags (0 or 1) ----------------------------------------
EXPANSION_MECHANICS_HOOKS          ?= 0
EXPANSION_MECHANICS_SAMPLE         ?= 0
EXPANSION_DANGER_OVERLAY_MENU      ?= 0
EXPANSION_STARTER_CONTENT          ?= 0
EXPANSION_AOE_REFERENCE            ?= 0
EXPANSION_CUSTOM_SPELL_EFFECTS     ?= 0
ASSET_MANIFEST                     ?= assets/manifest.json
EXPANSION_BLUE_PHASE_DELEGATE      ?= 0
EXPANSION_LOCALIZED_TEXT_AUTO_WRAP ?= 0
EXPANSION_CASUAL_MODE              ?= 0
EXPANSION_BGM_CONTINUATION_POLICY  ?= preserve
EXPANSION_HQ_MIXER                 ?= 0
EXPANSION_AUTOPLAY_STRATEGIES      ?= 0
EXPANSION_AUTOPLAY_PLANNER         ?= 0

# --- Flashcart-safety & debug-menu switches ---------------------------------
EXPANSION_DISABLE_AUTOSAVE         ?= 0
EXPANSION_FLASHCART_SAFE_HEADER    ?= 0
EXPANSION_EZFLASH_OMEGA            ?= 0
EXPANSION_UNIT_STAT_DEBUG_MENU     ?= 0
EXPANSION_MUZAIPIXEL_FALLBACK      ?= 1

EXPANSION_AUTOPLAY_PLANNER_SCENARIO_ID ?= 0x00009201
