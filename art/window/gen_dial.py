#!/usr/bin/env python3
"""The alt window's profession medallions' skill ring (professions/alts.lua;
2026-12-04, the user's pick B of /workspace/alt-rings-sheet.png: "a lit bar
in a dark channel, notched each tenth", as the strips' gauges,
art/strips/gen_strips.py rings).

    python3 art/window/gen_dial.py   -> media/window/dial-track.tga (128x128)
                                        media/window/dial-arc.tga (1024x512)

A box of BOX units (2 texels a unit), centred on the medallion, whose bezel
(window/shell.lua Ring, 44 + 6) ends at 25 units out. Outside it, a gap, then:
  dial-track  the channel, dark, notched dim at each tenth, a fine line round
              its outside (white: code tints it the dark gold)
  dial-arc    the bar in it, lit along its outer side, dark across the
              notches: STEPS frames, 8 a row, frame k k/STEPS of the circle
              clockwise from the top (white: code tints it the light gold)
"""
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

BOX, K, SS = 64, 2, 4               # units across; texels a unit; samples a texel, each way
STEPS, COLS = 32, 8
CH_IN, CH_OUT, LINE = 26.5, 31.0, 0.8   # the channel's radii; the fine line round it, units
NOTCH = 0.6                          # a notch's width, units


def grid():
    n = BOX * K * SS
    y, x = np.mgrid[0:n, 0:n]
    dx = (x + 0.5) / (K * SS) - BOX / 2
    dy = (y + 0.5) / (K * SS) - BOX / 2
    d = np.hypot(dx, dy)
    p = ((np.degrees(np.arctan2(dx, -dy)) + 360) % 360) / 360     # clockwise from the top, 0..1
    return dx, dy, d, p


def down(lum, alpha):
    n = BOX * K
    lum, alpha = lum.reshape(n, SS, n, SS), alpha.reshape(n, SS, n, SS)
    a = alpha.mean(axis=(1, 3))
    v = np.where(a > 0, (lum * alpha).mean(axis=(1, 3)) / np.maximum(a, 1e-6), 0)
    img = np.dstack([v * 255] * 3 + [a * 255])
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGBA")


def render():
    dx, dy, d, p = grid()
    notch = np.zeros(d.shape, bool)
    for i in range(10):
        r = 2 * math.pi * i / 10
        ex, ey = math.sin(r), -math.cos(r)
        notch |= (np.abs(dx * -ey + dy * ex) < NOTCH / 2) & (dx * ex + dy * ey > 0)
    chan = (d >= CH_IN) & (d < CH_OUT)
    u = (d - CH_IN) / (CH_OUT - CH_IN)                  # 0 inside .. 1 outside
    lum, alpha = np.zeros(d.shape), np.zeros(d.shape)
    lum[chan] = (0.06 + 0.06 * np.clip((1 - u) * 1.6, 0, 1))[chan]   # shadowed at its outer side
    lum[chan & notch] = 0.42
    alpha[chan] = 0.92
    line = (d >= CH_OUT) & (d < CH_OUT + LINE)
    lum[line], alpha[line] = 0.9, 1
    track = down(lum, alpha)

    inner = (d >= CH_IN + 0.4) & (d < CH_OUT - 0.4)
    v = (d - CH_IN - 0.4) / (CH_OUT - CH_IN - 0.8)
    shade = np.clip(0.72 + 0.28 * np.clip(1 - np.abs(v - 0.65) * 2.2, 0, 1), 0, 1)
    shade = np.where(np.abs(v - 0.75) < 0.09, 1.0, shade)           # a fine highlight, outer side
    shade = np.where(notch, 0.28, shade)
    n = BOX * K
    arc = Image.new("RGBA", (COLS * n, STEPS // COLS * n), (0, 0, 0, 0))
    for step in range(1, STEPS + 1):
        lit = inner & (p <= step / STEPS)
        arc.paste(down(shade, lit.astype(float)), ((step - 1) % COLS * n, (step - 1) // COLS * n))
    return track, arc


def main():
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "window")
    track, arc = render()
    export.to_tga(track, os.path.join(out, "dial-track.tga"))
    export.to_tga(arc, os.path.join(out, "dial-arc.tga"))
    print(out, "dial-track dial-arc")


if __name__ == "__main__":
    main()
