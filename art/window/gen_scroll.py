#!/usr/bin/env python3
"""An iron window's scroll bar's thumb (window/shell.lua's Scroller;
2026-12-04, the user's pick B of /workspace/scroll-sheet.png: "a steel pill
in a channel").

    python3 art/window/gen_scroll.py   -> media/window/scroll-pill.tga (16x64)

A brushed-steel pill, upright: lit a little left of its middle and darker to
its sides, its ends round (a half circle, 8 texels tall each: the top 16
rows its top end, the last 16 its foot, the rows between stretched), a
dark keyline round it. Drawn four times over and scaled down, smooth.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

W, H, SS = 16, 64, 4
STEEL = np.array([150, 147, 140], np.float32)
LIT_AT = 0.35                       # the lit line, across the pill


def render():
    w, h = W * SS, H * SS
    xs = np.linspace(0, 1, w)[None, :]
    k = 0.55 + 0.45 * np.clip(1 - np.abs(xs - LIT_AT) * 1.4, 0, 1)
    rng = np.random.default_rng(5)
    grain = 1 + 0.04 * np.repeat(rng.normal(size=(h // SS, 1)), SS, axis=0)     # streaks along it
    rgb = STEEL[None, None] * (k * grain)[..., None]
    shape = Image.new("L", (w, h), 0)
    ImageDraw.Draw(shape).rounded_rectangle([0, 0, w - 1, h - 1], radius=w / 2, fill=255)
    inner = Image.new("L", (w, h), 0)
    ImageDraw.Draw(inner).rounded_rectangle([SS, SS, w - 1 - SS, h - 1 - SS], radius=w / 2 - SS, fill=255)
    edge = (np.asarray(shape, np.float32) - np.asarray(inner, np.float32)) / 255
    rgb = rgb * (1 - edge[..., None]) + np.array([14, 13, 12], np.float32) * edge[..., None]
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    img.putalpha(shape)
    return img.resize((W, H), Image.LANCZOS)


def main():
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "window", "scroll-pill.tga")
    export.to_tga(render(), out)
    print(out)


if __name__ == "__main__":
    main()
