# fireemblem8-starter

**English** | [简体中文](README.zh-Hans.md) | [日本語](README.ja.md)

[![Build](https://github.com/laqieer/fireemblem8-starter/actions/workflows/build.yml/badge.svg)](https://github.com/laqieer/fireemblem8-starter/actions/workflows/build.yml)

![Fire Emblem 8 Starter Template — Lightweight GCC/AAPCS GBA Game Project](preview/social-preview.png)

A lightweight, ready-to-build **Fire Emblem 8 (GBA)** game project template derived from [`laqieer/fireemblem8-expansion`](https://github.com/laqieer/fireemblem8-expansion). Built with modern `arm-none-eabi` GCC (AAPCS) — no original ROM, no legacy `agbcc` compiler, no Git submodules, and no framework test matrix required.

📚 **[Project Wiki](https://github.com/laqieer/fireemblem8-starter/wiki)** ([简体中文](https://github.com/laqieer/fireemblem8-starter/wiki/Home-ZH) · [日本語](https://github.com/laqieer/fireemblem8-starter/wiki/Home-JA)) — complete guides for [getting started & build targets](https://github.com/laqieer/fireemblem8-starter/wiki/Getting-Started), [`config.mk` & feature flags](https://github.com/laqieer/fireemblem8-starter/wiki/Configuration-Reference), [starter chapter & events](https://github.com/laqieer/fireemblem8-starter/wiki/Starter-Chapter-and-Events), [game data & assets](https://github.com/laqieer/fireemblem8-starter/wiki/Game-Data-and-Assets), [text & localization](https://github.com/laqieer/fireemblem8-starter/wiki/Text-and-Localization), [engine extensions](https://github.com/laqieer/fireemblem8-starter/wiki/Extending-Engine-Code), and [debugging & distribution](https://github.com/laqieer/fireemblem8-starter/wiki/Debugging-Testing-and-Distribution).

## Quick Start

1. Click **Use this template → Create a new repository** on GitHub, then clone your repository:
   ```bash
   git clone <your-repo-url>
   cd <your-repo-dir>
   ```
2. Install build dependencies (`arm-none-eabi-gcc`, `libpng`, `python3`, `numpy`, `pillow`, `g++`, `make`) and run the first build:
   ```bash
   ./scripts/quickstart.sh
   ```
   Or build directly if the toolchain is already installed:
   ```bash
   make -j$(nproc)
   ```
3. Your playable GBA ROM is output to **`build/release/fe8-starter.gba`**.

## Build Commands

| Command | Description |
| --- | --- |
| `make` (or `make release`) | Build the release ROM (`build/release/<ROM_NAME>.gba`) and verify its GBA header |
| `make debug` | Build the debug ROM (`build/debug/<ROM_NAME>.gba`) with symbols and debug tools |
| `make check` | Build release ROM + verify header/metadata, EWRAM/IWRAM headroom, and artifact hygiene |
| `make clean_fast` | Clean build outputs while keeping compressed battle animations (fast rebuild) |
| `make clean` | Clean all build outputs including compressed battle animations |

## Where to Edit Your Game

See [`docs/authoring-guide.md`](docs/authoring-guide.md) or the **[Project Wiki](https://github.com/laqieer/fireemblem8-starter/wiki)** for the complete walkthrough.

- **Project identity, ROM size, locales & features:** `config.mk`
- **Starter chapter (1 playable map, 3 allies, 3 enemies, defeat-boss victory):**
  - Units & inventory: `src/events/prologue-eventudefs.h`
  - Opening / victory events: `src/events/prologue-eventscript.h`
  - Victory / defeat triggers: `src/events/prologue-eventinfo.h`
  - Map layout: `graphics/map/layout/PrologueMap.mar`
  - Chapter metadata (title, BGM, objective): `src/data/chapter_settings.json`
- **Game data tables (single source of truth):** `src/data/*.json` (`characters.json`, `classes.json`, `items.json`, `supports.json`, `terrainstats.json`, `movecost.json`, `weapontriangle.json`)
- **Text & localization:**
  - Base English messages: `texts/texts.txt`
  - Optional localized game text (`ja`, `zh-Hans`, `fr`, `de`, `es`, `it`): `texts/locales/catalog.<locale>.json` (enable in `config.mk` with `MODERN_ROM_SIZE=32M`)
  - Expansion UI labels: `texts/expansion/catalog.<locale>.json`
- **Never hand-edit generated files:** `build/**`, `src/msg_data.c`, `include/constants/msg.h`, `src/data/chapter_settings.h`

## Playtesting, Debugging & Sharing

- **Playtesting:** Open `build/release/fe8-starter.gba` in [mGBA](https://mgba.io/) (or pass `--install-debug-tools` to `./scripts/quickstart.sh` to install `mgba-sdl` and ARM GDB).
- **Sharing your game:** Never commit or publicly upload `.gba` ROMs containing copyrighted assets. Distribute your release as a `.bps` or `.ups` patch instead (helper: `scripts/modernize/bps_patch.py`).
- **Save compatibility:** Whenever you change SRAM save layout or permanent event-flag semantics, increment `EXPANSION_SAVE_COMPAT_EPOCH` in `config.mk`.

## Provenance & Third-Party Notices

- Derived from [`laqieer/fireemblem8-expansion`](https://github.com/laqieer/fireemblem8-expansion) (see [`UPSTREAM_BASE.md`](UPSTREAM_BASE.md)).
- This repository carries no blanket root license; retained host tool licenses and font third-party notices live in `tools/*/LICENSE`, `fonts/cjk/THIRD_PARTY_NOTICES.md`, `fonts/cjk/licenses/Noto-CJK-OFL-1.1.txt`, `fonts/muzaipixel/THIRD_PARTY_NOTICES.md`, and `fonts/muzaipixel/licenses/MuzaiPixel-OFL-1.1.txt`.
