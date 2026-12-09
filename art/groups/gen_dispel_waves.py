r"""The dispel fill's textures (console/auras.lua, ns.DispelWaves), pick D2
of 2026-12-09: "Fill and sweep" with a rolling swell.

dispel-waves.tga  one tile of the swell, 64x16 game units drawn at 4x: soft
                  light bands, 8 units apart, bent by a sine 32 units long.
                  White, its light in the alpha; it tiles both ways (two
                  bends across, two bands down), so the frame rolls it up by
                  one tile with a Translation and loops without a seam.
dispel-sweep.tga  the bright band that crosses the fill: white, its alpha
                  (1 - |x|)^2 from the middle out, clear at both ends.
"""
import math
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
MEDIA = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media")
AT = 4                              # pixels a game unit
TILE_W, TILE_H = 64, 16             # game units
BEND, BAND = 32, 8                  # the sine's length across, the bands' spacing down
SWELL, LIGHT = 2.5, 0.40            # the bend's height, the crests' light


def waves():
    w, h = TILE_W * AT, TILE_H * AT
    im = Image.new("RGBA", (w, h))
    px = im.load()
    for y in range(h):
        for x in range(w):
            u, v = (x + 0.5) / AT, (y + 0.5) / AT
            crest = v + SWELL * math.sin(u * 2 * math.pi / BEND)
            k = LIGHT * (0.5 + 0.5 * math.sin(crest * 2 * math.pi / BAND))
            px[x, y] = (255, 255, 255, int(255 * k + 0.5))
    return im


def sweep():
    w, h = 64, 8
    im = Image.new("RGBA", (w, h))
    px = im.load()
    for x in range(w):
        a = max(0.0, 1 - abs((x + 0.5) - w / 2) / (w / 2)) ** 2
        for y in range(h):
            px[x, y] = (255, 255, 255, int(255 * a + 0.5))
    return im


if __name__ == "__main__":
    waves().save(os.path.join(MEDIA, "dispel-waves.tga"))
    sweep().save(os.path.join(MEDIA, "dispel-sweep.tga"))
    print("dispel-waves.tga, dispel-sweep.tga")
