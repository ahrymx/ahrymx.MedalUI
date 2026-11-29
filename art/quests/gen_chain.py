#!/usr/bin/env python3
"""A chain's link glyph (quests/available.lua's marker badge, 2026-11-29):
two rounded links on a slant, overlapping, white for code to tint.

    python3 art/quests/gen_chain.py   -> media/quests/chain.tga (32x32)

Drawn at 8x and scaled down, so its edges are smooth.
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

SIZE, UP = 32, 8


def link(size):
    big = size * UP
    img = Image.new("RGBA", (big, big), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    # each link a rounded ring 15 long and 9 wide of the 32, its stroke 2.6;
    # drawn level, then the whole turned 45 degrees
    w, h, stroke = 15 * UP, 9 * UP, 2.6 * UP
    mid = big / 2
    for dx in (-5 * UP, 5 * UP):
        box = [mid + dx - w / 2, mid - h / 2, mid + dx + w / 2, mid + h / 2]
        d.rounded_rectangle(box, radius=h / 2, outline=(255, 255, 255, 255), width=int(stroke))
    img = img.rotate(45, resample=Image.BICUBIC)
    return img.resize((size, size), Image.LANCZOS)


def main():
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "quests")
    os.makedirs(out, exist_ok=True)
    export.to_tga(link(SIZE), os.path.join(out, "chain.tga"))
    print(os.path.join(out, "chain.tga"))


if __name__ == "__main__":
    main()
