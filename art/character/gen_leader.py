#!/usr/bin/env python3
"""A list entry's dotted leader (character/list.lua): one round dot in a
4x4 cell, white for code to tint, tiled across from the label to the
value.

    python3 art/character/gen_leader.py   -> media/character/leader.tga (4x4)

Drawn at 8x and scaled down, so the dot is soft.
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

SIZE, UP = 4, 8


def leader(size):
    big = size * UP
    img = Image.new("RGBA", (big, big), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    r = 0.6 * UP
    c = big / 2
    d.ellipse([c - r, c - r, c + r, c + r], fill=(255, 255, 255, 255))
    return img.resize((size, size), Image.LANCZOS)


def main():
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "character")
    export.to_tga(leader(SIZE), os.path.join(out, "leader.tga"))
    print(os.path.join(out, "leader.tga"))


if __name__ == "__main__":
    main()
