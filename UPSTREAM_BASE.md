# Upstream Framework Baseline

This starter template was extracted from a verified revision of
[`laqieer/fireemblem8-expansion`](https://github.com/laqieer/fireemblem8-expansion)
for game authors who want a lightweight, ready-to-build GBA Fire Emblem project
without carrying framework R&D, archival decompilation, or full-matrix CI overhead.

- **Upstream repository:** `laqieer/fireemblem8-expansion`
- **Baseline commit:** `ccfc6973e5925fc1306703d3cc892ca7e9bfc576`
- **Design record:** [`laqieer/fireemblem8-expansion#689`](https://github.com/laqieer/fireemblem8-expansion/discussions/689)

Game authors do **not** need to sync upstream decompilation changes or match
vanilla ROM bytes. This record exists only so template maintainers can cleanly
select verified engine fixes when desired.

## Path Ownership Map

### Engine-shared paths (candidates for selective maintainer updates)
- `src/` (excluding starter chapter overrides below)
- `include/`
- `asm/arm.s`, `asm/arm_call.s`, `asm/macros/`
- `linker/expansion.ld`, `linker/iwram.ld`
- `scripts/generated_data/`, `scripts/assets/`, `scripts/texttools/`, `scripts/linker_report/budget.py`
- `scripts/modernize/finalize_rom_header.py`, `scripts/modernize/verify_rom_header.py`, `scripts/modernize/bgm_registry.py`, `scripts/modernize/bps_patch.py`
- `tools/` host build tools (`aif2pcm`, `bin2c`, `gbagfx`, `jsonproc`, `mid2agb`, `preproc`, `scaninc`, `textencode`)

### Starter-owned paths (project/template specific)
- `config.mk`, `Makefile`, `modern.mk`, `generated_data.mk`, `assets.mk`, `localization.mk`
- `asm/fe6sio.s` (stubbed; no `mgfembp` submodule)
- `src/events/prologue-eventinfo.h`, `src/events/prologue-eventscript.h`, `src/events/prologue-eventudefs.h`
- `src/gamecontrol.c` (direct entry to starter Prologue on New Game)
- `src/data/*.json` (single source of truth; unlinked hand-C duplicates removed)
- `texts/texts.txt`, `texts/expansion/`, `texts/locales/catalog.*.json`
- `scripts/localization/starter_game_catalog.py`, `scripts/quickstart.sh`, `scripts/artifact_guard.py`
- `.github/workflows/build.yml`, `README*.md`, `docs/`
