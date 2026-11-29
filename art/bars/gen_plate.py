#!/usr/bin/env python3
"""Unbound bar 1's plate (2026-11-29, the user's pick "A3 refined"): a dark
plate with a bevelled gold rim round the buttons and their two strips, its
top curving down at each end into a low ledge the gryphons stand on.

    python3 art/bars/gen_plate.py

Writes media/bar/plate.tga, 256x256: the LEFT end in four columns, each a
piece bars/free.lua lays out (the right end is the same art mirrored by
texture coordinates):

    x   0.. 64  the cap: the ledge's rounded end, under a gryphon's tail
    x  64.. 80  the ledge: one column, stretched to the gryphon's width
    x  80..240  the curve: the ledge rising to the plate's full height
    x 240..256  the body: one column, stretched across the buttons

The plate's shape fills rows TOP..BOT (224 rows: its height P in the game);
the 16 rows above and below hold its shadow. The ledge is LEDGE rows high.
Bars/free.lua reads these numbers (PLATE_*): change both together.

Also media/bar/plate-gem.tga, 32x32: the gold-set gem at the top's middle.
"""
import math
import os
import subprocess

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media", "bar")

S = 4                       # supersampling
W, H = 256, 256
TOP, BOT = 16, 240          # the plate's rows
LEDGE = 30                  # the ledge's height, from BOT up: its top level with the XP bar
CAP_L = 12                  # where the cap's rounded end starts
CURVE_A, CURVE_B = 96, 204  # the curve: from the ledge (A) to the full top (B)
R = 10                      # the cap's corner radius (at most LEDGE / 2)

GOLD = [(0.0, (255, 236, 170)), (0.35, (226, 186, 104)), (0.55, (164, 122, 52)),
        (0.8, (206, 164, 86)), (1.0, (110, 78, 30))]


def cubic(p0, p1, p2, p3, n=48):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append((u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
                    u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]))
    return out


def arc(cx, cy, r, a0, a1, n=16):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def shape():
    """the left end's outline; its right side runs off the image's edge"""
    nt = BOT - LEDGE
    d = CURVE_B - CURVE_A
    pts = arc(CAP_L + R, nt + R, R, 180, 270)
    pts += cubic((CURVE_A, nt), (CURVE_A + d * 0.55, nt), (CURVE_A + d * 0.45, TOP), (CURVE_B, TOP))
    pts += [(W + 40, TOP), (W + 40, BOT)]
    pts += arc(CAP_L + R, BOT - R, R, 90, 180)
    return pts


def mask(pts, w=W, h=H):
    m = Image.new("L", (w * S, h * S), 0)
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in pts], fill=255)
    return m.resize((w, h), Image.LANCZOS)


def grow(m, n):
    return m.filter(ImageFilter.MaxFilter(2 * n + 1)) if n > 0 else m.filter(ImageFilter.MinFilter(-2 * n + 1))


def vgrad(stops, w=W, h=H):
    col = np.zeros((h, 4), np.float32)
    ts = [s[0] for s in stops]
    for c in range(4):
        col[:, c] = np.interp(np.arange(h), ts, [s[1][c] for s in stops])
    return Image.fromarray(np.repeat(col[:, None, :], w, axis=1).astype(np.uint8), "RGBA")


def paint(img, m, layer):
    layer = layer.copy()
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), m))
    img.alpha_composite(layer)


def flat(rgba, w=W, h=H):
    return Image.new("RGBA", (w, h), rgba)


def inner(img, m, dy, blur, alpha, rgb):
    """a shadow (or glow) inside m, cast from its edge moved dy"""
    sh = Image.new("L", img.size, 0)
    sh.paste(ImageChops.invert(m), (0, dy))
    if dy > 0:
        sh.paste(255, (0, 0, img.width, dy))
    elif dy < 0:
        sh.paste(255, (0, img.height + dy, img.width, img.height))
    sh = ImageChops.multiply(sh.filter(ImageFilter.GaussianBlur(blur)), m).point(lambda v: int(v * alpha / 255))
    layer = flat(rgb + (0,), img.width, img.height)
    layer.putalpha(sh)
    img.alpha_composite(layer)


def rim(img, m, top, bot):
    """dark outside the edge, a gold bevel on it, a dark line inside it"""
    paint(img, ImageChops.subtract(grow(m, 2), m), flat((8, 6, 4, 235), img.width, img.height))
    band = ImageChops.subtract(grow(m, 1), grow(m, -4))
    stops = [(top + (bot - top) * t, c + (255,)) for t, c in GOLD]
    paint(img, band, vgrad([(0, stops[0][1])] + stops + [(img.height, stops[-1][1])], img.width, img.height))
    # the bevel's light on its upper half, its shade on the lower
    inner(img, band, 1, 0.6, 90, (255, 248, 220))
    paint(img, ImageChops.subtract(grow(m, -4), grow(m, -6)), flat((0, 0, 0, 170), img.width, img.height))


def plate():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m = mask(shape())
    # its shadow on what is under it, down and soft (the rows past BOT)
    sh = Image.new("L", (W, H), 0)
    sh.paste(m, (0, 6))
    sh = sh.filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * 0.8))
    layer = flat((0, 0, 0, 0))
    layer.putalpha(sh)
    img.alpha_composite(layer)
    # the face: warm dark at the top, near black at the foot
    paint(img, m, vgrad([(0, (44, 37, 28, 250)), (TOP, (44, 37, 28, 250)), ((TOP + BOT) / 2, (24, 20, 16, 252)),
                         (BOT, (11, 9, 7, 252)), (H, (11, 9, 7, 252))]))
    inner(img, m, -8, 7, 90, (255, 226, 160))       # a warm light up from the foot
    inner(img, m, 5, 5, 150, (0, 0, 0))              # the rim's shade on the face
    rim(img, m, TOP, BOT)
    # the columns that stretch must be the same down their width: copy
    # each one's middle across it
    a = np.array(img)
    for x0, x1 in ((64, 80), (240, 256)):
        a[:, x0:x1] = a[:, (x0 + x1) // 2][:, None]
    return Image.fromarray(a, "RGBA")


def gem():
    n = 32
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    c, s = n / 2, 9
    pts = [(c, c - s), (c + s * 1.45, c), (c, c + s), (c - s * 1.45, c)]
    m = mask(pts, n, n)
    sh = Image.new("L", (n, n), 0)
    sh.paste(m, (0, 2))
    layer = flat((0, 0, 0, 0), n, n)
    layer.putalpha(sh.filter(ImageFilter.GaussianBlur(1.5)).point(lambda v: int(v * 0.7)))
    img.alpha_composite(layer)
    stops = [(c - s + 2 * s * t, col + (255,)) for t, col in GOLD]
    paint(img, m, vgrad([(0, stops[0][1])] + stops + [(n, stops[-1][1])], n, n))
    stone = grow(m, -2)
    paint(img, stone, vgrad([(0, (150, 215, 255, 255)), (c - s, (150, 215, 255, 255)), (c, (60, 120, 205, 255)),
                             (c + s, (16, 44, 110, 255)), (n, (16, 44, 110, 255))], n, n))
    hl = mask([(c - s * 0.7, c - 0.5), (c - 0.5, c - s * 0.65), (c + s * 0.3, c - s * 0.4)], n, n)
    paint(img, hl, flat((255, 255, 255, 170), n, n))
    return img


def to_tga(img, path):
    tmp = path + ".png"
    img.save(tmp)
    subprocess.run(["magick", tmp, "-define", "tga:compression=none", "-depth", "8",
                    "-type", "TrueColorAlpha", path], check=True)
    os.remove(tmp)


if __name__ == "__main__":
    p = plate()
    p.save(os.path.join(HERE, "render", "plate.png"))
    to_tga(p, os.path.join(OUT, "plate.tga"))
    g = gem()
    g.save(os.path.join(HERE, "render", "plate-gem.png"))
    to_tga(g, os.path.join(OUT, "plate-gem.tga"))
    print("media/bar/plate.tga, media/bar/plate-gem.tga")
