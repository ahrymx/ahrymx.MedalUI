r"""Mockups: the settings page's tabs and index on one surface, two tiers
(2026-12-09, the user's: "too much separation. They should both be on one
surface, but the tabs higher than the index", of
/workspace/tabs-index-mockup.png).

One iron plate standing off the page, its outline shared: the tabs on its
upper tier, a step down (a lit lip, the tier's shadow falling onto the
lower) to the index on its lower tier. Three treatments of the held tab
and the index's marks:

    1  cartouche + scale    the held tab a gold-edged cartouche; the index
                            a ruled line, a diamond at the one in view
    2  pressed + scale      the held tab pressed into the upper tier (a
                            sunk key, gold underline); the index the scale
    3  cartouche + rivets   the held tab a cartouche; the index's names
                            between brass rivets, the one in view gold with
                            a short gold rule under it

    python3 art/settings/gen_tiered_head_mockups.py  -> /workspace/tiered-head-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, GOLD, GOLD_L, GOLD_D, DIM, S, SERIF, PLAIN, U, tiled, text)
from gen_wells_mockups import deep  # noqa: E402
from gen_index_mockups import NAMES, LIT, MORE, BRASS_M, diamond, glow, section_below  # noqa: E402
from gen_tabs_index_mockups import TABS, HELD, cartouche  # noqa: E402

PW, PH = 620, 236
UP, LOW = 36, 32            # the tiers' heights


def fill(im, box, rgba):
    layer = Image.new("RGBA", im.size)
    ImageDraw.Draw(layer).rectangle(U(*box), fill=rgba)
    im.alpha_composite(layer)


def soft(im, box, alpha, blur):
    layer = Image.new("RGBA", im.size)
    ImageDraw.Draw(layer).rectangle(U(*box), fill=(0, 0, 0, alpha))
    im.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur * S)))


def plate(im, x, y, w):
    """one plate, two tiers: its shadow on the page, the lower tier, the
    upper standing on it (a lit lip, its shadow onto the lower)"""
    h = UP + LOW
    soft(im, (x + 2, y + h, x + w - 2, y + h + 3), 150, 2)
    # the lower tier: the plate's own face, a little lifted off the page
    fill(im, (x, y, x + w, y + h), (255, 240, 210, 10))
    # the upper tier: lighter again
    fill(im, (x, y, x + w, y + UP), (255, 240, 210, 12))
    # the upper tier's shadow onto the lower
    soft(im, (x + 1, y + UP, x + w - 1, y + UP + 3), 140, 1.6)
    d = ImageDraw.Draw(im, "RGBA")
    # the plate's edges: lit top and left, dark foot and right
    d.line(U(x, y, x + w, y), fill=(255, 238, 205, 62), width=S)
    d.line(U(x, y, x, y + h), fill=(255, 238, 205, 30), width=S)
    d.line(U(x, y + h, x + w, y + h), fill=(0, 0, 0, 175), width=S)
    d.line(U(x + w, y, x + w, y + h), fill=(0, 0, 0, 110), width=S)
    # the step: the upper tier's dark foot
    d.line(U(x + 1, y + UP, x + w - 1, y + UP), fill=(0, 0, 0, 150), width=S)
    return y + UP, y + h


def tabs(im, d, x, y, w, pressed=False):
    f = SERIF(15)
    cx = x + 22
    for i, t in enumerate(TABS):
        tw = f.getlength(t) / S
        if i == HELD:
            if pressed:
                deep(im, (cx - 12, y + 6, cx + tw + 12, y + UP - 5), shadow=3)
                d.line(U(cx, y + UP - 9, cx + tw, y + UP - 9), fill=GOLD_L + (255,), width=S)
            else:
                cartouche(d, (cx - 12, y + 6, cx + tw + 12, y + UP - 5), (46, 37, 20, 235), GOLD + (255,))
        text(d, (cx, y + 10), t, f, GOLD_L if i == HELD else DIM)
        cx += tw + 40
    text(d, (x + w - 16, y + 11), "(?)", PLAIN(13), DIM, "ra")


def index_x(x0, gap):
    f = PLAIN(13)
    ws = [f.getlength(n) / S for n in NAMES]
    xs, cx = [], x0
    for wd in ws:
        xs.append(cx)
        cx += wd + gap
    return f, ws, xs, cx


def index_scale(im, d, x, y, w):
    f, ws, xs, end = index_x(x + 26, 22)
    marks = [xs[i] + ws[i] / 2 for i in range(len(NAMES))]
    ly = y + LOW - 7
    for i, n in enumerate(NAMES):
        text(d, (marks[i], y + 3), n, f, GOLD_L if i == LIT else DIM, "ma")
    text(d, (end, y + 3), MORE, PLAIN(12), GOLD)
    d.line(U(x + 14, ly + 1, x + w - 14, ly + 1), fill=(0, 0, 0, 170), width=S)
    d.line(U(x + 14, ly, x + w - 14, ly), fill=GOLD_D + (230,), width=S)
    for i, m in enumerate(marks):
        d.line(U(m, ly - 4, m, ly), fill=GOLD_D + (255,), width=S)
        if i < len(marks) - 1:
            for k in (1, 2, 3):
                t = m + (marks[i + 1] - m) * k / 4
                d.line(U(t, ly - 2, t, ly), fill=GOLD_D + (150,), width=S)
    glow(im, marks[LIT], ly, 28, 10, alpha=80)
    diamond(d, marks[LIT], ly, 4.5, GOLD_L + (255,))
    diamond(d, marks[LIT], ly, 2, (90, 66, 24, 255))


def index_rivets(im, d, x, y, w):
    f, ws, xs, end = index_x(x + 26, 26)
    cy = y + LOW / 2
    for i, n in enumerate(NAMES):
        text(d, (xs[i], cy - 8), n, f, GOLD_L if i == LIT else DIM)
        if i == LIT:
            d.line(U(xs[i], cy + 9, xs[i] + ws[i], cy + 9), fill=GOLD + (255,), width=S)
        if i < len(NAMES) - 1:
            rx = xs[i] + ws[i] + 13
            d.ellipse(U(rx - 2.5, cy - 2.5, rx + 2.5, cy + 2.5), fill=BRASS_M + (255,), outline=(40, 30, 14, 255))
            d.ellipse(U(rx - 1.3, cy - 1.8, rx + 0.3, cy - 0.2), fill=(255, 236, 180, 220))
    text(d, (end, cy - 8), MORE, PLAIN(12), GOLD)


def index_timeline(im, d, x, y, w, beads=False):
    """a timeline: the names over a line, a node at each; the line gold up
    to the one in view, faint after; the nodes behind it filled, the one in
    view a ringed jewel, those ahead hollow"""
    f, ws, xs, end = index_x(x + 26, 22)
    marks = [xs[i] + ws[i] / 2 for i in range(len(NAMES))]
    ly = y + LOW - 8
    for i, n in enumerate(NAMES):
        text(d, (marks[i], y + 3), n, f, GOLD_L if i == LIT else DIM, "ma")
    text(d, (end, y + 3), MORE, PLAIN(12), GOLD)
    x0, x1 = marks[0], end + 14
    d.line(U(x0, ly + 1, x1, ly + 1), fill=(0, 0, 0, 160), width=S)
    d.line(U(x0, ly, marks[LIT], ly), fill=GOLD + (255,), width=S)
    d.line(U(marks[LIT], ly, x1, ly), fill=GOLD_D + (120,), width=S)
    # the line fades out past the last node, as the page goes on
    for k in range(8):
        d.line(U(x1 + k * 2, ly, x1 + k * 2 + 1.5, ly), fill=GOLD_D + (100 - k * 12,), width=S)
    for i, m in enumerate(marks):
        if i == LIT:
            glow(im, m, ly, 26, 14, alpha=90)
            d.ellipse(U(m - 5, ly - 5, m + 5, ly + 5), fill=(30, 24, 14, 255), outline=GOLD_L + (255,), width=S)
            d.ellipse(U(m - 2.5, ly - 2.5, m + 2.5, ly + 2.5), fill=GOLD_L + (255,))
        elif i < LIT:
            d.ellipse(U(m - 2.8, ly - 2.8, m + 2.8, ly + 2.8), fill=GOLD + (255,), outline=(40, 30, 12, 255))
        else:
            if beads:
                d.ellipse(U(m - 2.5, ly - 2.5, m + 2.5, ly + 2.5), fill=(70, 60, 42, 255))
            else:
                d.ellipse(U(m - 2.8, ly - 2.8, m + 2.8, ly + 2.8), fill=(22, 20, 17, 255), outline=GOLD_D + (230,),
                          width=S)


LOOKS = [("1a  Cartouche + timeline", "The line gold up to the one in view, its node a jewel; those ahead hollow rings.",
          False, index_timeline),
         ("1b  Cartouche + timeline", "As 1a, the nodes ahead plain iron beads; the line fading out past the last.",
          False, lambda im, d, x, y, w: index_timeline(im, d, x, y, w, True)),
         ("1  Cartouche + scale", "The held tab a gold cartouche on the upper tier; the lower tier a ruled scale.",
          False, index_scale),
         ("2  Pressed + scale", "The held tab pressed into the upper tier, gold underlined; the lower tier the scale.",
          True, index_scale),
         ("3  Cartouche + rivets", "The held tab a cartouche; the lower tier's names between brass rivets.",
          False, index_rivets)]


def panel(pressed, index_fn):
    im = Image.new("RGBA", tuple(U(PW, PH)))
    tiled(im, (0, 0, PW, PH), FACE)
    d = ImageDraw.Draw(im, "RGBA")
    x, w = 10, PW - 20
    low, foot = plate(im, x, 10, w)
    tabs(im, d, x, 10, w, pressed)
    index_fn(im, d, x, low, w)
    section_below(im, d, x, w, foot + 14)
    return im


if __name__ == "__main__":
    PAD, GAP, TOP = 24, 20, 46
    cols = 2
    rows = (len(LOOKS) + cols - 1) // cols
    sheet = Image.new("RGBA", tuple(U(PAD * 2 + cols * PW + (cols - 1) * GAP,
                                      PAD + rows * (TOP + PH + GAP))), (16, 15, 14, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    for i, (name, blurb, pressed, fn) in enumerate(LOOKS):
        cx = PAD + (i % cols) * (PW + GAP)
        cy = PAD + (i // cols) * (TOP + PH + GAP)
        text(d, (cx, cy), name, SERIF(17), GOLD_L, engrave=False)
        text(d, (cx, cy + 22), blurb, PLAIN(12), DIM, engrave=False)
        sheet.alpha_composite(panel(pressed, fn), tuple(U(cx, cy + TOP)))
    out = "/workspace/tiered-head-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
