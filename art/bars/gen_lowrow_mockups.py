#!/usr/bin/env python3
"""Mockups of the Reticule's lower row (2026-12-11, the user's: "size is
good. Now create mockups of an improved style").

The row is the 452 x 14 window under Bar 1 (light_profile.lua's barLow),
cut into the plate with 70-degree ends. It shows three things in turn: the
spare row (a weapon enchant's time, here), the class resource as segments,
and the cast bar. Each look draws all three, at 3x.

    python3 art/bars/gen_lowrow_mockups.py   -> /workspace/lowrow-mockup.png
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONT = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "fonts", "MarcellusSC-Regular.ttf")
OUT = "/workspace/lowrow-mockup.png"

S = 3                                   # the mockup's scale
ROW_W, ROW_H = 452, 14                  # the row's window, art pixels
PLATE_PAD = 6                           # plate drawn round it
DX = ROW_H / math.tan(math.radians(70))  # the ends' slope
INK = (18, 17, 16)
PLATE = (26, 24, 20)
GOLD = (196, 165, 87)
GOLD_D = (138, 112, 52)
GOLD_HI = (255, 240, 176)
TEXT = (242, 234, 210)
DIM = (190, 178, 150)
BG = (52, 40, 30)

PURPLE = (0.58, 0.36, 0.86)             # a weapon enchant (the spare row)
WATER = (0.25, 0.55, 0.95)              # Water Shield
CAST = (1.0, 0.72, 0.10)                # the cast bar
MUTE = 0.8


def font(px):
    return ImageFont.truetype(FONT, int(px * S))


def c255(c, k=1.0, a=255):
    return (int(min(255, c[0] * 255 * k)), int(min(255, c[1] * 255 * k)), int(min(255, c[2] * 255 * k)), a)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


# ------------------------------------------------------------------ helpers
class Blend:
    """ImageDraw that blends: each shape drawn on a clear layer, then laid
    over the image (Pillow's RGBA drawing on an RGBA image replaces pixels)."""
    def __init__(self, im):
        self.im = im

    def __getattr__(self, name):
        def call(*a, **k):
            if name == "textlength":
                return getattr(ImageDraw.Draw(self.im), name)(*a, **k)
            layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
            out = getattr(ImageDraw.Draw(layer), name)(*a, **k)
            self.im.alpha_composite(layer)
            return out
        return call


def window_poly(x, y):
    """The row's window: its top as wide as the row, its foot DX wider each side."""
    return [(x * S, y * S), ((x + ROW_W) * S, y * S),
            ((x + ROW_W + DX) * S, (y + ROW_H) * S), ((x - DX) * S, (y + ROW_H) * S)]


def plate(img, x, y):
    """The plate's slice round the window, and the window's ink and edges."""
    d = Blend(img)
    d.rectangle([(x - DX - PLATE_PAD - 10) * S, (y - PLATE_PAD) * S,
                 (x + ROW_W + DX + PLATE_PAD + 10) * S, (y + ROW_H + 2) * S], fill=PLATE)
    d.line([((x - DX - PLATE_PAD - 10) * S, (y - PLATE_PAD) * S),
            ((x + ROW_W + DX + PLATE_PAD + 10) * S, (y - PLATE_PAD) * S)], fill=GOLD_D, width=S)
    d.polygon(window_poly(x, y), fill=INK)


def window_mask(img, x, y, inset=0):
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).polygon(window_poly(x, y), fill=255)
    if inset:
        m = m.filter(ImageFilter.MinFilter(inset * 2 + 1))
    return m


def window_edge(img, x, y, colour=GOLD_D, width=1.2):
    d = Blend(img)
    p = window_poly(x, y)
    d.line(p + [p[0]], fill=colour, width=max(1, int(width * S)))


def gradient(w, h, stops):
    """A vertical gradient, stops [(t, rgba)]."""
    g = Image.new("RGBA", (w, h))
    px = g.load()
    for j in range(h):
        t = j / max(1, h - 1)
        for k in range(len(stops) - 1):
            if stops[k][0] <= t <= stops[k + 1][0]:
                u = (t - stops[k][0]) / max(1e-6, stops[k + 1][0] - stops[k][0])
                c = mix(stops[k][1], stops[k + 1][1], u)
                break
        for i in range(w):
            px[i, j] = c
    return g


def paste_clipped(img, layer, mask, at=(0, 0)):
    full = Image.new("RGBA", img.size, (0, 0, 0, 0))
    full.paste(layer, (int(at[0]), int(at[1])))
    a = full.split()[3]
    a = Image.composite(a, Image.new("L", img.size, 0), mask)
    full.putalpha(a)
    img.alpha_composite(full)


def text(img, xy, s, size, fill=TEXT, anchor="lm", outline=False, shadow=True):
    d = Blend(img)
    f = font(size)
    if shadow:
        d.text((xy[0] + S, xy[1] + S), s, font=f, fill=(0, 0, 0, 255), anchor=anchor)
    if outline:
        d.text(xy, s, font=f, fill=fill, anchor=anchor, stroke_width=S, stroke_fill=(0, 0, 0, 230))
    else:
        d.text(xy, s, font=f, fill=fill, anchor=anchor)
    return d.textlength(s, font=f)


def label(img, x, y, fill_to, name, sub, clock, look):
    """The words: the name, a dimmer second part, the time at the right."""
    cy = (y + ROW_H / 2) * S
    size = 12
    lx = (x + 8) * S
    if look.get("icon"):
        lx = (x + ROW_H + 6) * S
    outline = look.get("outline", False)
    w = text(img, (lx, cy), name, size, TEXT, outline=outline)
    if sub:
        text(img, (lx + w + 4 * S, cy), "· " + sub, size - 1, DIM, outline=outline)
    if clock:
        if look.get("capsule"):
            f = font(11)
            tw = Blend(img).textlength(clock, font=f)
            r = (x + ROW_W - 4) * S
            l = r - tw - 10 * S
            d = Blend(img)
            d.rounded_rectangle([l, (y + 2) * S, r, (y + ROW_H - 2) * S], radius=5 * S, fill=(10, 9, 8, 220),
                                outline=GOLD_D, width=S)
            text(img, ((l + r) / 2, cy), clock, 11, GOLD_HI, anchor="mm", shadow=False)
        else:
            text(img, ((x + ROW_W - 8) * S, cy), clock, size, TEXT, anchor="rm", outline=outline)


# --------------------------------------------------------------------- fills
def fill_now(img, x, y, frac, col):
    """Today's: bar.tga (white over 218 grey) tinted, at 0.8."""
    w = int(ROW_W * frac * S)
    h = ROW_H * S
    g = Image.new("RGBA", (w, h))
    d = Blend(g)
    d.rectangle([0, 0, w, h // 2], fill=c255(col, MUTE))
    d.rectangle([0, h // 2, w, h], fill=c255(col, MUTE * 0.855))
    paste_clipped(img, g, window_mask(img, x, y), (x * S, y * S))


def fill_lacquer(img, x, y, frac, col, ghost=True):
    """A: lacquered: a lit top, a deep foot, a bright spark at the edge; the
    spent part a faint ghost of the colour."""
    h = ROW_H * S
    m = window_mask(img, x, y, inset=S)
    if ghost:
        g = gradient(int(ROW_W * S), h, [(0, c255(col, 0.22, 255)), (1, c255(col, 0.10, 255))])
        paste_clipped(img, g, m, (x * S, y * S))
    w = max(1, int(ROW_W * frac * S))
    f = gradient(w, h, [(0, c255(col, 1.15)), (0.12, c255(col, 1.0)), (0.55, c255(col, 0.78)),
                        (1, c255(col, 0.42))])
    d = Blend(f)
    d.line([(0, S), (w, S)], fill=(255, 255, 255, 110), width=S)          # the lit top
    paste_clipped(img, f, m, (x * S, y * S))
    # the spark
    sx = (x + ROW_W * frac) * S
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([sx - 6 * S, (y - 1) * S, sx + 6 * S, (y + ROW_H + 1) * S], fill=c255(col, 1.4, 140))
    glow = glow.filter(ImageFilter.GaussianBlur(3 * S))
    gd = ImageDraw.Draw(glow)
    gd.line([(sx, (y + 1) * S), (sx, (y + ROW_H - 1) * S)], fill=(255, 255, 240, 230), width=S)
    a = Image.composite(glow.split()[3], Image.new("L", img.size, 0), m)
    glow.putalpha(a)
    img.alpha_composite(glow)


def fill_inlay(img, x, y, frac, col):
    """B: inlaid: a dark bevel inside the window, the fill brushed with fine
    diagonal lines, an icon well at the left."""
    h = ROW_H * S
    m = window_mask(img, x, y, inset=2 * S)
    w = max(1, int(ROW_W * frac * S))
    f = gradient(w, h, [(0, c255(col, 0.95)), (1, c255(col, 0.62))])
    d = Blend(f)
    for i in range(-h, w, 7 * S):
        d.line([(i, h), (i + h, 0)], fill=(255, 255, 255, 26), width=S)
    paste_clipped(img, f, m, (x * S, y * S))
    # the inner bevel: dark top, faint lit foot
    d = Blend(img)
    d.line([(x * S, (y + 1) * S), ((x + ROW_W) * S, (y + 1) * S)], fill=(0, 0, 0, 200), width=S)
    d.line([((x - DX + 1) * S, (y + ROW_H - 1) * S), ((x + ROW_W + DX - 1) * S, (y + ROW_H - 1) * S)],
           fill=(255, 230, 170, 40), width=S)


def icon_well(img, x, y, col):
    """B and C: a square well at the row's left, the aura's icon in it."""
    d = Blend(img)
    l, t = (x + 1) * S, (y + 1) * S
    r, b = (x + ROW_H + 1) * S, (y + ROW_H - 1) * S
    d.rectangle([l - S, t - S, r + S, b + S], fill=(8, 8, 8))
    g = gradient(int(r - l), int(b - t), [(0, c255(col, 1.3)), (1, c255(col, 0.5))])
    gd = Blend(g)
    gw, gh = g.size
    gd.polygon([(gw * 0.5, gh * 0.15), (gw * 0.8, gh * 0.85), (gw * 0.2, gh * 0.85)], fill=(255, 255, 255, 120))
    img.alpha_composite(g, (int(l), int(t)))
    d.rectangle([l - S, t - S, r + S, b + S], outline=GOLD_D, width=S)


def fill_ribbon(img, x, y, frac, col):
    """C: ribbon: the fill's leading end cut at the plate's 70 degrees, a gold
    hairline along its top, the colour deep at the left and lit at the tip."""
    h = ROW_H * S
    m = window_mask(img, x, y, inset=S)
    w = max(1, int(ROW_W * frac * S))
    f = Image.new("RGBA", (w + int(DX * S) + S, h), (0, 0, 0, 0))
    # horizontal ramp: deep to lit
    px = f.load()
    for i in range(f.size[0]):
        t = i / max(1, w)
        c = mix(c255(col, 0.55), c255(col, 1.05), min(1, t))
        for j in range(h):
            v = 1 - 0.35 * (j / h)
            px[i, j] = (int(c[0] * v), int(c[1] * v), int(c[2] * v), 255)
    cut = Image.new("L", f.size, 0)
    ImageDraw.Draw(cut).polygon([(0, 0), (w, 0), (w + DX * S, h), (0, h)], fill=255)
    f.putalpha(cut)
    d = Blend(f)
    d.line([(0, S // 2), (w, S // 2)], fill=GOLD_HI + (200,), width=S)
    d.line([(w, 0), (w + DX * S, h)], fill=(255, 245, 210, 200), width=S)
    paste_clipped(img, f, m, (x * S, y * S))


# ------------------------------------------------------------------ segments
def segments(img, x, y, n, lit, col, look):
    gap = 3
    m = window_mask(img, x, y, inset=S if look != "now" else 0)
    seg_w = (ROW_W - gap * (n - 1)) / n
    for i in range(n):
        l = x + i * (seg_w + gap)
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = Blend(layer)
        on = i < lit
        if look == "now":
            fill = c255(col, MUTE) if on else c255(col, 0.18)
            d.rectangle([l * S, y * S, (l + seg_w) * S, (y + ROW_H) * S], fill=fill)
        elif look == "lacquer":
            if on:
                g = gradient(int(seg_w * S), ROW_H * S, [(0, c255(col, 1.15)), (0.15, c255(col, 1.0)),
                                                        (0.6, c255(col, 0.78)), (1, c255(col, 0.42))])
                gd = Blend(g)
                gd.line([(0, S), (seg_w * S, S)], fill=(255, 255, 255, 110), width=S)
                layer.alpha_composite(g, (int(l * S), int(y * S)))
            else:
                d.rectangle([l * S, y * S, (l + seg_w) * S, (y + ROW_H) * S], fill=c255(col, 0.14))
                d.line([(l * S, (y + ROW_H - 1) * S), ((l + seg_w) * S, (y + ROW_H - 1) * S)],
                       fill=c255(col, 0.35), width=S)
        elif look == "inlay":
            fill = c255(col, 0.9) if on else (12, 12, 14, 255)
            d.rectangle([l * S, (y + 1) * S, (l + seg_w) * S, (y + ROW_H - 1) * S], fill=fill)
            if on:
                for k in range(int(l * S) - ROW_H * S, int((l + seg_w) * S), 7 * S):
                    d.line([(k, (y + ROW_H) * S), (k + ROW_H * S, y * S)], fill=(255, 255, 255, 26), width=S)
            d.rectangle([l * S, (y + 1) * S, (l + seg_w) * S, (y + ROW_H - 1) * S],
                        outline=(0, 0, 0, 220) if on else GOLD_D + (120,), width=S)
        elif look == "ribbon":
            poly = [(l * S, y * S), ((l + seg_w) * S, y * S),
                    ((l + seg_w - DX) * S, (y + ROW_H) * S), ((l - DX) * S, (y + ROW_H) * S)]
            if on:
                d.polygon(poly, fill=c255(col, 0.85))
                d.line([poly[0], poly[1]], fill=GOLD_HI + (200,), width=S)
            else:
                d.polygon(poly, fill=c255(col, 0.12), outline=c255(col, 0.4))
        a = Image.composite(layer.split()[3], Image.new("L", img.size, 0), m)
        layer.putalpha(a)
        img.alpha_composite(layer)
    cx = (x + ROW_W - 8) * S
    text(img, (cx, (y + ROW_H / 2) * S), f"{lit}", 12, TEXT, anchor="rm", outline=look != "now")


# --------------------------------------------------------------------- looks
LOOKS = [
    ("Now", "flat fill, bar.tga's two tones", dict(key="now")),
    ("A  Lacquer", "lit top, deep foot, a spark at the edge; the spent part a faint ghost of the colour",
     dict(key="lacquer", outline=True)),
    ("B  Inlay", "an inner bevel, the fill brushed; the aura's icon in a well; the time in a capsule",
     dict(key="inlay", outline=True, icon=True, capsule=True)),
    ("C  Ribbon", "the fill's tip and the segments cut at the plate's 70 degrees; a gold hairline on top",
     dict(key="ribbon", outline=True)),
]

ROWS = [
    ("spare", PURPLE, 0.72, "Frostbrand 5", "Main hand", "33:31"),
    ("resource", WATER, 3, None, None, None),
    ("cast", CAST, 0.55, "Lightning Bolt", None, "1.2"),
]


def draw_row(img, x, y, kind, col, v, name, sub, clock, look):
    plate(img, x, y)
    key = look["key"]
    if kind == "resource":
        segments(img, x, y, 4, v, col, key)
    else:
        if key == "now":
            fill_now(img, x, y, v, col)
        elif key == "lacquer":
            fill_lacquer(img, x, y, v, col)
        elif key == "inlay":
            fill_inlay(img, x, y, v, col)
            if look.get("icon"):
                icon_well(img, x, y, col)
        elif key == "ribbon":
            fill_ribbon(img, x, y, v, col)
        label(img, x, y, v, name, sub, clock, look)
    window_edge(img, x, y, GOLD if key != "now" else GOLD_D)


def main():
    col_w = ROW_W + 2 * DX + 2 * PLATE_PAD + 30
    row_h = ROW_H + PLATE_PAD + 14
    head = 34
    W = int((40 + col_w) * S)
    H = int((20 + len(LOOKS) * (head + len(ROWS) * row_h + 14)) * S)
    img = Image.new("RGBA", (W, H), BG + (255,))
    d = Blend(img)
    y = 16
    for title, desc, look in LOOKS:
        d.text((24 * S, y * S), title, font=font(14), fill=GOLD_HI)
        d.text((24 * S, (y + 17) * S), desc, font=font(9), fill=DIM)
        y += head
        for kind, col, v, name, sub, clock in ROWS:
            draw_row(img, 24 + DX + PLATE_PAD + 10, y + PLATE_PAD, kind, col, v, name, sub, clock, look)
            y += row_h
        y += 14
    img.convert("RGB").save(OUT)
    print(OUT, img.size)


if __name__ == "__main__":
    main()
