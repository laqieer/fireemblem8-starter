# Authoring Guide

This guide covers the everyday workflow for turning `fireemblem8-starter` into your own GBA Fire Emblem project.

For extended reference guides (all `config.mk` feature flags, asset manifests, localization catalogs, mechanics hooks, GDB debugging, and SRAM save tools), see the **[Project Wiki](https://github.com/laqieer/fireemblem8-starter/wiki)**.

## 1. Project Identity & Configuration (`config.mk`)

Edit `config.mk` to configure your project before sharing test builds:

- `ROM_NAME` — output stem (`build/release/<ROM_NAME>.gba`).
- `EXPANSION_ROM_TITLE` (max 12 ASCII chars) and `EXPANSION_ROM_GAME_CODE` (4 ASCII chars) — keep these distinct from vanilla `FIREEMBLEM2E` / `BE8E` so flashcart kernels (such as EZ-FLASH OMEGA) do not patch shifted addresses.
- `EXPANSION_VERSION_MAJOR/MINOR/PATCH` — embedded into ROM metadata.
- `EXPANSION_SAVE_COMPAT_EPOCH` — bump this integer whenever your project changes SRAM save-struct layout or permanent-flag semantics so old saves are cleanly classified rather than misread.
- Optional switches (`EXPANSION_CASUAL_MODE`, `EXPANSION_DANGER_OVERLAY_MENU`, `EXPANSION_MECHANICS_HOOKS`, `EXPANSION_HQ_MIXER`, `EXPANSION_EZFLASH_OMEGA`, etc.) — validated automatically before compilation.

For local untracked overrides, create a gitignored `config.local.mk` or pass overrides on the command line (`make MODERN_ROM_SIZE=32M`).

## 2. Editing the Starter Chapter & Adding Chapters

Starting a New Game jumps straight into `CHAPTER_L_PROLOGUE` (skipping the original Sacred Stones intro monologue and world map cutscene via `GameCtrl_CheckNewGameAndBranch` in `src/gamecontrol.c`).

- **Units & items:** `src/events/prologue-eventudefs.h` (`UnitDef_Event_PrologueAlly`, `UnitDef_Event_PrologueEnemy`).
- **Opening & victory scripts:** `src/events/prologue-eventscript.h`. When you are ready to connect Chapter 1, replace `MNTS(0)` in `EventScr_Prologue_EndingScene` with `MNC2(CHAPTER_L_1)`.
- **Victory / defeat rules:** `src/events/prologue-eventinfo.h` (`DefeatBoss`, `CauseGameOverIfLordDies`, turn/character/location triggers).
- **Map layout:** `graphics/map/layout/PrologueMap.mar` (or add a Tiled `.tmx` map via `assets/manifest.json`).
- **Chapter settings:** `src/data/chapter_settings.json` (entry `0` is Prologue; edit chapter title text ID, BGM, tileset, and objective text).

## 3. Editing Game Data Tables (Single Source of Truth)

Edit the JSON sources under `src/data/` directly — never hand-edit generated outputs under `build/generated/data/`:

- `src/data/characters.json` — character stats, growths, portraits, affinities
- `src/data/classes.json` — class bases, caps, promotions, weapon ranks
- `src/data/items.json` — weapons, staves, consumables, prices, effects
- `src/data/supports.json` — support pairs and bonuses
- `src/data/terrainstats.json`, `src/data/movecost.json`, `src/data/weapontriangle.json` — terrain combat/heal tables, movement costs, and weapon triangle rules

Run `make generated-data-validate` to validate all JSON schemas without rebuilding the whole ROM.

## 4. Text & Multilingual Authoring (EN / JA / ZH-Hans / EU)

- **Base text (`texts/texts.txt`):** Add named messages with `## MSG_MY_KEY` and end each entry with `[X]`. Use portrait and control macros from `texts/textdefs.txt` (e.g. `[OpenMidLeft][LoadFace][FID_Eirika]`, `[NL]`, `[A]`). `src/msg_data.c` and `include/constants/msg.h` are generated automatically — do not hand-edit them.
- **Additional languages (`texts/locales/catalog.<locale>.json`):** Map any `MSG_*` symbol (or hex ID) to its UTF-8 translation. Untranslated entries automatically fall back to English at runtime. Pre-packed runtime CJK, EU, and MuzaiPixel pixel fonts live under `graphics/fonts/`.
- **Enable multilingual builds:** Real non-English locales require a 32 MiB ROM:
  ```bash
  make MODERN_ROM_SIZE=32M \
    EXPANSION_ENABLED_LOCALES=en,ja,zh-Hans \
    EXPANSION_DEFAULT_LOCALE=zh-Hans -j$(nproc)
  ```
  Or persist those three variables in `config.mk`.

## 5. Local Playtesting, Debugging & Distribution

- **Normal playtesting:** Open `build/release/fe8-starter.gba` in [mGBA](https://mgba.io/).
- **GDB debugging:** Build a debug ROM (`make debug -j$(nproc)`), launch `mgba --gdb build/debug/fe8-starter.gba`, and attach `gdb-multiarch build/debug/fe8-starter.elf` (`target remote localhost:2345`).
- **Incremental builds:** After editing code, units, events, JSON tables, or text, just run `make -j$(nproc)` — only changed files recompile (typically a few seconds). Use `make clean_fast` when you need a fresh compile without recompressing battle animations.
- **Distributing patches:** Keep `.gba` ROMs out of Git (`make check` enforces `scripts/artifact_guard.py`). Generate a `.bps` patch against your legally obtained clean FE8U ROM with:
  ```bash
  python3 scripts/modernize/bps_patch.py create \
    --source /path/to/clean-fe8u.gba \
    --target build/release/fe8-starter.gba \
    --output my-game.bps
  ```
