#!/usr/bin/env python3
"""The overhead console: the decks that hang from the screen's top edge
(focus / target of target, then the pet), in the console's brown and
gold, with the pet and stance bars laid over the plate's bottom rim as bare
icons (variant A, chosen 2026-11-01: one centred row, stances then pet bar;
the icon column on the LEFT of every unit). Round 2 (variant C, chosen the
same day): the icons sit inside a third deck, the tray, instead of hovering
over the floor; unit cells are 200 wide and every cell stretches to fill a
deck that had to grow. Round 3 (2026-11-01, variant A of `frames`): each
command icon is edged in gold, as the unit cells are. 2026-11-23: the boss
deck is gone (bosses are the Boss widget's alone), and focus and target of
target moved up off the pet's deck onto one of their own over it.

    python3 art/console/gen_overhead.py            mockup -> art/console/render/overhead-C.png
    python3 art/console/gen_overhead.py export     pieces -> media/overhead/*.tga,
                                                    data   -> console/overhead_art.lua (after the check)
    python3 art/console/gen_overhead.py frames     the tray's gold-frame options -> render/overhead-frames.png
    python3 art/console/gen_overhead.py --check    assemble the pieces the way the Lua does, for every
                                                    deck and icon count, and compare with the plate drawn whole

This file is the one source of the geometry: the Lua reads it through the
generated console/overhead_art.lua. Never hand-edit that file.

The plate is one outline. Each deck is an inverted trapezoid with 45-degree
sides; a lower deck is LEDGE narrower than the floor of the deck above, so the
stack reads as an upside-down ziggurat: focus and target of target, then
the pet, then the tray of stance and pet icons. When a lower deck is too wide for that, the
decks above grow, and their cells stretch to fill the floor. A deck is three textures: a left wing
(its diagonal), a middle column stretched across, and the left wing mirrored.
The plate's gradient is fixed to the screen, so a deck's pieces depend on
the y it hangs at: pieces are named for their kind and that y (unit-0,
unit-30, tray-60, ...). A lower deck's pieces start OVERLAP rows above its own top, so they paint
over the upper deck's rim wherever the two decks meet; cut from
the plate drawn whole and masked to the lower deck, they put back the union's
outline, mitred corners included (the check measures it).

Every unit is one rectangle (the round-7 rule): a gold-edged well, an icon
column on its left that says who the frame is (paw, crosshair, two heads), then health over a thin power strip. Cells sit inside their deck's
floor, so no bar corner can poke past a diagonal (the round-6 rule).
"""
import math
import os
import subprocess
import sys
from io import BytesIO

import numpy as np
from PIL import Image, ImageChops, ImageDraw
from shapely.geometry import Polygon
from shapely.ops import unary_union

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(HERE, "render")
BASE = os.path.join(HERE, "base-screen.png")
ADDON = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI")
MEDIA = os.path.join(ADDON, "media", "overhead")
LUA = os.path.join(ADDON, "console", "overhead_art.lua")

GOLD, GOLD_D, INK, TEXT, DIM = "#c4a557", "#8a7034", "#121110", "#f2ead2", "#b3a88c"
GOLD_B = "#e8c96e"                # the keys' percentages
NAVY_TOP, NAVY_BOTTOM = "#2f2713", "#483c1f"   # the plate's gradient, fixed to screen y 0..64

# ----------------------------------------------------------------- geometry (design pixels, 1080 high)
DECK = {"unit": 30, "tray": 30}   # deck heights
CELL = {"unit": 200}              # a cell's least width; cells stretch to fill a grown deck
COL = {"unit": 18}                # the icon column, inside the cell's edge
CELL_TOP, CELL_BOTTOM = 4, 4      # a cell's top below its deck's top; its bottom above the deck's floor
                                  # (2026-11-10: keys in a channel, mockup C; were flush, before that 3 and 7)
CHANNEL = 2                       # a deck's dark channel: in from its top, floor and the floor's corners
CELL_EDGE = 2                     # a cell's gold edge and its chip's divider (2026-11-10, was 1)
GAP = 10                          # between keys: the channel shows through (even, so a row of two centres on whole pixels)
MARGIN = 4                        # floor beyond the outer cells, each side
LEDGE = 18                        # (pick C) a centred tab's free edge in from the row's end: its shoulder, the row's cut and 2
SIDE = 6                          # (2026-12-12, the metal pick A) a deck's framed side: its ends
                                  # were its height (30, the ramp), now the frame and a little more
CUT = 6                           # a deck's floor corners, cut at 45 degrees
FRAME = 2                         # the gold frame along a deck's sides and floor
SHOULDER = 10                     # (2026-12-12, the tab pick C) the tab's sides slope this far out to the row
TAB_OVERLAP = CUT + 3             # rows a tab's pieces reach down over the row: its line, its cut corner
POWER = 4                         # the power strip under health
OVERLAP = 4                       # rows a lower deck's pieces reach up over the deck above
ICON, ICON_GAP, ICON_SEP = 22, 4, 8   # command icons; ICON_SEP between stances and the pet bar
# (2026-12-12) ICON_GAP 4: each icon's gold edge stands 1 outside it, so 2 of the plate between
ICON_WIDE = 1.6                       # the most an icon stretches across (Lua: filling the pet's partition)
TRAY_TOP = 3                      # a command icon's top below the tray's top
EDGE = 2                          # pixels a piece reaches past its deck's outline, for the stroke
WING = 10                         # floor pixels a wing carries past the diagonal's foot
MID = 8                           # the middle column's texture width (it is stretched)

MAX_UPPER = 2                     # focus and target of target, on the deck over the pet's
ROWS = [(0, 0), (1, 0), (3, 0), (0, 10), (3, 10), (6, 10)]   # (stances, pets) the check walks
TOLERANCE = 8                     # out of 255, for the check


def deck_width(kind, n):
    """A deck's top width for n cells: the cells fit its floor, which is
    2*height narrower than its top, plus MARGIN each side. Always even."""
    return n * CELL[kind] + (n - 1) * GAP + 2 * SIDE + 2 * MARGIN


def row_width(stances, pets):
    """The command row's width: stances, ICON_SEP, the pet bar."""
    n = stances + pets
    if not n:
        return 0
    return n * (ICON + ICON_GAP) - ICON_GAP + (ICON_SEP if stances and pets else 0)


def stack(upper, pet, stances=0, pets=0):
    """The decks, top down, as (kind, n, top y, half-width): upper cells
    (focus, target of target), then the pet's deck, then the tray, whose n
    is its row's width. Bottom up, a deck grows when the one under it would
    not be LEDGE narrower than its floor. The Lua does the same sums."""
    decks = []
    if upper:
        decks.append(["unit", upper, deck_width("unit", upper)])
    if pet:
        decks.append(["unit", 1, deck_width("unit", 1)])
    rw = row_width(stances, pets)
    if rw:
        decks.append(["tray", rw, rw + 2 * SIDE + 2 * MARGIN])
    for i in range(len(decks) - 2, -1, -1):
        need = decks[i + 1][2] + 2 * LEDGE
        decks[i][2] = max(decks[i][2], need)
    out, y = [], 0
    for kind, n, w in decks:
        out.append((kind, n, y, w // 2))
        y += DECK[kind]
    return out


def cell_width(kind, n, half):
    """Cells share the floor less its margins; the total is kept even, so the
    row stays centred on whole pixels. Never under CELL: a deck is at least
    deck_width wide."""
    floor = 2 * half - 2 * SIDE - 2 * MARGIN
    cw = (floor - (n - 1) * GAP) // n
    if (n * cw + (n - 1) * GAP) % 2:
        cw -= 1
    return cw


SIDE_STEPS = 24                   # points along a deck's curved side
RAMP_R = 1.4                      # a side's curve: a circle this many curve heights across
RAMP_UPRIGHT = 0.25               # the part of a side's height that runs straight up before it curves


def ramp(h, steps=SIDE_STEPS, r=RAMP_R, upright=RAMP_UPRIGHT):
    """A ramp's side, as a vert ramp: straight up for the first upright*h of
    its depth (2026-11-10, the user's call: vertical up to about 75% of the
    height), then the steep part of a circle r times the rest across, out to
    depth h, where it meets the level at about 45 degrees (a full quarter
    circle ran too wide and ended in a sliver). (out, depth) pairs, and its
    width out at depth h."""
    v, c = upright * h, (1 - upright) * h
    r *= c
    pts_ = [(0, 0)] + [(r - math.sqrt(r * r - (c * i / steps) ** 2), v + c * i / steps)
                       for i in range(steps + 1)]
    return [(round(x, 6), round(d, 6)) for x, d in pts_], pts_[-1][0]


def deck_poly(cx, kind, y, half):
    """A deck (2026-12-12, the metal pick A; were ramps leaning out to a wider
    top, one outline for the stack): a plate of its own, upright sides, its
    floor's corners cut at CUT. Hanging; the Lua turns it over to stand."""
    h = DECK[kind]
    l, r, f = cx - half, cx + half, y + h
    return Polygon([(l, y), (r, y), (r, f - CUT), (r - CUT, f), (l + CUT, f), (l, f - CUT)])


def frame_svg(cx, kind, y, half):
    """The deck's frame, inside its outline: gold down the sides and along
    the floor (lit there: standing, the floor is its top), a dark line inside."""
    h = DECK[kind]
    l, r, f = cx - half, cx + half, y + h

    def path(k):
        return (f"M{l + k},{y} L{l + k},{f - CUT + k * 0.41} L{l + CUT - k * 0.41},{f - k} "
                f"L{r - CUT + k * 0.41},{f - k} L{r - k},{f - CUT + k * 0.41} L{r - k},{y}")
    return (f'<path d="{path(FRAME / 2)}" fill="none" stroke="{GOLD}" stroke-width="{FRAME}"/>'
            f'<path d="M{l + CUT - 0.2},{f - 0.5} L{r - CUT + 0.2},{f - 0.5}" stroke="#f0d488" stroke-width="1"/>'
            f'<path d="{path(FRAME + 0.5)}" fill="none" stroke="#140f06" stroke-opacity="0.9" stroke-width="1"/>')


def cells(cx, kind, n, y, half):
    """Cell rectangles (left, top, right, bottom), centred in the deck's floor."""
    cw = cell_width(kind, n, half)
    total = n * cw + (n - 1) * GAP
    left = cx - total // 2
    return [(left + i * (cw + GAP), y + CELL_TOP,
             left + i * (cw + GAP) + cw, y + DECK[kind] - CELL_BOTTOM) for i in range(n)]


def pts(p):
    return " ".join(f"{x:.3f},{y:.3f}" for x, y in p)


def outline(geom):
    return list(geom.exterior.coords)


# ----------------------------------------------------------------- glyphs and icons
ICON_HUES = [("#e0b25a", "#5a3a10"), ("#d0603a", "#3a0e06"), ("#7f9ce0", "#16224a"),
             ("#a0c060", "#203a10"), ("#c06a8a", "#3a1020"), ("#8a7ad0", "#1e1640")]


def glyph(kind, cx, cy, size):
    """Gold glyphs on a 20-unit grid, centred on (cx, cy)."""
    s = size / 20
    f = 'fill="url(#gold)" stroke="#2a1e08" stroke-width="0.7"'
    t = f'transform="translate({cx - size / 2:.3f},{cy - size / 2:.3f}) scale({s:.4f})"'
    if kind == "paw":         # pet
        return (f'<g {t} {f}>'
                f'<path d="M10,9 C6,9 3.2,13 3.6,15.6 C4,18 6.6,18.4 10,17.2 C13.4,18.4 16,18 16.4,15.6 '
                f'C16.8,13 14,9 10,9 Z"/>'
                f'<ellipse cx="3.4" cy="8.2" rx="1.9" ry="2.5" transform="rotate(-20 3.4 8.2)"/>'
                f'<ellipse cx="7.3" cy="4.4" rx="2" ry="2.7" transform="rotate(-8 7.3 4.4)"/>'
                f'<ellipse cx="12.7" cy="4.4" rx="2" ry="2.7" transform="rotate(8 12.7 4.4)"/>'
                f'<ellipse cx="16.6" cy="8.2" rx="1.9" ry="2.5" transform="rotate(20 16.6 8.2)"/></g>')
    if kind == "target":      # focus: a crosshair
        return (f'<path {t} fill-rule="evenodd" {f} d="M10,2 a8,8 0 1,0 0.01,0 Z M10,4.6 a5.4,5.4 0 1,1 -0.01,0 Z '
                f'M9,0 L11,0 L11,6.4 L9,6.4 Z M9,13.6 L11,13.6 L11,20 L9,20 Z '
                f'M0,9 L6.4,9 L6.4,11 L0,11 Z M13.6,9 L20,9 L20,11 L13.6,11 Z '
                f'M10,8.6 a1.4,1.4 0 1,0 0.01,0 Z"/>')
    if kind == "friend":      # target of target: two heads, the near one larger
        return (f'<path {t} {f} d="M12.6,5.4 a2.7,2.7 0 1,0 5.4,0 a2.7,2.7 0 1,0 -5.4,0 Z '
                f'M13.2,9.6 C16.6,9 19.6,11 19.6,15 L15.4,15 C15.4,12.6 14.6,10.8 13.2,9.6 Z '
                f'M3,6.8 a3.6,3.6 0 1,0 7.2,0 a3.6,3.6 0 1,0 -7.2,0 Z '
                f'M0.6,18 C0.6,11.4 12.6,11.4 12.6,18 Z"/>')
    raise ValueError(kind)


# unit -> (glyph, cell kind)
WHO = {"pet": ("paw", "unit"), "focus": ("target", "unit"),
       "targettarget": ("friend", "unit")}
# (2026-12-12) focus and target of target say who they are in three letters;
# the pet keeps its paw, larger. The files keep their names (target, friend).
LETTERS = {"focus": "Foc", "targettarget": "ToT"}
CHIP_SCALE = 4                    # the chips drawn at 4x, for letters this small


def chip_size(kind):
    """The icon column's inside: COL wide, the cell less its edge top and bottom."""
    return COL[kind], DECK[kind] - CELL_TOP - CELL_BOTTOM - 2 * CELL_EDGE


def chip_svg(who, x, y):
    g, kind = WHO[who]
    w, h = chip_size(kind)
    # (2026-12-12) a square gold bezel, the glyph in it (was round), lit
    # along its top
    r = min(w, h) / 2
    cx, cy = x + w / 2, y + h / 2
    # (2026-12-12, the diagonal pick A) no bezel: the glyph straight on
    # the cell's tile, so its left end follows the tile's cut corners
    return (''
            + mark(who, g, cx, cy, min(w, h)))


# (2026-12-12, the divider pick B; was a hollow pill) the divider between
# the unit cells: a stud, a faceted gold lozenge at the gap's middle, a gold
# hairline above and below it fading out toward the row's edges. Drawn at
# CHIP_SCALE, symmetric, so it needs no turning at the foot.
PILL_W, PILL_INSET = 8, 1


def pill_svg():
    w, h = PILL_W, DECK["unit"] - 2 * PILL_INSET
    cx, cy = w / 2, h / 2
    d, e = 2.6, 3.6
    return (f'<defs><linearGradient id="fade" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0" stop-color="{GOLD}" stop-opacity="0"/>'
            f'<stop offset="0.5" stop-color="{GOLD}" stop-opacity="1"/>'
            f'<stop offset="1" stop-color="{GOLD}" stop-opacity="0"/></linearGradient></defs>'
            f'<rect x="{cx - 0.5}" y="1" width="1" height="{h - 2}" fill="url(#fade)"/>'
            f'<path d="M{cx},{cy - e} L{cx + d},{cy} L{cx},{cy + e} L{cx - d},{cy} Z" fill="{GOLD}" '
            f'stroke="#120c04" stroke-width="0.5"/>'
            f'<path d="M{cx},{cy - e} L{cx - d},{cy} L{cx},{cy} Z" fill="#f0d488"/>'
            f'<path d="M{cx},{cy + e} L{cx + d},{cy} L{cx},{cy} Z" fill="#7a5f26"/>'
            f'<circle cx="{cx}" cy="{cy}" r="0.8" fill="#120c04"/>')


# (2026-12-12, the diagonal pick A) a cell's corners cut at 45, CORNER across:
# a triangle of the plate's own colour over each, a dark line on its cut.
# Hanging: the plate's colour at the cell's near rows and its far rows.
CORNER = 3


def plate_at(y):
    a, b = NAVY_TOP, NAVY_BOTTOM
    k = max(0.0, min(1.0, y / 64))
    return tuple((int(a[i:i + 2], 16) + (int(b[i:i + 2], 16) - int(a[i:i + 2], 16)) * k) / 255 for i in (1, 3, 5))


def corner_svg():
    c = CORNER
    return (f'<path d="M0,0 L{c},0 L0,{c} Z" fill="#fff"/>'
            f'<line x1="{c}" y1="0" x2="0" y2="{c}" stroke="#000" stroke-opacity="0.75" stroke-width="0.7"/>')


def mark(who, g, cx, cy, size):
    if who in LETTERS:
        # (2026-12-12) Cinzel at its heaviest, for letters this small
        return (f'<text x="{cx}" y="{cy + size * 0.175:.2f}" text-anchor="middle" font-family="Cinzel" '
                f'font-weight="900" font-size="{size * 0.47:.2f}" letter-spacing="-0.9" fill="url(#gold)" '
                f'stroke="#1a1206" stroke-width="1.0" paint-order="stroke">{LETTERS[who]}</text>')
    return glyph(g, cx, cy, size - 4)


# ----------------------------------------------------------------- SVG
def defs():
    return ('<defs>'
            f'<linearGradient id="navy" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="64">'
            f'<stop offset="0" stop-color="{NAVY_TOP}"/><stop offset="1" stop-color="{NAVY_BOTTOM}"/>'
            '</linearGradient>'
            '<linearGradient id="chip" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#3b3017"/><stop offset="1" stop-color="#251e0e"/></linearGradient>'
            '<linearGradient id="key" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#57492a"/><stop offset="1" stop-color="#241d0e"/></linearGradient>'
            '<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">'
            '<stop offset="0" stop-color="#f0d488"/><stop offset="1" stop-color="#a8823a"/></linearGradient>'
            + "".join(f'<linearGradient id="ic{i}" x1="0" y1="0" x2="1" y2="1">'
                      f'<stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
                      for i, (a, b) in enumerate(ICON_HUES))
            + '</defs>')


def plate_svg(cx, decks):
    """Each deck a plate of its own, top down, the lower drawn over the upper
    (2026-12-12, the metal pick A); each inside its own band, so they meet
    without one painting over the other."""
    out = []
    for k, _, y, h in decks:
        out.append(f'<polygon points="{pts(outline(deck_poly(cx, k, y, h)))}" fill="url(#navy)"/>')
        out.append(frame_svg(cx, k, y, h))
    return "".join(out)


def svg(width, height, body, viewbox=None, scale=1):
    vb = f' viewBox="{viewbox}"' if viewbox else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width * scale}" height="{height * scale}"{vb}>'
            f'{defs()}{body}</svg>')


def rsvg(text):
    p = subprocess.run(["rsvg-convert"], input=text.encode(), check=True, capture_output=True)
    return Image.open(BytesIO(p.stdout)).convert("RGBA")


# ----------------------------------------------------------------- the mockup's units
UNITS = {"pet": ("Wolf", 1.00, "#3f9a3a", "#c8a028"),
         "focus": ("Lady Sacrolash", 0.60, "#b8401a", "#3a64b8"),
         "targettarget": ("Main Tank", 0.88, "#9e7c56", "#c03028")}


def text(x, y, s, anchor="start", size=10, fill=TEXT):
    s = s.replace("&", "&amp;").replace("'", "&#39;")
    return (f'<text x="{x:.2f}" y="{y:.2f}" font-family="Marcellus SC" font-size="{size}" fill="{fill}" '
            f'text-anchor="{anchor}" stroke="#000" stroke-width="2" paint-order="stroke">{s}</text>')


def cell_svg(who, rect, data):
    """The cell as the Lua builds it, a key (mockup C): a CELL_EDGE gold edge
    round a brown well lit along its top, the chip, then a sunk trough with
    health over one ink row over power, the percentage in gold."""
    l, t, r, b = rect
    kind = WHO[who][1]
    name, frac, hp, pw = data
    e = CELL_EDGE
    bx, br = l + e + COL[kind] + 2, r - e - 1
    ht, hb = t + e + 1, b - e - 1 - POWER - 1
    w = br - bx
    cid = f"n{l}_{t}"
    return "".join([
        f'<rect x="{l}" y="{t}" width="{r - l}" height="{b - t}" fill="{GOLD_D}"/>',
        f'<rect x="{l + e}" y="{t + e}" width="{r - l - 2 * e}" height="{b - t - 2 * e}" fill="url(#key)"/>',
        f'<rect x="{l + e + 1}" y="{t + e}" width="{r - l - 2 * e - 2}" height="1" fill="#fff3c8" opacity="0.22"/>',
        chip_svg(who, l + e, t + e),
        f'<rect x="{bx}" y="{t + e}" width="{r - e - bx}" height="{b - t - 2 * e}" fill="#0b0906"/>',
        f'<rect x="{bx:.2f}" y="{ht}" width="{w * frac:.2f}" height="{hb - ht}" fill="{hp}"/>',
        f'<rect x="{bx:.2f}" y="{ht}" width="{w * frac:.2f}" height="{(hb - ht) / 2:.2f}" fill="#fff" opacity="0.08"/>',
        f'<rect x="{bx}" y="{b - e - 1 - POWER}" width="{w * 0.7:.2f}" height="{POWER}" fill="{pw}"/>',
        f'<clipPath id="{cid}"><rect x="{bx}" y="{t}" width="{w - 34}" height="{b - t}"/></clipPath>',
        f'<g clip-path="url(#{cid})">{text(bx + 4, (ht + hb) / 2 + 3.6, name)}</g>',
        text(br - 4, (ht + hb) / 2 + 3.6, f"{round(frac * 100)}%", "end", fill=GOLD_B),
    ])


def bare_icon(x, y, i, active=False):
    a, _ = ICON_HUES[i % len(ICON_HUES)]
    out = [f'<rect x="{x}" y="{y}" width="{ICON}" height="{ICON}" fill="#000"/>',
           f'<rect x="{x + 1}" y="{y + 1}" width="{ICON - 2}" height="{ICON - 2}" '
           f'fill="url(#ic{i % len(ICON_HUES)})"/>',
           f'<path d="M{x + 5},{y + ICON - 6} L{x + ICON / 2},{y + 6} L{x + ICON - 5},{y + ICON - 6}" '
           f'fill="none" stroke="{a}" stroke-width="2" opacity="0.9"/>']
    if active:     # the current stance: Blizzard's checked state, our gold overlay
        out.append(f'<rect x="{x + 1}" y="{y + 1}" width="{ICON - 2}" height="{ICON - 2}" fill="{GOLD}" '
                   f'opacity="0.35"/>')
    return "".join(out)


def command_row(cx, y, stances, pets):
    """One centred row inside the tray: stances, ICON_SEP, the pet bar."""
    step = ICON + ICON_GAP
    sep = ICON_SEP if stances and pets else 0
    x, top = cx - row_width(stances, pets) // 2, y + TRAY_TOP
    out = []
    for i in range(stances):
        out.append(gold_edge(x, top) + bare_icon(x, top, i, active=(i == 0)))
        x += step
    x += sep
    for i in range(pets):
        out.append(gold_edge(x, top) + bare_icon(x, top, i + 3))
        x += step
    return "".join(out)


def gold_edge(x, y):
    """The icon's 1px gold edge, outside its 1px black one."""
    return f'<rect x="{x - 1}" y="{y - 1}" width="{ICON + 2}" height="{ICON + 2}" fill="url(#gold)"/>'


def scene(cx, units, stances=0, pets=0):
    upper = [u for u in units if u != "pet"]
    rows = [r for r in (upper, ["pet"] if "pet" in units else []) if r]
    decks = stack(len(upper), "pet" in units, stances, pets)
    body = [plate_svg(cx, decks)]
    for kind, n, y, half in decks:      # the channels
        h, c = DECK[kind], CHANNEL
        body.append(f'<rect x="{cx - half + h + c}" y="{y + c}" width="{2 * (half - h - c)}" height="{h - 2 * c}" '
                    f'rx="2" fill="#0d0b07" opacity="0.65"/>')
    for kind, n, y, half in decks:
        if kind == "tray":
            body.append(command_row(cx, y, stances, pets))
            continue
        who = rows.pop(0)
        for rect, w in zip(cells(cx, kind, n, y, half), who):
            body.append(cell_svg(w, rect, UNITS[w]))
    return "".join(body)


# ----------------------------------------------------------------- pieces
CW, CH = 1400, 100           # the canvas pieces are cut from, and the check's
CX = CW // 2


def placements():
    """Every place a deck can hang: name -> (kind, y, the kinds above it)."""
    out = {}
    for u in (False, True):
        for p in (False, True):
            for t in (False, True):
                kinds = [k for k, on in (("unit", u), ("unit", p), ("tray", t)) if on]
                y = 0
                for i, k in enumerate(kinds):
                    out[f"{k}-{y}"] = (k, y, kinds[:i])
                    y += DECK[k]
    return out


def piece_specs():
    """name -> (the deck the source plate holds, the wing's crop box, the
    middle column's crop box). Boxes are (left, top, right, bottom) on the
    source canvas. (2026-12-12, the metal pick A) each deck is a plate of
    its own inside its own band, so a piece is cut from its deck drawn alone:
    nothing above it to mask or to paint over."""
    specs = {}
    for name, (kind, y, _) in placements().items():
        h, half = DECK[kind], 400
        left = CX - half
        specs[name] = ([(kind, 1, y, half)], (left, y, left + SIDE + CUT + WING, y + h),
                       (CX - MID // 2, y, CX + MID // 2, y + h))
    return specs


def masked(img, poly):
    """img with everything outside poly cleared."""
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).polygon([(x, y) for x, y in outline(poly)], fill=255)
    out = img.copy()
    out.putalpha(ImageChops.multiply(img.getchannel("A"), m))
    return out


def over_solve(whole, under):
    """The layer that, composited over `under`, gives `whole`: premultiplied,
    L = T - (1 - aL) U with aL = (aT - aU) / (1 - aU). Where `under` is
    already opaque, the layer is the whole plate itself, opaque. A pixel the
    layer cannot reach (the whole is clearer than what lies under it) is
    clamped, and the check reports it."""
    t = np.asarray(whole, dtype=np.float64) / 255
    u = np.asarray(under, dtype=np.float64) / 255
    tp, up = t[..., :3] * t[..., 3:], u[..., :3] * u[..., 3:]
    ta, ua = t[..., 3:], u[..., 3:]
    opaque = ua >= 1 - 1e-6
    la = np.where(opaque, 1.0, (ta - ua) / np.maximum(1 - ua, 1e-6))
    la = np.where(ta < 1e-6, 0.0, la)
    la = np.clip(la, 0, 1)
    lp = np.where(opaque, tp, tp - (1 - la) * up)
    lp = np.clip(lp, 0, la)
    rgb = np.where(la > 1e-6, lp / np.maximum(la, 1e-6), 0)
    out = np.concatenate([rgb, la], axis=2)
    return Image.fromarray(np.round(out * 255).astype(np.uint8), "RGBA")


def cut_pieces():
    """name -> {"wing", "mid", "dx", "dy"}: (dx, dy) take the deck's top-left
    corner to the wing's top-left."""
    out = {}
    for name, (decks, wing_box, mid_box) in piece_specs().items():
        src = rsvg(svg(CW, CH, plate_svg(CX, decks)))
        _, _, top, half = decks[-1]
        out[name] = {"wing": src.crop(wing_box), "mid": src.crop(mid_box),
                     "dx": wing_box[0] - (CX - half), "dy": wing_box[1] - top}
    return out


def assemble(pieces, upper, pet, width, stances=0, pets=0):
    """The plate as the Lua lays it: per deck, top deck first, the wing at the
    left corner, the wing mirrored at the right, the column stretched between."""
    canvas = Image.new("RGBA", (width, CH), (0, 0, 0, 0))
    cx = width // 2
    for kind, _, y, half in stack(upper, pet, stances, pets):
        p = pieces[f"{kind}-{y}"]
        wing, mid = p["wing"], p["mid"]
        x, top = cx - half + p["dx"], y + p["dy"]
        right = cx + half - p["dx"] - wing.width
        layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        layer.paste(wing, (x, top))
        layer.paste(wing.transpose(Image.FLIP_LEFT_RIGHT), (right, top))
        midw = right - (x + wing.width)
        if midw > 0:
            layer.paste(mid.resize((midw, mid.height), Image.NEAREST), (x + wing.width, top))
        canvas = Image.alpha_composite(canvas, layer)
    return canvas


def premul(img):
    """Colour times alpha, as integers: a nearly clear pixel's colour is noise, not art."""
    a = np.asarray(img, dtype=np.int32)
    out = a.copy()
    out[..., :3] = a[..., :3] * a[..., 3:4] // 255
    return out


def worst(a, b, tol):
    """The largest channel difference, and the box of pixels past tol."""
    d = np.abs(a - b).max(axis=2)
    ys, xs = np.nonzero(d > tol)
    where = (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())) if len(xs) else None
    return int(d.max()), where


def check(pieces=None):
    """Every deck and command row: the plate assembled from pieces against the plate
    drawn whole, and the whole plate against its mirror. The middle column
    must be flat, or stretching it would smear."""
    pieces = pieces or cut_pieces()
    bad = 0
    for name, p in pieces.items():
        mid = p["mid"]
        cols = {mid.crop((x, 0, x + 1, mid.height)).tobytes() for x in range(mid.width)}
        if len(cols) != 1:
            print(f"FAIL {name}: the middle column is not flat ({len(cols)} different columns)")
            bad += 1
    top = 0
    for u in range(MAX_UPPER + 1):
        for b in (0, 1):
            for st, pe in ROWS:
                if not b and not u and not st and not pe:
                    continue
                what = f"{u} upper, {'a' if b else 'no'} pet, {st}+{pe} icons"
                whole = premul(rsvg(svg(CW, CH, plate_svg(CW // 2, stack(u, b, st, pe)))))
                d, where = worst(whole, premul(assemble(pieces, u, b, CW, st, pe)), TOLERANCE)
                top = max(top, d)
                if where:
                    print(f"FAIL {what}: pieces differ from the whole plate by {d} at {where}")
                    bad += 1
                m, where = worst(whole, whole[:, ::-1], TOLERANCE)
                if where:
                    print(f"FAIL {what}: the plate is not mirrored ({m} at {where})")
                    bad += 1
    print(f"overhead check: worst piece/whole difference {top} (tolerance {TOLERANCE}), {bad} failures")
    return bad == 0


# ----------------------------------------------------------------- the tab (2026-12-12, pick C)
# The unit row a plate (deck_poly); the bar a tab of it, one outline: the
# tab's sides slope SHOULDER out to the row and the row's line under it goes,
# or a side meeting the row's end runs straight on as the row's side (flush).
# Hanging coordinates; the Lua turns them over. A tab's pieces reach
# TAB_OVERLAP rows over the row, to repaint the meeting.
def tab_poly(y, l, r, flush_l=False, flush_r=False):
    h = DECK["tray"]
    f = y + h
    la = (l, y - CUT - 2) if flush_l else (l - SHOULDER, y - 0.5)
    ra = (r, y - CUT - 2) if flush_r else (r + SHOULDER, y - 0.5)
    return Polygon([la, ra, (r, f - CUT), (r - CUT, f), (l + CUT, f), (l, f - CUT)])


def plate_tab(unit_half, tab):
    """unit_half: the row's (None: no row); tab: (l, r, flush_l, flush_r) or None"""
    polys = []
    ty = 0
    if unit_half:
        polys.append(deck_poly(CX, "unit", 0, unit_half))
        ty = DECK["unit"]
    if tab:
        polys.append(tab_poly(ty, *tab))
    if not polys:
        return ""
    whole = unary_union(polys)
    inner = whole.buffer(-1.4, join_style=2)
    out = [f'<polygon points="{pts(outline(whole))}" fill="url(#navy)" stroke="{GOLD}" stroke-width="1.6"/>']
    if not inner.is_empty and inner.geom_type == "Polygon":
        out.append(f'<polygon points="{pts(outline(inner))}" fill="none" stroke="#f0d488" stroke-opacity="0.35" '
                   f'stroke-width="0.6"/>')
    return "".join(out)


def tab_pieces():
    """name -> {"wing", "mid", "flush", "dx", "dy", "fdx"}: (dx, dy) from the
    deck's free-edge left corner (hanging: its top-left at its own y) to the
    wing's top-left; fdx the flush piece's."""
    U0, T0 = 400, 200
    out = {}
    unit = rsvg(svg(CW, CH, plate_tab(U0, None)))
    l = CX - U0
    out["unit-0"] = {"wing": unit.crop((l - EDGE, 0, l + SIDE + CUT + WING, DECK["unit"] + EDGE)),
                     "mid": unit.crop((CX - MID // 2, 0, CX + MID // 2, DECK["unit"] + EDGE)),
                     "dx": -EDGE, "dy": 0}
    for y, row in ((0, None), (DECK["unit"], U0)):
        under = unit if row else Image.new("RGBA", (CW, CH))
        top = y - TAB_OVERLAP if row else 0
        foot = y + DECK["tray"] + EDGE

        def layer(tab):
            whole = rsvg(svg(CW, CH, plate_tab(row, tab)))
            return over_solve(whole, under) if row else whole
        sym = layer((CX - T0, CX + T0, False, False))
        l = CX - T0
        wing = sym.crop((l - SHOULDER - EDGE, top, l + SIDE + CUT + WING, foot))
        mid = sym.crop((CX - MID // 2, top, CX + MID // 2, foot))
        if row:
            # flush with the row's right end, cut there and turned to face left
            fl = layer((CX, CX + U0, False, True))
            r = CX + U0
            flush = fl.crop((r - (SIDE + CUT + WING), top, r + EDGE, foot)).transpose(Image.FLIP_LEFT_RIGHT)
        else:
            flush = wing
        out[f"tray-{y}"] = {"wing": wing, "mid": mid, "flush": flush,
                            "dx": -(SHOULDER + EDGE), "dy": top - y, "fdx": -EDGE if row else -(SHOULDER + EDGE)}
    return out


def assemble_tab(pieces, unit_half, tab):
    """as the Lua lays them: the row's wings and column, then the tab's, each
    side its wing or (flush) its flush piece"""
    canvas = Image.new("RGBA", (CW, CH))

    def lay(p, left, right, y, flush_l=False, flush_r=False):
        layer = Image.new("RGBA", canvas.size)
        lw = p["flush"] if flush_l else p["wing"]
        rw = (p["flush"] if flush_r else p["wing"]).transpose(Image.FLIP_LEFT_RIGHT)
        ldx = p["fdx"] if flush_l else p["dx"]
        rdx = p["fdx"] if flush_r else p["dx"]
        x0, x1 = left + ldx, right - rdx - rw.width
        layer.paste(lw, (x0, y + p["dy"]))
        layer.paste(rw, (x1, y + p["dy"]))
        mw = x1 - (x0 + lw.width)
        if mw > 0:
            layer.paste(p["mid"].resize((mw, p["mid"].height), Image.NEAREST), (x0 + lw.width, y + p["dy"]))
        return layer
    y = 0
    if unit_half:
        canvas = Image.alpha_composite(canvas, lay(pieces["unit-0"], CX - unit_half, CX + unit_half, 0))
        y = DECK["unit"]
    if tab:
        l, r, fl, fr = tab
        canvas = Image.alpha_composite(canvas, lay(pieces[f"tray-{y}"], l, r, y, fl, fr))
    return canvas


def check_tab(pieces):
    bad, top = 0, 0
    for name, p in pieces.items():
        cols = {p["mid"].crop((x, 0, x + 1, p["mid"].height)).tobytes() for x in range(p["mid"].width)}
        if len(cols) != 1:
            print(f"FAIL {name}: the middle column is not flat")
            bad += 1
    cases = [("row alone", 300, None), ("tab centred", 300, (CX - 150, CX + 150, False, False)),
             ("tab flush right", 300, (CX + 20, CX + 300, False, True)),
             ("tab the whole row", 300, (CX - 300, CX + 300, True, True)),
             ("tab alone", None, (CX - 150, CX + 150, False, False)),
             ("narrow row, tab flush right", 120, (CX - 30, CX + 120, False, True))]
    for what, uh, tab in cases:
        whole = premul(rsvg(svg(CW, CH, plate_tab(uh, tab))))
        d, where = worst(whole, premul(assemble_tab(pieces, uh, tab)), TOLERANCE)
        top = max(top, d)
        if where:
            print(f"FAIL {what}: pieces differ from the whole by {d} at {where}")
            bad += 1
    print(f"overhead tab check: worst {top} (tolerance {TOLERANCE}), {bad} failures")
    return bad == 0


# ----------------------------------------------------------------- export
def to_tga(img, path):
    """32-bit uncompressed TGA via magick, as export.py writes them."""
    tmp = path + ".png"
    img.save(tmp)
    subprocess.run(["magick", tmp, "-define", "tga:compression=none",
                    "-depth", "8", "-type", "TrueColorAlpha", path], check=True)
    os.remove(tmp)


def pow2(n):
    p = 1
    while p < n:
        p *= 2
    return p


def padded(img):
    """Top-left in a power-of-two canvas, as WoW wants; the Lua's texcoords crop it."""
    c = Image.new("RGBA", (pow2(img.width), pow2(img.height)), (0, 0, 0, 0))
    c.paste(img, (0, 0))
    return c


def rgb(hexa):
    return ", ".join(f"{int(hexa[i:i + 2], 16) / 255:.3f}" for i in (1, 3, 5))


def export():
    pieces = tab_pieces()
    if not check_tab(pieces):
        sys.exit("overhead: the pieces do not rebuild the plate; nothing written")
    for old in os.listdir(MEDIA):
        if old.endswith(".tga") and not old.startswith(("icon-", "divider-")) and old.rsplit("-", 1)[0] not in pieces:
            os.remove(os.path.join(MEDIA, old))
    os.makedirs(MEDIA, exist_ok=True)
    rows = []
    for name, p in pieces.items():
        for part in ("wing", "mid", "flush"):
            if part not in p:
                continue
            img = p[part]
            tex = padded(img)
            to_tga(tex, os.path.join(MEDIA, f"{name}-{part}.tga"))
            dx = p["fdx"] if part == "flush" else p["dx"]
            rows.append(f'    ["{name}-{part}"] = {{ w = {img.width}, h = {img.height}, '
                        f'tw = {tex.width}, th = {tex.height}, dx = {dx}, dy = {p["dy"]} }},')
    chips = []
    for who, (g, kind) in WHO.items():
        w, h = chip_size(kind)
        k = CHIP_SCALE
        tex = padded(rsvg(svg(w, h, chip_svg(who, 0, 0), viewbox=f"0 0 {w} {h}", scale=k)))
        to_tga(tex, os.path.join(MEDIA, f"icon-{g}.tga"))
        # tw/th in design pixels: the texture over its scale, so w/tw still crops the art
        chips.append(f'    {who} = {{ file = "icon-{g}", w = {w}, h = {h}, tw = {tex.width / k:g}, th = {tex.height / k:g} }},')
    nl = "\n"
    k = CHIP_SCALE
    pw, ph = PILL_W, DECK["unit"] - 2 * PILL_INSET
    tex = padded(rsvg(svg(pw, ph, pill_svg(), viewbox=f"0 0 {pw} {ph}", scale=k)))
    to_tga(tex, os.path.join(MEDIA, "divider-stud.tga"))
    ctex = padded(rsvg(svg(CORNER, CORNER, corner_svg(), viewbox=f"0 0 {CORNER} {CORNER}", scale=k)))
    to_tga(ctex, os.path.join(MEDIA, "divider-corner.tga"))
    near = plate_at(CELL_TOP + 1.5)
    far = plate_at(DECK["unit"] - CELL_BOTTOM - 1.5)
    corner = (f'ns.overheadCorner = {{ file = "divider-corner", size = {CORNER}, tw = {ctex.width / k:g}, '
              f'th = {ctex.height / k:g},{nl}    near = {{ {near[0]:.3f}, {near[1]:.3f}, {near[2]:.3f} }}, '
              f'far = {{ {far[0]:.3f}, {far[1]:.3f}, {far[2]:.3f} }} }}')
    pill = (f'ns.overheadDivider = {{ file = "divider-stud", w = {pw}, h = {ph}, inset = {PILL_INSET}, '
            f'tw = {tex.width / k:g}, th = {tex.height / k:g} }}')
    lua = f"""-- GENERATED by art/console/gen_overhead.py export. Do not edit: change the
-- generator and run it again. The overhead's geometry in design pixels (a
-- 1080-high screen) and its art pieces in media/overhead/.
local _, ns = ...

ns.overheadArt = {{
    deck = {{ unit = {DECK["unit"]}, tray = {DECK["tray"]} }},
    cell = {{ unit = {CELL["unit"]} }},
    col = {{ unit = {COL["unit"]} }},
    cellTop = {CELL_TOP}, cellBottom = {CELL_BOTTOM}, cellEdge = {CELL_EDGE}, channel = {CHANNEL},
    gap = {GAP}, margin = {MARGIN}, ledge = {LEDGE}, power = {POWER}, side = {SIDE}, cut = {CUT},
    shoulder = {SHOULDER},
    icon = {ICON}, iconGap = {ICON_GAP}, iconSep = {ICON_SEP}, trayTop = {TRAY_TOP}, iconWide = {ICON_WIDE},
    edge = ns.gold.dark,
}}

-- each piece, named for its deck's kind and the y it hangs at: the art (w x h)
-- at the top-left of a tw x th texture, and (dx, dy) from its deck's top-left
-- corner to the art's top-left
ns.overheadPieces = {{
{nl.join(rows)}
}}

-- each unit's icon column, chip and glyph, the same way
ns.overheadChips = {{
{nl.join(chips)}
}}

-- the divider between the unit cells, the same way
{pill}

-- a cell's cut corner: a triangle tinted the plate's colour at the cell's
-- near rows (its top, hanging) or far rows
{corner}
"""
    with open(LUA, "w") as f:
        f.write(lua)
    print("wrote", LUA, "and", MEDIA)


# ----------------------------------------------------------------- mockup
W, H = 1000, 110
STATES = [
    ("Hunter, solo: pet + pet bar", ["pet"], 0, 10),
    ("Hunter, 7 pet slots shown", ["pet"], 0, 7),
    ("Warrior, a target: ToT + stances", ["targettarget"], 3, 0),
    ("Everything: focus and ToT over the pet", ["pet", "focus", "targettarget"], 3, 10),
    ("Focus over the pet", ["pet", "focus"], 0, 10),
    ("Focus and ToT, no pet", ["focus", "targettarget"], 6, 0),
    ("Warrior, no target: the tray alone", [], 3, 0),
]


def mockup():
    from PIL import ImageFont
    os.makedirs(OUT, exist_ok=True)
    tiles = []
    for label, units, stances, pets in STATES:
        art = rsvg(svg(W, H, scene(W // 2, units, stances, pets), f"0 0 {W} {H}", 2))
        x0 = 960 - W // 2
        base = Image.open(BASE).convert("RGBA").crop((x0, 0, x0 + W, H)).resize((W * 2, H * 2))
        tiles.append((label, Image.alpha_composite(base, art)))
    lab = 30
    sheet = Image.new("RGB", (W * 2, len(tiles) * (H * 2 + lab)), "#0b0c10")
    font = ImageFont.truetype("/usr/local/share/fonts/wow-art/MarcellusSC-Regular.ttf", 20)
    d = ImageDraw.Draw(sheet)
    for i, (label, img) in enumerate(tiles):
        y = i * (H * 2 + lab)
        d.text((12, y + 4), f"C  ·  {label}", fill=TEXT, font=font)
        sheet.paste(img.convert("RGB"), (0, y + lab))
    path = os.path.join(OUT, "overhead-C.png")
    sheet.save(path)
    print(path)


# ----------------------------------------------------------------- the tray's frame (2026-11-01, asked)
# "putting a golden frame over pet/stance actionbars?" Three readings, drawn; the user chose A,
# which command_row now draws and console/overhead.lua builds (Frame):
#   A  each icon edged in gold, as the unit cells are (1px gold, 1px black, the icon)
#   B  the row in one gold-edged ink well, a cell's frame, a gold hairline between stances and pets
#   C  both
FRAME_PAD = 2                     # B and C: the well's inside, around the icons


def framed_row(cx, y, stances, pets, variant):
    step = ICON + ICON_GAP
    sep = ICON_SEP if stances and pets else 0
    rw = row_width(stances, pets)
    x0, top = cx - rw // 2, y + TRAY_TOP
    out = []
    if variant in ("B", "C"):
        p = FRAME_PAD
        out.append(f'<rect x="{x0 - p - 1}" y="{top - p - 1}" width="{rw + 2 * p + 2}" height="{ICON + 2 * p + 2}" '
                   f'fill="{GOLD_D}"/>')
        out.append(f'<rect x="{x0 - p}" y="{top - p}" width="{rw + 2 * p}" height="{ICON + 2 * p}" fill="{INK}"/>')
        if sep:
            hx = x0 + stances * step - ICON_GAP + sep / 2
            out.append(f'<rect x="{hx - 0.5}" y="{top - p}" width="1" height="{ICON + 2 * p}" fill="{GOLD_D}"/>')
    x = x0
    for i in range(stances + pets):
        if i == stances:
            x += sep
        icon = bare_icon(x, top, i if i < stances else i + 3, active=(i == 0 and stances > 0))
        if variant in ("A", "C"):
            out.append(f'<rect x="{x - 1}" y="{top - 1}" width="{ICON + 2}" height="{ICON + 2}" fill="url(#gold)"/>')
        out.append(icon)
        x += step
    return "".join(out)


def frames():
    from PIL import ImageFont
    os.makedirs(OUT, exist_ok=True)
    font = ImageFont.truetype("/usr/local/share/fonts/wow-art/MarcellusSC-Regular.ttf", 20)
    rows = [(0, 7), (3, 6)]
    w, h, k = 420, 64, 3
    tiles = []
    for variant, label in (("0", "before: bare icons"), ("A", "A  each icon edged in gold"),
                           ("B", "B  the row in one gold-edged well"), ("C", "C  both")):
        for stances, pets in rows:
            decks = stack(0, 1, stances, pets)
            body = [plate_svg(w // 2, decks)]
            for kind, n, y, half in decks:
                if kind == "tray":
                    body.append(framed_row(w // 2, y, stances, pets, variant))
                else:
                    for rect in cells(w // 2, kind, n, y, half):
                        body.append(cell_svg("pet", rect, UNITS["pet"]))
            art = rsvg(svg(w, h, "".join(body), f"0 0 {w} {h}", k))
            x0 = 960 - w // 2
            base = Image.open(BASE).convert("RGBA").crop((x0, 0, x0 + w, h)).resize((w * k, h * k))
            tiles.append((f"{label}   ({stances} stances, {pets} pet)", Image.alpha_composite(base, art)))
    lab = 30
    sheet = Image.new("RGB", (w * k * 2 + 10, 4 * (h * k + lab)), "#0b0c10")
    d = ImageDraw.Draw(sheet)
    for i, (label, img) in enumerate(tiles):
        col, row = i % 2, i // 2
        x, y = col * (w * k + 10), row * (h * k + lab)
        d.text((x + 12, y + 4), label, fill=TEXT, font=font)
        sheet.paste(img.convert("RGB"), (x, y + lab))
    path = os.path.join(OUT, "overhead-frames.png")
    sheet.save(path)
    print(path, sheet.size)


if __name__ == "__main__":
    if "export" in sys.argv[1:]:
        export()
    elif "frames" in sys.argv[1:]:
        frames()
    elif "--check" in sys.argv[1:]:
        sys.exit(0 if check() else 1)
    else:
        mockup()
