#!/usr/bin/env python3
"""The minimap's band masks (2026-12-01): the Zone tab's route lends the
minimap under its frame, close in (strips/zoneroute.lua), as a square as wide
as the frame's longer side. The minimap's drawing ignores its parent's
clipping, so its mask cuts it to the frame: opaque over a band across the
middle (k of 128 of the square), clear above and below it.

    python3 art/minimap/gen_bands.py
        -> media/minimap/band-h-<k>.tga   a band across (the frame wider than tall)
           media/minimap/band-v-<k>.tga   a band down (taller than wide)
    k from 8 to 127; 128 is the plain square. 4 x 256, white, the band in alpha.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

STEPS, LONG, SHORT = 128, 256, 4
LEAST = 8


def band(k):
    """the alpha down the long side: the middle k / STEPS of it opaque"""
    size = LONG * k / STEPS
    top = (LONG - size) / 2
    a = np.zeros(LONG, dtype=np.uint8)
    for i in range(LONG):
        cover = max(0.0, min(i + 1, top + size) - max(i, top))
        a[i] = round(255 * cover)
    return a


def main():
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "minimap")
    os.makedirs(out, exist_ok=True)
    for k in range(LEAST, STEPS):
        a = band(k)
        across = np.repeat(a[:, None], SHORT, axis=1)      # rows: the band across
        for name, alpha in (("h", across), ("v", across.T)):
            img = Image.new("RGBA", (alpha.shape[1], alpha.shape[0]), (255, 255, 255, 0))
            img.putalpha(Image.fromarray(np.ascontiguousarray(alpha), "L"))
            export.to_tga(img, os.path.join(out, "band-%s-%d.tga" % (name, k)))
    print(out, (STEPS - LEAST) * 2, "masks")


if __name__ == "__main__":
    main()
