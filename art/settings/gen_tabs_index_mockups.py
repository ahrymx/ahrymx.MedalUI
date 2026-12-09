r"""Mockups: the settings page's tabs and index together (2026-12-09, the
user's: "tabs as well, with the index, but somewhat different to separate
the elements. Maybe something like A, C, or D" of
/workspace/index-mockup.png).

Each pair styles the tabs and the index from the same kit, each its own
object: the tabs the heavier (they change the page), the index the lighter
(it moves within it).

    1  rail + scale       tabs on a raised iron rail in a channel, the
                          held one a gold-inlaid cartouche; the index a
                          gold rule with ticks, a diamond at the one in view
    2  brass + scale      tabs on a brass plate, the held one a lighter
                          plate with a notch down; the index the scale
    3  keys + rivets      tabs each a raised iron key, the held one
                          gold-edged and dropped onto the page; the index
                          on a slim rivet rail, the one in view in a
                          cartouche
    4  rail + brass       tabs on the iron rail; the index a slim brass
                          rule, names struck into it, a notch at the one
                          in view

    python3 art/settings/gen_tabs_index_mockups.py  -> /workspace/tabs-index-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, GOLD, GOLD_L, GOLD_D, DIM, TEXT, S, SERIF, PLAIN, U, tiled, text)
from gen_wells_mockups import lane, deep, raised  # noqa: E402
from gen_index_mockups import (  # noqa: E402
    NAMES, LIT, MORE, BRASS_L, BRASS_M, BRASS_D, grad, diamond, glow, section_below)

PW, PH = 620, 250
TABS = ["Position & look", "Elements", "Visibility", "Auras"]
HELD = 0


def cartouche(d, box, fill, edge, c=3):
    x0, y0, x1, y1 = box
    d.polygon([tuple(U(*p)) for p in ((x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c),
                                      (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c))],
              fill=fill, outline=edge)


def shadow(im, box, blur=2, alpha=160):
    sh = Image.new("RGBA", im.size)
    ImageDraw.Draw(sh).rectangle(U(*box), fill=(0, 0, 0, alpha))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(blur * S)))


def tab_widths(f):
    return [f.getlength(t) / S for t in TABS]


# ------------------------------------------------------------------ tabs
def tabs_rail(im, d, x, y, w):
    """a raised iron rail in a dark channel, the held tab a gold cartouche"""
    deep(im, (x, y, x + w, y + 36), shadow=3)
    raised(im, (x + 5, y + 4, x + w - 5, y + 32))
    f = SERIF(15)
    cx = x + 20
    for i, t in enumerate(TABS):
        tw = f.getlength(t) / S
        if i == HELD:
            cartouche(d, (cx - 12, y + 6, cx + tw + 12, y + 30), (46, 37, 20, 255), GOLD + (255,))
        text(d, (cx, y + 10), t, f, GOLD_L if i == HELD else DIM)
        cx += tw + 40
        if i < len(TABS) - 1:
            d.line(U(cx - 20, y + 10, cx - 20, y + 26), fill=(0, 0, 0, 150), width=S)
            d.line(U(cx - 19, y + 10, cx - 19, y + 26), fill=(255, 240, 210, 30), width=S)
    text(d, (x + w - 16, y + 11), "(?)", PLAIN(13), DIM, "ra")
    return y + 36


def tabs_brass(im, d, x, y, w):
    """a brass plate, the names struck dark; the held one a lighter plate, a notch down"""
    shadow(im, (x + 2, y + 34, x + w - 2, y + 37))
    grad(im, (x, y, x + w, y + 34), BRASS_L, BRASS_D)
    d.line(U(x, y, x + w, y), fill=(255, 236, 180, 200), width=S)
    d.line(U(x, y + 34, x + w, y + 34), fill=(40, 28, 10, 255), width=S)
    for sx in (x + 10, x + w - 10):
        cy = y + 17
        d.ellipse(U(sx - 4, cy - 4, sx + 4, cy + 4), fill=BRASS_D + (255,), outline=(60, 44, 18, 255), width=S)
        d.line(U(sx - 3, cy - 1, sx + 3, cy + 1), fill=(50, 36, 14, 255), width=S)
    f = SERIF(15)
    cx = x + 30
    for i, t in enumerate(TABS):
        tw = f.getlength(t) / S
        if i == HELD:
            grad(im, (cx - 12, y + 3, cx + tw + 12, y + 32), (250, 228, 168), (200, 164, 96))
            d.polygon([tuple(U(cx + tw / 2 - 6, y + 34)), tuple(U(cx + tw / 2 + 6, y + 34)),
                       tuple(U(cx + tw / 2, y + 40))], fill=(200, 164, 96, 255))
        text(d, (cx, y + 10 + 1), t, f, (255, 238, 190, 90), engrave=False)
        text(d, (cx, y + 10), t, f, (40, 26, 8, 255) if i == HELD else (70, 50, 20, 255), engrave=False)
        cx += tw + 40
    text(d, (x + w - 24, y + 11), "(?)", PLAIN(13), (70, 50, 20, 255), "ra", engrave=False)
    return y + 40


def tabs_keys(im, d, x, y, w):
    """each tab a raised iron key on the lane; the held one gold-edged, dropped onto the page"""
    lane(im, (x, y, x + w, y + 36))
    f = SERIF(15)
    cx = x + 10
    for i, t in enumerate(TABS):
        tw = f.getlength(t) / S + 28
        held = i == HELD
        y1 = y + (40 if held else 31)
        shadow(im, (cx + 1, y1, cx + tw - 1, y1 + 2), 1.5, 150)
        raised(im, (cx, y + 5, cx + tw, y1))
        if held:
            d.rectangle(U(cx, y + 5, cx + tw, y1), outline=GOLD + (255,), width=S)
        text(d, (cx + 14, y + 10 + (3 if held else 0)), t, f, GOLD_L if held else DIM)
        cx += tw + 6
    text(d, (x + w - 16, y + 11), "(?)", PLAIN(13), DIM, "ra")
    return y + 40


# ------------------------------------------------------------------ index
def names_x(x0, gap):
    f = PLAIN(13)
    ws = [f.getlength(n) / S for n in NAMES]
    xs, cx = [], x0
    for wd in ws:
        xs.append(cx)
        cx += wd + gap
    return f, ws, xs, cx


def index_scale(im, d, x, y, w):
    f, ws, xs, end = names_x(x + 24, 22)
    ly = y + 26
    marks = [xs[i] + ws[i] / 2 for i in range(len(NAMES))]
    for i, n in enumerate(NAMES):
        text(d, (marks[i], y + 3), n, f, GOLD_L if i == LIT else DIM, "ma")
    text(d, (end, y + 3), MORE, PLAIN(12), GOLD)
    d.line(U(x + 12, ly + 1, x + w - 12, ly + 1), fill=(0, 0, 0, 180), width=S)
    d.line(U(x + 12, ly, x + w - 12, ly), fill=GOLD_D + (255,), width=S)
    for i, m in enumerate(marks):
        d.line(U(m, ly - 5, m, ly), fill=GOLD_D + (255,), width=S)
        if i < len(marks) - 1:
            for k in (1, 2, 3):
                t = m + (marks[i + 1] - m) * k / 4
                d.line(U(t, ly - 2, t, ly), fill=GOLD_D + (160,), width=S)
    glow(im, marks[LIT], ly, 30, 12, alpha=90)
    diamond(d, marks[LIT], ly, 5, GOLD_L + (255,))
    diamond(d, marks[LIT], ly, 2.5, (90, 66, 24, 255))
    return ly + 12


def index_rivets(im, d, x, y, w):
    y0, y1 = y + 2, y + 26
    deep(im, (x + 14, y0, x + w - 14, y1), shadow=2)
    f, ws, xs, end = names_x(x + 32, 26)
    cy = (y0 + y1) / 2
    for i, n in enumerate(NAMES):
        if i == LIT:
            cartouche(d, (xs[i] - 8, y0 + 3, xs[i] + ws[i] + 8, y1 - 3), (40, 32, 18, 255), GOLD + (255,), 2)
        text(d, (xs[i], cy - 8), n, f, GOLD_L if i == LIT else DIM)
        if i < len(NAMES) - 1:
            rx = xs[i] + ws[i] + 13
            d.ellipse(U(rx - 3, cy - 3, rx + 3, cy + 3), fill=BRASS_M + (255,), outline=(40, 30, 14, 255))
            d.ellipse(U(rx - 1.5, cy - 2, rx + 0.5, cy), fill=(255, 236, 180, 220))
    text(d, (end, cy - 8), MORE, PLAIN(12), GOLD)
    return y1 + 4


def index_brass(im, d, x, y, w):
    by0, by1 = y + 4, y + 24
    shadow(im, (x + 26, by1, x + w - 26, by1 + 3))
    grad(im, (x + 24, by0, x + w - 24, by1), BRASS_L, BRASS_D)
    d.line(U(x + 24, by0, x + w - 24, by0), fill=(255, 236, 180, 200), width=S)
    d.line(U(x + 24, by1, x + w - 24, by1), fill=(40, 28, 10, 255), width=S)
    f, ws, xs, end = names_x(x + 44, 22)
    cy = (by0 + by1) / 2
    for i, n in enumerate(NAMES):
        if i == LIT:
            grad(im, (xs[i] - 7, by0 + 2, xs[i] + ws[i] + 7, by1 - 1), (250, 226, 160), (196, 160, 92))
            diamond(d, xs[i] + ws[i] / 2, by1 + 1, 4, BRASS_L + (255,))
        text(d, (xs[i], cy - 8 + 1), n, f, (255, 238, 190, 90), engrave=False)
        text(d, (xs[i], cy - 8), n, f, (44, 30, 10, 255) if i == LIT else (62, 44, 18, 255), engrave=False)
        if i < len(NAMES) - 1:
            sx = xs[i] + ws[i] + 11
            d.line(U(sx, by0 + 5, sx, by1 - 5), fill=(80, 58, 24, 255), width=S)
    text(d, (end, cy - 8), MORE, PLAIN(12), (60, 42, 16, 255), engrave=False)
    return by1 + 8


PAIRS = [
    ("1", "1  Rail + scale", "Tabs on a raised iron rail, the held one a gold cartouche; the index a ruled scale.",
     tabs_rail, index_scale),
    ("2", "2  Brass + scale", "Tabs on a brass plate, the held one lighter with a notch; the index a ruled scale.",
     tabs_brass, index_scale),
    ("3", "3  Keys + rivets", "Tabs each a raised key, the held one dropped and gold; the index a slim rivet rail.",
     tabs_keys, index_rivets),
    ("4", "4  Rail + brass", "Tabs on the iron rail; the index a slim brass rule, a notch at the one in view.",
     tabs_rail, index_brass),
]


def panel(tabs_fn, index_fn):
    im = Image.new("RGBA", tuple(U(PW, PH)))
    tiled(im, (0, 0, PW, PH), FACE)
    d = ImageDraw.Draw(im, "RGBA")
    x, w = 10, PW - 20
    y = tabs_fn(im, d, x, 10, w)
    y = index_fn(im, d, x, y + 8, w)
    section_below(im, d, x, w, y + 12)
    return im


if __name__ == "__main__":
    PAD, GAP, TOP = 24, 20, 46
    cols = 2
    rows = (len(PAIRS) + cols - 1) // cols
    sheet = Image.new("RGBA", tuple(U(PAD * 2 + cols * PW + (cols - 1) * GAP,
                                      PAD + rows * (TOP + PH + GAP))), (16, 15, 14, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    for i, (_, name, blurb, tf, xf) in enumerate(PAIRS):
        cx = PAD + (i % cols) * (PW + GAP)
        cy = PAD + (i // cols) * (TOP + PH + GAP)
        text(d, (cx, cy), name, SERIF(17), GOLD_L, engrave=False)
        text(d, (cx, cy + 22), blurb, PLAIN(12), DIM, engrave=False)
        sheet.alpha_composite(panel(tf, xf), tuple(U(cx, cy + TOP)))
    out = "/workspace/tabs-index-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
