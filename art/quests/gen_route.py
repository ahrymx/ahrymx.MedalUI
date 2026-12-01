#!/usr/bin/env python3
"""The route's glyphs (strips/zoneroute.lua, 2026-12-01; the user chose
lozenges for the map, the keel's heavy marks for the Zone tab's list):
white, for code to tint.

    python3 art/quests/gen_route.py   -> media/quests/route-*.tga (32x32)

  route-lozenge       a diamond, corner to corner: a stop's fill (and its shadow)
  route-lozenge-edge  its rim alone
  route-point         a diamond drawn out to a point at the top: a stop off the
  route-point-edge    map (code turns it toward the edge), and its rim
  route-bang          the quest mark: a wedge and a dot
  route-bang-edge     the same, grown: its dark edge
  route-ask           the hand-in mark: a hook, a stem and a dot
  route-ask-edge      the same, grown

The marks are 13 units tall of the texture's 16 (2 pixels a unit). Drawn at
8x and scaled down, so their edges are smooth.
"""
import math
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

SIZE, UP = 32, 8
WHITE = (255, 255, 255, 255)


def canvas():
    big = SIZE * UP
    return Image.new("RGBA", (big, big), (255, 255, 255, 0)), big


def done(img):
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def diamond(r, point=None):
    mid = SIZE * UP / 2
    P = [(mid, mid - r), (mid + r, mid), (mid, mid + r), (mid - r, mid)]
    if point is not None:
        P[0] = (mid, mid - point)
    return P


def lozenge(edge=False, pointed=False):
    img, big = canvas()
    d = ImageDraw.Draw(img)
    # the diamond's half-diagonal: 15 of 16 (a pixel clear for the edge's
    # smoothing); pointed, 10 with its top drawn out to 15.5
    r = (10 if pointed else 15) * UP
    P = diamond(r, 15.5 * UP if pointed else None)
    if edge:
        # the rim: 2 of the 32 wide, inside the outline
        d.polygon(P, fill=WHITE)
        w = 2.0 * UP
        inner = diamond(r - w * math.sqrt(2), (15.5 * UP - w * math.sqrt(2) * 1.3) if pointed else None)
        d.polygon(inner, fill=(255, 255, 255, 0))
    else:
        d.polygon(P, fill=WHITE)
    return done(img)


def mark(label, grow=0.0):
    """grow: units the shapes swell by (the dark edge's width)"""
    img, big = canvas()
    d = ImageDraw.Draw(img)
    u = 2 * UP                          # a unit, in drawing pixels
    x, y = big / 2, big / 2 - 0.0 * u   # the mark's middle
    g = grow
    if label == "!":
        top, bot = y - 6.5 * u, y + 2.2 * u
        w1, w2 = (2.1 + g) * u, (1.25 + g) * u
        d.polygon([(x - w1, top - g * u), (x + w1, top - g * u), (x + w2, bot + g * u), (x - w2, bot + g * u)],
                  fill=WHITE)
        rr = (1.55 + g) * u
        d.ellipse([x - rr, y + 4.9 * u - rr, x + rr, y + 4.9 * u + rr], fill=WHITE)
    else:
        cx, cy, rad, wd = x, y - 3.1 * u, 3.2 * u, (2.3 + 2 * g) * u
        d.arc([cx - rad, cy - rad, cx + rad, cy + rad], 170, 415, fill=WHITE, width=int(wd))
        ex, ey = cx + rad * math.cos(math.radians(415)), cy + rad * math.sin(math.radians(415))
        sw = (1.15 + g) * u
        d.polygon([(ex - sw - 0.4 * u, ey - 0.6 * u), (ex + sw - 0.6 * u, ey - 0.9 * u),
                   (x + sw, y + 2.2 * u + g * u), (x - sw, y + 2.2 * u + g * u)], fill=WHITE)
        rr = (1.55 + g) * u
        d.ellipse([x - rr, y + 4.9 * u - rr, x + rr, y + 4.9 * u + rr], fill=WHITE)
    return done(img)


def main():
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "quests")
    os.makedirs(out, exist_ok=True)
    pieces = {
        "route-lozenge": lozenge(),
        "route-lozenge-edge": lozenge(edge=True),
        "route-point": lozenge(pointed=True),
        "route-point-edge": lozenge(edge=True, pointed=True),
        "route-bang": mark("!"),
        "route-bang-edge": mark("!", 1.0),
        "route-ask": mark("?"),
        "route-ask-edge": mark("?", 1.0),
    }
    for name, img in pieces.items():
        path = os.path.join(out, name + ".tga")
        export.to_tga(img, path)
        print(path)


if __name__ == "__main__":
    main()
