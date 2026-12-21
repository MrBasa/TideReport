#!/usr/bin/env python3
"""Render a single line of ANSI SGR terminal output directly to PNG via PangoCairo.

Maintainer-only helper for scripts/generate_prompt_previews.fish. Uses Pango's
HarfBuzz/Fontconfig font fallback so Nerd Font Powerline glyphs and full-color
Unicode emojis render accurately in one pass with exact measured dimensions.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from xml.sax.saxutils import escape

import cairo
import gi

gi.require_version("Pango", "1.0")
gi.require_version("PangoCairo", "1.0")
from gi.repository import Pango, PangoCairo  # noqa: E402

_ANSI_BASIC = (
    "#000000", "#cd0000", "#00cd00", "#cdcd00",
    "#0000ee", "#cd00cd", "#00cdcd", "#e5e5e5",
    "#7f7f7f", "#ff0000", "#00ff00", "#ffff00",
    "#5c5cff", "#ff00ff", "#00ffff", "#ffffff",
)
_SGR_RE = re.compile(r"\x1b\[([0-9;]*)m|\x1b\(B")


def _xterm256(idx: int) -> str:
    if idx < 16:
        return _ANSI_BASIC[idx]
    if idx < 232:
        idx -= 16
        r, g, b = idx // 36, (idx // 6) % 6, idx % 6
        return "#{:02x}{:02x}{:02x}".format(
            55 + r * 40 if r else 0,
            55 + g * 40 if g else 0,
            55 + b * 40 if b else 0,
        )
    gray = 8 + (idx - 232) * 10
    return "#{:02x}{:02x}{:02x}".format(gray, gray, gray)


def _ansi_to_pango_markup(raw: str, default_fg: str, default_bg: str) -> str:
    fg, bg, bold = default_fg, default_bg, False
    parts: list[str] = []
    pos = 0

    def emit(text: str) -> None:
        if not text:
            return
        attrs = [f'foreground="{fg}"']
        if bg.lower() != default_bg.lower():
            attrs.append(f'background="{bg}"')
        if bold:
            attrs.append('weight="bold"')
        parts.append(f'<span {" ".join(attrs)}>{escape(text)}</span>')

    for match in _SGR_RE.finditer(raw):
        emit(raw[pos : match.start()])
        pos = match.end()
        if match.group(1) is None:
            continue
        params = [int(p) for p in match.group(1).split(";") if p != ""] if match.group(1) else [0]
        i = 0
        while i < len(params):
            code = params[i]
            if code == 0:
                fg, bg, bold = default_fg, default_bg, False
            elif code == 1:
                bold = True
            elif code == 22:
                bold = False
            elif 30 <= code <= 37:
                fg = _ANSI_BASIC[code - 30]
            elif code == 39:
                fg = default_fg
            elif 40 <= code <= 47:
                bg = _ANSI_BASIC[code - 40]
            elif code == 49:
                bg = default_bg
            elif 90 <= code <= 97:
                fg = _ANSI_BASIC[code - 90 + 8]
            elif 100 <= code <= 107:
                bg = _ANSI_BASIC[code - 100 + 8]
            elif code in (38, 48) and i + 1 < len(params):
                mode = params[i + 1]
                color = None
                if mode == 5 and i + 2 < len(params):
                    color = _xterm256(params[i + 2])
                    i += 2
                elif mode == 2 and i + 4 < len(params):
                    color = "#{:02x}{:02x}{:02x}".format(params[i + 2], params[i + 3], params[i + 4])
                    i += 4
                if color:
                    if code == 38:
                        fg = color
                    else:
                        bg = color
            i += 1

    emit(raw[pos:])
    return "".join(parts)


def _hex_to_rgb(hex_color: str) -> tuple[float, float, float]:
    h = hex_color.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255.0 for i in (0, 2, 4))  # type: ignore[return-value]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="File containing one ANSI line")
    parser.add_argument("output", type=Path, help="Output PNG path")
    parser.add_argument("--font", default="FiraCode Nerd Font Mono, Noto Color Emoji")
    parser.add_argument("--font-size", type=int, default=16)
    parser.add_argument("--bg", default="#000000")
    parser.add_argument("--pad-x", type=int, default=8)
    parser.add_argument("--pad-y", type=int, default=8)
    args = parser.parse_args()

    canvas_bg = args.bg if args.bg.startswith("#") else f"#{args.bg}"
    raw = args.input.read_text(encoding="utf-8", errors="replace").rstrip("\n")
    markup = _ansi_to_pango_markup(raw, "#d0d0d0", canvas_bg)
    font_desc = Pango.FontDescription(f"{args.font} {args.font_size}")

    probe = cairo.ImageSurface(cairo.FORMAT_ARGB32, 1, 1)
    probe_layout = PangoCairo.create_layout(cairo.Context(probe))
    probe_layout.set_font_description(font_desc)
    probe_layout.set_markup(markup)
    _, logical = probe_layout.get_pixel_extents()

    width = max(1, logical.width + args.pad_x * 2)
    height = max(1, logical.height + args.pad_y * 2)
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, width, height)
    ctx = cairo.Context(surface)
    ctx.set_source_rgb(*_hex_to_rgb(canvas_bg))
    ctx.paint()

    layout = PangoCairo.create_layout(ctx)
    layout.set_font_description(font_desc)
    layout.set_markup(markup)
    ctx.move_to(args.pad_x - logical.x, args.pad_y - logical.y)
    PangoCairo.show_layout(ctx, layout)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    surface.write_to_png(str(args.output))
    return 0


if __name__ == "__main__":
    sys.exit(main())
