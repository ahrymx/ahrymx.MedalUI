#!/usr/bin/env python3
"""The bags' iron (2026-12-04, the user's pick "C2b" of
/workspace/bags-C2b-iron-plates.png: bar 1's plate, its face not repeating).
Bar 1's own art makes it (art/bars/gen_plate.py): its hammered bronze and its
recesses, at the sizes the bags lay them.

    python3 art/bags/gen_bags.py

Writes under media/bags/ (inventory/iron.lua lays them out):

  face.tga, 512x1024: the window's face, brushed iron (2026-12-04, the
  user's: "texture improved to look more like brushed iron"; round 4,
  /workspace/bags-axis-sheet.png): its grain long across, FACE_UA pixels a
  game unit across and twice that down (a tile 512 / FACE_UA units square:
  once or so over the window), tiling both ways.

  head.tga, 512x128: the head's band (window/shell.lua's floating head, in
  iron), HEAD_H units tall and 512 / HEAD_UA across, tiling across: the
  grain darker at its top and foot, a dark line at each, lit under the top.

  head-end.tga, 64x128 for END_W x HEAD_H units: the band's left end (the
  right's mirrored), its corner cut as the rim's is, clear past the cut: the
  rim's corner is cut through, so a square end showed through it. It is
  head.tga's first columns: the band goes on from it.

  key.tga, 128x64 for a key KEY_W x KEY_H units (2026-12-04, the user's pick
  "B/D" of /workspace/bags-buttons-sheet.png): a raised iron key, its
  corners cut KEY_CUT, lit at its top and dark at its foot, a dark keyline
  round it and a light line under its top; laid in three (its ends a
  quarter of its columns each, its middle stretched) by inventory/iron.lua.

  step.tga, 256x64 for STEP_W x STEP_H units: the step under the band by the
  medallion, its foot slanting back up to the band; clear past its edge.

  plate, plate-foot, socket, rule .tga: bar 1's (media/bar) cast in iron:
  greyed, IRON_KEEP of their warmth kept.

  recess-<h>.tga, 128x64 for a box h units high (and 2h wide): a recess cut
  into the plate as bar 1's are (floor, shade, lip, edge), for a box the
  bags lay in three pieces: its left end (h / 2 units, the art's first 32
  columns), its middle column (stretched), its right end (the art's last 32).
  h: 22 the search, 16 a count or a coin, 12 a bar's channel.
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "bars"))
import gen_plate as GP  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media", "bags")
FACE_UA = 1.2               # the face's pixels a game unit across (inventory/iron.lua's FACE_UNITS = 512 / this)
HEIGHTS = (22, 16, 12)
HEAD_H, HEAD_UA = 30, 128 / 30          # the band's height in units, its pixels a unit
STEP_W, STEP_H = 72, 18                 # the step's box (its shape inside it: STEP below)
# (2026-12-04, polished) its foot under the medallion's base, as the shell's
# floating head (MEDAL - NUDGE + CLEAR = 45 from the top: 16 under the band)
STEP = [(0, 0), (66, 0), (60, 16), (0, 16)]
END_W, CUT = 15, 24 * 80 / 224          # the band's ends; the rim's corner cut (bar 1's 24 art columns)
IRON_KEEP = 0.3
KEY_W, KEY_H, KEY_CUT = 44, 22, 2.5
BAR = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media", "bar")


def to_tga(img, name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".tga")
    tmp = path + ".png"
    img.save(tmp)
    subprocess.run(["magick", tmp, "-define", "tga:compression=none", "-depth", "8",
                    "-type", "TrueColorAlpha", path], check=True)
    os.remove(tmp)


def periodic_blur(a, sx, sy):
    """a gaussian blur, sx and sy pixels, wrapping both ways"""
    h, w = a.shape
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None, :]
    k = np.exp(-2 * (np.pi ** 2) * ((fx * sx) ** 2 + (fy * sy) ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k))


def norm(a):
    return (a - a.mean()) / (a.std() + 1e-6)


def brushed(h, w, ux, uy, seed):
    """brushed iron's value, ~0.5: long streaks across, a fine grain, a slow
    cloud and a few lit scratches; ux, uy its pixels a game unit across and
    down. Wraps both ways."""
    rng = np.random.default_rng(seed)
    streak = norm(periodic_blur(rng.normal(size=(h, w)), 110 * ux, 0.3 * uy))
    fine = norm(periodic_blur(rng.normal(size=(h, w)), 20 * ux, 0.18 * uy))
    cloud = norm(periodic_blur(rng.normal(size=(h, w)), 80 * ux, 55 * uy))
    v = 0.5 + streak * 0.035 + fine * 0.03 + cloud * 0.045
    sc = np.zeros((h, w))
    for _ in range(int(60 * w * h / (ux * uy) / 512 / 512 * 4)):
        y, x, n = rng.integers(0, h), rng.integers(0, w), int(rng.integers(15, 80) * ux)
        sc[y, (x + np.arange(n)) % w] += rng.uniform(0.3, 1.0) * np.sin(np.linspace(0, np.pi, n))
    v += periodic_blur(sc, 1 * ux, 0.15 * uy) * 0.12
    return v, cloud


def iron(v, cloud):
    base, warm = np.array([44, 43, 41], np.float32), np.array([6, 3, -1], np.float32)
    return base[None, None] * (v[..., None] * 1.6) + warm * 0.5 * np.clip(cloud, -1.5, 1.5)[..., None]


def rgba(rgb, alpha=None):
    a = np.clip(rgb, 0, 255).astype(np.uint8)
    img = Image.fromarray(a, "RGB").convert("RGBA")
    if alpha is not None:
        img.putalpha(Image.fromarray(np.clip(alpha, 0, 255).astype(np.uint8), "L"))
    return img


def face():
    v, cloud = brushed(1024, 512, FACE_UA, 2 * FACE_UA, seed=3)
    return rgba(iron(v, cloud))


def shaded(h, w, ux, uy, seed, held=False):
    """the band's metal: brushed, darker at its top and foot, lit across its
    middle; held, lit from its middle down (the band: 2026-12-04, the user's
    "make it seamless": its foot as bright as the step's top, which goes on
    from it, darkening to its own foot)"""
    v, cloud = brushed(h, w, ux, uy, seed)
    rgb = iron(v, cloud)
    ys = np.linspace(0, 1, h)[:, None, None]
    if held:
        ys = np.minimum(ys, 0.5)
    return rgb * (0.9 + 0.95 * np.sin(np.pi * np.clip(ys * 1.05, 0, 1)) ** 0.8)


def head():
    rgb = shaded(128, 512, HEAD_UA, HEAD_UA, seed=11, held=True)
    px = HEAD_UA
    rgb[:int(px)] = (10, 10, 10)                        # the dark line along the top
    rgb[int(px):int(px * 1.6)] = rgb[int(px):int(px * 1.6)] * 0.4 + np.array([205, 200, 190]) * 0.35
    # (2026-12-04) no dark line along the foot: over the step it was the
    # seam between them; past the step the gold hairline is the band's foot
    return rgba(rgb)


def head_end(band):
    w, h = 64, 128
    ux, uy = w / END_W, h / HEAD_H
    img = band.crop((0, 0, w, h))
    a = np.asarray(img).copy()
    yy, xx = np.mgrid[0:h, 0:w]
    a[..., 3] = np.where(xx / ux + yy / uy < CUT, 0, 255).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


SS = 4                                  # oversampling, for the step's edges


def step():
    """the step: the band's metal (its lower half) in STEP's shape, a dark
    line along its foot and up its slant. (2026-12-04, the user's: the step
    looked unrefined) its shape and line drawn SS times over and scaled
    down, smooth, as the shell's (art/window/gen_step.py); one line, its
    joint round"""
    w, h = 256, 64
    ux, uy = w / STEP_W, h / STEP_H
    rgb = shaded(h * 2, w, ux, uy, seed=12)[h:]         # the lower half's shading
    big = (w * SS, h * SS)
    mask, line = Image.new("L", big, 0), Image.new("L", big, 0)
    ImageDraw.Draw(mask).polygon([(x * ux * SS, y * uy * SS) for x, y in STEP], fill=255)
    (x0, _), (x1, _), (x2, y2), _ = STEP
    lw = uy * SS                                        # a unit wide
    foot = y2 - 0.5                                     # its middle, half a unit up from the foot
    ImageDraw.Draw(line).line([(-lw, foot * uy * SS), (x2 * ux * SS, foot * uy * SS), (x1 * ux * SS, -lw)],
                              fill=255, width=int(round(lw)), joint="curve")
    mask = np.asarray(mask.resize((w, h), Image.LANCZOS), np.float32) / 255
    line = np.asarray(line.resize((w, h), Image.LANCZOS), np.float32)[..., None] / 255 * mask[..., None]
    dark = np.array([8, 8, 8], np.float32)
    rgb = rgb * (1 - line) + dark * line
    return rgba(rgb, mask * 255)


def key():
    w, h = 128, 64
    ux, uy = w / KEY_W, h / KEY_H
    v, cloud = brushed(h, w, ux, uy, seed=21)
    ys = np.linspace(0, 1, h)[:, None, None]
    top, bot = np.array([92, 90, 86], np.float32), np.array([44, 43, 41], np.float32)
    rgb = (top * (1 - ys) + bot * ys) * (0.6 + v[..., None] * 0.8)
    c = KEY_CUT
    shape = [(c, 0), (KEY_W - c, 0), (KEY_W, c), (KEY_W, KEY_H - c), (KEY_W - c, KEY_H), (c, KEY_H),
             (0, KEY_H - c), (0, c)]
    pts = [(x * ux - (0.5 if x else 0), y * uy - (0.5 if y else 0)) for x, y in shape]
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    img = rgba(rgb, np.asarray(mask))
    d = ImageDraw.Draw(img)
    d.polygon(pts, outline=(8, 8, 8, 255), width=2)
    d.line([(c * ux, uy * 1.1), ((KEY_W - c) * ux, uy * 1.1)], fill=(220, 214, 200, 110), width=2)
    return img


def greyed(name, keep=IRON_KEEP):
    im = Image.open(os.path.join(BAR, name + ".tga")).convert("RGBA")
    g = im.convert("LA").convert("RGBA")
    out = Image.blend(g, im, keep)
    out.putalpha(im.split()[3])
    return out


def recess(h):
    """a recess for a box h high and 2h wide, 128 x 64, in iron"""
    im = GP.cell(2 * h + 2 * GP.SEAT_PAD, h + 2 * GP.SEAT_PAD, 2.5, 50 + h, w=128, h=64)
    g = im.convert("LA").convert("RGBA")
    out = Image.blend(g, im, IRON_KEEP + 0.05)
    out.putalpha(im.split()[3])
    return out


if __name__ == "__main__":
    to_tga(face(), "face")
    band = head()
    to_tga(band, "head")
    to_tga(head_end(band), "head-end")
    to_tga(step(), "step")
    to_tga(key(), "key")
    for name in ("plate", "plate-foot", "socket", "rule"):
        to_tga(greyed(name), name)
    for h in HEIGHTS:
        to_tga(recess(h), "recess-%d" % h)
    print("ok")
