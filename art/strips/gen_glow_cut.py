r"""The roll cards' glow round their iron frame's cut corners (2026-12-11, the
user's: "glow follows the diagonal cut corners"): a soft light outside a
square whose corners are cut at 45 degrees, for strips/rollcards.lua's
nine pieces.

Each quadrant (64 px) is the glow's width E outside the frame and the cut C
inside it, (E + C) game units; the light falls off from the cut square's
edge outwards, none inside it. The middle row and column are the edges'.

    python3 art/strips/gen_glow_cut.py  -> media/strips/glow-cut.tga
"""
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "WoW", "Interface", "AddOns", "MedalUI", "media",
                   "strips", "glow-cut.tga")
E, C = 14, 9                     # rollcards.lua's GLOW and GLOW_CUT, in game units
N = 128
U = (N / 2) / (E + C)            # pixels a unit


def alpha(px, py):
    # the point in units from the square's corner (its own quadrant, mirrored)
    x = min(px + 0.5, N - px - 0.5) / U - E
    y = min(py + 0.5, N - py - 0.5) / U - E
    # outside distance from the cut square: x>=0, y>=0, x+y>=C inside
    d = max(-x, -y, (C - x - y) / 2 ** 0.5, 0.0)
    if d <= 0:
        return 0
    t = max(0.0, 1 - d / E)
    return int(255 * t ** 1.8)


im = Image.new("RGBA", (N, N))
for py in range(N):
    for px in range(N):
        im.putpixel((px, py), (255, 255, 255, alpha(px, py)))
im.save(OUT)
print(OUT)
