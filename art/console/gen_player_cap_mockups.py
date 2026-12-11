#!/usr/bin/env python3
"""Mockups of the player frame's threat cap (2026-12-11, the user's: "Improve
the player unitframe threat cap", with 2026-12-11_16-16-57.png).

Today: the border glow round the frame (console/auras.lua's ThreatGlow, from
tanking), a flat red cap over the health's top (console/frame.lua) and the
name in red on it. Each look draws the player's window at 95% health,
lacquered as the game draws it, at 4x.

    python3 art/console/gen_player_cap_mockups.py   -> /workspace/player-cap-mockup.png
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONT = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "fonts", "MarcellusSC-Regular.ttf")
OUT = "/workspace/player-cap-mockup.png"

S = 4
W, HP = 260, 30
BG = (30, 24, 18, 255)
PLATE = (40, 32, 20, 255)
GOLD = (196, 165, 87, 255)
GOLD_HI = (255, 240, 176, 255)
DIM = (190, 178, 150, 255)
TEXT = (242, 234, 210, 255)
HEALTH = (18, 92, 178)
RED = (230, 60, 40)


def font(px):
    return ImageFont.truetype(FONT, int(px * S))


def layer(im):
    return Image.new("RGBA", im.size, (0, 0, 0, 0))


def health(im, x, y, frac=0.95):
    d = ImageDraw.Draw(im)
    d.rectangle([x * S, y * S, (x + W) * S, (y + HP) * S], fill=(14, 13, 12, 255))
    hw = W * frac
    for j in range(HP * S):
        k = 1.05 - 0.45 * j / (HP * S)
        c = tuple(min(255, int(v * k)) for v in HEALTH)
        d.line([(x * S, y * S + j), ((x + hw) * S, y * S + j)], fill=c + (255,))
    d.line([(x * S, y * S + S // 2), ((x + hw) * S, y * S + S // 2)], fill=(255, 255, 255, 70), width=S)


def plate(im, x, y):
    d = ImageDraw.Draw(im)
    d.rectangle([(x - 8) * S, (y - 6) * S, (x + W + 8) * S, (y + HP + 6) * S], fill=PLATE, outline=(120, 96, 48, 255),
                width=S)


def words(im, x, y, name_fill=TEXT, name_box=False):
    d = ImageDraw.Draw(im)
    d.text(((x + 10) * S, (y + HP / 2) * S), "Ahry", font=font(15), fill=name_fill, anchor="lm",
           stroke_width=S, stroke_fill=(0, 0, 0, 255))
    d.text(((x + W - 70) * S, (y + HP / 2) * S), "95%", font=font(14), fill=TEXT, anchor="lm",
           stroke_width=S, stroke_fill=(0, 0, 0, 255))


def now(im, x, y, t):
    # the border glow round the frame, a flat cap, the name red
    g = layer(im)
    ImageDraw.Draw(g).rectangle([(x - 3) * S, (y - 3) * S, (x + W + 3) * S, (y + HP + 3) * S],
                                outline=RED + (230,), width=3 * S)
    g = g.filter(ImageFilter.GaussianBlur(2 * S))
    im.alpha_composite(g)
    plate(im, x, y)
    health(im, x, y)
    a = int(255 * (0.6 + 0.4 * t))
    g = layer(im)
    ImageDraw.Draw(g).rectangle([x * S, y * S, (x + W) * S, (y + HP / 3) * S], fill=RED + (a,))
    im.alpha_composite(g)
    words(im, x, y, name_fill=(255, 92, 72, 255))


def crest(im, x, y, t):
    # A: no border; the cap a light falling from a bright top hairline to
    # nothing by the health's middle, breathing; the name white
    plate(im, x, y)
    health(im, x, y)
    g = layer(im)
    gd = ImageDraw.Draw(g)
    depth = HP * 0.55
    peak = 0.75 + 0.25 * t
    for j in range(int(depth * S)):
        f = 1 - j / (depth * S)
        gd.line([(x * S, y * S + j), ((x + W) * S, y * S + j)], fill=RED + (int(255 * peak * f ** 1.6),))
    gd.line([(x * S, y * S), ((x + W) * S, y * S)], fill=(255, 150, 120, int(255 * peak)), width=2 * S)
    im.alpha_composite(g)
    words(im, x, y)


def bracket(im, x, y, t):
    # B: no border; a red rim along the health's top and down its outer
    # end, glowing inward, breathing; the name white
    plate(im, x, y)
    health(im, x, y)
    g = layer(im)
    gd = ImageDraw.Draw(g)
    a = int(255 * (0.7 + 0.3 * t))
    gd.rectangle([x * S, y * S, (x + W) * S, (y + 3) * S], fill=RED + (a,))
    gd.rectangle([x * S, y * S, (x + 3) * S, (y + HP) * S], fill=RED + (a,))
    soft = g.filter(ImageFilter.GaussianBlur(4 * S))
    im.alpha_composite(soft)
    im.alpha_composite(g)
    words(im, x, y)


def banner(im, x, y, t):
    # C: no border; a red banner under the name at the outer end, cut at the
    # plate's 70 degrees, a gold hairline on its top; the rest of the health
    # untouched; breathing
    plate(im, x, y)
    health(im, x, y)
    g = layer(im)
    gd = ImageDraw.Draw(g)
    a = int(255 * (0.75 + 0.25 * t))
    bw = 92
    slant = HP / math.tan(math.radians(70))
    poly = [(x, y), (x + bw + slant, y), (x + bw, y + HP), (x, y + HP)]
    for j in range(HP * S):
        k = 1.1 - 0.5 * j / (HP * S)
        c = tuple(min(255, int(v * k)) for v in (150, 22, 14))
        xr = x + bw + slant * (1 - j / (HP * S))
        gd.line([(x * S, y * S + j), (xr * S, y * S + j)], fill=c + (a,))
    gd.line([(x * S, y * S), ((x + bw + slant) * S, y * S)], fill=GOLD_HI[:3] + (a,), width=S)
    gd.line([((x + bw + slant) * S, y * S), ((x + bw) * S, (y + HP) * S)], fill=GOLD[:3] + (a,), width=S)
    im.alpha_composite(g)
    words(im, x, y)


LOOKS = [
    ("Now", "the border glow round the frame, a flat red cap, the name red on it", now),
    ("A  Crest", "no border; a light falling from a bright top hairline to nothing by the middle; the name white",
     crest),
    ("B  Bracket", "no border; a red rim along the top and down the outer end, glowing inward; the name white",
     bracket),
    ("C  Banner", "no border; a red banner under the name, cut at the plate's angle, gold-edged; the name white",
     banner),
]


def main():
    col = W + 60
    rowh = HP + 70
    img = Image.new("RGBA", ((40 + 2 * col) * S, (20 + len(LOOKS) * rowh) * S), BG)
    d = ImageDraw.Draw(img)
    y = 16
    for title, desc, fn in LOOKS:
        d.text((20 * S, y * S), title, font=font(13), fill=GOLD_HI)
        d.text((20 * S, (y + 16) * S), desc, font=font(7.5), fill=DIM)
        for i, (t, tag) in enumerate(((1.0, "breath at its height"), (0.0, "at its lowest"))):
            x = 40 + i * col
            d.text((x * S, (y + 30) * S), tag, font=font(7), fill=DIM)
            fn(img, x, y + 44, t)
        y += rowh
    img.convert("RGB").save(OUT)
    print(OUT, img.size)


if __name__ == "__main__":
    main()
