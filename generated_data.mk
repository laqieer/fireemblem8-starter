# Generated C data table rules (JSON -> build/generated/data/*.c).
#
# JSON files under src/data/*.json are the single source of truth for classes,
# items, supports, characters, terrain stats, movement costs, weapon triangle,
# chapter objectives, autoplay strategies, UI presentation, and Chapter 2 data.
# All generated C files and inventory reports stay under build/.

GENERATED_DATA_PY := $(PYTHON) -m scripts.generated_data
GENERATED_DATA_OUT_DIR ?= build/generated/data
GENERATED_DATA_INVENTORY_DIR := $(GENERATED_DATA_OUT_DIR)/reports
GENERATED_DATA_CLI := $(GENERATED_DATA_PY) --inventory-dir $(GENERATED_DATA_INVENTORY_DIR)
GENERATED_DATA_GEN_FLAGS := --no-roundtrip
GENERATED_DATA_IDSPACE_CLI := $(GENERATED_DATA_PY).idspace
GENERATED_DATA_TABLES := supports units shops traps items classes characters eventscripts eventlists chapterbundle chapterobjectives autoplaystrategies terrainstats movecost weapontriangle ui_presentation

.PHONY: generated-data-validate generated-data-generate

generated-data-validate:
	@for table in $(GENERATED_DATA_TABLES); do \
		$(GENERATED_DATA_CLI) validate $(GENERATED_DATA_GEN_FLAGS) --table $$table || exit 1; \
	done

generated-data-generate:
	@for table in $(GENERATED_DATA_TABLES); do \
		$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table $$table --out-dir $(GENERATED_DATA_OUT_DIR) || exit 1; \
	done
	@$(GENERATED_DATA_IDSPACE_CLI) active-generate --out-dir $(GENERATED_DATA_OUT_DIR)

# --- Whole-table linked JSON sources (single source of truth; hand C removed) ---
GENERATED_DATA_LINKED_TABLES := classes items supports characters
GENERATED_DATA_LINKED_HAND_SOURCES := $(addprefix src/data_,$(addsuffix .c,$(GENERATED_DATA_LINKED_TABLES)))
GENERATED_DATA_LINKED_C := $(addprefix $(GENERATED_DATA_OUT_DIR)/data_,$(addsuffix .c,$(GENERATED_DATA_LINKED_TABLES)))

GENERATED_DATA_SHARED_PY_SOURCES := $(wildcard scripts/generated_data/*.py)

# --- Item ID cap tracking ---------------------------------------------------
GENERATED_DATA__SQ := '
GENERATED_DATA_ITEM_CAP_SHELL_ARG := $(GENERATED_DATA__SQ)$(subst $(GENERATED_DATA__SQ),$(GENERATED_DATA__SQ)\$(GENERATED_DATA__SQ)$(GENERATED_DATA__SQ),$(FE8_ITEM_ID_CAP))$(GENERATED_DATA__SQ)
GENERATED_DATA_ITEM_CAP := $(shell FE8_ITEM_ID_CAP=$(GENERATED_DATA_ITEM_CAP_SHELL_ARG) $(PYTHON) -c "import scripts.generated_data.idspace as i; print('0x%02X' % i.resolve_item_id_cap())" 2>/dev/null)
ifeq ($(GENERATED_DATA_ITEM_CAP),)
$(error FE8_ITEM_ID_CAP='$(FE8_ITEM_ID_CAP)' is not a valid item ID cap (expected 0x00..0xFF))
endif

GENERATED_DATA_ITEM_CAP_STAMP := $(GENERATED_DATA_OUT_DIR)/.item_id_cap.stamp
.PHONY: FORCE_GENERATED_DATA_ITEM_CAP
FORCE_GENERATED_DATA_ITEM_CAP:

$(GENERATED_DATA_ITEM_CAP_STAMP): FORCE_GENERATED_DATA_ITEM_CAP
	@mkdir -p "$(@D)"
	@printf 'item_id_cap=%s\n' '$(GENERATED_DATA_ITEM_CAP)' > "$@.tmp"
	@if [ ! -f "$@" ] || ! cmp -s "$@.tmp" "$@"; then mv -f "$@.tmp" "$@"; else rm -f "$@.tmp"; fi
	@$(GENERATED_DATA_IDSPACE_CLI) active-heal --out-dir $(GENERATED_DATA_OUT_DIR) >/dev/null
	@$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table items --out-dir $(GENERATED_DATA_OUT_DIR) >/dev/null

GENERATED_DATA_ACTIVE_HEADER := $(GENERATED_DATA_OUT_DIR)/id_space_active.h
GENERATED_DATA_ACTIVE_JSON   := $(GENERATED_DATA_OUT_DIR)/id_space_active_audit.json
GENERATED_DATA_ACTIVE_MD     := $(GENERATED_DATA_OUT_DIR)/id_space_active_audit.md
GENERATED_DATA_ACTIVE_OUTPUTS := $(GENERATED_DATA_ACTIVE_HEADER) $(GENERATED_DATA_ACTIVE_JSON) $(GENERATED_DATA_ACTIVE_MD)
GENERATED_DATA_CENSUS_INPUTS := scripts/generated_data/consumer_census.py scripts/generated_data/consumer_classification.json

$(GENERATED_DATA_ACTIVE_OUTPUTS) &: \
		$(GENERATED_DATA_ITEM_CAP_STAMP) \
		$(GENERATED_DATA_SHARED_PY_SOURCES) \
		$(GENERATED_DATA_CENSUS_INPUTS) \
		$(wildcard scripts/generated_data/items/*.py) \
		src/data/items.json \
		src/data/items_expansion.json \
		include/constants/items.h \
		include/constants/items_expansion.h
	@mkdir -p $(GENERATED_DATA_OUT_DIR)
	$(GENERATED_DATA_IDSPACE_CLI) active-generate --out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_CONFIG_INPUTS_classes := \
	include/constants/classes.h include/bmunit.h include/bmitem.h \
	include/ekrbattle.h include/variables.h include/constants/msg.h \
	src/portrait_data.c src/unit_icon_wait_data.c

GENERATED_DATA_CONFIG_INPUTS_items := \
	include/constants/items.h include/bmitem.h include/variables.h \
	include/constants/msg.h src/data/data_item_icon.c \
	include/constants/items_expansion.h src/data/items_expansion.json \
	$(GENERATED_DATA_ITEM_CAP_STAMP) $(GENERATED_DATA_ACTIVE_HEADER)

GENERATED_DATA_CONFIG_INPUTS_supports := \
	include/constants/characters.h include/types.h

GENERATED_DATA_CONFIG_INPUTS_characters := \
	include/constants/characters.h include/constants/classes.h \
	include/bmunit.h include/bmitem.h include/constants/msg.h \
	src/portrait_data.c src/face.c assets/manifest.json \
	assets/portrait_registry.json $(wildcard scripts/assets/*.py)

define GENERATED_DATA_LINK_TABLE_RULES
$(GENERATED_DATA_OUT_DIR)/data_$(1).c: src/data/$(1).json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/$(1)/*.py) $(GENERATED_DATA_CONFIG_INPUTS_$(1))
	@mkdir -p $$(@D)
	$$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table $(1) --out-dir $(GENERATED_DATA_OUT_DIR)
	@test -e $$@ || { echo "error: generated-data table '$(1)' did not produce $$@" >&2; exit 1; }
endef
$(foreach t,$(GENERATED_DATA_LINKED_TABLES),$(eval $(call GENERATED_DATA_LINK_TABLE_RULES,$(t))))

# --- Starter content build-local text header --------------------------------
GENERATED_DATA_CONTENT_TEXT_HEADER  := $(GENERATED_DATA_OUT_DIR)/items_expansion_content_text.h
GENERATED_DATA_CONTENT_TEXT_STAMP   := $(GENERATED_DATA_OUT_DIR)/.starter_content.stamp
.PHONY: FORCE_GENERATED_DATA_CONTENT_TEXT
FORCE_GENERATED_DATA_CONTENT_TEXT:

$(GENERATED_DATA_CONTENT_TEXT_STAMP): FORCE_GENERATED_DATA_CONTENT_TEXT
	@mkdir -p "$(@D)"
	@printf 'starter_content=%s item_id_cap=%s\n' '$(EXPANSION_STARTER_CONTENT)' '$(GENERATED_DATA_ITEM_CAP)' > "$@.tmp"
	@if [ ! -f "$@" ] || ! cmp -s "$@.tmp" "$@"; then mv -f "$@.tmp" "$@"; else rm -f "$@.tmp"; fi

$(GENERATED_DATA_CONTENT_TEXT_HEADER): \
		$(GENERATED_DATA_CONTENT_TEXT_STAMP) \
		$(GENERATED_DATA_SHARED_PY_SOURCES) \
		$(wildcard scripts/generated_data/items/*.py) \
		src/data/items.json src/data/items_expansion.json \
		include/constants/items.h include/constants/items_expansion.h
	@mkdir -p $(GENERATED_DATA_OUT_DIR)
	EXPANSION_STARTER_CONTENT='$(EXPANSION_STARTER_CONTENT)' \
		$(GENERATED_DATA_CLI) content-text --out-dir $(GENERATED_DATA_OUT_DIR)

# --- Additive generated tables ----------------------------------------------
GENERATED_DATA_CHAPTEROBJECTIVES_SOURCE ?= src/data/chapter_objectives.json
GENERATED_DATA_CHAPTEROBJECTIVES_CHAPTERBUNDLE_SOURCE ?= src/data
GENERATED_DATA_CHAPTEROBJECTIVES_ENABLE_RESULT := $(shell \
	$(PYTHON) -m scripts.generated_data.chapterobjectives.enabled \
	--source "$(GENERATED_DATA_CHAPTEROBJECTIVES_SOURCE)" 2>&1)
ifeq ($(GENERATED_DATA_CHAPTEROBJECTIVES_ENABLE_RESULT),1)
GENERATED_DATA_CHAPTEROBJECTIVES_ENABLED := 1
else ifeq ($(GENERATED_DATA_CHAPTEROBJECTIVES_ENABLE_RESULT),0)
GENERATED_DATA_CHAPTEROBJECTIVES_ENABLED := 0
else
$(error unable to resolve chapter objective enablement: $(GENERATED_DATA_CHAPTEROBJECTIVES_ENABLE_RESULT))
endif
GENERATED_DATA_CHAPTEROBJECTIVES_C := $(GENERATED_DATA_OUT_DIR)/data_chapter_objectives.c
$(GENERATED_DATA_CHAPTEROBJECTIVES_C): $(GENERATED_DATA_CHAPTEROBJECTIVES_SOURCE) \
		$(GENERATED_DATA_SHARED_PY_SOURCES) \
		$(wildcard scripts/generated_data/chapterobjectives/*.py) \
		include/constants/chapters.h include/constants/characters.h \
		include/constants/event-flags.h include/bmunit.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table chapterobjectives \
		--source $(GENERATED_DATA_CHAPTEROBJECTIVES_SOURCE) \
		--dep-source chapterbundle=$(GENERATED_DATA_CHAPTEROBJECTIVES_CHAPTERBUNDLE_SOURCE) \
		--out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_AUTOPLAYSTRATEGIES_SOURCE ?= src/data/autoplay_strategies.json
GENERATED_DATA_AUTOPLAYSTRATEGIES_C := $(GENERATED_DATA_OUT_DIR)/data_autoplay_strategies.c
GENERATED_DATA_AUTOPLAYSTRATEGIES_STAMP := $(GENERATED_DATA_OUT_DIR)/.autoplaystrategies.stamp
.PHONY: FORCE_AUTOPLAYSTRATEGIES_STAMP
FORCE_AUTOPLAYSTRATEGIES_STAMP:

$(GENERATED_DATA_AUTOPLAYSTRATEGIES_STAMP): FORCE_AUTOPLAYSTRATEGIES_STAMP
	@mkdir -p $(@D)
	@printf 'reference_profiles=%s\n' '$(EXPANSION_AUTOPLAY_STRATEGIES)' > "$@.tmp"
	@if [ ! -f "$@" ] || ! cmp -s "$@.tmp" "$@"; then mv -f "$@.tmp" "$@"; else rm -f "$@.tmp"; fi

$(GENERATED_DATA_AUTOPLAYSTRATEGIES_C): $(GENERATED_DATA_AUTOPLAYSTRATEGIES_SOURCE) \
		$(GENERATED_DATA_AUTOPLAYSTRATEGIES_STAMP) \
		$(GENERATED_DATA_SHARED_PY_SOURCES) \
		$(wildcard scripts/generated_data/autoplaystrategies/*.py) \
		include/constants/chapters.h include/constants/characters.h \
		include/constants/event-flags.h include/expansion_autoplay_strategies.h \
		include/expansion_chapter_objectives.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table autoplaystrategies \
		--source $(GENERATED_DATA_AUTOPLAYSTRATEGIES_SOURCE) \
		--dep-source chapterobjectives=$(GENERATED_DATA_CHAPTEROBJECTIVES_SOURCE) \
		--dep-source chapterbundle=$(GENERATED_DATA_CHAPTEROBJECTIVES_CHAPTERBUNDLE_SOURCE) \
		--reference-profiles $(EXPANSION_AUTOPLAY_STRATEGIES) \
		--out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_CH2_UNITS_C := $(GENERATED_DATA_OUT_DIR)/data_ch2_units.c
$(GENERATED_DATA_CH2_UNITS_C): src/data/ch2_units.json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/units/*.py) include/constants/characters.h include/constants/classes.h include/constants/items.h include/bmunit.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table units --out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_CH2_TRAPS_C := $(GENERATED_DATA_OUT_DIR)/data_ch2_traps.c
$(GENERATED_DATA_CH2_TRAPS_C): src/data/ch2_traps.json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/traps/*.py) include/bmtrick.h include/constants/items.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table traps --out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_CH2_SHOPS_C := $(GENERATED_DATA_OUT_DIR)/data_ch2_shops.c
$(GENERATED_DATA_CH2_SHOPS_C): src/data/ch2_shops.json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/shops/*.py) include/constants/items.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table shops --out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_CH2_EVENTLISTS_C := $(GENERATED_DATA_OUT_DIR)/data_ch2_eventlists.c
$(GENERATED_DATA_CH2_EVENTLISTS_C): src/data/ch2_eventlists.json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/eventlists/*.py) include/constants/characters.h include/constants/event-flags.h include/bmunit.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table eventlists --out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_TERRAINSTATS_C := $(GENERATED_DATA_OUT_DIR)/data_terrainstats.c
$(GENERATED_DATA_TERRAINSTATS_C): src/data/terrainstats.json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/terrainstats/*.py) include/constants/terrains.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table terrainstats --out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_MOVECOST_C := $(GENERATED_DATA_OUT_DIR)/data_movecost.c
$(GENERATED_DATA_MOVECOST_C): src/data/movecost.json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/movecost/*.py) include/constants/terrains.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table movecost --out-dir $(GENERATED_DATA_OUT_DIR)

GENERATED_DATA_WEAPONTRIANGLE_C := $(GENERATED_DATA_OUT_DIR)/data_weapontriangle.c
$(GENERATED_DATA_WEAPONTRIANGLE_C): src/data/weapontriangle.json $(GENERATED_DATA_SHARED_PY_SOURCES) $(wildcard scripts/generated_data/weapontriangle/*.py) include/bmitem.h
	@mkdir -p $(@D)
	$(GENERATED_DATA_CLI) generate $(GENERATED_DATA_GEN_FLAGS) --table weapontriangle --out-dir $(GENERATED_DATA_OUT_DIR)
