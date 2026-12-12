"""media/dead-dawn.tga: the rez's light on a dead cell (dead.lua, the user's
pick B in gen_rez_mockups.py), baked so the cell shows the mockup's curve:
gold, clear at the top, rising as k^1.6 to half strength at the foot.
Stretched over the cell's lower three quarters; the breath (0.55..1) on top.

    python3 art/groups/gen_dawn.py
"""
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media", "dead-dawn.tga")
W, H = 8, 64
GOLD_B = (255, 226, 140)
FOOT = 0.5

im = Image.new("RGBA", (W, H))
for y in range(H):
    k = y / (H - 1)
    a = int(round(255 * FOOT * k ** 1.6))
    for x in range(W):
        im.putpixel((x, y), GOLD_B + (a,))
im.save(OUT)
print(OUT)
