#!/usr/bin/env python3
"""The health bars' prediction art (console/predict.lua), the user's picks
from art/bars/mock_predict.py (2026-11-29: 1C animated, 2A, 3C, 4A in white
gold; 5B, the dispel patterns, removed 2026-11-30).

Every tile is white with alpha (the code colours it with SetVertexColor) and
seamless, drawn at TEXELS texels a UI pixel; the code tiles it by texture
coordinates over the whole bar, so its UI size is TILE[name] (predict.lua's
own table says the same).

  predict-motes      32x32 UI: soft drifting motes over the incoming heals
                     (moved by their texture coordinates: animated)
  predict-shield     16x16 UI: shimmer stripes over a damage shield
  predict-healabsorb 16x16 UI: a crosshatch over a heal absorb
  predict-overheal   16 UI wide: the flare at the full end, its colours baked
                     (a green bloom to a gold rim at the right; flipped by
                     the code on a bar filling from the right), drawn ADD

The dispel patterns (dispel-magic, -curse, -poison, -disease) were removed
2026-11-30 (the user's): the dispel's tint breathes instead (auras.lua).

    python3 art/bars/gen_predict.py
"""
import os
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media")
TEXELS, SS = 2, 8


def alpha_img(a):
    rgba = np.zeros(a.shape + (4,), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def drawn(ui, fn, blur=0.0, n=None):
    """An alpha tile ui x ui UI px in n x n texels (a power of two: the
    client repeats those surely), fn(draw, k, ox, oy) drawing white at the 9
    wrapped offsets (seamless); k: supersampled texels a UI px."""
    n = n or ui * TEXELS
    k = n / ui * SS
    im = Image.new("L", (n * SS, n * SS), 0)
    d = ImageDraw.Draw(im)
    for ox in (-1, 0, 1):
        for oy in (-1, 0, 1):
            fn(d, k, ox * ui * k, oy * ui * k)
    im = im.resize((n, n), Image.LANCZOS)
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur * n / ui))
    return np.asarray(im, float) / 255.0


def motes():
    rng = np.random.default_rng(7)
    pts = [(rng.uniform(0, 32), rng.uniform(0, 32), rng.uniform(0.5, 1.2)) for _ in range(11)]

    def fn(d, k, ox, oy):
        for x, y, r in pts:
            d.ellipse([x * k + ox - r * k, y * k + oy - r * k, x * k + ox + r * k, y * k + oy + r * k], fill=255)
    core = drawn(32, fn)
    halo = drawn(32, fn, blur=1.4)
    return np.clip(core + halo * 1.3, 0, 1)


def stripes(ui, period, band, cross=False):
    n = ui * TEXELS * SS
    y, x = np.mgrid[0:n, 0:n] / (TEXELS * SS)
    on = (((x + y) % period) < band).astype(float)
    if cross:
        on = np.maximum(on, (((x - y) % period) < band).astype(float))
    m = ui * TEXELS
    return on.reshape(m, SS, m, SS).mean(axis=(1, 3))


def overheal():
    """16 x 8 UI: bloom from clear (left) to bright green, a gold rim at the
    right (2 UI px). Colours baked, premultiplied-looking for ADD."""
    w, h = 16 * TEXELS, 8 * TEXELS
    t = (np.arange(w) + 0.5) / w
    a = t ** 2 * 0.75
    rgba = np.zeros((h, w, 4), float)
    rgba[..., 0], rgba[..., 1], rgba[..., 2] = 0.45, 1.0, 0.55
    rgba[..., 3] = a[None, :]
    rim = w - 2 * TEXELS
    rgba[:, rim:, :3] = (0.99, 0.83, 0.48)
    rgba[:, rim:, 3] = 1.0
    return Image.fromarray(np.round(rgba * 255).astype(np.uint8), "RGBA")










def to_tga(img, name):
    path = os.path.join(OUT, name + ".tga")
    os.makedirs(os.path.join(HERE, "render"), exist_ok=True)
    img.save(os.path.join(HERE, "render", name + ".png"))
    tmp = path + ".png"
    img.save(tmp)
    subprocess.run(["magick", tmp, "-define", "tga:compression=none", "-depth", "8",
                    "-type", "TrueColorAlpha", path], check=True)
    os.remove(tmp)


if __name__ == "__main__":
    art = {
        "predict-motes": alpha_img(motes()),
        "predict-shield": alpha_img(stripes(16, 8, 3)),
        "predict-healabsorb": alpha_img(stripes(16, 4, 0.9, cross=True)),
        "predict-overheal": overheal(),
    }
    for name, img in art.items():
        to_tga(img, name)
        print(name + ".tga", img.size)
