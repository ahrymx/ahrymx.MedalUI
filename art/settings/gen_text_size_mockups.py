r"""Mockups: General > UI scale as three presets (2026-12-13, the user's: at
150% the text was "too large. Maybe three presets: Normal, Large, Larger.
Designed to fit into the elements, using clever techniques. Maybe Larger
uses more bold fonts").

The game menu's card (window/gamemenu.lua: rows 44 tall, a title over a
line) drawn at each preset, and the old flat 150% for comparison:

    Normal    the sizes as made
    Large     points added by size, not a factor: small text +2, 11-13 +1,
              14+ +0.5, so the lines that were hard to read grow most and the
              headings hardly move; rows keep their height
    Larger    +3 / +2 / +1, and a thin outline that thickens the strokes:
              the weight of a bold face for little more size
    fit       a line of fixed width, too long at the bigger size, steps back
              down until it fits (never under its own size)

    python3 art/settings/gen_text_size_mockups.py -> /workspace/text-size-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, GOLD, GOLD_L, TEXT, DIM, S, SERIF, PLAIN, U, OUT, tiled, text)
from gen_wells_mockups import deep, rule  # noqa: E402

W, ROW = 300, 44
ROWS = [("Options", "Graphics, sound and controls", None), ("Shop", "The in-game store", None),
        ("AddOns", "Turn addons on or off", "28 loaded"), ("Edit Mode", "Move the game's frames", None),
        ("Support", "Help and bug reports", None)]
PRESETS = [
    ("Normal", lambda s: s, False, "the sizes as made"),
    ("Large", lambda s: s + (2 if s <= 10 else 1 if s <= 13 else 0.5), False, "small text +2, 11-13 +1, 14+ +0.5"),
    ("Larger", lambda s: s + (3 if s <= 10 else 2 if s <= 13 else 1), True, "+3 / +2 / +1 and a thin outline"),
    ("Flat 150% (now)", lambda s: s * 1.5, False, "every size times 1.5: what overflowed"),
]


def draw_text(d, xy, s, f, fill, anchor="la", weight=False):
    x, y = U(*xy)
    if weight:
        d.text((x, y), s, font=f, fill=fill, anchor=anchor, stroke_width=1, stroke_fill=fill + (150,)
               if len(fill) == 3 else fill)
    else:
        text(d, xy, s, f, fill, anchor)


def fit(f_of, size, s, room):
    """the fit guard: down from size, never under base, until s fits room"""
    while size > 1:
        if f_of(size).getlength(s) / S <= room:
            return size
        size -= 0.5
    return size


def card(fn, weight, flat):
    h = 36 + len(ROWS) * (ROW + 6) + 10
    im = Image.new("RGBA", tuple(U(W, h)))
    tiled(im, (0, 0, W, h), FACE)
    d = ImageDraw.Draw(im, "RGBA")
    ts = fn(15)
    draw_text(d, (14, 10), "Game menu", SERIF(ts), GOLD_L, weight=weight)
    y = 36
    for title, line, right in ROWS:
        deep(im, (10, y, W - 10, y + ROW), 3)
        d.rectangle(U(10, y, 42, y + ROW), fill=(0, 0, 0, 60))
        t, l = fn(10), fn(12)
        room = W - 10 - 52 - 10
        r = fn(11)
        if right:
            rw = PLAIN(r).getlength(right) / S
            room -= rw + 10
        if not flat:
            l = max(12, fit(PLAIN, l, line, room)) if PLAIN(l).getlength(line) / S > room else l
        draw_text(d, (52, y + 5), title.upper(), SERIF(t), TEXT, weight=weight)
        draw_text(d, (52, y + 5 + t + 3), line, PLAIN(l), DIM if not weight else (180, 172, 152), weight=weight)
        if right:
            draw_text(d, (W - 20, y + ROW / 2), right, PLAIN(r), DIM, "rm", weight=weight)
        y += ROW + 6
    return im


if __name__ == "__main__":
    PAD, GAP, CAP = 24, 24, 56
    cards = [card(fn, wt, name.startswith("Flat")) for name, fn, wt, _ in PRESETS]
    ch = max(c.height for c in cards) // S
    sheet = Image.new("RGBA", tuple(U(PAD * 2 + len(cards) * W + (len(cards) - 1) * GAP, PAD * 2 + CAP + ch)),
                      (16, 15, 14, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    for i, (name, fn, wt, blurb) in enumerate(PRESETS):
        x = PAD + i * (W + GAP)
        text(d, (x, PAD - 4), name, SERIF(18), GOLD_L if not name.startswith("Flat") else DIM, engrave=False)
        text(d, (x + 2, PAD + 22), blurb, PLAIN(12), DIM, engrave=False)
        sheet.alpha_composite(cards[i], tuple(U(x, PAD + CAP)))
    path = os.path.join(OUT, "text-size-mockup.png")
    sheet.convert("RGB").save(path)
    print(path, sheet.size)
