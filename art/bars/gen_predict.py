#!/usr/bin/env python3
"""The health bars' prediction art (console/predict.lua).

  predict-shield.tga, 16x16: diagonal stripes, white, tiled over a damage
  shield's tint (SetHorizTile/SetVertTile), so the shield reads as a
  shield whatever its length. Seamless: the stripes run at 45 degrees with
  a period that divides the tile.

    python3 art/bars/gen_predict.py
"""
import os
import subprocess

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media")
SIZE, PERIOD, BAND, SS = 16, 8, 3.0, 8


def stripes():
    n = SIZE * SS
    y, x = np.mgrid[0:n, 0:n] / SS
    phase = (x + y) % PERIOD
    on = (phase < BAND).astype(float)
    a = on.reshape(SIZE, SS, SIZE, SS).mean(axis=(1, 3))
    rgba = np.zeros((SIZE, SIZE, 4), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = np.round(a * 255 * 0.6).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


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
    to_tga(stripes(), "predict-shield")
    print("predict-shield.tga")
