r"""Mockups: the overhead's docked unit frames and the dividers between
(2026-12-12, the user's "improving the style of the docked unitframes
themselves, and the dividers between?", screenshot 2026-12-12_03-03-22).
The row's plate and the bar's tab as built (pick C); the palette kept: the
brown plate, the gold, class fills, the game's power colours.

    Today    a well per cell, gold foot; a black and gold double line between
    A  inlay      the bar set flush in the plate, a bevel round it; health
                  in the lacquer, a sheen on top; power a slim strip under an
                  ink hairline; the chip half sunk in the bar's left end;
                  between, a gold stud on a fading hairline
    B  capsule    each cell a raised capsule with a thin gold rim and
                  rounded ends, the chip its left end cap; power a lit line
                  along the capsule's foot; between, no line: two rivets in
                  the plate's gap
    C  engraved   the cells flat on the plate, the bar in a sunk channel;
                  the name on the plate above-left in small caps, the
                  percentage on the bar; power a 2px line; between, a V
                  groove cut in the plate (a dark and a lit line), a notch
                  at its top

Three states each: focus + target of target + pet; the pet alone; a hurt
row (focus 34%, pet dead-low) to see the fills empty.

    python3 art/console/gen_overhead_cell_mockups.py -> /workspace/overhead-cell-mockup.png
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MEDIA = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media")
FONTS = os.path.join(MEDIA, "fonts")
OUT = "/workspace/overhead-cell-mockup.png"
S = 4

GOLD, GOLD_D, GOLD_L = (196, 165, 87), (138, 112, 52), (240, 212, 136)
BROWN_T, BROWN_B = (47, 39, 19), (72, 60, 31)
TEXT, PCT = (242, 234, 210), (232, 201, 110)
DU, CELL_H, GAP, SIDE, MARGIN = 30, 22, 4, 6, 4

LACQUER = Image.open(os.path.join(MEDIA, "bar-lacquer.tga")).convert("RGBA")
BAR = Image.open(os.path.join(MEDIA, "bar.tga")).convert("RGBA")


def U(*v):
    return [int(round(x * S)) for x in v]


def font(name, n):
    return ImageFont.truetype(os.path.join(FONTS, name), int(n * S))


SERIF = lambda n: font("MarcellusSC-Regular.ttf", n)   # noqa: E731
PLAIN = lambda n: font("Forum-Regular.ttf", n)         # noqa: E731


def draw(im):
    return ImageDraw.Draw(im, "RGBA")


def text(im, xy, s, f, fill, anchor="la", halo=220):
    d = draw(im)
    x, y = U(*xy)
    for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2)):
        d.text((x + dx, y + dy), s, font=f, fill=(0, 0, 0, halo), anchor=anchor)
    d.text((x, y), s, font=f, fill=fill, anchor=anchor)


def gradient(im, box, top, foot, alpha=255):
    d = draw(im)
    a = U(*box)
    for i in range(a[1], a[3]):
        k = (i - a[1]) / max(1, a[3] - a[1])
        d.line([a[0], i, a[2] - 1, i], fill=tuple(int(top[j] + (foot[j] - top[j]) * k) for j in range(3)) + (alpha,))


def fill_tex(im, box, tex, colour, frac, rounded=0):
    """a status bar: the texture tinted, filled to frac"""
    a = U(*box)
    w = max(0, int((a[2] - a[0]) * frac))
    h = a[3] - a[1]
    if w <= 0 or h <= 0:
        return
    t = tex.resize((w, h), Image.BILINEAR)
    tint = Image.new("RGBA", (w, h), colour + (255,))
    lum = t.convert("L")
    out = Image.composite(tint, Image.new("RGBA", (w, h)), Image.new("L", (w, h), 255))
    px = out.load()
    lp = lum.load()
    for y in range(h):
        for x in range(0, w):
            k = 0.55 + 0.6 * lp[x, y] / 255
            r, g, b, _ = px[x, y]
            px[x, y] = (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)), 255)
    if rounded:
        m = Image.new("L", (w, h), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), radius=int(rounded * S), fill=255)
        out.putalpha(m)
    im.alpha_composite(out, (a[0], a[1]))


GLYPH = {"focus": "target", "tot": "friend", "pet": "paw"}


def glyph(im, x, y, size, who, colour=GOLD_L):
    g = Image.open(os.path.join(MEDIA, "overhead", "icon-%s.tga" % GLYPH[who])).convert("RGBA").crop((0, 0, 18, 18))
    gs = g.resize(tuple(U(size, size)), Image.LANCZOS)
    solid = Image.new("RGBA", gs.size, colour + (255,))
    solid.putalpha(gs.convert("L").point(lambda v: max(0, min(255, (v - 60) * 3))))
    im.alpha_composite(solid, tuple(U(x, y)))


def plate(im, x0, x1, base):
    top = base - DU
    gradient(im, (x0, top, x1, base), BROWN_T, BROWN_B)
    d = draw(im)
    d.line(U(x0, top, x1, top), fill=GOLD + (255,), width=int(1.6 * S))
    d.line(U(x0, top, x0, base), fill=GOLD + (255,), width=int(1.6 * S))
    d.line(U(x1, top, x1, base), fill=GOLD + (255,), width=int(1.6 * S))
    d.line(U(x0 + 1, top + 1, x1 - 1, top + 1), fill=GOLD_L + (90,), width=S // 2)
    return top


def cells_of(x0, x1, n):
    floor = (x1 - x0) - 2 * SIDE - 2 * MARGIN
    cw = (floor - (n - 1) * GAP) / n
    left = x0 + SIDE + MARGIN
    return [(left + i * (cw + GAP), left + i * (cw + GAP) + cw) for i in range(n)]


# ------------------------------------------------------------ today
def cell_today(im, a, b, y, c):
    who, name, hc, hv, pc, pv = c
    d = draw(im)
    d.rectangle(U(a, y, b, y + CELL_H), fill=(14, 11, 6, 235))
    d.line(U(a, y + CELL_H, b, y + CELL_H), fill=GOLD_D + (220,), width=S)
    h = CELL_H
    d.ellipse(U(a + 1, y + 2, a + h - 3, y + h - 2), fill=(12, 10, 7, 255), outline=GOLD + (255,), width=S)
    glyph(im, a + 3.4, y + 4.4, (h - 4) * 0.8, who)
    bx = a + h
    d.rectangle(U(bx, y + 2, b - 2, y + h - 2), fill=(6, 5, 4, 255))
    fill_tex(im, (bx, y + 2, bx + (b - 2 - bx), y + h - 7), BAR, hc, hv)
    d.rectangle(U(bx, y + h - 6, bx + (b - 2 - bx) * pv, y + h - 2), fill=pc + (255,))
    text(im, (bx + 3, y + 3), name, SERIF(10), TEXT)
    text(im, (b - 5, y + 2.5), "%d%%" % round(hv * 100), PLAIN(11), PCT, anchor="ra")


def div_today(im, x, top, base):
    d = draw(im)
    d.rectangle(U(x - 2, top + 1, x + 2, base), fill=(6, 5, 3, 255))
    d.line(U(x, top + 1, x, base), fill=GOLD + (255,), width=2 * S // 2)


# ------------------------------------------------------------ A inlay
def cell_a(im, a, b, y, c):
    who, name, hc, hv, pc, pv = c
    d = draw(im)
    h = CELL_H
    r = h / 2
    bx0, bx1, by0, by1 = a + r, b, y + 2, y + h - 2
    # the bevel: dark above-left, lit below-right, round the inlaid bar
    d.rectangle(U(bx0 - 1, by0 - 1, bx1 + 1, by1 + 1), fill=(0, 0, 0, 200))
    d.line(U(bx0 - 1, by1 + 1, bx1 + 1, by1 + 1), fill=GOLD_L + (110,), width=S // 2)
    d.rectangle(U(bx0, by0, bx1, by1), fill=(8, 7, 5, 255))
    ph = 3
    fill_tex(im, (bx0, by0, bx1, by1 - ph - 1), LACQUER, hc, hv)
    d.line(U(bx0, by1 - ph - 0.5, bx1, by1 - ph - 0.5), fill=(0, 0, 0, 255), width=S)
    pmuted = tuple(int(v * 0.85) for v in pc)
    fill_tex(im, (bx0, by1 - ph, bx1, by1), BAR, pmuted, pv)
    # a sheen along the health's top
    sh = Image.new("RGBA", im.size)
    gradient(sh, (bx0, by0, bx0 + (bx1 - bx0) * hv, by0 + 5), (255, 252, 235), (255, 252, 235))
    sh.putalpha(sh.split()[3].point(lambda v: int(v * 0.16)))
    im.alpha_composite(sh)
    # the chip half sunk in the bar's left end
    cx, cy = a + r, y + h / 2
    d.ellipse(U(cx - r + 0.5, cy - r + 0.5, cx + r - 0.5, cy + r - 0.5), fill=(0, 0, 0, 150))
    d.ellipse(U(cx - r + 1.5, cy - r + 1.5, cx + r - 1.5, cy + r - 1.5), fill=(16, 13, 8, 255),
              outline=GOLD + (255,), width=int(1.2 * S))
    d.arc(U(cx - r + 2.5, cy - r + 2.5, cx + r - 2.5, cy + r - 2.5), 200, 320, fill=GOLD_L + (180,), width=S // 2)
    glyph(im, cx - r * 0.62, cy - r * 0.62, r * 1.24, who)
    text(im, (bx0 + r + 3, by0 + 1), name, SERIF(10), TEXT)
    text(im, (bx1 - 4, by0 + 0.5), "%d%%" % round(hv * 100), PLAIN(11), PCT, anchor="ra")


def div_a(im, x, top, base):
    lay = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(lay)
    mid = (top + base) / 2
    a = U(x, top + 3, x, base - 1)
    for yy in range(a[1], a[3]):
        k = 1 - abs((yy / S) - mid) / ((base - top) / 2)
        d.point((a[0], yy), fill=GOLD + (int(220 * max(0, k) ** 1.2),))
        d.point((a[0] - 1, yy), fill=(0, 0, 0, int(140 * max(0, k))))
    im.alpha_composite(lay)
    d = draw(im)
    s = 2.4
    d.polygon([tuple(U(x, mid - s)), tuple(U(x + s, mid)), tuple(U(x, mid + s)), tuple(U(x - s, mid))],
              fill=GOLD + (255,), outline=(20, 14, 4, 255))
    d.polygon([tuple(U(x, mid - s)), tuple(U(x + s, mid)), tuple(U(x, mid))], fill=GOLD_L + (255,))


# ------------------------------------------------------------ B capsule
def cell_b(im, a, b, y, c):
    who, name, hc, hv, pc, pv = c
    h = CELL_H
    r = h / 2
    sh = Image.new("RGBA", im.size)
    ImageDraw.Draw(sh).rounded_rectangle(U(a, y + 1.5, b, y + h + 1.5), radius=int(r * S), fill=(0, 0, 0, 170))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(S * 1.2)))
    d = draw(im)
    d.rounded_rectangle(U(a, y, b, y + h), radius=int(r * S), fill=(10, 8, 5, 255), outline=GOLD + (255,), width=S)
    bx0, bx1 = a + h - 1, b - 2
    lay = Image.new("RGBA", im.size)
    fill_tex(lay, (bx0, y + 2, bx1, y + h - 2), LACQUER, hc, hv)
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle(U(a + 2, y + 2, b - 2, y + h - 2), radius=int((r - 2) * S), fill=255)
    lay.putalpha(Image.composite(lay.split()[3], Image.new("L", im.size, 0), m))
    im.alpha_composite(lay)
    # power: a lit line along the foot
    d = draw(im)
    d.line(U(bx0 + 2, y + h - 3.2, bx0 + 2 + (bx1 - bx0 - 10) * pv, y + h - 3.2), fill=tuple(min(255, int(v * 1.2)) for v in pc) + (255,), width=int(1.6 * S))
    d.rounded_rectangle(U(a, y, b, y + h), radius=int(r * S), outline=GOLD + (255,), width=S)
    # the chip: the capsule's left end cap
    d.ellipse(U(a, y, a + h, y + h), fill=(18, 14, 8, 255), outline=GOLD + (255,), width=int(1.4 * S))
    d.arc(U(a + 1.5, y + 1.5, a + h - 1.5, y + h - 1.5), 200, 330, fill=GOLD_L + (200,), width=S // 2)
    glyph(im, a + h * 0.2, y + h * 0.2, h * 0.6, who)
    text(im, (bx0 + 4, y + 3), name, SERIF(10), TEXT)
    text(im, (bx1 - 6, y + 2.5), "%d%%" % round(hv * 100), PLAIN(11), PCT, anchor="ra")


def div_b(im, x, top, base):
    d = draw(im)
    for yy in (top + 9, base - 7):
        d.ellipse(U(x - 1.3, yy - 1.3, x + 1.3, yy + 1.3), fill=GOLD_D + (255,), outline=(10, 8, 4, 255))
        d.ellipse(U(x - 0.9, yy - 1.0, x + 0.2, yy), fill=GOLD_L + (220,))


# ------------------------------------------------------------ C engraved
def cell_c(im, a, b, y, c):
    who, name, hc, hv, pc, pv = c
    d = draw(im)
    h = CELL_H
    # glyph on the plate, no ring; name above-left in small caps
    glyph(im, a + 0.5, y + 1, 9, who, GOLD)
    text(im, (a + 11, y + 0.2), name, SERIF(8.5), (226, 214, 180), halo=160)
    text(im, (b - 1, y - 0.3), "%d%%" % round(hv * 100), PLAIN(9.5), PCT, anchor="ra", halo=160)
    # the channel: sunk, a dark lip above, a lit lip below
    cy0, cy1 = y + 10, y + h
    d.rectangle(U(a, cy0, b, cy1), fill=(6, 5, 3, 255))
    d.line(U(a, cy0, b, cy0), fill=(0, 0, 0, 255), width=S)
    d.line(U(a, cy1 + 0.6, b, cy1 + 0.6), fill=GOLD_L + (120,), width=S // 2)
    fill_tex(im, (a + 1, cy0 + 1, b - 1, cy1 - 3), LACQUER, hc, hv)
    d.rectangle(U(a + 1, cy1 - 2, a + 1 + (b - a - 2) * pv, cy1 - 0.4), fill=pc + (255,))


def div_c(im, x, top, base):
    d = draw(im)
    d.line(U(x - 0.5, top + 4, x - 0.5, base), fill=(0, 0, 0, 230), width=S)
    d.line(U(x + 0.5, top + 4, x + 0.5, base), fill=GOLD_L + (120,), width=S // 2)
    d.polygon([tuple(U(x - 2.5, top + 0.8)), tuple(U(x + 2.5, top + 0.8)), tuple(U(x, top + 4))], fill=(0, 0, 0, 220))
    d.line(U(x, top + 4, x + 2.5, top + 0.8), fill=GOLD_L + (140,), width=S // 2)


LOOKS = [
    ("Today", cell_today, div_today, 4),
    ("A  Inlay: the bar flush in a bevel, a sheen; slim power under a hairline; the chip half sunk in the bar's end; a gold stud between", cell_a, div_a, 4),
    ("B  Capsule: each cell a raised capsule, gold-rimmed, the chip its end cap; power a lit line on its foot; two rivets between", cell_b, div_b, 4),
    ("C  Engraved: name and percentage on the plate, the bar in a sunk channel; a V groove between, notched at the top", cell_c, div_c, 4),
]

FOCUS = ("focus", "Lady Sacrolash", (64, 140, 200), 0.60, (0, 80, 230), 0.8)
TANK = ("tot", "Aen", (171, 212, 115), 1.0, (0, 80, 230), 0.9)
BIRD = ("pet", "Bird of Prey", (60, 160, 60), 1.0, (220, 120, 50), 1.0)
HURT_F = ("focus", "Grand Warlock", (148, 130, 201), 0.34, (0, 80, 230), 0.25)
HURT_P = ("pet", "Bird of Prey", (60, 160, 60), 0.12, (220, 120, 50), 0.4)

STATES = [("focus, target of target, pet", [FOCUS, TANK, BIRD], 640),
          ("the pet alone", [BIRD], 240),
          ("hurt", [HURT_F, TANK, HURT_P], 640)]


def scene(cell_fn, div_fn, cells, w, W=660, H=40):
    im = Image.new("RGBA", tuple(U(W, H)))
    d = draw(im)
    for i in range(im.height):
        k = i / im.height
        d.line([0, i, im.width, i], fill=(int(20 + 10 * k), int(44 - 8 * k), int(50 - 10 * k), 255))
    base = H
    x0, x1 = (W - w) / 2, (W + w) / 2
    top = plate(im, x0, x1, base)
    spans = cells_of(x0, x1, len(cells))
    cy = top + 4
    for i, ((a, b), c) in enumerate(zip(spans, cells)):
        if i:
            div_fn(im, a - GAP / 2, top, base)
        cell_fn(im, a, b, cy, c)
    return im


def main():
    W, H, pad, lab = 660, 40, 8, 16
    tw, th = U(W)[0], U(H)[0]
    rows = len(LOOKS) * len(STATES)
    sheet = Image.new("RGB", (pad * 2 + tw, pad + len(LOOKS) * (U(lab)[0] + len(STATES) * (th + pad))), (11, 12, 16))
    d = ImageDraw.Draw(sheet)
    y = pad
    for label, cf, df, _ in LOOKS:
        d.text((pad, y + 6), label, fill=TEXT, font=SERIF(8))
        y += U(lab)[0]
        for sname, cells, w in STATES:
            sheet.paste(scene(cf, df, cells, w, W, H).convert("RGB"), (pad, y))
            d.text((pad + 8, y + 6), sname, fill=(150, 146, 132), font=SERIF(6))
            y += th + pad
    sheet.save(OUT)
    print(OUT, sheet.size, rows)


if __name__ == "__main__":
    main()
