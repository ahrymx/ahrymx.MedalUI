#!/usr/bin/env python3
"""Mockups for the health bars' prediction and dispel art (2026-11-29, the
user's /plan: "more pretty heal, absorb, and dispel textures").

One sheet, art/bars/render/predict-mockups.png: each row one element in two
or three looks (A, B, C) on a console health bar (267x42 UI px, drawn at 2x)
at 60% health over the console's ink, the bar's own shading (media/bar.tga)
and its text over it. The user picks a letter per row; the picks are then
built (art/bars/gen_predict.py, console/predict.lua, console/auras.lua).

    python3 art/bars/mock_predict.py
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
MEDIA = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media")
FONT = os.path.join(MEDIA, "fonts", "MarcellusSC-Regular.ttf")
OUT = os.path.join(HERE, "render", "predict-mockups.png")

S = 2                       # screen pixels per UI pixel
W, H = 267 * S, 42 * S      # a console health bar
SS = 4                      # supersampling for drawn shapes
INK = np.array([0.07, 0.06, 0.05])
GOLD = np.array([0.86, 0.72, 0.42])
HEALTH = np.array([0.78, 0.61, 0.43]) * 0.8          # a warrior's tan, muted (ns.mute)
MINE = np.array([0.38, 0.80, 0.46])
OTHERS = np.array([0.22, 0.58, 0.34])
SHIELD = np.array([0.78, 0.88, 1.00])
HEAL_ABSORB = np.array([0.40, 0.04, 0.06])
DISPEL = {"Magic": (0.2, 0.6, 1.0), "Curse": (0.698, 0.0, 1.0),
          "Poison": (0.0, 0.82, 0.12), "Disease": (0.82, 0.38, 0.0)}

_shade = np.asarray(Image.open(os.path.join(MEDIA, "bar.tga")).convert("L").resize((1, H), Image.BILINEAR),
                    float)[:, 0] / 255.0
SHADE = _shade[:, None]     # the bar texture's vertical shading


# ------------------------------------------------------------- compositing
def over(img, x0, x1, rgb, alpha):
    """Lay colour rgb (3, or HxWx3) at alpha (scalar or HxW) over img's
    columns x0..x1."""
    x0, x1 = max(0, int(round(x0))), min(W, int(round(x1)))
    if x1 <= x0:
        return
    a = Alpha(alpha, x1 - x0)
    c = Colour(rgb, x1 - x0)
    seg = img[:, x0:x1]
    img[:, x0:x1] = seg * (1 - a[..., None]) + c * a[..., None]


def Alpha(alpha, n):
    """alpha as H x n: a number, a row (1 x m), or a block; padded at its end."""
    a = np.asarray(alpha, float)
    if a.ndim < 2:
        return np.broadcast_to(a, (H, n))
    a = a[:, :n]
    if a.shape[1] < n:
        a = np.pad(a, ((0, 0), (0, n - a.shape[1])), mode="edge")
    return np.broadcast_to(a, (H, n))


def Colour(rgb, n):
    """rgb as H x n x 3: a colour, a column of colours (H x 3), or a block."""
    c = np.asarray(rgb, float)
    if c.ndim == 1:
        return np.broadcast_to(c, (H, n, 3))
    if c.ndim == 2:
        return np.broadcast_to(c[:, None, :], (H, n, 3))
    return c[:, :n]


def add(img, x0, x1, rgb, alpha):
    x0, x1 = max(0, int(round(x0))), min(W, int(round(x1)))
    if x1 <= x0:
        return
    a = Alpha(alpha, x1 - x0)
    img[:, x0:x1] = np.clip(img[:, x0:x1] + Colour(rgb, x1 - x0) * a[..., None], 0, 1)


def bar(health=0.6):
    img = np.broadcast_to(INK, (H, W, 3)).copy()
    over(img, 0, W * health, HEALTH * SHADE, 1.0)
    return img


def tiled(tile, x0, x1):
    """A tile (alpha, screen px) repeated from the bar's left: still, the
    fill moving under it (the clip-frame build)."""
    th, tw = tile.shape
    reps = (H // th + 1, W // tw + 1)
    full = np.tile(tile, reps)[:H, :W]
    return full[:, int(round(x0)):int(round(x1))]


def shapes(tw, th, draw_fn):
    """An alpha tile drawn with PIL at SS x and brought down: tw, th in
    screen px. draw_fn(draw, k) draws in white with k the scale."""
    im = Image.new("L", (tw * SS, th * SS), 0)
    draw_fn(ImageDraw.Draw(im), SS)
    return np.asarray(im.resize((tw, th), Image.LANCZOS), float) / 255.0


def wrap_draw(draw, k, tw, th, fn):
    """fn(dx, dy) drawn at the 9 wrapped offsets: a seamless tile."""
    for ox in (-tw, 0, tw):
        for oy in (-th, 0, th):
            fn(ox * k, oy * k)


# ------------------------------------------------------------------ the looks
def edge_line(img, x, rgb, alpha=0.95, width=1):
    over(img, x - width * S / 2, x + width * S / 2, rgb, alpha)


# 1. heals
def heals_A(img, a0, a1, b1):
    for x0, x1, c in ((a0, a1, MINE), (a1, b1, OTHERS)):
        sheen = np.linspace(1.18, 0.82, H)[:, None]
        over(img, x0, x1, np.clip(c * SHADE * sheen, 0, 1), 0.85)
    edge_line(img, b1, np.clip(OTHERS * 1.6 + 0.15, 0, 1))
    edge_line(img, a1, np.clip(MINE * 1.25 + 0.2, 0, 1), 0.8)


def heals_B(img, a0, a1, b1):
    y = np.linspace(0, 1, H)[:, None]
    for x0, x1, c in ((a0, a1, MINE), (a1, b1, OTHERS)):
        body = c * (0.95 - 0.35 * y)                         # deeper at the foot
        over(img, x0, x1, body, 0.8)
        band = np.exp(-((y - 0.22) / 0.09) ** 2) * 0.45     # the glass's highlight
        add(img, x0, x1, (1, 1, 1), np.broadcast_to(band, (H, int(round(x1)) - int(round(x0)))))
    # a rounded meniscus at the leading end
    xs = np.arange(int(b1) - 4 * S, int(b1) + 1)
    for x in xs:
        t = (x - xs[0]) / max(1, len(xs) - 1)
        a = np.clip(1 - np.abs(np.linspace(-1, 1, H)) ** 2 * (1 - t), 0, 1)[:, None] * 0.35 * t
        add(img, x, x + 1, (0.8, 1, 0.85), a)


def motes_tile():
    tw = th = 24 * S
    rng = np.random.default_rng(7)
    pts = [(rng.uniform(0, tw), rng.uniform(0, th), rng.uniform(0.6, 1.6)) for _ in range(9)]

    def draw(d, k):
        def fn(ox, oy):
            for x, y, r in pts:
                rr = r * S * k
                d.ellipse([x * k + ox - rr, y * k + oy - rr, x * k + ox + rr, y * k + oy + rr], fill=255)
        wrap_draw(d, k, tw, th, fn)
    a = shapes(tw, th, draw)
    glow = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(S * 1.5)),
                      float) / 255
    return np.clip(a + glow * 1.2, 0, 1)


MOTES = None


def heals_C(img, a0, a1, b1):
    global MOTES
    if MOTES is None:
        MOTES = motes_tile()
    for x0, x1, c in ((a0, a1, MINE), (a1, b1, OTHERS)):
        over(img, x0, x1, c * SHADE, 0.7)
        add(img, x0, x1, np.clip(c + 0.5, 0, 1), tiled(MOTES, x0, x1) * 0.55)


# 2. overheal at the full end (W)
def flare_A(img):
    x = np.arange(W - 16 * S, W)
    t = (x - x[0]) / (len(x) - 1)
    add(img, x[0], W, (0.45, 1.0, 0.55), np.broadcast_to(t ** 2 * 0.75, (H, len(x))))
    edge_line(img, W - 1.5 * S, GOLD * 1.15, 1.0, 2)


def flare_B(img):
    yy, xx = np.mgrid[0:H, 0:28 * S]
    dx = (28 * S - xx) / (28 * S)
    dy = (yy - H / 2) / (H / 2)
    a = np.clip(1 - np.sqrt(dx ** 2 * 1.0 + (dy * 0.55) ** 2), 0, 1) ** 1.6
    add(img, W - 28 * S, W, (0.5, 1.0, 0.6), a * 0.9)


def flare_C(img):
    flare_B_soft = 0.55
    yy, xx = np.mgrid[0:H, 0:20 * S]
    dx = (20 * S - xx) / (20 * S)
    add(img, W - 20 * S, W, (0.5, 1.0, 0.6), np.clip(1 - dx, 0, 1) ** 2 * flare_B_soft)

    def draw(d, k):
        cx, cy, r = (W - 9 * S) * k, H / 2 * k, 7 * S * k
        for off in (0, 6 * S * k):
            d.line([(cx - r * 0.6 - off, cy - r), (cx + r * 0.3 - off, cy), (cx - r * 0.6 - off, cy + r)],
                   fill=255 if off == 0 else 140, width=int(2.2 * S * k))
    a = shapes(W, H, draw)
    over(img, 0, W, np.array([0.92, 1.0, 0.85]), a * 0.95)


# 3. shields (back from the full end, 25% of the bar)
def hatch(period, band, tw=None):
    tw = tw or period * 4
    n = tw * SS
    y, x = np.mgrid[0:n, 0:n] / SS
    on = (((x + y) % period) < band).astype(float)
    return on.reshape(tw, SS, tw, SS).mean(axis=(1, 3))


def shield_A(img, x0):
    over(img, x0, W, SHIELD, 0.16)
    t = hatch(5 * S, 1.2 * S, 20 * S)
    over(img, x0, W, np.array([1.0, 0.94, 0.78]), tiled(t, x0, W) * 0.6)
    edge_line(img, x0, np.array([1.0, 0.92, 0.7]), 0.7)


def hex_tile():
    r = 5 * S
    tw, th = int(round(3 * r)), int(round(math.sqrt(3) * r))

    def draw(d, k):
        def fn(ox, oy):
            for cx, cy in ((0, 0), (1.5 * r, th / 2), (3 * r, 0), (0, th), (3 * r, th), (1.5 * r, -th / 2),
                           (1.5 * r, 1.5 * th)):
                pts = [((cx + r * math.cos(math.radians(60 * i))) * k + ox,
                        (cy + r * math.sin(math.radians(60 * i))) * k + oy) for i in range(7)]
                d.line(pts, fill=255, width=max(1, int(0.9 * S * k)))
        wrap_draw(d, k, tw, th, fn)
    return shapes(tw, th, draw)


def shield_B(img, x0):
    over(img, x0, W, SHIELD, 0.2)
    over(img, x0, W, np.array([0.9, 0.96, 1.0]), tiled(hex_tile(), x0, W) * 0.55)


def shield_C(img, x0):
    t = hatch(8 * S, 3 * S, 16 * S)
    n = W - int(round(x0))
    ramp = np.linspace(1.0, 0.45, n)[None, :]           # brightest at its leading (inner) end
    over(img, x0, W, SHIELD, 0.22 * ramp)
    add(img, x0, W, np.array([0.8, 0.9, 1.0]), tiled(t, x0, W) * 0.38 * ramp)
    edge_line(img, x0, np.array([0.9, 0.97, 1.0]), 0.95)


# 4. heal absorbs (back from the health's end over it: 15%)
def heal_absorb_A(img, x0, x1):
    over(img, x0, x1, HEAL_ABSORB, 0.78)
    t = np.maximum(hatch(4 * S, 0.9 * S, 16 * S), np.fliplr(hatch(4 * S, 0.9 * S, 16 * S)))
    over(img, x0, x1, np.array([0.08, 0.0, 0.01]), tiled(t, x0, x1) * 0.55)


def veins_tile():
    tw, th = 48 * S, H
    rng = np.random.default_rng(3)

    def draw(d, k):
        def fn(ox, oy):
            for _ in range(5):
                x, y = rng.uniform(0, tw), rng.uniform(0, th)
                pts = [(x * k + ox, y * k + oy)]
                for _ in range(7):
                    x += rng.uniform(1, 7) * S
                    y += rng.uniform(-4, 4) * S
                    pts.append((x * k + ox, y * k + oy))
                d.line(pts, fill=255, width=max(1, int(0.9 * S * k)))
        state = rng.bit_generator.state
        for ox in (-tw, 0, tw):
            rng.bit_generator.state = state
            fn(ox * k, 0)
    return shapes(tw, th, draw)


def heal_absorb_B(img, x0, x1):
    over(img, x0, x1, HEAL_ABSORB * 0.8, 0.82)
    add(img, x0, x1, np.array([0.75, 0.12, 0.12]), tiled(veins_tile(), x0, x1) * 0.8)


def heal_absorb_C(img, x0, x1):
    y = np.linspace(0, 1, H)[:, None]
    over(img, x0, x1, HEAL_ABSORB * (1.1 - 0.4 * y), 0.85)
    edge_line(img, x0, np.array([1.0, 0.3, 0.3]), 0.95)


# 5. dispels: the type's tint over the health, then its pattern
def sparkle_tile():
    tw = th = 22 * S
    pts = [(5, 6, 3.2), (15, 14, 2.4), (17, 4, 1.6), (7, 17, 1.8)]

    def draw(d, k):
        def fn(ox, oy):
            for x, y, r in pts:
                cx, cy, rr = x * S * k + ox, y * S * k + oy, r * S * k
                w = rr * 0.22
                d.polygon([(cx, cy - rr), (cx + w, cy - w), (cx + rr, cy), (cx + w, cy + w),
                           (cx, cy + rr), (cx - w, cy + w), (cx - rr, cy), (cx - w, cy - w)], fill=255)
        wrap_draw(d, k, tw, th, fn)
    return shapes(tw, th, draw)


def rune_tile():
    tw, th = 26 * S, 21 * S
    # three rune-like glyphs: strokes in a 6x9 box each
    glyphs = [
        [((0, 0), (0, 9)), ((0, 2), (4, 0)), ((0, 5), (4, 3))],             # F-like
        [((2, 0), (2, 9)), ((0, 3), (4, 6)), ((4, 3), (0, 6))],             # crossed staff
        [((0, 9), (2, 0)), ((2, 0), (4, 9)), ((1, 5), (3, 5))],             # A-like
    ]
    at = [(3, 2), (13, 11), (19, 1)]

    def draw(d, k):
        def fn(ox, oy):
            for g, (gx, gy) in zip(glyphs, at):
                for (x0, y0), (x1, y1) in g:
                    d.line([((gx + x0 * 0.8) * S * k + ox, (gy + y0 * 0.8) * S * k + oy),
                            ((gx + x1 * 0.8) * S * k + ox, (gy + y1 * 0.8) * S * k + oy)],
                           fill=255, width=max(1, int(0.8 * S * k)))
        wrap_draw(d, k, tw, th, fn)
    return shapes(tw, th, draw)


def drop_tile():
    tw, th = 20 * S, 21 * S
    at = [(5, 4, 1.0), (15, 13, 0.8), (4, 15, 0.6)]

    def draw(d, k):
        def fn(ox, oy):
            for x, y, s in at:
                r = 2.4 * s * S * k
                cx, cy = x * S * k + ox, y * S * k + oy
                d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
                d.polygon([(cx - r * 0.9, cy - r * 0.35), (cx, cy - r * 2.6), (cx + r * 0.9, cy - r * 0.35)],
                          fill=255)
        wrap_draw(d, k, tw, th, fn)
    return shapes(tw, th, draw)


def spot_tile():
    tw, th = 24 * S, 21 * S
    rng = np.random.default_rng(11)
    at = [(rng.uniform(0, 24), rng.uniform(0, 21), rng.uniform(0.8, 2.6)) for _ in range(7)]

    def draw(d, k):
        def fn(ox, oy):
            for x, y, r in at:
                rr = r * S * k
                cx, cy = x * S * k + ox, y * S * k + oy
                d.ellipse([cx - rr, cy - rr * 0.85, cx + rr, cy + rr * 0.85], fill=255)
        wrap_draw(d, k, tw, th, fn)
    a = shapes(tw, th, draw)
    return np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(S * 0.6)),
                      float) / 255


PATTERNS = {"Magic": sparkle_tile, "Curse": rune_tile, "Poison": drop_tile, "Disease": spot_tile}


def dispel(img, kind, strength, health=0.6):
    c = np.array(DISPEL[kind])
    over(img, 0, W * health, c * SHADE, 0.9)
    t = tiled(PATTERNS[kind](), 0, W * health)
    light = np.clip(c * 0.4 + 0.6, 0, 1)
    over(img, 0, W * health, light, t * strength)


# --------------------------------------------------------------- the sheet
def text(img, s="60%"):
    im = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, 13 * S)
    w = d.textlength(s, font=f)
    x, y = (W - w) / 2, H / 2 - 9 * S
    d.text((x + S, y + S), s, font=f, fill=(0, 0, 0))
    d.text((x, y), s, font=f, fill=(255, 255, 255))
    return im


def framed(im):
    """The bar in a thin gold window, as the console shows it."""
    pad = 3 * S
    out = Image.new("RGB", (W + pad * 2, H + pad * 2), tuple(int(v * 255) for v in INK * 0.6))
    d = ImageDraw.Draw(out)
    d.rectangle([0, 0, W + pad * 2 - 1, H + pad * 2 - 1], outline=tuple(int(v * 255) for v in GOLD), width=S)
    out.paste(im, (pad, pad))
    return out


def sheet():
    a0, a1, b1 = W * 0.6, W * 0.8, W * 0.9
    rows = []

    def look(fn):
        img = bar()
        fn(img)
        return framed(text(img))

    rows.append(("1  Incoming heals (yours, then others')", [
        ("A  sheen, bright leading edge", look(lambda i: heals_A(i, a0, a1, b1))),
        ("B  glass vial, highlight band", look(lambda i: heals_B(i, a0, a1, b1))),
        ("C  drifting motes", look(lambda i: heals_C(i, a0, a1, b1)))]))

    def over_full(fn_heal, fn_flare):
        def f(i):
            fn_heal(i, W * 0.6, W * 0.85, W)
            fn_flare(i)
        return f
    rows.append(("2  Overheal at the full end (a heal past full)", [
        ("A  gilt rim and green bloom", look(over_full(heals_A, flare_A))),
        ("B  soft round bloom", look(over_full(heals_A, flare_B))),
        ("C  chevrons and bloom", look(over_full(heals_A, flare_C)))]))
    rows.append(("3  Damage shield (back from the full end)", [
        ("A  fine gilt hatching", look(lambda i: shield_A(i, W * 0.75))),
        ("B  honeycomb", look(lambda i: shield_B(i, W * 0.75))),
        ("C  shimmer stripes, bright edge", look(lambda i: shield_C(i, W * 0.75)))]))
    rows.append(("4  Heal absorb (back over the health)", [
        ("A  crimson crosshatch", look(lambda i: heal_absorb_A(i, W * 0.45, W * 0.6))),
        ("B  dark veins", look(lambda i: heal_absorb_B(i, W * 0.45, W * 0.6))),
        ("C  deep red, bright edge", look(lambda i: heal_absorb_C(i, W * 0.45, W * 0.6)))]))
    for strength, name in ((0.22, "A  faint"), (0.45, "B  bold")):
        rows.append(("5%s  Dispel: tint and pattern, %s" % (name[0], name[3:]), [
            ("%s  %s" % (k, {"Magic": "sparkles", "Curse": "runes", "Poison": "drops", "Disease": "spots"}[k]),
             look(lambda i, k=k, s=strength: dispel(i, k, s))) for k in DISPEL]))
    rows.append(("6  Together: 1A, 2A, 3A, 4A, 5A (Magic)", [
        ("heal, shield", look(lambda i: (heals_A(i, a0, a1, b1), shield_A(i, W * 0.9)))),
        ("overheal, heal absorb", look(lambda i: (heal_absorb_A(i, W * 0.45, W * 0.6),
                                                   over_full(heals_A, flare_A)(i)))),
        ("dispel, heal, shield", look(lambda i: (dispel(i, "Magic", 0.22), heals_A(i, a0, a1, b1),
                                                  shield_A(i, W * 0.9)))),
        ("before (today's flat look)", look(lambda i: (over(i, a0, a1, MINE * SHADE, 0.85),
                                                        over(i, a1, b1, OTHERS * SHADE, 0.85))))]))

    # the built art (media/*.tga, as gen_predict.py drew it) with the code's
    # colours and alphas (console/predict.lua, console/auras.lua)
    def built(name, ui):
        im = Image.open(os.path.join(MEDIA, name + ".tga")).convert("RGBA")
        return np.asarray(im.resize((ui * S, ui * S), Image.LANCZOS), float)[..., 3] / 255.0

    def built_heals(i, b0, b1, c1, flare=False):
        motes = built("predict-motes", 32)
        for x0, x1, c in ((b0, b1, MINE), (b1, c1, OTHERS)):
            over(i, x0, x1, c * SHADE, 0.70)
            add(i, x0, x1, np.clip(c + 0.5, 0, 1), tiled(motes, x0, x1) * 0.55)
        if flare:
            fl = np.asarray(Image.open(os.path.join(MEDIA, "predict-overheal.tga")).convert("RGBA")
                            .resize((16 * S, H), Image.LANCZOS), float) / 255.0
            add(i, W - 16 * S, W, fl[..., :3], fl[..., 3])

    def built_shield(i, x0):
        n = W - int(round(x0))
        ramp = np.linspace(0.24, 0.11, n)[None, :]
        over(i, x0, W, SHIELD, ramp)
        add(i, x0, W, np.array([0.8, 0.9, 1.0]), tiled(built("predict-shield", 16), x0, W) * 0.38)
        edge_line(i, x0 + S / 2, np.array([0.9, 0.97, 1.0]), 0.95)

    def built_absorb(i, x0, x1):
        over(i, x0, x1, HEAL_ABSORB * SHADE, 0.78)
        over(i, x0, x1, np.array([1.0, 0.92, 0.70]), tiled(built("predict-healabsorb", 16), x0, x1) * 0.55)

    def built_dispel(i, kind):
        c = np.array(DISPEL[kind])
        over(i, 0, W * 0.6, c * SHADE, 0.9)
        over(i, 0, W * 0.6, np.clip(c * 0.4 + 0.6, 0, 1), tiled(built("dispel-" + kind.lower(), 24), 0, W * 0.6)
             * 0.45)

    rows.append(("Built: your picks, from the shipped textures", [
        ("heals (drifting in game)", look(lambda i: built_heals(i, a0, a1, b1))),
        ("past full: the flare", look(lambda i: built_heals(i, W * 0.6, W * 0.85, W, True))),
        ("shield", look(lambda i: built_shield(i, W * 0.75))),
        ("heal absorb, white gold", look(lambda i: built_absorb(i, W * 0.45, W * 0.6)))]))
    rows.append(("Built: dispels", [(k, look(lambda i, k=k: built_dispel(i, k))) for k in DISPEL]))

    cw = W + 6 * S
    cols = max(len(r[1]) for r in rows)
    gap, head, cap = 14 * S, 18 * S, 12 * S
    sw = cols * cw + (cols + 1) * gap
    sh = sum(head + cap + cw * 0 + (H + 6 * S) + gap for _ in rows) + gap * 2 + 30 * S
    out = Image.new("RGB", (sw, sh), (24, 20, 16))
    d = ImageDraw.Draw(out)
    fh, fc = ImageFont.truetype(FONT, 11 * S), ImageFont.truetype(FONT, 8 * S)
    d.text((gap, gap), "Health bar art: pick one letter per row", font=ImageFont.truetype(FONT, 13 * S),
           fill=tuple(int(v * 255) for v in GOLD))
    y = gap + 22 * S
    for title, looks in rows:
        d.text((gap, y), title, font=fh, fill=(230, 214, 170))
        y += head
        for i, (cap_text, im) in enumerate(looks):
            x = gap + i * (cw + gap)
            d.text((x, y), cap_text, font=fc, fill=(170, 160, 140))
            out.paste(im, (x, y + cap))
        y += cap + H + 6 * S + gap
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT)
    return OUT


if __name__ == "__main__":
    print(sheet())
