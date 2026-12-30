#!/usr/bin/env python3
"""Deterministic GBA title-screen copyright strip updater.

Renders a crisp 6px-tall white/light-gray/dark-outlined bitmap copyright strip
into the dedicated 8px copyright tile row of the title-screen sprite sheets
without altering any other tiles:
  - graphics/titlescreen/title_logos.png
      (EN/EU default, y=0..7, 232px OAM span drawn at screen x=4, y=148)
  - graphics/localized_ui/ja/title/labels.png
      (JA locale, y=16..23, 200px OAM span drawn at screen x=16, y=148)
  - graphics/localized_ui/zh-Hans/title/labels.png
      (ZH-Hans locale, y=16..23, 200px OAM span drawn at screen x=16, y=148)

Palette indices match graphics/titlescreen/title_copyright.pal (OBJ palette 1):
  * 0  = transparent
  * 11 = RGB(148, 156, 164) light gray anti-aliasing / rounded corners
  * 14 = RGB(255, 255, 255) pure white fill
  * 15 = RGB(57, 41, 32)    1px dark outline
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import struct
import sys
import zlib
from dataclasses import dataclass
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
MANIFEST_PATH = ROOT / "graphics/localized_ui/manifest.json"

DEFAULT_TEXT = "©2026 laqieer/fireemblem8-starter"
SCREEN_W = 240
STRIP_H = 8
GLYPH_H = 6

IDX_TRANSPARENT = 0
IDX_GRAY = 11
IDX_WHITE = 14
IDX_OUTLINE = 15

# 6px-tall title copyright bitmap font:
#   '.' -> transparent (0)
#   ':' -> light gray corner/AA (11)
#   '#' -> pure white fill (14)
FONT: dict[str, list[str]] = {
    " ": ["...", "...", "...", "...", "...", "..."],
    "©": [
        ":####:",
        "#:...#",
        "#.:###",
        "#.:###",
        "#:...#",
        ":####:",
    ],
    "!": ["#", "#", "#", "#", ".", "#"],
    "&": [
        ":##..",
        "#..#.",
        ":##..",
        "#.#.#",
        "#..#.",
        ":##.#",
    ],
    "'": ["#", "#", ".", ".", ".", "."],
    "(": [".#", "#.", "#.", "#.", "#.", ".#"],
    ")": ["#.", ".#", ".#", ".#", ".#", "#."],
    ",": ["..", "..", "..", "..", ".#", "#."],
    "-": ["...", "...", "...", "###", "...", "..."],
    ".": [".", ".", ".", ".", ".", "#"],
    "/": [
        "...#",
        "..:#",
        "..#:",
        ".:#.",
        ".#:.",
        "#...",
    ],
    ":": [".", "#", ".", ".", "#", "."],
    "_": ["....", "....", "....", "....", "....", "####"],
    "0": [
        ":###:",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        ":###:",
    ],
    "1": [".#.", "##.", ".#.", ".#.", ".#.", "###"],
    "2": [
        ":###:",
        "#...#",
        "..:##",
        ".:#..",
        ":#...",
        "#####",
    ],
    "3": [
        ":###:",
        "#...#",
        "..##:",
        "....#",
        "#...#",
        ":###:",
    ],
    "4": [
        "..##.",
        ".#.#.",
        "#..#.",
        "#####",
        "...#.",
        "...#.",
    ],
    "5": [
        "#####",
        "#....",
        "####:",
        "....#",
        "#...#",
        ":###:",
    ],
    "6": [
        ":###:",
        "#....",
        "####:",
        "#...#",
        "#...#",
        ":###:",
    ],
    "7": [
        "#####",
        "....#",
        "...#:",
        "..#:.",
        ".#:..",
        ".#...",
    ],
    "8": [
        ":###:",
        "#...#",
        ":###:",
        "#...#",
        "#...#",
        ":###:",
    ],
    "9": [
        ":###:",
        "#...#",
        ":####",
        "....#",
        "#...#",
        ":###:",
    ],
    "A": [":##:", "#..#", "####", "#..#", "#..#", "#..#"],
    "B": ["###:", "#..#", "###:", "#..#", "#..#", "###:"],
    "C": [":###", "#...", "#...", "#...", "#...", ":###"],
    "D": ["###:", "#..#", "#..#", "#..#", "#..#", "###:"],
    "E": ["####", "#...", "###.", "#...", "#...", "####"],
    "F": ["####", "#...", "###.", "#...", "#...", "#..."],
    "G": [":###", "#...", "#.##", "#..#", "#..#", ":###"],
    "H": ["#..#", "#..#", "####", "#..#", "#..#", "#..#"],
    "I": ["###", ".#.", ".#.", ".#.", ".#.", "###"],
    "J": ["..##", "...#", "...#", "#..#", "#..#", ":##:"],
    "K": ["#..#", "#.#.", "##..", "#.#.", "#..#", "#..#"],
    "L": ["#...", "#...", "#...", "#...", "#...", "####"],
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#", "#...#"],
    "N": ["#..#", "##.#", "#.##", "#..#", "#..#", "#..#"],
    "O": [":##:", "#..#", "#..#", "#..#", "#..#", ":##:"],
    "P": ["###:", "#..#", "###:", "#...", "#...", "#..."],
    "Q": [":##:", "#..#", "#..#", "#.##", "#..#", ":###"],
    "R": ["###:", "#..#", "###:", "#.#.", "#..#", "#..#"],
    "S": [":###", "#...", ":##:", "...#", "...#", "###:"],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#..#", "#..#", "#..#", "#..#", "#..#", ":##:"],
    "V": ["#...#", "#...#", "#...#", ".#.#.", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#...#", "#.#.#", "##.##", "#...#"],
    "X": ["#..#", "#..#", ":##:", ":##:", "#..#", "#..#"],
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#.."],
    "Z": ["####", "...#", "..#.", ".#..", "#...", "####"],
    "a": [
        "....",
        ":##:",
        "...#",
        ":###",
        "#..#",
        ":###",
    ],
    "b": [
        "#...",
        "###:",
        "#..#",
        "#..#",
        "#..#",
        "###:",
    ],
    "c": ["....", ":###", "#...", "#...", "#...", ":###"],
    "d": ["...#", ":###", "#..#", "#..#", "#..#", ":###"],
    "e": [
        "....",
        ":##:",
        "#..#",
        "####",
        "#...",
        ":###",
    ],
    "f": [
        ".:##",
        ".#..",
        "###.",
        ".#..",
        ".#..",
        ".#..",
    ],
    "g": ["....", ":###", "#..#", ":###", "...#", "###:"],
    "h": ["#...", "###:", "#..#", "#..#", "#..#", "#..#"],
    "i": [
        "#",
        ".",
        "#",
        "#",
        "#",
        "#",
    ],
    "j": [".#", "..", ".#", ".#", ".#", "#:"],
    "k": ["#...", "#..#", "#.#.", "##..", "#.#.", "#..#"],
    "l": [
        "#.",
        "#.",
        "#.",
        "#.",
        "#.",
        ":#",
    ],
    "m": [
        ".....",
        "##:#:",
        "#.#.#",
        "#.#.#",
        "#.#.#",
        "#.#.#",
    ],
    "n": ["....", "###:", "#..#", "#..#", "#..#", "#..#"],
    "o": ["....", ":##:", "#..#", "#..#", "#..#", ":##:"],
    "p": ["....", "###:", "#..#", "###:", "#...", "#..."],
    "q": [
        "....",
        ":###",
        "#..#",
        ":###",
        "...#",
        "...#",
    ],
    "r": [
        "...",
        "#:#",
        "##.",
        "#..",
        "#..",
        "#..",
    ],
    "s": [
        "....",
        ":###",
        "#...",
        ":##:",
        "...#",
        "###:",
    ],
    "t": [
        ".#.",
        "###",
        ".#.",
        ".#.",
        ".#.",
        ".:#",
    ],
    "u": ["....", "#..#", "#..#", "#..#", "#..#", ":###"],
    "v": [".....", "#...#", "#...#", ".#.#.", ".#.#.", "..#.."],
    "w": [".....", "#...#", "#...#", "#.#.#", "#.#.#", ".#.#."],
    "x": ["....", "#..#", ":##:", ":##:", "#..#", "#..#"],
    "y": ["....", "#..#", "#..#", ":###", "...#", "###:"],
    "z": ["....", "####", "..#:", ":#..", "#...", "####"],
}


@dataclass(frozen=True)
class SheetSpec:
    name: str
    path: Path
    width: int
    height: int
    strip_y: int
    oam_width: int
    screen_x: int
    color_type: int  # 0 = 4-bit grayscale (gbagfx inverted), 3 = 4-bit indexed
    manifest_locale: str | None = None


SHEETS: tuple[SheetSpec, ...] = (
    SheetSpec(
        name="default",
        path=ROOT / "graphics/titlescreen/title_logos.png",
        width=256,
        height=40,
        strip_y=0,
        oam_width=232,
        screen_x=4,
        color_type=0,
    ),
    SheetSpec(
        name="ja",
        path=ROOT / "graphics/localized_ui/ja/title/labels.png",
        width=256,
        height=64,
        strip_y=16,
        oam_width=200,
        screen_x=16,
        color_type=3,
        manifest_locale="ja",
    ),
    SheetSpec(
        name="zh-Hans",
        path=ROOT / "graphics/localized_ui/zh-Hans/title/labels.png",
        width=256,
        height=64,
        strip_y=16,
        oam_width=200,
        screen_x=16,
        color_type=3,
        manifest_locale="zh-Hans",
    ),
)


def measure_text(text: str, tracking: int = 1) -> int:
    if not text:
        return 0
    missing = [ch for ch in text if ch not in FONT]
    if missing:
        raise ValueError(f"unsupported glyph(s) in copyright text: {missing!r}")
    widths = [len(FONT[ch][0]) for ch in text]
    return sum(widths) + tracking * (len(text) - 1)


def render_copyright_strip(
    text: str,
    sheet_width: int,
    oam_width: int,
    screen_x: int,
    tracking: int = 1,
) -> list[list[int]]:
    """Render an 8px-tall strip centered on the 240px screen within [0, oam_width)."""
    text_w = measure_text(text, tracking=tracking)
    # 1px outline extends 1px past both ends of the glyph span.
    if text_w + 2 > oam_width:
        raise ValueError(
            f"text {text!r} needs {text_w + 2}px with outline, exceeding OAM width {oam_width}px"
        )

    x0 = (SCREEN_W - text_w) // 2 - screen_x
    if x0 < 1 or x0 + text_w >= oam_width:
        # Clamp inside OAM span if centered screen position would overflow.
        x0 = (oam_width - text_w) // 2

    grid = [[IDX_TRANSPARENT] * sheet_width for _ in range(STRIP_H)]
    cx = x0
    for ch in text:
        glyph = FONT[ch]
        for ry, row in enumerate(glyph):
            for rx, bit in enumerate(row):
                if bit == "#":
                    grid[1 + ry][cx + rx] = IDX_WHITE
                elif bit == ":":
                    grid[1 + ry][cx + rx] = IDX_GRAY
        cx += len(glyph[0]) + tracking

    out = [row[:] for row in grid]
    for y in range(STRIP_H):
        for x in range(oam_width):
            if grid[y][x] != IDX_TRANSPARENT:
                continue
            n4 = any(
                0 <= y + dy < STRIP_H
                and 0 <= x + dx < oam_width
                and grid[y + dy][x + dx] in (IDX_GRAY, IDX_WHITE)
                for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1))
            )
            nd = any(
                0 <= y + dy < STRIP_H
                and 0 <= x + dx < oam_width
                and grid[y + dy][x + dx] == IDX_WHITE
                for dy, dx in ((-1, -1), (-1, 1), (1, -1), (1, 1))
            )
            if n4 or nd:
                out[y][x] = IDX_OUTLINE
    return out


def _read_sheet_indices(spec: SheetSpec) -> list[list[int]]:
    """Read an existing title sheet as 4bpp palette indices (0..15)."""
    with Image.open(spec.path) as im:
        if im.size != (spec.width, spec.height):
            raise ValueError(
                f"{spec.path}: expected {spec.width}x{spec.height}, got {im.size}"
            )
        px = im.load()
        if spec.color_type == 0:
            if im.mode != "L":
                raise ValueError(f"{spec.path}: expected grayscale mode 'L', got {im.mode!r}")
            # gbagfx maps 4-bit grayscale nibble g (0..15) to palette index (15 - g);
            # Pillow expands 4-bit grayscale to 8-bit via g * 17.
            return [
                [15 - (px[x, y] // 17) for x in range(spec.width)]
                for y in range(spec.height)
            ]
        if im.mode != "P":
            raise ValueError(f"{spec.path}: expected indexed mode 'P', got {im.mode!r}")
        return [
            [int(px[x, y]) & 0xF for x in range(spec.width)]
            for y in range(spec.height)
        ]


def _png_chunk(tag: bytes, payload: bytes) -> bytes:
    crc = zlib.crc32(tag + payload) & 0xFFFFFFFF
    return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", crc)


def _encode_gray4_png(indices: list[list[int]]) -> bytes:
    """Encode 4bpp palette indices as a deterministic 4-bit grayscale PNG for gbagfx."""
    h = len(indices)
    w = len(indices[0])
    if w % 2 != 0:
        raise ValueError("4-bit grayscale PNG width must be even")
    raw_rows = bytearray()
    for row in indices:
        raw_rows.append(0)  # filter type 0 (None)
        for x in range(0, w, 2):
            hi = (15 - row[x]) & 0xF
            lo = (15 - row[x + 1]) & 0xF
            raw_rows.append((hi << 4) | lo)
    ihdr = struct.pack(">IIBBBBB", w, h, 4, 0, 0, 0, 0)
    idat = zlib.compress(bytes(raw_rows), level=9)
    return (
        b"\x89PNG\r\n\x1a\n"
        + _png_chunk(b"IHDR", ihdr)
        + _png_chunk(b"IDAT", idat)
        + _png_chunk(b"IEND", b"")
    )


def _encode_indexed4_png(indices: list[list[int]]) -> bytes:
    """Encode 4bpp palette indices as a deterministic 4-bit indexed PNG for gbagfx."""
    h = len(indices)
    w = len(indices[0])
    img = Image.new("P", (w, h))
    flat_pal: list[int] = []
    for i in range(16):
        v = i * 17
        flat_pal.extend((v, v, v))
    img.putpalette(flat_pal)
    flat_px = [idx for row in indices for idx in row]
    img.putdata(flat_px)
    buf = io.BytesIO()
    img.save(buf, format="PNG", bits=4, optimize=True)
    return buf.getvalue()


def _encode_tiled_4bpp(indices: list[list[int]]) -> bytes:
    """Convert 2D palette indices into GBA 4bpp 8x8 tiled bytes (matches gbagfx)."""
    h = len(indices)
    w = len(indices[0])
    out = bytearray()
    for ty in range(0, h, 8):
        for tx in range(0, w, 8):
            for py in range(8):
                row = indices[ty + py]
                for px in range(0, 8, 2):
                    lo = row[tx + px] & 0xF
                    hi = row[tx + px + 1] & 0xF
                    out.append((hi << 4) | lo)
    return bytes(out)


def _update_manifest_bytes(
    manifest_raw: bytes,
    updates: dict[str, tuple[bytes, bytes]],
) -> bytes:
    doc = json.loads(manifest_raw.decode("utf-8"))
    for locale, (png_raw, bpp_raw) in updates.items():
        assets = doc["variants"][locale]["assets"]
        matched = False
        for asset in assets:
            if asset.get("name") == "title/labels":
                asset["png_sha256"] = hashlib.sha256(png_raw).hexdigest()
                asset["png_size"] = len(png_raw)
                asset["raw_sha256"] = hashlib.sha256(bpp_raw).hexdigest()
                asset["raw_size"] = len(bpp_raw)
                matched = True
                break
        if not matched:
            raise KeyError(f"missing title/labels entry for locale {locale!r} in manifest")
    return (json.dumps(doc, indent=2, sort_keys=True) + "\n").encode("utf-8")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--text",
        default=DEFAULT_TEXT,
        help=f"Copyright string to render (default: {DEFAULT_TEXT!r}).",
    )
    parser.add_argument(
        "--write",
        action="store_true",
        help="Write updated title label PNGs and localized_ui manifest metadata.",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Verify title label PNGs and localized_ui manifest match deterministic output.",
    )
    args = parser.parse_args(argv)

    if not (args.write or args.check):
        parser.error("specify at least one of --write or --check")

    drift: list[str] = []
    manifest_updates: dict[str, tuple[bytes, bytes]] = {}

    for spec in SHEETS:
        current = _read_sheet_indices(spec)
        strip = render_copyright_strip(
            args.text,
            sheet_width=spec.width,
            oam_width=spec.oam_width,
            screen_x=spec.screen_x,
        )
        updated = [row[:] for row in current]
        for ry in range(STRIP_H):
            updated[spec.strip_y + ry] = strip[ry]

        png_raw = (
            _encode_gray4_png(updated)
            if spec.color_type == 0
            else _encode_indexed4_png(updated)
        )
        bpp_raw = _encode_tiled_4bpp(updated)

        if spec.manifest_locale is not None:
            manifest_updates[spec.manifest_locale] = (png_raw, bpp_raw)

        print(
            f"[{spec.name}] {spec.path.relative_to(ROOT)} "
            f"text_w={measure_text(args.text)}px png={len(png_raw)}B 4bpp={len(bpp_raw)}B"
        )

        if args.write:
            spec.path.write_bytes(png_raw)

        if args.check:
            existing_indices = _read_sheet_indices(spec)
            if existing_indices != updated:
                drift.append(f"pixel drift in {spec.path.relative_to(ROOT)}")
            elif spec.path.read_bytes() != png_raw:
                drift.append(f"encoding drift in {spec.path.relative_to(ROOT)}")

    if MANIFEST_PATH.is_file() and manifest_updates:
        existing_manifest = MANIFEST_PATH.read_bytes()
        expected_manifest = _update_manifest_bytes(existing_manifest, manifest_updates)
        if args.write:
            MANIFEST_PATH.write_bytes(expected_manifest)
        if args.check and MANIFEST_PATH.read_bytes() != expected_manifest:
            drift.append(f"manifest drift in {MANIFEST_PATH.relative_to(ROOT)}")

    if drift:
        for item in drift:
            print(f"ERROR: {item}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
