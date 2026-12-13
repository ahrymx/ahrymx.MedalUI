r"""Mockups: a highlight without the soft glow (2026-12-13, the user's: "Remove
this glow effect used in MedalUI behind glyphs and on buttons. Create mockups
of a better alternative way to highlight elements."). Today a held key, the
sidebar's lit row and a dashboard tile's glyph each wear media/character/glow
added under them: a blurred blob that smears the iron.

Each look is shown on three things: a sidebar row held (Dashboard), a pair
of keys one held (a segment), and a dashboard tile at rest and under the
pointer. Drawn from the /mui iron (art/settings/gen_*_mockups.py).

    A  gold inlay     no light at all: the held key's word gold and a gold
                      inlay line along its foot; the tile's glyph gold
                      with a thin gold underline under it on hover
    B  pressed in     the held key sunk into the iron (its top dark, its
                      foot lit, the face a touch darker), its word gold; the
                      tile pressed the same, the glyph struck brighter
    C  edge and tick  a crisp gold edge round the held key with a small
                      gold diamond at its left; the tile's corners cut in
                      gold and the glyph gold

    python3 art/settings/gen_highlight_mockups.py  -> /workspace/highlight-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, text, key, glyph, tiled, nine, FACE, PLATE)
from gen_wells_mockups import deep, rule  # noqa: E402

PINK = (226, 120, 176)          # the user's paladin theme, as the screenshots
WORN = (150, 120, 120)


def draw(im):
    return ImageDraw.Draw(im, "RGBA")


def blob(im, cx, cy, w, h, colour, a):
    """today's glow: a soft round light added"""
    layer = Image.new("RGBA", im.size)
    draw(layer).ellipse(U(cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), fill=colour + (a,))
    layer = layer.filter(ImageFilter.GaussianBlur(int(min(w, h) * S / 4)))
    im.alpha_composite(layer)


def scene(w, h):
    im = Image.new("RGBA", tuple(U(w, h)))
    tiled(im, (0, 0, w, h), FACE)
    return im


def tile(im, box, g, name, sub, state, look, accent):
    x0, y0, x1, y1 = box
    nine(im, PLATE, box, 64, 12)
    d = draw(im)
    cx = (x0 + x1) / 2
    gy = y0 + 32
    on = state == "hover"
    col = WORN
    if look == "today":
        blob(im, cx, gy, 40, 34, accent, 150 if on else 90)
        col = accent if on else WORN
    elif look == "A":
        col = accent if on else WORN
        if on:
            d.line([tuple(U(cx - 14, gy + 16)), tuple(U(cx + 14, gy + 16))], fill=accent + (255,), width=S)
    elif look == "B":
        if on:
            deep(im, (x0 + 6, y0 + 6, x1 - 6, y1 - 6), shadow=4)
        col = (min(255, accent[0] + 20), min(255, accent[1] + 20), min(255, accent[2] + 20)) if on else WORN
    elif look == "C":
        col = accent if on else WORN
        if on:
            c = 9
            for ax, ay, sx, sy in ((x0 + 3, y0 + 3, 1, 1), (x1 - 3, y0 + 3, -1, 1),
                                   (x0 + 3, y1 - 3, 1, -1), (x1 - 3, y1 - 3, -1, -1)):
                d.line([tuple(U(ax, ay + sy * c)), tuple(U(ax, ay)), tuple(U(ax + sx * c, ay))],
                       fill=accent + (255,), width=S)
    # the glyph struck: lip, cut, face
    glyph(im, g, cx, gy + 1, 22, (255, 240, 205), 0.22)
    glyph(im, g, cx, gy - 0.5, 22, (0, 0, 0), 0.85)
    glyph(im, g, cx, gy, 22, col)
    text(d, (cx, y1 - 30), name, PLAIN(14), TEXT, "ma")
    text(d, (cx, y1 - 15), sub, PLAIN(12), DIM, "ma")


def held_key(im, box, label, look, accent, f=None):
    x0, y0, x1, y1 = box
    f = f or SERIF(13)
    d = draw(im)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    if look == "today":
        key(im, box)
        blob(im, cx, cy, (x1 - x0) + 12, (y1 - y0) - 4, accent, 110)
        text(d, (cx, cy), label, f, accent, "mm")
    elif look == "A":
        key(im, box)
        d.line([tuple(U(x0 + 8, y1 - 3)), tuple(U(x1 - 8, y1 - 3))], fill=accent + (255,), width=2 * S)
        text(d, (cx, cy - 1), label, f, accent, "mm")
    elif look == "B":
        deep(im, box, shadow=5)
        d.line([tuple(U(x0, y1)), tuple(U(x1, y1))], fill=(255, 240, 210, 50), width=S)
        text(d, (cx, cy + 1), label, f, accent, "mm")
    elif look == "C":
        key(im, box)
        d.rectangle(U(x0, y0, x1, y1), outline=accent + (255,), width=S)
        dx, dy = x0 + 9, cy
        pts = [(dx, dy - 3.5), (dx + 3.5, dy), (dx, dy + 3.5), (dx - 3.5, dy)]
        d.polygon([tuple(U(*p)) for p in pts], fill=accent + (255,))
        text(d, (cx + 4, cy), label, f, accent, "mm")


def rest_key(im, box, label, f=None):
    key(im, box, label, f or SERIF(13), DIM)


def sidebar(im, x, y, look, accent):
    d = draw(im)
    rows = ["Overview", "Dashboard", "Modules", "General"]
    for i, r in enumerate(rows):
        ry = y + i * 26
        if r == "Dashboard":
            held_key(im, (x + 10, ry, x + 170, ry + 22), r, look, accent)
        elif r == "Overview":
            text(d, (x + 4, ry + 4), r, SERIF(13), accent)
        else:
            text(d, (x + 24, ry + 4), r, SERIF(13), (200, 190, 170))
    d.line([tuple(U(x + 2, y + 24)), tuple(U(x + 2, y + 4 * 26))], fill=accent + (255,), width=S)


PW, PH = 420, 260


def panel(look, accent):
    im = scene(PW, PH)
    sidebar(im, 14, 14, look, accent)
    # a segment: two keys, the left held
    held_key(im, (14, 140, 104, 162), "All recipes", look, accent, PLAIN(12))
    rest_key(im, (104, 140, 194, 162), "Known only", PLAIN(12))
    # tiles: rest and hover
    tile(im, (214, 14, 310, 120), "side-group", "Party", "Unit frames", "rest", look, accent)
    tile(im, (316, 14, 412, 120), "chat", "Chat", "Interface", "hover", look, accent)
    d = draw(im)
    text(d, (262, 126), "rest", PLAIN(10), DIM, "ma", engrave=False)
    text(d, (364, 126), "pointer over", PLAIN(10), DIM, "ma", engrave=False)
    return im


COLS = [
    ("Today", "A soft light added under each: it smears the iron.", "today"),
    ("A  Gold inlay", "No light: gold words, a gold inlay line at the foot.", "A"),
    ("B  Pressed in", "The held key sunk in the iron, its word gold.", "B"),
    ("C  Edge and diamond", "A crisp gold edge and a small diamond; gold corners.", "C"),
]

if __name__ == "__main__":
    PAD, GAP, TOP = 20, 20, 46
    pw, ph = U(PW, PH)
    cols = 2
    sheet = Image.new("RGBA", (U(PAD * 2)[0] + cols * pw + (cols - 1) * U(GAP)[0],
                               U(PAD)[0] + 2 * (U(TOP)[0] + ph) + U(PAD + GAP)[0]), (58, 44, 34, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    for i, (name, blurb, look) in enumerate(COLS):
        r, c = divmod(i, cols)
        x = U(PAD)[0] + c * (pw + U(GAP)[0])
        y = U(PAD)[0] + r * (U(TOP)[0] + ph + U(GAP)[0])
        text(d, (x / S, y / S), name, SERIF(16), GOLD_L, engrave=False)
        text(d, (x / S, y / S + 22), blurb, PLAIN(11), (200, 190, 170), engrave=False)
        sheet.alpha_composite(panel(look, PINK), (x, y + U(TOP)[0]))
    out = "/workspace/highlight-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
