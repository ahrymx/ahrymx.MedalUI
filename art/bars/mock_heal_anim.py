#!/usr/bin/env python3
"""Animated mockups for the incoming-heal look (2026-11-30, the user's: "improve
the heal prediction animation look. Create a gif of the mockups").

One GIF, art/bars/render/heal-anim-mockups.gif: each row one look, on a console
health bar (267x42 UI px, drawn at 2x) at 60% health: on the left a heal on its
way (yours, then others'), on the right a heal past full (the flare). The loop
is LOOP seconds; every motion is a whole number of tiles in it, so it never
jumps.

Every look is one the client can draw in combat, where the amounts are secret:
a tile moved by its texture coordinates inside the heal's clip, an alpha on our
own layer, or art on the fill's edge. Nothing follows the heal's width.

  A  today: motes drifting slowly (predict-motes)
  B  rising sparkles: two mote sheets rising at two speeds, twinkling in turn
  C  flowing light: soft slanted streaks streaming toward the full end
  D  glint sweep: a bright band passing over the heals, a lit leading edge
  E  breathing: the heals' tint breathes, a lit leading edge, the flare pulses

    python3 art/bars/mock_heal_anim.py
"""
import math
import os
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
MEDIA = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media")
FONT = os.path.join(MEDIA, "fonts", "MarcellusSC-Regular.ttf")
OUT = os.path.join(HERE, "render", "heal-anim-mockups.gif")

S = 2
W, H = 267 * S, 42 * S
FPS, LOOP = 20, 6.4
FRAMES = int(FPS * LOOP)
INK = np.array([0.07, 0.06, 0.05])
GOLD = np.array([0.86, 0.72, 0.42])
BG = np.array([0.10, 0.085, 0.07])
HEALTH = np.array([0.78, 0.61, 0.43]) * 0.8
MINE, MINE_A = np.array([0.38, 0.80, 0.46]), 0.70
OTHERS, OTHERS_A = np.array([0.22, 0.58, 0.34]), 0.70
LIGHT = 0.5                                  # the motes: the layer's colour lightened
MOTES_A = 0.55

_shade = np.asarray(Image.open(os.path.join(MEDIA, "bar.tga")).convert("L").resize((1, H), Image.BILINEAR),
                    float)[:, 0] / 255.0
SHADE = _shade[:, None, None]


def load_alpha(name):
    im = Image.open(os.path.join(MEDIA, name + ".tga")).convert("RGBA")
    return np.asarray(im, float)[..., 3] / 255.0


MOTES = load_alpha("predict-motes")          # 64x64 texels = 32 UI = 64 screen px at S=2
_flare = Image.open(os.path.join(MEDIA, "predict-overheal.tga")).convert("RGBA").resize((16 * S, H), Image.BILINEAR)
FLARE = np.asarray(_flare, float) / 255.0


def wrap(tile, dx, dy):
    """The tile repeated over the whole bar, moved dx right and dy down
    (screen px): a sheet across the bar, as the clip build lays it."""
    th, tw = tile.shape
    ys = (np.arange(H)[:, None] - int(round(dy))) % th
    xs = (np.arange(W)[None, :] - int(round(dx))) % tw
    return tile[ys, xs]


def streaks():
    """32x16 UI: soft slanted bands of light, two a tile, slanted 45 degrees
    (16 UI up is half a tile across: seamless both ways), a little brighter
    toward their leading (right) side."""
    tw, th = 32 * S, 16 * S
    y, x = np.mgrid[0:th, 0:tw].astype(float)
    u = ((x - y) % (tw / 2)) / (tw / 2)
    soft = (0.5 - 0.5 * np.cos(2 * np.pi * u)) ** 3
    lean = np.clip(u * 1.3, 0, 1)                       # brighter toward the front
    return np.clip(soft * (0.45 + 0.55 * lean), 0, 1)


STREAKS = streaks()


# ------------------------------------------------------------- compositing
def lay(img, x0, x1, rgb, alpha):
    """rgb at alpha over columns x0..x1; alpha a number or an H x W sheet."""
    x0, x1 = max(0, int(round(x0))), min(W, int(round(x1)))
    if x1 <= x0:
        return
    a = np.broadcast_to(np.asarray(alpha, float), (H, W))[:, x0:x1, None]
    c = np.broadcast_to(np.asarray(rgb, float), (H, W, 3))[:, x0:x1]
    img[:, x0:x1] = img[:, x0:x1] * (1 - a) + c * a


def add(img, x0, x1, rgb, alpha):
    x0, x1 = max(0, int(round(x0))), min(W, int(round(x1)))
    if x1 <= x0:
        return
    a = np.broadcast_to(np.asarray(alpha, float), (H, W))[:, x0:x1, None]
    c = np.broadcast_to(np.asarray(rgb, float), (H, W, 3))[:, x0:x1]
    img[:, x0:x1] = np.clip(img[:, x0:x1] + c * a, 0, 1)


def light(c, k=LIGHT):
    return np.clip(c + k, 0, 1)


def edge(img, x, rgb, alpha):
    lay(img, x - S, x + S * 0, rgb, alpha)


def flare(img, x1, alpha=1.0):
    """The baked flare at the full end, clipped to the heals (ADD)."""
    x0 = x1 - FLARE.shape[1]
    a = np.zeros((H, W))
    a[:, int(x0):int(x1)] = FLARE[..., 3] * alpha
    rgb = np.zeros((H, W, 3))
    rgb[:, int(x0):int(x1)] = FLARE[..., :3]
    add(img, x0, x1, rgb, a)


def heals(img, a0, a1, b1, tint=1.0):
    """The two tints, yours then others', at the layer alphas (times tint)."""
    lay(img, a0, a1, MINE * SHADE, MINE_A * tint)
    lay(img, a1, b1, OTHERS * SHADE, OTHERS_A * tint)


def cos01(t, period, phase=0.0):
    return 0.5 - 0.5 * math.cos(2 * math.pi * (t / period + phase))


# ------------------------------------------------------------------ the looks
def look_A(img, t, a0, a1, b1, full):
    heals(img, a0, a1, b1)
    m = wrap(MOTES, t * 5 * S, -t * 5 * S)               # right and up, a tile in 6.4 s
    add(img, a0, a1, light(MINE), m * MOTES_A)
    add(img, a1, b1, light(OTHERS), m * MOTES_A)
    if full:
        flare(img, b1)


def look_B(img, t, a0, a1, b1, full):
    heals(img, a0, a1, b1)
    tw = cos01(t, 1.6)
    m1 = wrap(MOTES, 0, -t * 10 * S)                     # two tiles up in 6.4 s
    m2 = wrap(MOTES[::-1, ::-1], 32, -t * 5 * S + 32)    # a tile up, turned, half a tile on
    for x0, x1, c in ((a0, a1, MINE), (a1, b1, OTHERS)):
        add(img, x0, x1, light(c, 0.55), m1 * 0.75 * (0.35 + 0.65 * tw))
        add(img, x0, x1, light(c, 0.55), m2 * 0.75 * (0.35 + 0.65 * (1 - tw)))
    if full:
        flare(img, b1, 0.7 + 0.3 * cos01(t, 1.6))


def look_C(img, t, a0, a1, b1, full):
    heals(img, a0, a1, b1)
    s = wrap(STREAKS, t * 20 * S, 0)                     # four tiles toward full in 6.4 s
    add(img, a0, a1, light(MINE, 0.45), s * 0.42)
    add(img, a1, b1, light(OTHERS, 0.45), s * 0.38)
    edge(img, b1, light(OTHERS, 0.65), 0.9)
    if full:
        flare(img, b1)


def look_D(img, t, a0, a1, b1, full):
    heals(img, a0, a1, b1)
    m = wrap(MOTES, 0, 0)
    add(img, a0, a1, light(MINE), m * 0.25)              # the motes still, faint
    add(img, a1, b1, light(OTHERS), m * 0.25)
    # a slanted band crossing the whole bar every 1.6 s (shown where the heals are)
    p = (t % 1.6) / 1.6
    y, x = np.mgrid[0:H, 0:W].astype(float)
    cx = -0.2 * W + p * 1.4 * W
    band = np.exp(-(((x - cx) - (y - H / 2) * 0.45) / (9 * S)) ** 2) * 0.55
    add(img, a0, b1, (0.85, 1.0, 0.88), band)
    edge(img, b1, light(OTHERS, 0.65), 0.6 + 0.35 * cos01(t, 1.6))
    if full:
        flare(img, b1, 0.7 + 0.3 * cos01(t, 1.6))


def look_E(img, t, a0, a1, b1, full):
    br = cos01(t, LOOP / 3)                              # ~2.1 s, as the dispel tint's
    heals(img, a0, a1, b1, tint=0.7 + 0.3 * br)
    add(img, a0, b1, (0.6, 1.0, 0.7), np.full((H, W), 0.10 * br))
    edge(img, b1, light(OTHERS, 0.7), 0.5 + 0.45 * br)
    if full:
        flare(img, b1, 0.55 + 0.45 * br)


LOOKS = [
    ("A", "today: motes drifting", look_A),
    ("B", "rising sparkles, twinkling in turn", look_B),
    ("C", "flowing light toward the full end", look_C),
    ("D", "glint sweep, lit leading edge", look_D),
    ("E", "breathing tint and edge, flare pulses", look_E),
]


# ------------------------------------------------------------------- the sheet
PAD, GAP, LABEL, TITLE = 24, 28, 22, 44
COLW = W + 8
ROWH = LABEL + H + 8 + 16
SHEET_W = PAD * 2 + COLW * 2 + GAP
SHEET_H = TITLE + PAD + ROWH * len(LOOKS) + 20

font_t = ImageFont.truetype(FONT, 22)
font_l = ImageFont.truetype(FONT, 15)
font_v = ImageFont.truetype(FONT, 26)
font_c = ImageFont.truetype(FONT, 13)


def text_shadowed(d, xy, s, font, fill):
    x, y = xy
    for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1)):
        d.text((x + ox, y + oy), s, font=font, fill=(0, 0, 0))
    d.text((x, y), s, font=font, fill=fill)


def bar_image(fn, t, full):
    img = np.broadcast_to(INK, (H, W, 3)).copy()
    hx = W * 0.6
    lay(img, 0, hx, HEALTH * SHADE, 1.0)
    if full:
        a1, b1 = W * 0.85, W
    else:
        a1, b1 = W * 0.75, W * 0.86
    fn(img, t, hx, a1, b1, full)
    return img


def frame(t):
    sheet = Image.new("RGB", (SHEET_W, SHEET_H), tuple(int(c * 255) for c in BG))
    d = ImageDraw.Draw(sheet)
    d.text((PAD, 14), "Incoming heals, animated: pick a letter", font=font_t, fill=(219, 184, 107))
    for col, head in enumerate(("a heal on its way", "a heal past full (the flare)")):
        d.text((PAD + col * (COLW + GAP), TITLE + 4), head, font=font_c, fill=(150, 135, 110))
    for i, (letter, name, fn) in enumerate(LOOKS):
        y0 = TITLE + PAD + i * ROWH
        d.text((PAD, y0), f"{letter}  {name}", font=font_l, fill=(219, 184, 107))
        for col, full in enumerate((False, True)):
            x0 = PAD + col * (COLW + GAP)
            by = y0 + LABEL
            d.rectangle([x0, by, x0 + W + 7, by + H + 7], outline=tuple(int(c * 255) for c in GOLD), width=2)
            img = bar_image(fn, t, full)
            sheet.paste(Image.fromarray(np.round(img * 255).astype(np.uint8), "RGB"), (x0 + 4, by + 4))
            text_shadowed(d, (x0 + 4 + int(W * 0.5) - 26, by + 4 + H // 2 - 15), "60%", font_v, (255, 255, 255))
    return sheet


def main():
    frames = [frame(i / FPS) for i in range(FRAMES)]
    # one palette for every frame (no flicker): from a strip of several frames
    probe = Image.new("RGB", (SHEET_W, SHEET_H * 4))
    for k in range(4):
        probe.paste(frames[k * FRAMES // 4], (0, SHEET_H * k))
    pal = probe.quantize(colors=255, method=Image.Quantize.MEDIANCUT)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    q[0].save(OUT, save_all=True, append_images=q[1:], duration=int(1000 / FPS), loop=0, optimize=False)
    # only what changes, frame to frame (the bars' art and text are still)
    subprocess.run(["magick", OUT, "-layers", "OptimizeTransparency", OUT], check=True)
    print(OUT, f"{SHEET_W}x{SHEET_H}", FRAMES, "frames")


if __name__ == "__main__":
    main()
