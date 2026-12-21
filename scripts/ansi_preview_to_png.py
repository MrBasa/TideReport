#!/usr/bin/env python3
"""Render single- or multi-line ANSI SGR terminal output directly to PNG via PangoCairo.

Maintainer-only helper for scripts/generate_prompt_previews.fish. Uses Pango's
HarfBuzz/Fontconfig font fallback so Nerd Font Powerline glyphs and full-color
Unicode emojis render accurately in one pass with optional rounded terminal frame.
"""

from __future__ import annotations

import argparse
import math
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


def _rounded_rect(ctx: cairo.Context, x: float, y: float, w: float, h: float, r: float) -> None:
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="File containing ANSI lines")
    parser.add_argument("output", type=Path, help="Output PNG path")
    parser.add_argument("--font", default="FiraCode Nerd Font Mono, Noto Color Emoji")
    parser.add_argument("--font-size", type=int, default=15)
    parser.add_argument("--bg", default="#12151B")
    parser.add_argument("--outer-bg", default="", help="Optional outer canvas background behind rounded frame")
    parser.add_argument("--pad-x", type=int, default=18)
    parser.add_argument("--pad-y", type=int, default=14)
    parser.add_argument("--line-spacing", type=int, default=8)
    parser.add_argument("--frame", action="store_true", help="Draw rounded dark terminal window frame")
    parser.add_argument("--title", default="", help="Optional window title bar text (requires --frame)")
    args = parser.parse_args()

    canvas_bg = args.bg if args.bg.startswith("#") else f"#{args.bg}"
    raw_text = args.input.read_text(encoding="utf-8", errors="replace").rstrip("\n")
    lines = raw_text.split("\n")
    markup = "\n".join(_ansi_to_pango_markup(line, "#d8dee9", canvas_bg) for line in lines)
    font_desc = Pango.FontDescription(f"{args.font} {args.font_size}")

    probe = cairo.ImageSurface(cairo.FORMAT_ARGB32, 1, 1)
    probe_layout = PangoCairo.create_layout(cairo.Context(probe))
    probe_layout.set_font_description(font_desc)
    probe_layout.set_spacing(args.line_spacing * Pango.SCALE)
    probe_layout.set_markup(markup)
    _, logical = probe_layout.get_pixel_extents()

    header_h = 34 if args.frame else 0
    margin = 1 if args.frame else 0
    width = max(1, logical.width + args.pad_x * 2 + margin * 2)
    height = max(1, logical.height + args.pad_y * 2 + header_h + margin * 2)
    if args.frame:
        width = max(width, 320)

    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, width, height)
    ctx = cairo.Context(surface)

    if args.frame:
        # Transparent outer corners by default (looks great on both light & dark GitHub READMEs)
        if args.outer_bg:
            ctx.set_source_rgb(*_hex_to_rgb(args.outer_bg))
            ctx.paint()
        _rounded_rect(ctx, 0.5, 0.5, width - 1, height - 1, 11.0)
        ctx.set_source_rgb(*_hex_to_rgb(canvas_bg))
        ctx.fill_preserve()
        ctx.set_source_rgb(*_hex_to_rgb("#30363D"))
        ctx.set_line_width(1.0)
        ctx.stroke()

        # Subtle title bar divider
        ctx.move_to(1, header_h + 0.5)
        ctx.line_to(width - 1, header_h + 0.5)
        ctx.set_source_rgba(0.188, 0.212, 0.239, 0.65)
        ctx.set_line_width(1.0)
        ctx.stroke()

        # Traffic-light dots
        for idx, dot_hex in enumerate(("#FF5F56", "#FFBD2E", "#27C93F")):
            ctx.arc(18 + idx * 18, header_h / 2 + 0.5, 5.2, 0, 2 * math.pi)
            ctx.set_source_rgb(*_hex_to_rgb(dot_hex))
            ctx.fill()

        if args.title:
            title_layout = PangoCairo.create_layout(ctx)
            title_layout.set_font_description(Pango.FontDescription("Sans Bold 10"))
            title_layout.set_markup(f'<span foreground="#8B949E">{escape(args.title)}</span>')
            _, t_ext = title_layout.get_pixel_extents()
            tx = max(76, (width - t_ext.width) / 2)
            ty = (header_h - t_ext.height) / 2
            ctx.move_to(tx, ty)
            PangoCairo.show_layout(ctx, title_layout)
    else:
        ctx.set_source_rgb(*_hex_to_rgb(canvas_bg))
        ctx.paint()

    layout = PangoCairo.create_layout(ctx)
    layout.set_font_description(font_desc)
    layout.set_spacing(args.line_spacing * Pango.SCALE)
    layout.set_markup(markup)
    ctx.move_to(args.pad_x + margin - logical.x, header_h + args.pad_y + margin - logical.y)
    PangoCairo.show_layout(ctx, layout)

    args.output.parent.mkdir(parents=True, exist_ok=True)
    surface.write_to_png(str(args.output))
    return 0


if __name__ == "__main__":
    sys.exit(main())
