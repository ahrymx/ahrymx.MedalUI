#!/usr/bin/env python3
"""The Rolls window's source tabs (strips/rolls.lua; 2026-12-08, the user's
pick C of /workspace/rolls-tabs-sheet.png, "more stylised. Sloped edges. No
numbers needed"; then "they could be wider and less tall. Could the glow go
around them?", "wider as in the y axis length": long down the window's
side, out only a little).

    python3 art/strips/gen_rolltab.py   -> media/strips/rolltab.tga, rolltab-edge.tga (32x64),
                                           rolltab-glow.tga (64x64)

A tab hanging off the window's left: its long side against the window (the
art's right), its top and bottom sloping in towards its outer side, that
side's corners eased. rolltab is its fill, white and lit a little towards
its top (tinted in the game); rolltab-edge its keyline, round every side
but the window's (its right), so the shown tab opens into the window.
rolltab-glow the window's glow round it: the tab's shape GLOW units in from
the art's top, foot and left (open at its right, as the tab is), blurred,
for a TAB_W + GLOW by TAB_H + 2 GLOW box. Drawn four times over and scaled
down, smooth.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

TAB_W, TAB_H, GLOW = 30, 46, 14     # the tab and the glow's reach, in game units (rolls.lua's H.SIDE, H.GLOW)
U = 8                               # art pixels a game unit, drawn
SLOPE = 0.2                         # how far in its corners come at its outer side, a share of its height
EASE = 0.1                         # its outer corners eased, a share of its height
KEY = 0.75                          # the keyline, in game units


def polygon(x0, y0, w, h, inset=0.0):
    """the tab's outline, its box at x0, y0 (art pixels), inset (never at its right)"""
    i = inset * U
    top, bot = y0 + SLOPE * h, y0 + h - SLOPE * h
    e = EASE * h
    return [(x0 + w + U, y0 + i * 0.5), (x0 + w + U, y0 + h - i * 0.5),
            (x0 + i + e, bot - i * 0.7), (x0 + i, bot - e - i * 0.3),
            (x0 + i, top + e + i * 0.3), (x0 + i + e, top + i * 0.7)]


def mask(size, pts):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return m


def tab_art(out_w, out_h):
    w, h = TAB_W * U, TAB_H * U
    shape = np.asarray(mask((w, h), polygon(0, 0, w, h)), np.float32) / 255
    ys = np.linspace(0, 1, h)[:, None]
    k = np.clip(1 - 0.18 * ys, 0, 1) * np.ones((1, w))
    rgb = np.repeat((255 * k)[..., None], 3, axis=2)
    fill = Image.fromarray(rgb.astype(np.uint8), "RGB").convert("RGBA")
    fill.putalpha(Image.fromarray((shape * 255).astype(np.uint8), "L"))
    inner = np.asarray(mask((w, h), polygon(0, 0, w, h, KEY)), np.float32) / 255
    edge = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    edge.putalpha(Image.fromarray((np.clip(shape - inner, 0, 1) * 255).astype(np.uint8), "L"))
    return fill.resize((out_w, out_h), Image.LANCZOS), edge.resize((out_w, out_h), Image.LANCZOS)


def glow_art(out_w, out_h):
    w, h = (TAB_W + GLOW) * U, (TAB_H + 2 * GLOW) * U
    m = mask((w, h), polygon(GLOW * U, GLOW * U, TAB_W * U, TAB_H * U))
    soft = np.asarray(m.filter(ImageFilter.GaussianBlur(GLOW * U / 2.6)), np.float32) / 255
    a = np.clip(soft * 2, 0, 1) ** 1.3                  # full at the tab's edge, gone by GLOW past it
    img = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    img.putalpha(Image.fromarray((a * 255).astype(np.uint8), "L"))
    return img.resize((out_w, out_h), Image.LANCZOS)


def main():
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "strips")
    fill, edge = tab_art(32, 64)
    for name, img in (("rolltab", fill), ("rolltab-edge", edge), ("rolltab-glow", glow_art(64, 64))):
        path = os.path.join(out, name + ".tga")
        export.to_tga(img, path)
        print(path)


if __name__ == "__main__":
    main()
