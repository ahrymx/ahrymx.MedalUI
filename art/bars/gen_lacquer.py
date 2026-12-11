#!/usr/bin/env python3
"""The lower row's lacquered fill (2026-12-11, the user's pick A of
/workspace/lowrow-mockup.png, made by art/bars/gen_lowrow_mockups.py): a
white-to-grey ramp the game tints with the row's colour, its top the
colour itself and its foot deep. The lit top line and the spark are
drawn by code (core.lua's ns.Lacquer).

    python3 art/bars/gen_lacquer.py   -> media/bar-lacquer.tga (8 x 64)
"""
import os
import subprocess

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "bar-lacquer.tga")

STOPS = [(0.0, 1.0), (0.12, 0.96), (0.55, 0.76), (1.0, 0.44)]


def value(t):
    for (a, va), (b, vb) in zip(STOPS, STOPS[1:]):
        if a <= t <= b:
            return va + (vb - va) * (t - a) / (b - a)
    return STOPS[-1][1]


def main():
    w, h = 8, 64
    img = Image.new("RGBA", (w, h))
    for y in range(h):
        v = int(round(255 * value(y / (h - 1))))
        for x in range(w):
            img.putpixel((x, y), (v, v, v, 255))
    tmp = OUT + ".png"
    img.save(tmp)
    subprocess.run(["magick", tmp, "-define", "tga:compression=none", "-depth", "8",
                    "-type", "TrueColorAlpha", OUT], check=True)
    os.remove(tmp)
    print(OUT)


if __name__ == "__main__":
    main()
