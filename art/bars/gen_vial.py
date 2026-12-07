#!/usr/bin/env python3
"""Unbound bar 1's strips as glass vials (2026-12-05, the user's: "more
ornate and fitting to the iron/metallic chrome... a vial look tinted
yellow"; their pick C of /workspace/unbound-vial-sheet.png).

    python3 art/bars/gen_vial.py   -> media/bar/vial-*.tga

  vial-liquid    16x32   a fill's texture, grey: a horizontal cylinder's
                         shading (lit above its middle, dark at its foot),
                         tinted by the bar's colour; the empty glass is the
                         same tinted near black
  vial-glass     8x32    over the fill: the glass's dark walls, the shine
                         along its top, a faint lit line along its foot;
                         its middle clear (stretched across the bar)
  vial-glass-soft 8x32   the same, its shine a third (2026-12-07, the user's
                         pick C of /workspace/resource-palette-sheet.png:
                         over the class resource's points, the full shine
                         greyed their colour)
  vial-meniscus  16x32   the liquid's edge: a bright curved lip, its right
                         edge at the fill's end
  vial-collar    32x64   an iron collar round each end: banded, a rivet
                         above and below, lit along its top

Drawn four times over and scaled down, smooth.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

SS = 4
MEDIA = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "bar")


def profile(t):
    """a horizontal cylinder's light across its height (0 top, 1 foot), 0..1"""
    p = 0.55 + 0.6 * np.sin(np.pi * (0.15 + 0.7 * t)) - 0.35 * t
    return p / 1.06


def liquid():
    w, h = 16, 32
    t = (np.arange(h) + 0.5) / h
    lum = np.clip(profile(t), 0.18, 1) * 255
    rgb = np.repeat(np.repeat(lum[:, None], w, axis=1)[..., None], 3, axis=2)
    img = Image.fromarray(rgb.astype(np.uint8), "RGB").convert("RGBA")
    return img


def glass(shine=1.0):
    w, h = 8 * SS, 32 * SS
    a = np.zeros((h, w, 4), np.float32)
    def band(y0, y1, rgb, alpha):
        a[int(y0 * SS):int(y1 * SS), :, :3] = rgb
        a[int(y0 * SS):int(y1 * SS), :, 3] = alpha
    band(0, 1.5, (0, 0, 0), 0.85)              # the wall, top
    band(1.5, 3, (0, 0, 0), 0.35)              # its curve, darker
    band(4, 9, (255, 255, 255), 0.22 * shine)          # the shine
    band(5, 6, (255, 255, 255), 0.45 * shine)          # its brightest line
    band(26, 27, (255, 250, 235), 0.14 * shine)        # the light through the foot
    band(28.5, 30.5, (0, 0, 0), 0.35)
    band(30.5, 32, (0, 0, 0), 0.8)             # the wall, foot
    a[..., 3] *= 255
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    return img.resize((8, 32), Image.LANCZOS)


def meniscus():
    w, h = 16 * SS, 32 * SS
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # a glow on the liquid's side, the lip bowed out at the middle
    for i in range(h):
        t = i / (h - 1)
        bulge = 5 * SS * math.sin(math.pi * t)
        x = w - 1 - 5 * SS + bulge
        for k in range(int(8 * SS)):
            alpha = int(90 * (1 - k / (8 * SS)) ** 2 * math.sin(math.pi * t) ** 0.5)
            if 0 <= x - k < w:
                d.point((x - k, i), fill=(255, 245, 215, alpha))
        d.line([(x - 1.5 * SS, i), (x, i)], fill=(255, 252, 235, 235))
    return img.resize((16, 32), Image.LANCZOS)


def collar():
    w, h = 32 * SS, 64 * SS
    xs = np.linspace(0, 1, w)[None, :]
    ys = np.linspace(0, 1, h)[:, None]
    light = profile(np.clip(ys, 0, 1))
    ridge = 0.8 + 0.28 * np.cos(np.pi * 2 * xs * 1.5)          # three bands round it
    v = 70 * light * ridge
    rgb = np.stack([v * 1.12, v, v * 0.86], axis=-1)
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], outline=(8, 6, 6, 255), width=2 * SS)
    d.line([(3 * SS, 3 * SS), (w - 3 * SS, 3 * SS)], fill=(220, 186, 140, 170), width=SS)   # lit along its top
    for cy in (9 * SS, h - 9 * SS):
        r = 4 * SS
        cx = w / 2
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(24, 20, 18, 255))
        d.ellipse([cx - r + SS, cy - r + SS, cx + r - SS, cy + r - SS], fill=(96, 82, 68, 255))
        d.ellipse([cx - r + 1.5 * SS, cy - r + SS, cx, cy], fill=(226, 196, 156, 255))
    return img.resize((32, 64), Image.LANCZOS)


def main():
    for name, fn in (("vial-liquid", liquid), ("vial-glass", glass),
                     ("vial-glass-soft", lambda: glass(1 / 3)), ("vial-meniscus", meniscus),
                     ("vial-collar", collar)):
        img = fn()
        out = os.path.join(MEDIA, name + ".tga")
        export.to_tga(img, out)
        img.save(os.path.join(HERE, "render", name + ".png"))
        print(out, img.size)


if __name__ == "__main__":
    main()
