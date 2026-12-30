#!/usr/bin/env python3
"""Lightweight project-owned game-text localization catalog generator.

Generates the four C/header files consumed by ``src/localized_game_text.c``
directly from ``texts/texts.txt`` (English base) and optional per-locale JSON
catalogs under ``texts/locales/catalog.<locale>.json`` -- without requiring
vanilla FE8 alignment or audit corpora (Decision 1A).

Untranslated message IDs are emitted as absent entries so the runtime cleanly
falls back to the shared English catalog.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Dict, Iterable, List, Mapping, Optional, Sequence, Tuple

_REPO_ROOT = Path(__file__).resolve().parents[2]
if str(_REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(_REPO_ROOT))

from scripts.texttools import textprocess
from scripts.texttools.multilang_codec import build_catalog

LOCALE_IDS: Tuple[str, ...] = ("ja", "zh-Hans", "fr", "de", "es", "it")
TARGET_STORAGE_BYTES = 0x1000
NULL_OFFSET = 0xFFFFFFFF
NULL_ROOT_INDEX = 0xFFFFFFFF

PROVIDER_NONE = 0
PROVIDER_AUTHORED = 3
FALLBACK_NONE = 0

OUTPUT_CONFIG_HEADER_NAME = "localized_game_text_data.h"
OUTPUT_DECLARATIONS_HEADER_NAME = "game_localization_declarations.h"
OUTPUT_HEADER_NAME = "game_localization_catalog.h"
OUTPUT_SOURCE_NAME = "game_localization_catalog.c"

_MSG_DEFINE_RE = re.compile(r"^\s*#define\s+(MSG_[A-Za-z0-9_]+)\s+(0x[0-9A-Fa-f]+|[0-9]+)\b")
_TEXT_CONTROL_RE = re.compile(r"\[([^\[\]\r\n]+)\]")


class StarterLocalizationError(RuntimeError):
    """Raised when a starter game-text catalog cannot be compiled."""


def _write_if_changed(path: Path, content: str) -> bool:
    path.parent.mkdir(parents=True, exist_ok=True)
    encoded = content.encode("utf-8")
    if path.exists() and path.read_bytes() == encoded:
        return False
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_bytes(encoded)
    tmp.replace(path)
    return True


def _locale_suffix(locale: str) -> str:
    if locale == "en":
        return "English"
    parts = locale.replace("-", "_").split("_")
    return "".join(part[:1].upper() + part[1:] for part in parts if part)


def _locale_macro(locale: str) -> str:
    return locale.replace("-", "_").upper()


def _wrap_values(values: Iterable[str], *, indent: str, per_line: int) -> List[str]:
    current: List[str] = []
    lines: List[str] = []
    for value in values:
        current.append(value)
        if len(current) == per_line:
            lines.append(indent + ", ".join(current) + ",")
            current = []
    if current:
        lines.append(indent + ", ".join(current) + ",")
    if not lines:
        lines.append(indent + "0u,")
    return lines


def _parse_msg_header(path: Path) -> Tuple[int, Dict[str, int]]:
    if not path.is_file():
        raise StarterLocalizationError(f"missing target message header: {path}")
    symbols: Dict[str, int] = {}
    max_id = -1
    for line in path.read_text(encoding="utf-8").splitlines():
        match = _MSG_DEFINE_RE.match(line)
        if not match:
            continue
        name, raw_val = match.groups()
        val = int(raw_val, 0)
        symbols[name] = val
        if val > max_id:
            max_id = val
    if max_id < 0:
        raise StarterLocalizationError(f"no MSG_* definitions found in {path}")
    return max_id + 1, symbols


def _encode_text_stream(text: str, control_chars: Mapping[str, Tuple[int, ...]], source_name: str) -> bytes:
    """Expand [Control] tags using texts/textdefs.txt and encode literal UTF-8."""
    out = bytearray()
    pos = 0
    for match in _TEXT_CONTROL_RE.finditer(text):
        literal = text[pos:match.start()]
        if "[" in literal or "]" in literal:
            raise StarterLocalizationError(f"{source_name}: malformed bracket in text")
        out.extend(literal.encode("utf-8"))
        tag = match.group(1)
        if tag in control_chars:
            out.extend(control_chars[tag])
        elif tag.startswith("0x") or tag.startswith("0X"):
            try:
                out.append(int(tag, 16) & 0xFF)
            except ValueError as exc:
                raise StarterLocalizationError(
                    f"{source_name}: invalid hex control [{tag}]"
                ) from exc
        else:
            raise StarterLocalizationError(f"{source_name}: unknown text control [{tag}]")
        pos = match.end()
    tail = text[pos:]
    if "[" in tail or "]" in tail:
        raise StarterLocalizationError(f"{source_name}: malformed bracket in text")
    out.extend(tail.encode("utf-8"))
    if not out or out[-1] != 0:
        out.append(0)
    return bytes(out)


def _load_english_messages(
    texts_path: Path,
    defs_path: Path,
    target_count: int,
) -> Tuple[List[bytes], Dict[str, Tuple[int, ...]]]:
    control_chars = textprocess.load_control_chars(str(defs_path))
    parsed = textprocess.parse_source_messages(str(texts_path))
    by_id: Dict[int, bytes] = {}
    for msg in parsed:
        by_id[msg.idx] = _encode_text_stream(msg.text, control_chars, msg.source_name)
    messages: List[bytes] = []
    for idx in range(target_count):
        messages.append(by_id.get(idx, b"\x00"))
    return messages, control_chars


def _load_locale_overrides(
    catalog_path: Path,
    locale: str,
    target_count: int,
    symbols: Mapping[str, int],
    control_chars: Mapping[str, Tuple[int, ...]],
) -> List[Optional[bytes]]:
    entries: List[Optional[bytes]] = [None] * target_count
    if not catalog_path.is_file():
        return entries
    doc = json.loads(catalog_path.read_text(encoding="utf-8"))
    if not isinstance(doc, dict):
        raise StarterLocalizationError(f"{catalog_path}: expected top-level JSON object")
    if doc.get("locale") not in (None, locale):
        raise StarterLocalizationError(
            f"{catalog_path}: locale {doc.get('locale')!r} does not match expected {locale!r}"
        )
    strings = doc.get("strings", {})
    if not isinstance(strings, dict):
        raise StarterLocalizationError(f"{catalog_path}: 'strings' must be an object")
    for key, text in strings.items():
        if not isinstance(text, str):
            raise StarterLocalizationError(f"{catalog_path}: value for {key!r} must be a string")
        if key in symbols:
            target_id = symbols[key]
        else:
            try:
                target_id = int(key, 0)
            except ValueError as exc:
                raise StarterLocalizationError(
                    f"{catalog_path}: unknown message symbol or ID {key!r}"
                ) from exc
        if not (0 <= target_id < target_count):
            raise StarterLocalizationError(
                f"{catalog_path}: message ID {key!r} ({target_id}) out of range [0, {target_count})"
            )
        entries[target_id] = _encode_text_stream(
            text, control_chars, f"{catalog_path}:{key}"
        )
    return entries


def _parse_enabled_locales(raw: str) -> Tuple[str, ...]:
    requested = [item.strip() for item in raw.split(",") if item.strip()]
    unknown = [loc for loc in requested if loc not in LOCALE_IDS]
    if unknown:
        raise StarterLocalizationError(
            f"unsupported game-catalog locale(s) {unknown!r}; expected subset of {LOCALE_IDS!r}"
        )
    return tuple(loc for loc in LOCALE_IDS if loc in requested)


def render_declarations(target_count: int, enabled_locales: Sequence[str]) -> str:
    enabled = set(enabled_locales)
    lines = [
        "/* Generated by scripts/localization/starter_game_catalog.py -- do not edit. */",
        "#ifndef GUARD_GAME_LOCALIZATION_DECLARATIONS_H",
        "#define GUARD_GAME_LOCALIZATION_DECLARATIONS_H",
        "",
        '#include "global.h"',
        "",
        "#ifndef SECTION",
        "#define SECTION(name) __attribute__((section(name)))",
        "#endif",
        "",
        "#ifndef GAME_LOCALIZATION_SECTION",
        '#define GAME_LOCALIZATION_SECTION SECTION(".locale_data")',
        "#endif",
        "",
        f"#define GAME_LOCALIZATION_TARGET_COUNT {target_count}u",
        f"#define GAME_LOCALIZATION_LOCALE_COUNT {len(LOCALE_IDS)}u",
        f"#define GAME_LOCALIZATION_ENABLED_LOCALE_COUNT {len(enabled)}u",
        f"#define GAME_LOCALIZATION_COMPILED_LOCALE_COUNT {len(enabled) + 1}u",
        f"#define GAME_LOCALIZATION_STORAGE_TARGET_BYTES 0x{TARGET_STORAGE_BYTES:04X}u",
        f"#define GAME_LOCALIZATION_NULL_OFFSET 0x{NULL_OFFSET:08X}u",
        f"#define GAME_LOCALIZATION_NULL_ROOT_INDEX 0x{NULL_ROOT_INDEX:08X}u",
        "",
    ]
    for index, locale in enumerate(LOCALE_IDS):
        lines.append(f"#define GAME_LOCALIZATION_LOCALE_{_locale_macro(locale)} {index}u")
    lines.extend([
        "",
        f"#define GAME_LOCALIZATION_PROVIDER_NONE {PROVIDER_NONE}u",
        "#define GAME_LOCALIZATION_PROVIDER_INDEXED 1u",
        "#define GAME_LOCALIZATION_PROVIDER_RAW 2u",
        f"#define GAME_LOCALIZATION_PROVIDER_AUTHORED {PROVIDER_AUTHORED}u",
        "",
        f"#define GAME_LOCALIZATION_FALLBACK_NONE {FALLBACK_NONE}u",
        "#define GAME_LOCALIZATION_FALLBACK_EXPLICIT_ENGLISH 1u",
        "#define GAME_LOCALIZATION_FALLBACK_PROVIDER_UNAVAILABLE 2u",
        "",
        "struct GameLocalizationCatalogEntry",
        "{",
        "    const u8 *data;",
        "    u32 compressedSize;",
        "    u32 bitLength;",
        "    u32 maxDecodedBytes;",
        "    u8 present;",
        "    u8 providerKind;",
        "    u8 fallbackKind;",
        "    u8 reserved;",
        "};",
        "",
        "struct GameLocalizationLocaleCatalog",
        "{",
        "    const u32 *nodes;",
        "    u32 nodeCount;",
        "    u32 rootIndex;",
        "    const u8 *compressedBlob;",
        "    u32 compressedSize;",
        "    const struct GameLocalizationCatalogEntry *entries;",
        "    u32 entryCount;",
        "    u32 maxDecodedBytes;",
        "    u32 presentCount;",
        "    u32 explicitFallbackCount;",
        "    u32 providerUnavailableCount;",
        "};",
        "",
        "struct GameLocalizationDisplayAlias",
        "{",
        "    u16 targetId;",
        "    u8 surface;",
        "    u8 reserved;",
        "    const char *text;",
        "};",
        "",
        "#define GAME_LOCALIZATION_SHARED_ENGLISH_ENABLED 1u",
        "extern const u32 gGameLocalizationEnglishNodes[];",
        "extern const u8 gGameLocalizationEnglishCompressedBlob[];",
        "extern const struct GameLocalizationCatalogEntry gGameLocalizationEnglishEntries[];",
        "extern const struct GameLocalizationLocaleCatalog gGameLocalizationEnglishCatalog;",
        "",
    ])
    for locale in LOCALE_IDS:
        suffix = _locale_suffix(locale)
        macro = _locale_macro(locale)
        lines.append(f"#define GAME_LOCALIZATION_{macro}_ENABLED {1 if locale in enabled else 0}u")
        lines.append("")
        if locale in enabled:
            lines.extend([
                f"extern const u32 gGameLocalization{suffix}Nodes[];",
                f"extern const u8 gGameLocalization{suffix}CompressedBlob[];",
                f"extern const struct GameLocalizationCatalogEntry gGameLocalization{suffix}Entries[];",
                f"extern const struct GameLocalizationLocaleCatalog gGameLocalizationCatalog{suffix};",
                f"extern const struct GameLocalizationDisplayAlias gGameLocalization{suffix}DisplayAliases[];",
                f"extern const u32 gGameLocalization{suffix}DisplayAliasCount;",
                "",
            ])
    lines.extend([
        "extern const struct GameLocalizationLocaleCatalog *const",
        "    gGameLocalizationCatalogs[GAME_LOCALIZATION_LOCALE_COUNT];",
        "",
        "#endif /* GUARD_GAME_LOCALIZATION_DECLARATIONS_H */",
        "",
    ])
    return "\n".join(lines)


def _render_bundle_c(locale: str, catalog, target_count: int) -> List[str]:
    suffix = _locale_suffix(locale)
    is_en = locale == "en"
    catalog_name = (
        "gGameLocalizationEnglishCatalog" if is_en else f"gGameLocalizationCatalog{suffix}"
    )
    nodes = catalog.nodes
    blob = catalog.compressed_blob
    entries = catalog.entries

    lines = [
        f"const u32 GAME_LOCALIZATION_SECTION gGameLocalization{suffix}Nodes[] =",
        "{",
        *_wrap_values((f"0x{n:08X}u" for n in nodes), indent="    ", per_line=4),
        "};",
        "",
        f"const u8 GAME_LOCALIZATION_SECTION gGameLocalization{suffix}CompressedBlob[] =",
        "{",
        *_wrap_values((f"0x{b:02X}u" for b in blob), indent="    ", per_line=12),
        "};",
        "",
        "const struct GameLocalizationCatalogEntry GAME_LOCALIZATION_SECTION",
        f"    gGameLocalization{suffix}Entries[] =",
        "{",
    ]
    present_count = 0
    for idx, entry in enumerate(entries):
        present = 1 if entry.present else 0
        present_count += present
        provider = PROVIDER_NONE if (is_en or not present) else PROVIDER_AUTHORED
        data_ptr = (
            "(const u8 *)0"
            if entry.pointer_offset is None
            else f"gGameLocalization{suffix}CompressedBlob + {entry.pointer_offset}u"
        )
        lines.append(
            f"    {{ {data_ptr}, {entry.compressed_size}u, {entry.bit_length}u, "
            f"{entry.decoded_size}u, {present}u, {provider}u, {FALLBACK_NONE}u, 0u }}, /* 0x{idx:04X} */"
        )
    lines.extend(["};", ""])

    root_str = (
        f"0x{NULL_ROOT_INDEX:08X}u" if catalog.root_index is None else f"{catalog.root_index}u"
    )
    lines.extend([
        "const struct GameLocalizationLocaleCatalog GAME_LOCALIZATION_SECTION",
        f"    {catalog_name} =",
        "{",
        f"    gGameLocalization{suffix}Nodes,",
        f"    {len(nodes)}u,",
        f"    {root_str},",
        f"    gGameLocalization{suffix}CompressedBlob,",
        f"    {len(blob)}u,",
        f"    gGameLocalization{suffix}Entries,",
        f"    {target_count}u,",
        f"    {catalog.budget.max_decoded_bytes}u,",
        f"    {present_count}u,",
        "    0u,",
        "    0u,",
        "};",
        "",
    ])
    if not is_en:
        lines.extend([
            f"const u32 GAME_LOCALIZATION_SECTION gGameLocalization{suffix}DisplayAliasCount = 0u;",
            "const struct GameLocalizationDisplayAlias GAME_LOCALIZATION_SECTION",
            f"    gGameLocalization{suffix}DisplayAliases[] =",
            "{",
            "    { 0u, 0u, 0u, (const char *)0 },",
            "};",
            "",
        ])
    return lines


def generate(
    *,
    texts_path: Path,
    defs_path: Path,
    target_header: Path,
    catalogs_dir: Path,
    enabled_locales: Sequence[str],
    out_dir: Path,
) -> None:
    target_count, symbols = _parse_msg_header(target_header)
    english_messages, control_chars = _load_english_messages(texts_path, defs_path, target_count)
    en_catalog = build_catalog(tuple(english_messages), suffix_share=True, bit_framed=True)

    locale_catalogs = {}
    for locale in enabled_locales:
        overrides = _load_locale_overrides(
            catalogs_dir / f"catalog.{locale}.json",
            locale,
            target_count,
            symbols,
            control_chars,
        )
        locale_catalogs[locale] = build_catalog(tuple(overrides), suffix_share=True, bit_framed=True)

    max_decoded = max(
        [en_catalog.budget.max_decoded_bytes]
        + [cat.budget.max_decoded_bytes for cat in locale_catalogs.values()]
    )

    config_h = "\n".join([
        "/* Generated by scripts/localization/starter_game_catalog.py -- do not edit. */",
        "#ifndef GUARD_LOCALIZED_GAME_TEXT_DATA_H",
        "#define GUARD_LOCALIZED_GAME_TEXT_DATA_H",
        "",
        "#define FE8_GAME_LOCALIZATION_DATA_PRESENT 1",
        f"#define FE8_GAME_LOCALIZATION_TARGET_COUNT {target_count}u",
        f"#define FE8_GAME_LOCALIZATION_MAX_DECODED_BYTES {max_decoded}u",
        "",
        "#endif /* GUARD_LOCALIZED_GAME_TEXT_DATA_H */",
        "",
    ])

    decls_h = render_declarations(target_count, enabled_locales)

    header_lines = [
        "/* Generated by scripts/localization/starter_game_catalog.py -- do not edit. */",
        "#ifndef GUARD_GAME_LOCALIZATION_CATALOG_H",
        "#define GUARD_GAME_LOCALIZATION_CATALOG_H",
        "",
        f'#include "{OUTPUT_DECLARATIONS_HEADER_NAME}"',
        f'#include "{OUTPUT_CONFIG_HEADER_NAME}"',
        "",
        f"#define GAME_LOCALIZATION_ENGLISH_STORAGE_REQUIREMENT_BYTES {en_catalog.budget.max_decoded_bytes}u",
        f"#define GAME_LOCALIZATION_ENGLISH_STORAGE_ASSERTION_BYTES {max(TARGET_STORAGE_BYTES, en_catalog.budget.max_decoded_bytes)}u",
        "",
    ]
    for locale in LOCALE_IDS:
        macro = _locale_macro(locale)
        req = locale_catalogs[locale].budget.max_decoded_bytes if locale in locale_catalogs else 0
        header_lines.extend([
            f"#define GAME_LOCALIZATION_{macro}_STORAGE_REQUIREMENT_BYTES {req}u",
            f"#define GAME_LOCALIZATION_{macro}_STORAGE_ASSERTION_BYTES {max(TARGET_STORAGE_BYTES, req) if req else 0}u",
            f"#define GAME_LOCALIZATION_{macro}_DISPLAY_ALIAS_COUNT 0u",
            "",
        ])
    header_lines.extend(["#endif /* GUARD_GAME_LOCALIZATION_CATALOG_H */", ""])
    catalog_h = "\n".join(header_lines)

    source_lines = [
        "/* Generated by scripts/localization/starter_game_catalog.py -- do not edit. */",
        '#include "global.h"',
        f'#include "{OUTPUT_HEADER_NAME}"',
        "#if FE8_LOCALIZED_GAME_TEXT_CJK_PROFILE_ENABLED",
        '#include "localized_game_text_storage.h"',
        "EWRAM_DATA struct MsgBuffer sMsgString = {0};",
        "const u32 GAME_LOCALIZATION_SECTION gLocalizedGameTextStorageCapacity = sizeof(sMsgString);",
        "#else",
        f"const u32 GAME_LOCALIZATION_SECTION gLocalizedGameTextStorageCapacity = {max(TARGET_STORAGE_BYTES, max_decoded)}u;",
        "#endif",
        "",
    ]
    source_lines.extend(_render_bundle_c("en", en_catalog, target_count))
    for locale in enabled_locales:
        source_lines.extend(_render_bundle_c(locale, locale_catalogs[locale], target_count))
    source_lines.extend([
        "const struct GameLocalizationLocaleCatalog *const GAME_LOCALIZATION_SECTION",
        "    gGameLocalizationCatalogs[GAME_LOCALIZATION_LOCALE_COUNT] =",
        "{",
    ])
    for locale in LOCALE_IDS:
        if locale in locale_catalogs:
            source_lines.append(f"    &gGameLocalizationCatalog{_locale_suffix(locale)},")
        else:
            source_lines.append("    (const struct GameLocalizationLocaleCatalog *)0,")
    source_lines.extend(["};", ""])
    catalog_c = "\n".join(source_lines)

    _write_if_changed(out_dir / OUTPUT_CONFIG_HEADER_NAME, config_h)
    _write_if_changed(out_dir / OUTPUT_DECLARATIONS_HEADER_NAME, decls_h)
    _write_if_changed(out_dir / OUTPUT_HEADER_NAME, catalog_h)
    _write_if_changed(out_dir / OUTPUT_SOURCE_NAME, catalog_c)


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)

    decls = sub.add_parser("declarations")
    decls.add_argument("--target-header", type=Path, required=True)
    decls.add_argument("--enabled-locales", required=True)
    decls.add_argument("--out", type=Path, required=True)

    gen = sub.add_parser("generate")
    gen.add_argument("--english-texts", type=Path, default=Path("texts/texts.txt"))
    gen.add_argument("--english-definitions", type=Path, default=Path("texts/textdefs.txt"))
    gen.add_argument("--target-header", type=Path, required=True)
    gen.add_argument("--catalogs-dir", type=Path, default=Path("texts/locales"))
    gen.add_argument("--enabled-locales", required=True)
    gen.add_argument("--out-dir", type=Path, required=True)

    args = parser.parse_args(argv)
    try:
        enabled = _parse_enabled_locales(args.enabled_locales)
        if args.command == "declarations":
            target_count, _ = _parse_msg_header(args.target_header)
            _write_if_changed(args.out, render_declarations(target_count, enabled))
            return 0
        generate(
            texts_path=args.english_texts,
            defs_path=args.english_definitions,
            target_header=args.target_header,
            catalogs_dir=args.catalogs_dir,
            enabled_locales=enabled,
            out_dir=args.out_dir,
        )
        return 0
    except StarterLocalizationError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
