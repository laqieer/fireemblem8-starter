# Expansion UI localization catalog targets (texts/expansion/).

LOCALIZATION_OUT_DIR := build/expansion-localization/generated

.PHONY: localization-validate localization-generate localization-budget

localization-validate:
	$(PYTHON) -m scripts.localization.cli validate

localization-generate:
	@mkdir -p $(LOCALIZATION_OUT_DIR)
	$(PYTHON) -m scripts.localization.cli generate --out-dir $(LOCALIZATION_OUT_DIR)

localization-budget:
	@mkdir -p $(LOCALIZATION_OUT_DIR)
	$(PYTHON) -m scripts.localization.cli budget --out-dir $(LOCALIZATION_OUT_DIR)
