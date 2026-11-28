"""Builds Veto's custom line-icon font from hand-written path data.

Every icon is drawn on a 24x24 grid as centre-line strokes, then outlined
with Skia's stroker and compiled into a TrueType font, so Flutter can use the
icons as ordinary `IconData` (VetoGlyphs.focus, VetoGlyphs.lock, ...).

It also emits the raw centre-lines as Dart `Path`s (lib/core/icons/glyph_paths.dart)
so a few icons can "draw themselves" with a stroke-on animation.

Regenerate (needs `pip install fonttools skia-pathops`):
    python tool/glyphs/build_glyphs.py
"""

import math
import os
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.basePen import BasePen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
import pathops

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GRID = 24.0
UPEM = 960
SCALE = UPEM / GRID
STROKE = 1.8  # default line weight on the 24 grid

# ── tiny drawing helpers (all return SVG path data) ──────────────────────────


def circ(cx, cy, r):
    return (f"M{cx - r} {cy} A{r} {r} 0 1 0 {cx + r} {cy} "
            f"A{r} {r} 0 1 0 {cx - r} {cy} Z")


def rect(x1, y1, x2, y2):
    return f"M{x1} {y1} H{x2} V{y2} H{x1} Z"


def star(cx, cy, ro, ri, n=5, rot=-90):
    pts = []
    for i in range(n * 2):
        r = ro if i % 2 == 0 else ri
        a = math.radians(rot + i * 180 / n)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return "M" + " L".join(f"{x:.3f} {y:.3f}" for x, y in pts) + " Z"


def rays(cx, cy, r1, r2, n=8, rot=0):
    out = []
    for i in range(n):
        a = math.radians(rot + i * 360 / n)
        out.append(f"M{cx + r1 * math.cos(a):.3f} {cy + r1 * math.sin(a):.3f} "
                   f"L{cx + r2 * math.cos(a):.3f} {cy + r2 * math.sin(a):.3f}")
    return " ".join(out)


S = lambda d, w=STROKE: ("s", d, w)  # stroked centre-line  # noqa: E731
F = lambda d: ("f", d, 0)            # filled shape        # noqa: E731

# ── the icon set ─────────────────────────────────────────────────────────────
# Order matters: codepoints are assigned from 0xE000 in this order. Only
# append new icons at the end so stored codepoints stay valid.

ICONS = {
    # navigation
    "focus": [S(circ(12, 13.5, 7.5)), S("M12 3.5 V6 M9.8 3.5 H14.2"),
              S("M12 13.5 L15 10.5"), F(circ(12, 13.5, 1.25))],
    "calendar": [S(rect(4.5, 6, 19.5, 20)), S("M8.5 3.8 V8 M15.5 3.8 V8"),
                 S("M4.5 10.5 H19.5"), F(rect(13, 13.5, 16.5, 17))],
    "veto": [S(circ(12, 12, 8.5)), S("M6.2 6.2 L17.8 17.8")],
    "stats": [S("M6 19.5 V13", 3.2), S("M12 19.5 V5", 3.2), S("M18 19.5 V9.5", 3.2)],
    # chrome
    "medal": [S(circ(12, 9, 5.5)), F(circ(12, 9, 1.8)),
              S("M9.3 13.9 L7.9 21 L10.6 19.6"), S("M14.7 13.9 L16.1 21 L13.4 19.6")],
    "sliders": [S("M4 8 H20 M4 16 H20"), F(circ(9, 8, 2.7)), F(circ(15, 16, 2.7))],
    "close": [S("M6.5 6.5 L17.5 17.5 M17.5 6.5 L6.5 17.5")],
    "check": [S("M5 12.5 L10 17.5 L19 7")],
    "checkCircle": [S(circ(12, 12, 8.5)), S("M8 12.3 L11 15.3 L16.2 9.5")],
    "warning": [S("M12 4 L21 19.5 H3 Z"), S("M12 10 V13.8"), F(circ(12, 16.6, 1.15))],
    "plus": [S("M12 5 V19 M5 12 H19")],
    "plusCircle": [S(circ(12, 12, 8.5)), S("M12 8 V16 M8 12 H16")],
    "chevronRight": [S("M9.5 5.5 L15.5 12 L9.5 18.5")],
    "arrowRight": [S("M4.5 12 H19 M13.5 6.5 L19 12 L13.5 17.5")],
    "lock": [S(rect(5.5, 10.5, 18.5, 20.5)),
             S("M8.5 10.5 V7.5 A3.5 3.5 0 0 1 15.5 7.5 V10.5"), S("M12 14 V17")],
    "unlock": [S(rect(5.5, 10.5, 18.5, 20.5)),
               S("M8.5 10.5 V7.5 A3.5 3.5 0 0 1 15.3 6.3"), S("M12 14 V17")],
    "trash": [S("M4.5 6.5 H19.5 M9.5 6.5 V4 H14.5 V6.5"),
              S("M6.5 6.5 L7.4 20.5 H16.6 L17.5 6.5"), S("M10.3 10.5 V16.5 M13.7 10.5 V16.5")],
    "moon": [S("M19 14.5 A8 8 0 1 1 9.5 5 A6.5 6.5 0 0 0 19 14.5 Z")],
    "music": [S("M9 17.5 V5.5 L19 3.8 V15.5"), S(circ(6.8, 17.5, 2.2)), S(circ(16.8, 15.5, 2.2))],
    "target": [S(circ(12, 12, 8.5)), S(circ(12, 12, 4.5)), F(circ(12, 12, 1.4))],
    "star": [S(star(12, 12.6, 8.8, 3.8))],
    "bolt": [S("M13 3 L5.5 13.5 H11.5 L10.5 21 L18.5 10 H12.5 Z")],
    "leaf": [S("M5 19 C5 10 10 5 19 5 C19 14 14 19 5 19 Z"), S("M5 19 L13 11")],
    "crown": [S("M4.2 17 L3.5 7.5 L8.5 11.5 L12 5 L15.5 11.5 L20.5 7.5 L19.8 17 Z"),
              S("M4.5 20.5 H19.5")],
    "person": [S(circ(12, 8, 3.8)), S("M4.5 20.5 C5.5 16 8.5 14 12 14 C15.5 14 18.5 16 19.5 20.5")],
    "phone": [S(rect(7, 3, 17, 21)), S("M10.5 17.8 H13.5")],
    "coin": [S(circ(12, 12, 8.5)), S("M9.3 8.8 L12 15.4 L14.7 8.8")],
    "brush": [S("M20 4 L12.8 11.2"),
              S("M12.6 11.4 C10.2 9 6.6 10.4 6.6 14 C6.6 16.4 5.6 18.4 4 19.6 "
                "C8 20.6 13 19.6 13.2 15.8 C13.3 14 13.2 12.2 12.6 11.4 Z")],
    "download": [S("M12 4 V15 M7 10.5 L12 15.5 L17 10.5"), S("M5 20 H19")],
    "upload": [S("M12 15.5 V4.5 M7 9 L12 4 L17 9"), S("M5 20 H19")],
    "doc": [S("M6 3.5 H14 L18.5 8 V20.5 H6 Z"), S("M14 3.5 V8 H18.5"),
            S("M9 12.5 H15.5 M9 16 H13.5")],
    "book": [S("M12 6.5 C10 5 7 4.5 3.5 5 V18.5 C7 18 10 18.5 12 20 "
               "C14 18.5 17 18 20.5 18.5 V5 C17 4.5 14 5 12 6.5 Z"), S("M12 6.5 V20")],
    "code": [S("M8.5 7 L3.5 12 L8.5 17 M15.5 7 L20.5 12 L15.5 17"), S("M13.5 5 L10.5 19")],
    "laptop": [S(rect(5.5, 5.5, 18.5, 15.5)), S("M3 19 H21")],
    "dumbbell": [S("M7 7.5 V16.5 M4.3 9.8 V14.2 M17 7.5 V16.5 M19.7 9.8 V14.2", 2.2),
                 S("M7 12 H17")],
    "coffee": [S("M5 9 H16 V13.5 A5 5 0 0 1 11 18.5 H10 A5 5 0 0 1 5 13.5 Z"),
               S("M16 10.5 H17.3 A2.5 2.5 0 0 1 17.3 15.5 H16"), S("M8.5 3.5 V6 M12 3.5 V6"),
               S("M4.5 21 H16.5")],
    "pencil": [S("M15 4.5 L19.5 9 L9 19.5 H4.5 V15 Z"), S("M13 6.5 L17.5 11")],
    "share": [S(circ(17.5, 5.8, 2.3)), S(circ(6.5, 12, 2.3)), S(circ(17.5, 18.2, 2.3)),
              S("M8.6 10.8 L15.4 7 M8.6 13.2 L15.4 17")],
    "ring": [S(circ(12, 12, 8.5))],
    "ringDot": [S(circ(12, 12, 8.5)), F(circ(12, 12, 4.2))],
    "minusCircle": [S(circ(12, 12, 8.5)), S("M8 12 H16")],
    "bellOff": [S("M6 17 V11 A6 6 0 0 1 16.4 6.9"), S("M18 10.5 V17 L19.5 18.5 H8"),
                S("M10 21 H14"), S("M4 4 L20 20")],
    "grid": [S(rect(4.5, 4.5, 10.5, 10.5)), S(rect(13.5, 4.5, 19.5, 10.5)),
             S(rect(4.5, 13.5, 10.5, 19.5)), S(rect(13.5, 13.5, 19.5, 19.5))],
    "layers": [S("M12 4 L21 8.5 L12 13 L3 8.5 Z"), S("M3 12.5 L12 17 L21 12.5"),
               S("M3 16.5 L12 21 L21 16.5")],
    "flame": [S("M12 21 C7.5 21 5.5 17.5 5.5 14.5 C5.5 10.5 9 8.5 9.5 3.5 "
                "C12.5 5.5 14 8 13.5 11 C15 10.5 15.8 9.2 16 8 C17.8 9.8 18.5 12.3 18.5 14.5 "
                "C18.5 17.5 16.5 21 12 21 Z")],
    "globe": [S(circ(12, 12, 8.5)), S("M3.5 12 H20.5"),
              S("M12 3.5 C9 6.5 9 17.5 12 20.5 C15 17.5 15 6.5 12 3.5 Z")],
    "search": [S(circ(10.5, 10.5, 6.5)), S("M15.3 15.3 L20 20")],
    "refresh": [S("M19 12 A7 7 0 1 1 16.95 7.05"), S("M17.4 3 V7.4 H13")],
    "power": [S("M12 3.5 V11"), S("M7.4 6.6 A7.5 7.5 0 1 0 16.6 6.6")],
    "play": [S(circ(12, 12, 8.5)), S("M10 8.5 L15.5 12 L10 15.5 Z")],
    "film": [S(rect(4, 5, 20, 19)), S("M8 5 V19 M16 5 V19"),
             S("M4 9.7 H8 M4 14.3 H8 M16 9.7 H20 M16 14.3 H20")],
    "camera": [S("M3.5 8 H7.5 L9 5.5 H15 L16.5 8 H20.5 V19 H3.5 Z"), S(circ(12, 13, 3.5))],
    "video": [S(rect(3.5, 7, 15, 17)), S("M15 11 L20.5 8 V16 L15 13")],
    "chat": [S("M4 5 H20 V16 H11 L7 19.5 V16 H4 Z")],
    "at": [S(circ(12, 12, 3.5)),
           S("M15.5 9 V13.5 A2.5 2.5 0 0 0 20.5 13.5 V12 A8.5 8.5 0 1 0 17 18.8")],
    "people": [S(circ(9, 8.5, 3.2)),
               S("M3.5 19.5 C4.2 15.8 6.3 14 9 14 C11.7 14 13.8 15.8 14.5 19.5"),
               S("M15 5.8 A3 3 0 1 1 16 11.6"), S("M16.6 14 C18.6 14.4 20 16.1 20.5 19.5")],
    "sparkle": [S("M12 3 C12.6 8.5 15.5 11.4 21 12 C15.5 12.6 12.6 15.5 12 21 "
                  "C11.4 15.5 8.5 12.6 3 12 C8.5 11.4 11.4 8.5 12 3 Z")],
    "tag": [S("M4 4 H11.5 L20 12.5 L12.5 20 L4 11.5 Z"), F(circ(8, 8, 1.4))],
    "sun": [S(circ(12, 12, 4)), S(rays(12, 12, 7, 9.5))],
    "shield": [S("M12 3 L19.5 6 V11.5 C19.5 16 16.3 19.5 12 21 C7.7 19.5 4.5 16 4.5 11.5 V6 Z")],
    "clock": [S(circ(12, 12, 8.5)), S("M12 7 V12 L15.5 14")],
    "trend": [S("M3.5 17 L9.5 11 L13 14.5 L20.5 7"), S("M15 7 H20.5 V12.5")],
    "stamp": [S(circ(12, 12, 9)), S(circ(12, 12, 6.2), 1.2), S("M9.4 9 L12 15 L14.6 9")],
    "hourglass": [S("M6.5 3.5 H17.5 M6.5 20.5 H17.5"),
                  S("M8 3.5 C8 9 12 9.5 12 12 C12 14.5 8 15 8 20.5"),
                  S("M16 3.5 C16 9 12 9.5 12 12 C12 14.5 16 15 16 20.5")],
    "menu": [S("M4 7 H20 M4 12 H20 M4 17 H14")],
    "eye": [S("M2.5 12 C5 7.5 8.3 5.5 12 5.5 C15.7 5.5 19 7.5 21.5 12 "
              "C19 16.5 15.7 18.5 12 18.5 C8.3 18.5 5 16.5 2.5 12 Z"), S(circ(12, 12, 3))],
    "bell": [S("M6 17 V11 A6 6 0 0 1 18 11 V17 L19.5 18.5 H4.5 Z"), S("M10 21 H14")],
    "wave": [S("M3 12 C5 8 7 8 9 12 C11 16 13 16 15 12 C17 8 19 8 21 12")],
    "x": [S("M7.5 7.5 L16.5 16.5 M16.5 7.5 L7.5 16.5", 2.6)],
    "rain": [S("M7 14 A4.5 4.5 0 0 1 7.6 5.1 A5.5 5.5 0 0 1 17.8 7 A3.6 3.6 0 0 1 17.5 14 Z"),
             S("M8 17 L7 20 M12 17 L11 20 M16 17 L15 20")],
    "tree": [S("M12 3 L18.5 13 H5.5 Z"), S("M12 7.5 L19.5 18 H4.5 L8 13"), S("M12 18 V21.5")],
    "headphones": [S("M4.5 17 V12.5 A7.5 7.5 0 0 1 19.5 12.5 V17"),
                   S(rect(3.5, 13.5, 7.5, 20)), S(rect(16.5, 13.5, 20.5, 20))],
    "ocean": [S("M3 9 C5 6.5 7 6.5 9 9 C11 11.5 13 11.5 15 9 C17 6.5 19 6.5 21 9"),
              S("M3 15 C5 12.5 7 12.5 9 15 C11 17.5 13 17.5 15 15 C17 12.5 19 12.5 21 15")],
}

# Material icon names used by the original code → glyph names.
MATERIAL_MAP = {
    "timer": "focus", "timer_outlined": "focus", "hourglass_empty": "hourglass",
    "calendar_today": "calendar", "calendar_today_outlined": "calendar",
    "calendar_month": "calendar", "today_rounded": "calendar", "schedule": "clock",
    "shield": "shield", "shield_outlined": "shield", "verified_user": "shield",
    "privacy_tip": "shield", "block": "veto", "bar_chart": "stats",
    "bar_chart_outlined": "stats", "query_stats": "stats", "trending_up": "trend",
    "emoji_events": "medal", "emoji_events_outlined": "medal",
    "settings_outlined": "sliders", "tune": "sliders", "close": "close",
    "check": "check", "save": "check", "check_circle": "checkCircle",
    "check_circle_outline": "checkCircle", "warning_amber_rounded": "warning",
    "add": "plus", "add_circle": "plusCircle", "add_circle_outline": "plusCircle",
    "chevron_right": "chevronRight", "arrow_forward_ios": "chevronRight",
    "arrow_forward": "arrowRight", "lock": "lock", "lock_open": "unlock",
    "delete_outline": "trash", "nightlight_round": "moon", "bedtime": "moon",
    "music_note": "music", "music_video": "music", "psychology": "target",
    "star": "star", "star_border": "star", "bolt": "bolt", "rocket_launch": "bolt",
    "spa_outlined": "leaf", "self_improvement": "leaf", "workspace_premium": "crown",
    "person_outline": "person", "smartphone": "phone", "android": "phone",
    "monetization_on": "coin", "palette": "brush", "brush": "brush",
    "download": "download", "upload": "upload", "school": "book", "menu_book": "book",
    "code": "code", "bug_report": "code", "laptop_mac": "laptop",
    "fitness_center": "dumbbell", "coffee": "coffee", "edit": "pencil",
    "edit_note": "pencil", "share": "share", "radio_button_unchecked": "ring",
    "radio_button_checked": "ringDot", "do_not_disturb_on": "minusCircle",
    "notifications_off": "bellOff", "apps": "grid", "dashboard_customize": "grid",
    "layers": "layers", "local_fire_department": "flame", "public": "globe",
    "vpn_lock": "globe", "translate": "globe", "search": "search",
    "refresh": "refresh", "replay": "refresh", "power_settings_new": "power",
    "play_circle_filled": "play", "movie_creation_outlined": "film",
    "camera_alt": "camera", "video_call": "video", "chat": "chat", "reddit": "chat",
    "alternate_email": "at", "facebook": "people", "auto_awesome": "sparkle",
    "label_outline": "tag", "wb_sunny": "sun", "accessibility_new": "person",
}

# Material codepoints that older Veto versions persisted (profiles, rules, sounds).
LEGACY_PROFILE_CODES = {
    0xe3ae: "laptop", 0xe332: "dumbbell", 0xe431: "book", 0xe51c: "moon",
    0xe87c: "star", 0xe0cc: "music", 0xe3c9: "brush", 0xe80e: "code",
    0xef3d: "leaf", 0xe14f: "pencil", 0xe574: "book", 0xe531: "coffee",
    # deep-block rules and ambient sounds
    0xe05d: "play", 0xe02c: "film", 0xe645: "rain", 0xea3a: "tree", 0xe3a2: "headphones",
    0xe40a: "wave", 0xe541: "coffee", 0xf88a: "ocean",
}

# Icons that get a Dart centre-line path for stroke-on animation.
ANIMATED = ["focus", "calendar", "veto", "stats", "check", "lock", "stamp", "x", "medal",
            "sliders"]


def to_pathops(items):
    result = pathops.Path()
    for kind, d, w in items:
        p = pathops.Path()
        parse_path(d, p.getPen())
        if kind == "s":
            p.stroke(w, pathops.LineCap.SQUARE_CAP, pathops.LineJoin.MITER_JOIN, 4)
            p.convertConicsToQuads()
        result = pathops.op(result, p, pathops.PathOp.UNION)
    result.simplify()
    return result


class DartPen(BasePen):
    """Records a path as Dart `Path` builder calls (24-grid units)."""

    def __init__(self):
        super().__init__(None)
        self.ops = []

    def _moveTo(self, p):
        self.ops.append(f"..moveTo({p[0]:.2f}, {p[1]:.2f})")

    def _lineTo(self, p):
        self.ops.append(f"..lineTo({p[0]:.2f}, {p[1]:.2f})")

    def _curveToOne(self, a, b, c):
        self.ops.append(f"..cubicTo({a[0]:.2f}, {a[1]:.2f}, {b[0]:.2f}, {b[1]:.2f}, "
                        f"{c[0]:.2f}, {c[1]:.2f})")

    def _qCurveToOne(self, a, b):
        self.ops.append(f"..quadraticBezierTo({a[0]:.2f}, {a[1]:.2f}, {b[0]:.2f}, {b[1]:.2f})")

    def _closePath(self):
        self.ops.append("..close()")


def camel_to_const(name):
    return name


def main():
    names = list(ICONS)
    codes = {n: 0xE000 + i for i, n in enumerate(names)}
    glyph_order = [".notdef"] + names

    fb = FontBuilder(UPEM, isTTF=True)
    fb.setupGlyphOrder(glyph_order)
    fb.setupCharacterMap({codes[n]: n for n in names})

    glyphs, metrics, svg_rows = {}, {}, []
    empty = TTGlyphPen(None)
    glyphs[".notdef"] = empty.glyph()
    metrics[".notdef"] = (UPEM, 0)
    for n in names:
        outline = to_pathops(ICONS[n])
        ttpen = TTGlyphPen(None)
        outline.draw(TransformPen(Cu2QuPen(ttpen, 1.0, reverse_direction=False),
                                  (SCALE, 0, 0, -SCALE, 0, UPEM)))
        glyphs[n] = ttpen.glyph()
        metrics[n] = (UPEM, 0)
        svg = SVGPathPen(None)
        outline.draw(svg)
        svg_rows.append((n, svg.getCommands()))

    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)
    fb.setupHorizontalHeader(ascent=UPEM, descent=0)
    fb.setupNameTable({"familyName": "VetoGlyphs", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=UPEM, sTypoDescender=0, usWinAscent=UPEM, usWinDescent=0)
    fb.setupPost()
    font_path = os.path.join(ROOT, "assets", "fonts", "VetoGlyphs.ttf")
    fb.save(font_path)

    # ── Dart: IconData constants ──
    lines = [
        "// GENERATED by tool/glyphs/build_glyphs.py — do not edit by hand.",
        "import 'package:flutter/widgets.dart';",
        "",
        "/// Veto's own line-icon set (assets/fonts/VetoGlyphs.ttf).",
        "class VetoGlyphs {",
        "  VetoGlyphs._();",
        "  static const String _family = 'VetoGlyphs';",
        "",
    ]
    for n in names:
        lines.append(f"  static const IconData {n} = IconData(0x{codes[n]:X}, fontFamily: _family);")
    lines += ["", "  /// Every glyph, keyed by codepoint (for persisted icon codes).",
              "  static const Map<int, IconData> byCode = {"]
    for n in names:
        lines.append(f"    0x{codes[n]:X}: {n},")
    lines += ["  };", "",
              "  /// Material codepoints stored by older versions of Veto's focus profiles.",
              "  static const Map<int, IconData> _legacy = {"]
    for code, n in sorted(LEGACY_PROFILE_CODES.items()):
        lines.append(f"    0x{code:x}: {n},")
    lines += ["  };", "",
              "  /// Resolves a stored icon code (new glyph or legacy Material) to a glyph.",
              "  /// Legacy codes win: a few old Material codes fall inside the glyph range.",
              "  static IconData fromCode(int code) => _legacy[code] ?? byCode[code] ?? focus;",
              "}", ""]
    with open(os.path.join(ROOT, "lib", "core", "icons", "veto_glyphs.dart"), "w") as f:
        f.write("\n".join(lines))

    # ── Dart: centre-line paths for animated icons ──
    dl = [
        "// GENERATED by tool/glyphs/build_glyphs.py — do not edit by hand.",
        "import 'dart:ui';",
        "",
        "/// Centre-line paths (24×24 grid) for icons that animate their stroke.",
        "/// Filled dots are returned separately so they can pop in after the line.",
        "class GlyphPaths {",
        "  GlyphPaths._();",
        "",
    ]
    for n in ANIMATED:
        strokes, fills = [], []
        for kind, d, w in ICONS[n]:
            pen = DartPen()
            parse_path(d, pen)
            (strokes if kind == "s" else fills).append("    " + "\n    ".join(pen.ops))
        dl.append(f"  static Path get {n} => Path()")
        dl.append("\n".join(strokes) + ";")
        dl.append(f"  static Path get {n}Dots => Path()")
        dl.append(("\n".join(fills) if fills else "    ") + ";")
        dl.append("")
    dl += [
        "  static Path byName(String name) => switch (name) {",
    ]
    for n in ANIMATED:
        dl.append(f"        '{n}' => {n},")
    dl += ["        _ => Path(),", "      };", "",
           "  static Path dotsByName(String name) => switch (name) {"]
    for n in ANIMATED:
        dl.append(f"        '{n}' => {n}Dots,")
    dl += ["        _ => Path(),", "      };", "}", ""]
    with open(os.path.join(ROOT, "lib", "core", "icons", "glyph_paths.dart"), "w") as f:
        f.write("\n".join(dl))

    # ── preview sheet (for eyeballing) ──
    if len(sys.argv) > 1:
        cols, cell = 10, 72
        rows = (len(svg_rows) + cols - 1) // cols
        out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{cols * cell}" '
               f'height="{rows * (cell + 16)}" style="background:#0C0B0A">',
               f'<rect width="100%" height="100%" fill="#0C0B0A"/>']
        for i, (n, d) in enumerate(svg_rows):
            x, y = (i % cols) * cell, (i // cols) * (cell + 16)
            out.append(f'<g transform="translate({x + 12},{y + 8}) scale(2)">'
                       f'<path d="{d}" fill="#EEE7DB"/></g>')
            out.append(f'<text x="{x + cell / 2}" y="{y + cell + 6}" font-size="10" '
                       f'fill="#8a8278" text-anchor="middle" font-family="monospace">{n}</text>')
        out.append("</svg>")
        with open(sys.argv[1], "w") as f:
            f.write("\n".join(out))

    print(f"{len(names)} glyphs → {font_path}")
    unmapped = sorted(set(MATERIAL_MAP.values()) - set(names))
    if unmapped:
        raise SystemExit(f"MATERIAL_MAP points at unknown glyphs: {unmapped}")


if __name__ == "__main__":
    main()
