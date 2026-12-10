r"""Mockups: the Dashboard's shortcut glyphs (2026-12-10, the user's: "new
glyph style for shortcuts? Current style is too minimal and generalised").

Now each tile takes its sidebar category's glyph (Party and Raid both a
person, Quests and Chat both a panel), a small mark in a ring. Three ways,
the ten default shortcuts in each:

    NOW  the category's glyph in a ring
    A    its own glyph    a glyph chosen for each shortcut, larger, the ring kept
    B    struck           no ring: the shortcut's glyph large, struck into the
                          plate (a dark cut, a lit lower lip)
    C    schematic        a small sunk screen in the tile, the thing it opens
                          drawn in gold line: the bars' keys, the party's five
                          bars, the raid's grid, the quest list...

    python3 art/settings/gen_shortcut_glyph_mockups.py  -> /workspace/shortcut-glyphs-mockup.png
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, PLATE, GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, tiled, nine, glyph, text, sunk,
    lit_edge, tex)

TW, TH, G = 156, 96, 10
ITEMS = [  # name, crumb, now's glyph, its own
    ("Action Bars", "Console", "skills", "skills"),
    ("Party", "Unit frames", "character", "social"),
    ("Raid", "Unit frames", "character", "side-group"),
    ("Quests", "Interface", "view-full", "quests"),
    ("Chat", "Interface", "view-full", "chat"),
    ("Unit-frame editor", "Window", "edit", "edit"),
    ("Move the console", "Window", "side-controls", "side-pin"),
    ("Key bindings", "Window", "mouse-middle", "side-rate"),
    ("Cooldown Manager", "Window", "legacy", "side-current"),
    ("Click Casting", "Window", "mouse", "mouse-left"),
]
HOVER = 1
BEZEL = tex("window/bezel-l.tga")


def ring(im, cx, cy, size, g, lit, gsize=None):
    """the medallion as the game tints it: an ink face, the bezel in gold, the glyph"""
    d = ImageDraw.Draw(im, "RGBA")
    r = size / 2
    x0, y0, x1, y1 = U(cx - r, cy - r, cx + r, cy + r)
    d.ellipse([x0 + S, y0 + S, x1 - S, y1 - S], fill=(16, 15, 14, 255))
    glyph(im, g, cx, cy, gsize or size * 0.5, GOLD_L if lit else (226, 204, 150))
    b = BEZEL.resize((x1 - x0, y1 - y0), Image.LANCZOS)
    tint = Image.new("RGBA", b.size, GOLD + (255,))
    lum = b.convert("L")
    tint.putalpha(Image.composite(b.split()[3], Image.new("L", b.size, 0), lum.point(lambda v: 255)))
    shaded = Image.composite(tint, b, Image.new("L", b.size, 150))
    shaded.putalpha(b.split()[3])
    im.alpha_composite(shaded, (x0, y0))


def struck(im, name, cx, cy, size, lit):
    """the glyph struck into the plate: a dark cut, a lit lip under it"""
    g = tex("strips/%s.tga" % name).resize(tuple(U(size, size)), Image.LANCZOS)
    a = g.split()[3]
    x, y = U(cx)[0] - g.width // 2, U(cy)[0] - g.height // 2

    def layer(rgb, alpha, dx, dy, blur=0):
        solid = Image.new("RGBA", g.size, rgb + (255,))
        solid.putalpha(a.point(lambda v: int(v * alpha)))
        if blur:
            solid = solid.filter(ImageFilter.GaussianBlur(blur))
        im.alpha_composite(solid, (x + dx, y + dy))
    layer((255, 240, 205), 0.22, 0, S)                 # the lit lower lip
    layer((0, 0, 0), 0.85, 0, -S // 2)                 # the cut
    layer((GOLD_L if lit else (120, 108, 84)), 0.9, 0, 0)   # its floor, worn


# ------------------------------------------------------------------ schematics
def screen(im, cx, cy, w=78, h=44):
    """a small sunk screen in the tile"""
    sunk(im, (cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), 175)
    return cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2


def L(d, pts, c, w=1.4):
    d.line([tuple(U(*p)) for p in pts], fill=c + (255,), width=max(1, int(w * S)))


def R(d, box, c=None, fill=None, w=1.2, r=0):
    if r:
        d.rounded_rectangle(U(*box), radius=int(r * S), outline=(c + (255,)) if c else None,
                            fill=fill, width=max(1, int(w * S)))
    else:
        d.rectangle(U(*box), outline=(c + (255,)) if c else None, fill=fill, width=max(1, int(w * S)))


def draw(im, name, cx, cy, lit):
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0, x1, y1 = screen(im, cx, cy)
    c = GOLD_L if lit else GOLD
    dim = GOLD_D
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    if name == "Action Bars":
        for row in range(2):
            for k in range(5):
                bx = x0 + 9 + k * 12.5
                by = y0 + 9 + row * 14
                R(d, (bx, by, bx + 10, by + 10), c if (row, k) != (0, 2) else GOLD_L, r=2,
                  fill=(GOLD_L + (120,)) if (row, k) == (0, 2) else None)
    elif name == "Party":
        for k in range(5):
            by = y0 + 6 + k * 7
            R(d, (x0 + 10, by, x1 - 10, by + 5), dim, w=1)
            fill = [0.9, 0.6, 1.0, 0.35, 0.8][k]
            R(d, (x0 + 10, by, x0 + 10 + (x1 - x0 - 20) * fill, by + 5), None, fill=c + (230,))
    elif name == "Raid":
        for r_ in range(4):
            for k in range(5):
                bx, by = x0 + 8 + k * 12.6, y0 + 6 + r_ * 8.4
                R(d, (bx, by, bx + 11, by + 6.5), dim, w=1, fill=(c + (150,)) if (r_ * 5 + k) % 7 else None)
    elif name == "Quests":
        for k in range(3):
            by = y0 + 9 + k * 11
            text(d, (x0 + 15, by - 3), "!", SERIF(10), c, "ma", engrave=False)
            L(d, [(x0 + 23, by + 3), (x1 - 12 - k * 8, by + 3)], dim)
            L(d, [(x0 + 23, by + 6.5), (x1 - 24 - k * 4, by + 6.5)], dim, 1)
    elif name == "Chat":
        R(d, (x0 + 10, y0 + 6, x1 - 10, y1 - 12), c, r=4)
        d.polygon([tuple(U(x0 + 18, y1 - 12)), tuple(U(x0 + 26, y1 - 12)), tuple(U(x0 + 16, y1 - 5))],
                  fill=c + (255,))
        for k, ln in enumerate([0.75, 0.55, 0.65]):
            L(d, [(x0 + 16, y0 + 12 + k * 6), (x0 + 16 + (x1 - x0 - 32) * ln, y0 + 12 + k * 6)], dim)
    elif name == "Unit-frame editor":
        bx0, by0, bx1, by1 = x0 + 14, y0 + 10, x1 - 14, y1 - 10
        for xx in range(int(bx0 * 2), int(bx1 * 2), 6):
            L(d, [(xx / 2, by0), (min(xx / 2 + 1.5, bx1), by0)], c, 1)
            L(d, [(xx / 2, by1), (min(xx / 2 + 1.5, bx1), by1)], c, 1)
        for yy in range(int(by0 * 2), int(by1 * 2), 6):
            L(d, [(bx0, yy / 2), (bx0, min(yy / 2 + 1.5, by1))], c, 1)
            L(d, [(bx1, yy / 2), (bx1, min(yy / 2 + 1.5, by1))], c, 1)
        for hx, hy in ((bx0, by0), (bx1, by0), (bx0, by1), (bx1, by1)):
            R(d, (hx - 2.5, hy - 2.5, hx + 2.5, hy + 2.5), None, fill=c + (255,))
        R(d, (bx0 + 6, my - 2, bx1 - 14, my + 3), None, fill=c + (200,))
    elif name == "Move the console":
        R(d, (mx - 14, my - 6, mx + 14, my + 6), c, r=2)
        for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            ex, ey = mx + dx * 30 if dx else mx, my + dy * 17 if dy else my
            sx, sy = mx + dx * 18 if dx else mx, my + dy * 9 if dy else my
            L(d, [(sx, sy), (ex, ey)], c)
            if dx:
                d.polygon([tuple(U(ex + dx * 3, ey)), tuple(U(ex, ey - 3)), tuple(U(ex, ey + 3))], fill=c + (255,))
            else:
                d.polygon([tuple(U(ex, ey + dy * 3)), tuple(U(ex - 3, ey)), tuple(U(ex + 3, ey))], fill=c + (255,))
    elif name == "Key bindings":
        for k, ch in enumerate("QWE"):
            bx = mx - 31 + k * 22
            R(d, (bx, my - 10, bx + 18, my + 9), c if k != 1 else GOLD_L, r=3,
              fill=(GOLD_L + (90,)) if k == 1 else None)
            text(d, (bx + 9, my - 6), ch, SERIF(10), c, "ma", engrave=False)
    elif name == "Cooldown Manager":
        for k in range(3):
            bx = mx - 32 + k * 22
            frac = [1.0, 0.62, 0.25][k]
            R(d, (bx, my - 9, bx + 18, my + 9), None, fill=c + (110,))
            if frac < 1:
                # the sweep, clipped to its icon
                bx0, by0 = U(bx, my - 9)
                bw = U(18)[0]
                pie = Image.new("RGBA", (bw, bw))
                ImageDraw.Draw(pie).pieslice([-bw // 2, -bw // 2, bw + bw // 2, bw + bw // 2], -90,
                                             -90 + 360 * (1 - frac), fill=(0, 0, 0, 170))
                im.alpha_composite(pie, (bx0, by0))
            R(d, (bx, my - 9, bx + 18, my + 9), c, w=1)
            text(d, (bx + 9, my - 5), ["", "6", "14"][k], PLAIN(9), GOLD_L, "ma", engrave=False)
    elif name == "Click Casting":
        R(d, (mx - 9, my - 15, mx + 9, my + 15), c, r=8)
        L(d, [(mx, my - 15), (mx, my - 3)], c)
        L(d, [(mx - 9, my - 3), (mx + 9, my - 3)], c)
        d.pieslice(U(mx - 9, my - 15, mx + 9, my + 3), 180, 270, fill=GOLD_L + (200,))
        text(d, (mx + 20, my - 12), "+", SERIF(12), c, "ma", engrave=False)
        R(d, (mx + 15, my + 2, mx + 31, my + 8), None, fill=c + (200,))


def tile(im, d, style, x, y, it, lit):
    name, crumb, now_g, own_g = it
    box = (x, y, x + TW, y + TH)
    nine(im, PLATE, box, 64, 10)
    if lit:
        lit_edge(im, box)
    cx = x + TW / 2
    if style == "now":
        ring(im, cx, y + 32, 40, now_g, lit)
    elif style == "a":
        ring(im, cx, y + 32, 46, own_g, lit, 24)
    elif style == "b":
        struck(im, own_g, cx, y + 32, 38, lit)
    elif style == "c":
        draw(im, name, cx, y + 32, lit)
    text(d, (cx, y + 62), name, PLAIN(12), TEXT, "ma")
    text(d, (cx, y + 78), crumb, PLAIN(10), DIM, "ma")


STYLES = [("now", "Now", "Each tile its category's glyph in a ring: Party and Raid alike, Quests and Chat alike."),
          ("a", "A  Its own glyph", "A glyph for each shortcut, larger in the ring. Limited by the glyphs there are."),
          ("b", "B  Struck", "No ring: its glyph large, struck into the plate, gold under the pointer."),
          ("c", "C  Schematic", "A small sunk screen, what it opens drawn in gold line: keys, bars, a grid, a list.")]

if __name__ == "__main__":
    PAD, TOP = 24, 46
    W = PAD * 2 + 5 * TW + 4 * G + 16
    SEC = TOP + 2 * TH + G + 24
    sheet = Image.new("RGBA", tuple(U(W, PAD + len(STYLES) * (SEC + 18))), (16, 15, 14, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    for si, (k, title, blurb) in enumerate(STYLES):
        y0 = PAD + si * (SEC + 18)
        text(d, (PAD, y0), title, SERIF(17), GOLD_L, engrave=False)
        text(d, (PAD, y0 + 22), blurb, PLAIN(12), DIM, engrave=False)
        panel = Image.new("RGBA", tuple(U(W - 2 * PAD, 2 * TH + G + 24)))
        tiled(panel, (0, 0, W - 2 * PAD, 2 * TH + G + 24), FACE)
        sunk(panel, (0, 0, W - 2 * PAD, 2 * TH + G + 24), 90)
        pd = ImageDraw.Draw(panel, "RGBA")
        for i, it in enumerate(ITEMS):
            col, row = i % 5, i // 5
            tile(panel, pd, k, 8 + col * (TW + G), 12 + row * (TH + G), it, i == HOVER)
        sheet.alpha_composite(panel, tuple(U(PAD, y0 + TOP)))
    out = "/workspace/shortcut-glyphs-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
