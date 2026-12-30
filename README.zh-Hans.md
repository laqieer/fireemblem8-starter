# fireemblem8-starter

[English](README.md) | **简体中文** | [日本語](README.ja.md)

[![Build](https://github.com/laqieer/fireemblem8-starter/actions/workflows/build.yml/badge.svg)](https://github.com/laqieer/fireemblem8-starter/actions/workflows/build.yml)

![Fire Emblem 8 Starter Template — 轻量现代 GCC/AAPCS GBA 游戏项目模板](preview/social-preview.png)

面向游戏作者的轻量 **Fire Emblem 8 (GBA)** 独立项目模板，基于 [`laqieer/fireemblem8-expansion`](https://github.com/laqieer/fireemblem8-expansion) 提取。采用现代 `arm-none-eabi` GCC（AAPCS）构建——无需原版 ROM、无需旧版 `agbcc` 编译器、无需 Git 子模块，也无需等待框架全矩阵 CI。

📚 **[项目 Wiki](https://github.com/laqieer/fireemblem8-starter/wiki/Home-ZH)**（[English](https://github.com/laqieer/fireemblem8-starter/wiki) · [日本語](https://github.com/laqieer/fireemblem8-starter/wiki/Home-JA)）— 涵盖[入门与构建系统](https://github.com/laqieer/fireemblem8-starter/wiki/Getting-Started)、[`config.mk` 配置与功能开关](https://github.com/laqieer/fireemblem8-starter/wiki/Configuration-Reference)、[起始章节与事件地图](https://github.com/laqieer/fireemblem8-starter/wiki/Starter-Chapter-and-Events)、[游戏数据与资产清单](https://github.com/laqieer/fireemblem8-starter/wiki/Game-Data-and-Assets)、[文本与多语言](https://github.com/laqieer/fireemblem8-starter/wiki/Text-and-Localization)、[引擎扩展与机制钩子](https://github.com/laqieer/fireemblem8-starter/wiki/Extending-Engine-Code)以及[调试、存档与补丁发布](https://github.com/laqieer/fireemblem8-starter/wiki/Debugging-Testing-and-Distribution)的完整指南。

## 快速开始

1. 点击 GitHub 页面上的 **Use this template → Create a new repository** 创建你自己的项目仓库，然后克隆：
   ```bash
   git clone <你的仓库地址>
   cd <你的仓库目录>
   ```
2. 安装必要构建依赖（`arm-none-eabi-gcc`、`libpng`、`python3`、`numpy`、`pillow`、`g++`、`make`）并完成首次构建：
   ```bash
   ./scripts/quickstart.sh
   ```
   若本机已安装工具链，也可直接运行：
   ```bash
   make -j$(nproc)
   ```
3. 构建产出的可玩 GBA ROM 位于 **`build/release/fe8-starter.gba`**。

## 常用构建命令

| 命令 | 说明 |
| --- | --- |
| `make`（或 `make release`） | 构建当前项目 release ROM（`build/release/<ROM_NAME>.gba`）并校验 GBA 头部 |
| `make debug` | 构建带调试符号与内置调试工具的 debug ROM（`build/debug/<ROM_NAME>.gba`） |
| `make check` | 构建 release ROM + 校验 ROM 头部/元数据、EWRAM/IWRAM 空间余量与仓库洁净度 |
| `make clean_fast` | 清理编译产物但保留战斗动画压缩输出（日常快速重编推荐） |
| `make clean` | 清理全部构建产物（包含战斗动画压缩输出） |

## 从哪里开始修改你的游戏

详细指南见 [`docs/authoring-guide.md`](docs/authoring-guide.md) 或 **[项目 Wiki](https://github.com/laqieer/fireemblem8-starter/wiki/Home-ZH)**。

- **项目身份、ROM 容量、语言与功能开关：** `config.mk`
- **最小可玩起始章（1 张地图、3 名我方、3 名敌方、击破敌将胜利）：**
  - 单位配置与背包：`src/events/prologue-eventudefs.h`
  - 开场与胜利事件：`src/events/prologue-eventscript.h`
  - 胜负条件与触发器：`src/events/prologue-eventinfo.h`
  - 地图布局：`graphics/map/layout/PrologueMap.mar`
  - 章节元数据（标题、BGM、目标文本）：`src/data/chapter_settings.json`
- **核心数值表（单一真源）：** `src/data/*.json`（`characters.json`、`classes.json`、`items.json`、`supports.json`、`terrainstats.json`、`movecost.json`、`weapontriangle.json`）
- **文本与多语言（支持中文/日文/欧语）：**
  - 基础英文文本：`texts/texts.txt`
  - 自定义多语言文本目录：`texts/locales/catalog.<语言>.json`（在 `config.mk` 中配置 `EXPANSION_ENABLED_LOCALES=en,zh-Hans`、`EXPANSION_DEFAULT_LOCALE=zh-Hans` 与 `MODERN_ROM_SIZE=32M` 即可启用）
  - 扩展 UI 文本：`texts/expansion/catalog.<语言>.json`
- **请勿手改生成产物：** `build/**`、`src/msg_data.c`、`include/constants/msg.h`、`src/data/chapter_settings.h`

## 本地试玩、调试与发布注意事项

- **试玩与调试：** 用 [mGBA](https://mgba.io/) 打开 `build/release/fe8-starter.gba` 即可试玩；需要本地调试时可运行 `./scripts/quickstart.sh --install-debug-tools` 按需安装 mGBA 与 ARM GDB。
- **作品分发：** 请勿将含受版权素材的 `.gba` ROM 提交到 Git 或作为公开产物上传，建议使用 `.bps` 或 `.ups` 补丁形式发布（内置辅助脚本：`scripts/modernize/bps_patch.py`）。
- **存档兼容性：** 若你修改了 SRAM 存档结构或永久事件标志语义，请递增 `config.mk` 中的 `EXPANSION_SAVE_COMPAT_EPOCH`。

## 来源与第三方声明

- 提取自 [`laqieer/fireemblem8-expansion`](https://github.com/laqieer/fireemblem8-expansion)（基线说明见 [`UPSTREAM_BASE.md`](UPSTREAM_BASE.md)）。
- 本仓库不新增根目录泛化许可证；保留的构建工具与字库第三方声明位于 `tools/*/LICENSE`、`fonts/cjk/THIRD_PARTY_NOTICES.md`、`fonts/cjk/licenses/Noto-CJK-OFL-1.1.txt`、`fonts/muzaipixel/THIRD_PARTY_NOTICES.md` 及 `fonts/muzaipixel/licenses/MuzaiPixel-OFL-1.1.txt`。
