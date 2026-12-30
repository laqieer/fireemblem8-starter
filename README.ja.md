# fireemblem8-starter

[English](README.md) | [简体中文](README.zh-Hans.md) | **日本語**

[![Build](https://github.com/laqieer/fireemblem8-starter/actions/workflows/build.yml/badge.svg)](https://github.com/laqieer/fireemblem8-starter/actions/workflows/build.yml)

![Fire Emblem 8 Starter Template — 軽量なモダン GCC/AAPCS GBA ゲームテンプレート](preview/social-preview.png)

ゲーム制作者向けの軽量な **Fire Emblem 8 (GBA)** テンプレートリポジトリです。[`laqieer/fireemblem8-expansion`](https://github.com/laqieer/fireemblem8-expansion) から抽出されており、モダンな `arm-none-eabi` GCC（AAPCS）でビルドできます。原版 ROM・旧 `agbcc`・Git サブモジュール・フレームワーク用全構成 CI は不要です。

📚 **[プロジェクト Wiki](https://github.com/laqieer/fireemblem8-starter/wiki/Home-JA)**（[English](https://github.com/laqieer/fireemblem8-starter/wiki) · [简体中文](https://github.com/laqieer/fireemblem8-starter/wiki/Home-ZH)）— [入門とビルドシステム](https://github.com/laqieer/fireemblem8-starter/wiki/Getting-Started)・[`config.mk` 設定と機能フラグ](https://github.com/laqieer/fireemblem8-starter/wiki/Configuration-Reference)・[スターター章とイベント／マップ](https://github.com/laqieer/fireemblem8-starter/wiki/Starter-Chapter-and-Events)・[ゲームデータとアセット](https://github.com/laqieer/fireemblem8-starter/wiki/Game-Data-and-Assets)・[テキストと多言語対応](https://github.com/laqieer/fireemblem8-starter/wiki/Text-and-Localization)・[エンジン拡張](https://github.com/laqieer/fireemblem8-starter/wiki/Extending-Engine-Code)・[デバッグとパッチ配布](https://github.com/laqieer/fireemblem8-starter/wiki/Debugging-Testing-and-Distribution)の詳細ガイドをまとめています。

## クイックスタート

1. GitHub 上で **Use this template → Create a new repository** をクリックし、作成したリポジトリをクローンします：
   ```bash
   git clone <あなたのリポジトリURL>
   cd <リポジトリディレクトリ>
   ```
2. ビルド依存関係（`arm-none-eabi-gcc`・`libpng`・`python3`・`numpy`・`pillow`・`g++`・`make`）をインストールして初回ビルドを実行します：
   ```bash
   ./scripts/quickstart.sh
   ```
   すでにツールチェーンがある場合は直接実行できます：
   ```bash
   make -j$(nproc)
   ```
3. プレイ可能な GBA ROM が **`build/release/fe8-starter.gba`** に出力されます。

## 主なビルドコマンド

| コマンド | 内容 |
| --- | --- |
| `make`（または `make release`） | リリース ROM（`build/release/<ROM_NAME>.gba`）をビルドし GBA ヘッダを検証 |
| `make debug` | デバッグシンボル・デバッグメニュー付きの debug ROM（`build/debug/<ROM_NAME>.gba`）をビルド |
| `make check` | リリース ROM ビルド＋ヘッダ/メタデータ検証・EWRAM/IWRAM 空き容量確認・不要成果物チェック |
| `make clean_fast` | 戦闘アニメ圧縮出力を残してビルド成果物を削除（高速リビルド向け） |
| `make clean` | 戦闘アニメ圧縮出力を含むすべてのビルド成果物を削除 |

## ゲーム内容を編集する場所

詳細は [`docs/authoring-guide.md`](docs/authoring-guide.md) または **[プロジェクト Wiki](https://github.com/laqieer/fireemblem8-starter/wiki/Home-JA)** を参照してください。

- **ROM 識別情報・容量・言語・機能フラグ：** `config.mk`
- **最小プレイ可能スターター章（1 マップ・味方 3 体・敵 3 体・敵将撃破で勝利）：**
  - ユニット配置・所持品：`src/events/prologue-eventudefs.h`
  - 開始／クリアイベント：`src/events/prologue-eventscript.h`
  - 勝敗条件・トリガー：`src/events/prologue-eventinfo.h`
  - マップデータ：`graphics/map/layout/PrologueMap.mar`
  - 章メタデータ（章題・BGM・目標）：`src/data/chapter_settings.json`
- **ゲームデータ表（単一真実源）：** `src/data/*.json`（`characters.json`、`classes.json`、`items.json`、`supports.json`、`terrainstats.json`、`movecost.json`、`weapontriangle.json`）
- **テキスト・多言語対応（日本語／中国語／欧州言語）：**
  - ベース英語テキスト：`texts/texts.txt`
  - 多言語カタログ：`texts/locales/catalog.<locale>.json`（`config.mk` で `EXPANSION_ENABLED_LOCALES=en,ja`・`EXPANSION_DEFAULT_LOCALE=ja`・`MODERN_ROM_SIZE=32M` を設定）
  - 拡張 UI テキスト：`texts/expansion/catalog.<locale>.json`
- **自動生成ファイルは手編集しないでください：** `build/**`、`src/msg_data.c`、`include/constants/msg.h`、`src/data/chapter_settings.h`

## テストプレイ・デバッグ・配布について

- **テストプレイ／デバッグ：** [mGBA](https://mgba.io/) で `build/release/fe8-starter.gba` を起動できます。ローカルデバッグが必要な場合は `./scripts/quickstart.sh --install-debug-tools` で mGBA と ARM GDB を追加インストールできます。
- **作品の配布：** 著作権素材を含む `.gba` ROM は Git へコミットしたり公開配布したりせず、`.bps` / `.ups` パッチ形式で配布してください（補助スクリプト：`scripts/modernize/bps_patch.py`）。
- **セーブ互換性：** SRAM セーブ構造や永続イベントフラグの意味を変更した場合は、`config.mk` の `EXPANSION_SAVE_COMPAT_EPOCH` を増やしてください。

## 派生元とサードパーティ表記

- [`laqieer/fireemblem8-expansion`](https://github.com/laqieer/fireemblem8-expansion) から抽出されています（詳細は [`UPSTREAM_BASE.md`](UPSTREAM_BASE.md)）。
- ルートに包括的ライセンスは設けていません。残存ツールおよびフォントのライセンス・表記は `tools/*/LICENSE`、`fonts/cjk/THIRD_PARTY_NOTICES.md`、`fonts/cjk/licenses/Noto-CJK-OFL-1.1.txt`、`fonts/muzaipixel/THIRD_PARTY_NOTICES.md`、`fonts/muzaipixel/licenses/MuzaiPixel-OFL-1.1.txt` に保持しています。
