#!/usr/bin/env python3
"""Unbound bar 1's plate (2026-11-29, the user's pick "engraved"): a dark
hammered-bronze plate inside a moulded gold rim, round the buttons and their
two strips, its top curving down at each end into a low ledge the gryphons
stand on. Every piece on it is seated: each button in a socket cut into the
plate, the strips in rounded grooves, the drawer and the page stepper in
sockets of their own floored with the plate's bronze, darker. No ornament.

    python3 art/bars/gen_plate.py

Writes under media/bar/ (bars/free.lua lays them out):

  plate.tga, 256x256: the LEFT end in columns (the right end is the same
  art mirrored by texture coordinates):

    x   0.. 64  the cap: the ledge's rounded end, under a gryphon's tail
    x  64.. 80  the ledge: one column, stretched to the gryphon's width
    x  80..240  the curve: the ledge rising to the plate's full height
    x 240..256  the body: one column, stretched across the buttons

  The plate's shape fills rows TOP..BOT (224 rows: its height P in the
  game); the 16 rows above and below hold its shadow. The ledge is LEDGE
  rows high. Its face is hammered only where the art is not stretched: the
  body column is the rim alone (its face clear), and the face from FADE_A to
  FADE_B fades out, over plate-face.

  plate-face.tga, 256x256: the face, tiling across. Its rows are the plate's
  TOP..BOT; its columns, TILE of the plate's own, from column FADE_A on: laid
  from there, it carries on the left end's face unbroken.

  (2026-11-29, the user's pick "B") round the pieces, the Reticule
  console's band (media/console-solo.tga): flat olive bronze, a pale gold
  hairline each side, corners cut at 45 degrees; the pieces in near-black
  cells with a hairline.
  tray.tga: the band under the drawer, the buttons and the stepper, in
  three pieces (left end, body column, right end mirrored).
  socket.tga: a button's cell, SOCK_PAD round its square.
  seat-drawer.tga, seat-pager.tga: the drawer's and the stepper's cells,
  SEAT_PAD round their boxes.
  groove.tga, groove-sink.tga: a strip's band and its dark in three pieces
  (as the tray's), and the hairline round the strip, laid over its fill.
  glass.tga: the cast bar's glass, laid over it: light along its top, shade
  under it (the same down every column).
  fill-cap.tga: the corners a strip's cut ends take off its fill, in the
  groove's dark, a hairline along each cut, laid over the fill's ends.
  key-up/-down(-pushed), key-highlight: the stepper's two keys, flush with
  its box's left side, meeting at one seam; the chevrons on them.
  toolkit-glyph(-pushed): the drawer's toolkit without its disc.

bars/free.lua reads these numbers (PLATE_*, SOCK_*, SEAT_*, TRAY_*, GROOVE_*):
change both together.
"""
import math
import os
import subprocess

import cv2
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media", "bar")

S = 4                       # supersampling
W, H = 256, 256
TOP, BOT = 16, 240          # the plate's rows
LEDGE = 30                  # the ledge's height, from BOT up: its top level with the XP bar
CAP_L = 12                  # where the cap's rounded end starts
CURVE_A, CURVE_B = 96, 204  # the curve: from the ledge (A) to the full top (B)
R = 10                      # the cap's corner radius (at most LEDGE / 2)
LEDGE_RIM = 0.42            # the ledge's rim, of the body's width
FADE_A, FADE_B = 208, 236   # the left end's face fades out over plate-face
TILE = 256                  # plate-face's period, in the plate's columns
UA = 224 / 74               # the plate's rows per game unit, at bar 1's default height

# the stepper's box and its keys, in game units
BOX_W, BOX_H, KEY_W, BOX_R = 38, 32, 15, 5
DRAWER = 32
SOCK_PAD, SEAT_PAD = 1, 1

GOLD = [(0.0, (40, 24, 8)), (0.3, (104, 70, 26)), (0.52, (170, 126, 56)), (0.7, (214, 170, 86)),
        (0.85, (240, 206, 128)), (1.0, (255, 246, 210))]
LIGHT = np.array([-0.35, -0.8, 0.75])
LIGHT = LIGHT / np.linalg.norm(LIGHT)
MEDIA = OUT


# ------------------------------------------------------------ helpers
def cubic(p0, p1, p2, p3, n=48):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append((u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
                    u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]))
    return out


def arc(cx, cy, r, a0, a1, n=16):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def shape():
    """the left end's outline; its right side runs off the image's edge"""
    nt = BOT - LEDGE
    d = CURVE_B - CURVE_A
    pts = arc(CAP_L + R, nt + R, R, 180, 270)
    pts += cubic((CURVE_A, nt), (CURVE_A + d * 0.55, nt), (CURVE_A + d * 0.45, TOP), (CURVE_B, TOP))
    pts += [(W + 40, TOP), (W + 40, BOT)]
    pts += arc(CAP_L + R, BOT - R, R, 90, 180)
    return pts


def poly(pts, w, h):
    m = Image.new("L", (w * S, h * S), 0)
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in pts], fill=255)
    return m.resize((w, h), Image.LANCZOS)


def rrect(w, h, box, r):
    """a rounded rectangle (l, t, r, b, in pixels) as a mask of w x h"""
    m = Image.new("L", (w * S, h * S), 0)
    l, t, rr, b = box
    ImageDraw.Draw(m).rounded_rectangle((l * S, t * S, rr * S - 1, b * S - 1), radius=max(0, r * S), fill=255)
    return m.resize((w, h), Image.LANCZOS)


def flat(rgba, w, h):
    return Image.new("RGBA", (w, h), rgba)


def paint(img, m, layer):
    layer = layer.copy()
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), m))
    img.alpha_composite(layer)


def shift(m, dx, dy):
    out = Image.new("L", m.size, 0)
    out.paste(m, (int(round(dx)), int(round(dy))))
    return out


def inner(img, m, dy, blur, alpha, rgb=(0, 0, 0)):
    """a shadow (or glow) inside m, cast from its edge moved dy"""
    w, h = img.size
    sh = shift(ImageChops.invert(m), 0, dy)
    if dy > 0:
        sh.paste(255, (0, 0, w, int(round(dy))))
    elif dy < 0:
        sh.paste(255, (0, h + int(round(dy)), w, h))
    sh = ImageChops.multiply(sh.filter(ImageFilter.GaussianBlur(blur)), m).point(lambda v: int(v * alpha / 255))
    layer = flat(rgb + (0,), w, h)
    layer.putalpha(sh)
    img.alpha_composite(layer)


def periodic_noise(h, w, sigma, seed):
    """noise that tiles across its width (and height): blurred by FFT, so it wraps"""
    rnd = np.random.default_rng(seed).normal(0, 1, (h, w))
    fy, fx = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None, :]
    k = np.exp(-2 * (math.pi ** 2) * (sigma ** 2) * (fx ** 2 + fy ** 2))
    n = np.real(np.fft.ifft2(np.fft.fft2(rnd) * k))
    return (n - n.mean()) / (n.std() + 1e-9)


def ramp(t, stops):
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,), np.float32)
    xs = [s[0] for s in stops]
    for c in range(3):
        out[..., c] = np.interp(t, xs, [s[1][c] for s in stops])
    return out


def to_tga(img, name):
    path = os.path.join(OUT, name + ".tga")
    img.save(os.path.join(HERE, "render", name + ".png"))
    tmp = path + ".png"
    img.save(tmp)
    subprocess.run(["magick", tmp, "-define", "tga:compression=none", "-depth", "8",
                    "-type", "TrueColorAlpha", path], check=True)
    os.remove(tmp)


# ------------------------------------------------------------ the face
def hammered(h, w, ua, seed=1):
    """hammered dark bronze, h x w at ua pixels a game unit, tiling across:
    (its colour before the light, the dents' light)"""
    big = periodic_noise(h, w, 9 * ua, seed)
    mid = periodic_noise(h, w, 2.2 * ua, seed + 1)
    fine = periodic_noise(h, w, 0.5 * ua, seed + 2)
    rng = np.random.default_rng(seed + 6)
    dent = np.zeros((h, w), np.float32)
    for _ in range(int(w * h / (ua * ua) / 22)):
        cx, cy = rng.uniform(0, w), rng.uniform(0, h)
        r = rng.uniform(2.2, 4.0) * ua
        x0, x1 = int(cx - 2 * r), int(cx + 2 * r)
        y0, y1 = max(0, int(cy - 2 * r)), min(h, int(cy + 2 * r))
        cols = np.arange(x0, x1) % w
        dx = (np.arange(x0, x1) - cx)[None, :]
        dy = (np.arange(y0, y1) - cy)[:, None]
        dent[y0:y1][:, cols] -= np.exp(-(dx * dx + dy * dy) / (r * r)) * rng.uniform(0.6, 1.0)
    by, bx = np.gradient(dent * ua)
    hammer = np.clip(-(bx * LIGHT[0] + by * LIGHT[1]) * 0.9 * 3 / ua, -1, 1)
    base = ramp(0.5 + big * 0.16 + mid * 0.05, [(0, (17, 15, 12)), (0.5, (33, 27, 20)), (1, (48, 37, 25))])
    patina = np.clip(-big - 0.6, 0, 1)[..., None] * np.array([-4, 6, 4], np.float32)
    return base + patina, hammer, fine


def lit_face(colour, hammer, fine, light):
    """the face under its light (1 at the plate's middle), the dents lit"""
    face = colour * light[..., None] * (1 + hammer[..., None] * 0.45) * (1 + fine[..., None] * 0.06)
    face += np.clip(hammer, 0, 1)[..., None] ** 2 * np.array([26, 20, 12], np.float32) * light[..., None]
    return face


def plate_light(rows):
    """warmer at the plate's top, deep at its foot"""
    v = np.clip((rows - TOP) / (BOT - TOP), 0, 1)
    return 1.18 - 0.42 * v


def rim_ao(dist):
    """the face darkening in toward the rim, the moulding over it"""
    return 0.55 + 0.45 * np.clip((dist - 4.9) / 4.0, 0, 1)


# the face's field, over the plate's rows and one period of columns from
# FADE_A: the plate's left end and plate-face both read it
FIELD = hammered(H, TILE, UA)


def field_cols(cols):
    colour, hammer, fine = FIELD
    k = np.asarray(cols) % TILE
    return colour[:, k], hammer[:, k], fine[:, k]


# ------------------------------------------------------------ the plate
def plate():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m = poly(shape(), W, H)
    mask = np.array(m).astype(np.float32) / 255
    inside = (mask > 0.5).astype(np.uint8)
    dist = cv2.distanceTransform(inside, cv2.DIST_L2, 5).astype(np.float32) / UA
    dist = cv2.GaussianBlur(dist, (0, 0), 0.6)
    gy, gx = np.gradient(dist)
    gl = np.sqrt(gx ** 2 + gy ** 2) + 1e-6
    nx_in, ny_in = gx / gl, gy / gl
    # (2026-11-29, the user's: the lips under the gryphons too border heavy)
    # the plate's foot is a fine bead, the ledge's face showing: below the
    # ledge's top the rim reads its distance in from the edge as though it
    # were LEDGE_RIM as wide, the full moulding coming back up the curve
    rows = np.arange(H, dtype=np.float32)
    t = np.clip((BOT - LEDGE - 4 - rows) / 36, 0, 1)
    dist = dist / (LEDGE_RIM + (1 - LEDGE_RIM) * t * t * (3 - 2 * t))[:, None]

    # its shadow on what is under it, down and soft: outside it only (the
    # body column's face is clear, for plate-face under it)
    sh = shift(m, 0, 6).filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * 0.8))
    sh = ImageChops.multiply(sh, ImageChops.invert(m))
    layer = flat((0, 0, 0, 0), W, H)
    layer.putalpha(sh)
    img.alpha_composite(layer)

    # the face: the field from FADE_A's phase, under the plate's light and
    # its rim's shade; the ledge's stretched column plain
    colour, hammer, fine = field_cols(np.arange(W) - FADE_A)
    light = np.repeat(plate_light(np.arange(H, dtype=np.float32))[:, None], W, axis=1)
    face = lit_face(colour, hammer, fine, light)
    plain = lit_face(colour.mean(axis=1, keepdims=True).repeat(W, axis=1), np.zeros_like(hammer),
                     np.zeros_like(fine), light)
    face[:, 64:80] = plain[:, 64:80]
    face *= rim_ao(dist)[..., None]

    # the rim: a rounded gold moulding, a small groove, an inner fillet
    def bead(d0, d1):
        t = np.clip((dist - d0) / (d1 - d0), 0, 1)
        on = ((dist >= d0) & (dist < d1)).astype(np.float32)
        slope = -np.cos(math.pi * t) * (math.pi / (d1 - d0)) * 0.55
        nx, ny, nz = -slope * nx_in, -slope * ny_in, np.ones_like(dist)
        nl = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2)
        lam = (nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]) / nl
        return on, lam, np.clip(lam, 0, 1) ** 28
    brushed = field_cols(np.arange(W))[2] * 0.04
    rim = np.zeros((H, W, 3), np.float32)
    cover = np.zeros((H, W), np.float32)
    for d0, d1, gain in ((0.0, 3.4, 1.0), (4.0, 4.9, 0.8)):
        on, lam, spec = bead(d0, d1)
        rim += (ramp((lam - 0.15) * gain * 1.15 + brushed, GOLD) + spec[..., None] * 90) * on[..., None]
        cover += on
    groove = ((dist >= 3.4) & (dist < 4.0)).astype(np.float32)
    rim += np.array([10, 7, 4], np.float32) * groove[..., None]
    cover = np.clip(cover + groove, 0, 1)

    # the face fades out from FADE_A to FADE_B, over plate-face (the rim stays)
    fade = np.clip((FADE_B - np.arange(W)) / (FADE_B - FADE_A), 0, 1)[None, :]
    keep = np.maximum(cover, fade) * mask
    rgb = np.clip(face * (1 - cover[..., None]) + rim, 0, 255)
    rgb = np.where(cover[..., None] > 0, rgb, np.clip(face, 0, 255))
    top = np.dstack([rgb, keep * 255]).astype(np.uint8)
    img.alpha_composite(Image.fromarray(top, "RGBA"))
    # a dark hairline just outside, seating the plate on what is under it
    edge = ImageChops.subtract(m.filter(ImageFilter.MaxFilter(3)), m)
    paint(img, edge, flat((6, 4, 2, 200), W, H))
    # the columns that stretch must be the same down their width: copy
    # each one's middle across it
    a = np.array(img)
    for x0, x1 in ((64, 80), (240, 256)):
        a[:, x0:x1] = a[:, (x0 + x1) // 2][:, None]
    return Image.fromarray(a, "RGBA")


def plate_face():
    """the face's period: the plate's rows TOP..BOT, its columns from FADE_A"""
    colour, hammer, fine = FIELD
    rows = np.arange(H, dtype=np.float32)
    light = np.repeat(plate_light(rows)[:, None], TILE, axis=1)
    face = lit_face(colour, hammer, fine, light)
    dist = np.minimum(rows - TOP, BOT - rows) / UA
    face *= rim_ao(dist)[:, None, None]
    img = Image.fromarray(np.clip(face[TOP:BOT], 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    return img.resize((TILE, 256), Image.LANCZOS)


# ------------------------------------------------------------ the cells
# (2026-11-29, the user's pick "B": the Reticule console's band round the
# pieces) the console's language (media/console-solo.tga): a flat
# olive-bronze band lit a little from the top, a pale gold hairline on each
# edge, corners cut at 45 degrees; what sits in it in a near-black cell
BAND_T, BAND_B = (74, 64, 39), (50, 43, 26)
HAIR = (160, 144, 98)
INK = (16, 13, 10)
HAIRLINE = 0.4              # a hairline's width, in game units


def octo(box, c, sx, sy):
    """a box (l, t, r, b, in game units) with corners cut c across, in
    pixels at sx, sy a unit; a side past the image runs square"""
    l, t, r, b = box
    return [((l + c) * sx, t * sy), (l * sx, (t + c) * sy), (l * sx, (b - c) * sy), ((l + c) * sx, b * sy),
            ((r - c) * sx, b * sy), (r * sx, (b - c) * sy), (r * sx, (t + c) * sy), ((r - c) * sx, t * sy)]


def octo_mask(w, h, pts):
    m = Image.new("L", (w * S, h * S), 0)
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in pts], fill=255)
    return m.resize((w, h), Image.LANCZOS)


def hairline(w, h, pts, ua, alpha=255):
    """the outline of pts, HAIRLINE wide, inside it"""
    m = Image.new("L", (w * S, h * S), 0)
    d = ImageDraw.Draw(m)
    big = [(x * S, y * S) for x, y in pts]
    d.line(big + [big[0]], fill=255, width=max(1, round(2 * HAIRLINE * ua * S)), joint="curve")
    ring = ImageChops.multiply(m.resize((w, h), Image.LANCZOS), octo_mask(w, h, pts))
    return ring.point(lambda v: v * alpha // 255)


def band(w, h, pts):
    """the band's bronze in pts, its light falling top to bottom"""
    t = np.linspace(0, 1, h)[:, None, None]
    rgb = np.array(BAND_T, np.float32) * (1 - t) + np.array(BAND_B, np.float32) * t
    img = Image.fromarray(np.repeat(rgb, w, axis=1).astype(np.uint8), "RGB").convert("RGBA")
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    paint(out, octo_mask(w, h, pts), img)
    return out


def cell(units_w, units_h, c=3, w=128, h=128):
    """a cell the box fills (units_w x units_h): near black, a hairline
    round it inside its edge, corners cut c across"""
    sx, sy = w / units_w, h / units_h
    pts = octo((0, 0, units_w, units_h), c, sx, sy)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    paint(img, octo_mask(w, h, pts), flat(INK + (255,), w, h))
    paint(img, hairline(w, h, pts, min(sx, sy), 210), flat(HAIR + (255,), w, h))
    return img


def socket():
    """a button's cell: SOCK_PAD round its square, drawn for a 36 button"""
    u = 36 + 2 * SOCK_PAD
    return cell(u, u, 2)


def seat_drawer():
    u = DRAWER + 2 * SEAT_PAD
    return cell(u, u, 3)


def seat_pager():
    return cell(BOX_W + 2 * SEAT_PAD, BOX_H + 2 * SEAT_PAD, 3)


# the tray: one band under the drawer, the buttons and the stepper, TRAY
# round their cells; drawn for one row of buttons (TRAY_UNITS high), its
# columns the left end (TRAY_END of the 128, half its height... a quarter of
# the square), a body column at TRAY_BODY, the right end the left mirrored
TRAY, TRAY_CUT = 3, 6
TRAY_UNITS = 36 + 2 * SOCK_PAD + 2 * TRAY
TRAY_END, TRAY_BODY = 32, (60, 64)


def tray():
    ua = 128 / TRAY_UNITS
    w = h = 128
    pts = octo((0, 0, 400, TRAY_UNITS), TRAY_CUT, ua, ua)
    img = band(w, h, pts)
    paint(img, hairline(w, h, pts, ua), flat(HAIR + (255,), w, h))
    # the console's inset line, faint, inside the edge
    ins = octo((1.5, 1.5, 400, TRAY_UNITS - 1.5), TRAY_CUT - 1, ua, ua)
    paint(img, hairline(w, h, ins, ua * 0.7, 110), flat(HAIR + (255,), w, h))
    a = np.array(img)
    a[:, TRAY_BODY[0]:] = a[:, (TRAY_BODY[0] + TRAY_BODY[1]) // 2][:, None]
    return Image.fromarray(a, "RGBA")


def key_mask(w, h, ua, which, ox=0.0, oy=0.0):
    """a key's shape, in a w x h image whose top left is (ox, oy) game units
    from the box's top left: the box's rounding at its outer corner, a
    small one at the other corner away from the seam, square at the seam"""
    def at(x0, y0, x1, y1):
        return ((x0 - ox) * ua, (y0 - oy) * ua, (x1 - ox) * ua, (y1 - oy) * ua)
    box = rrect(w, h, at(0, 0, BOX_W, BOX_H), BOX_R * ua)
    half = BOX_H / 2
    if which == "up":
        small = rrect(w, h, at(-6, 0, KEY_W, half + 6), 2.5 * ua)
        cut = rrect(w, h, at(0, 0, KEY_W, half), 0)
    else:
        small = rrect(w, h, at(-6, half - 6, KEY_W, BOX_H), 2.5 * ua)
        cut = rrect(w, h, at(0, half, KEY_W, BOX_H), 0)
    return ImageChops.multiply(ImageChops.multiply(box, small), cut)


def key(which, pushed=False):
    """one of the stepper's keys, a raised bronze cap: lit along its top,
    shaded along its foot, a fine gold rim, its chevron on it"""
    ua = 4
    half = BOX_H / 2
    w, h = KEY_W * ua, round(half * ua)
    oy = 0 if which == "up" else half
    m = key_mask(w, h, ua, which, 0, oy)
    colour, hammer, fine = hammered(h, w, ua, seed=21)
    cap = lit_face(colour, hammer, fine, np.full((h, w), 1.0, np.float32)) * 1.55 + 6
    yy = np.arange(h)[:, None] / h
    cap *= np.clip(1.25 - 0.45 * yy, 0.75, 1.25)[..., None]
    if pushed:
        cap *= 0.82
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    paint(img, m, Image.fromarray(np.clip(cap, 0, 255).astype(np.uint8), "RGB").convert("RGBA"))
    inner(img, m, 1.1 * ua, 0.5 * ua, 70 if pushed else 150, (255, 232, 176))
    bot = ImageChops.subtract(m, shift(m, 0, -1.1 * ua)).filter(ImageFilter.GaussianBlur(0.4 * ua))
    paint(img, ImageChops.multiply(bot, m), flat((0, 0, 0, 90 if pushed else 150), w, h))
    if pushed:
        inner(img, m, 1.0 * ua, 0.8 * ua, 150)
    # its rim all round, the image's edges too (they are the key's)
    padded = Image.new("L", (w + 4, h + 4), 0)
    padded.paste(m, (2, 2))
    ring = ImageChops.subtract(m, padded.filter(ImageFilter.MinFilter(3)).crop((2, 2, w + 2, h + 2)))
    paint(img, ring, flat((214, 172, 92, 170), w, h))
    ch = Image.open(os.path.join(MEDIA, "chevron-" + which + ".tga")).convert("RGBA")
    gw, gh = (KEY_W - 7) * ua, 7 * ua
    c = ch.resize((gw, gh), Image.LANCZOS)
    x, y = round(3.5 * ua), round((half - 7) / 2 * ua + (0.5 * ua if pushed else 0))
    shd = Image.new("RGBA", c.size, (0, 0, 0, 0))
    shd.putalpha(c.getchannel("A").point(lambda v: int(v * 0.7)))
    pad = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pad.alpha_composite(shd, (x, y + round(0.7 * ua)))
    img.alpha_composite(pad.filter(ImageFilter.GaussianBlur(0.4 * ua)))
    img.alpha_composite(c, (x, y))
    return img.resize((64, 64), Image.LANCZOS)


def key_highlight():
    """a key's shape, warm, for an additive highlight (both keys' shapes
    are near enough the same: the up key's, mirrored for the down)"""
    ua = 4
    w, h = KEY_W * ua, round(BOX_H / 2 * ua)
    m = key_mask(w, h, ua, "up", 0, 0)
    img = flat((255, 226, 150, 0), w, h)
    img.putalpha(m.point(lambda v: int(v * 0.32)))
    return img.resize((64, 64), Image.LANCZOS)


# ------------------------------------------------------------ the grooves
# a strip in the band: drawn for a 10 high strip, GROOVE_OUT of band round
# it; its columns the left end (GROOVE_END of the 128: half its height), a
# body column at GROOVE_BODY, the right end the left mirrored. The strip's
# own corners are cut STRIP_CUT across, by fill-cap over its fill's ends.
GROOVE_OUT, GROOVE_END, GROOVE_BODY = 2, 32, (60, 64)
STRIP_CUT = 2.5


def groove(sink_only=False):
    """the band round the strip and its dark; sink_only: the hairline round
    the strip alone, laid over the fill"""
    units = 10 + 2 * GROOVE_OUT
    ua = 64 / units
    w, h = 128, 64
    o = GROOVE_OUT
    hole = octo((o, o, 400, units - o), STRIP_CUT, ua, ua)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if sink_only:
        paint(img, hairline(w, h, hole, ua, 210), flat(HAIR + (255,), w, h))
    else:
        outer = octo((0, 0, 400, units), o + STRIP_CUT * 0.6, ua, ua)
        img = band(w, h, outer)
        paint(img, hairline(w, h, outer, ua), flat(HAIR + (255,), w, h))
        paint(img, octo_mask(w, h, hole), flat(INK + (255,), w, h))
    a = np.array(img)
    a[:, GROOVE_BODY[0]:] = a[:, (GROOVE_BODY[0] + GROOVE_BODY[1]) // 2][:, None]
    return Image.fromarray(a, "RGBA")


def fill_cap():
    """the left half of a strip's end, 5 x 10 of a 10 high strip: the dark
    of the two corners its cut takes off, the hairline along each cut"""
    n = 64
    sx, sy = n / 5, n / 10
    c = STRIP_CUT
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    for tri in (((0, 0), (c, 0), (0, c)), ((0, 10), (c, 10), (0, 10 - c))):
        pts = [(x * sx, y * sy) for x, y in tri]
        paint(img, octo_mask(n, n, pts), flat(INK + (255,), n, n))
    m = Image.new("L", (n * S, n * S), 0)
    d = ImageDraw.Draw(m)
    for (x0, y0), (x1, y1) in (((c, 0), (0, c)), ((0, 10 - c), (c, 10))):
        d.line(((x0 * sx * S, y0 * sy * S), (x1 * sx * S, y1 * sy * S)), fill=210,
               width=round(2 * HAIRLINE * sy * S))
    paint(img, m.resize((n, n), Image.LANCZOS), flat(HAIR + (255,), n, n))
    return img


def glass():
    """(2026-11-29, the user's) the cast bar under glass: a bright line of
    light along its top, a sheen fading down its upper half, clear through
    its middle, shaded underneath with a warm bounce of light at its foot;
    the same down every column, so it stretches"""
    n = 64
    y = (np.arange(n) + 0.5) / n
    white = np.zeros(n)
    white += 0.66 * np.exp(-((y - 0.17) / 0.04) ** 2)              # the line of light
    white += 0.4 * np.clip(1 - (y - 0.17) / 0.36, 0, 1) ** 1.6 * (y > 0.12)   # the sheen
    dark = 0.58 * np.clip((y - 0.55) / 0.45, 0, 1) ** 1.3               # the underside
    warm = 0.22 * np.exp(-((y - 0.93) / 0.04) ** 2)                   # the bounce at its foot
    # each part's colour weighted by its share of the alpha (the shade black)
    a = np.clip(white + dark + warm, 0, 1)
    rgb = np.stack([(white * 255 + warm * v) / np.maximum(white + dark + warm, 1e-6)
                    for v in (255, 210, 140)], axis=1)
    img = np.zeros((n, n, 4), np.uint8)
    img[..., :3] = np.clip(rgb, 0, 255)[:, None, :]
    img[..., 3] = (a * 255)[:, None]
    return Image.fromarray(img, "RGBA")


# ------------------------------------------------------------ the toolkit
def toolkit_glyph(name):
    """the toolkit's glyph off its disc, filling the square across"""
    tk = np.array(Image.open(os.path.join(MEDIA, name + ".tga")).convert("RGBA")).astype(np.float32)
    yy, xx = np.mgrid[0:64, 0:64]
    lum = tk[..., :3].mean(axis=2)
    keep = (np.hypot(xx - 31.5, yy - 31.5) < 24) * np.clip((lum - 70) / 50, 0, 1)
    tk[..., 3] *= keep
    g = Image.fromarray(tk.astype(np.uint8), "RGBA").crop((10, 12, 54, 52)).resize((64, 58), Image.LANCZOS)
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    shd = Image.new("RGBA", g.size, (0, 0, 0, 0))
    shd.putalpha(g.getchannel("A").point(lambda v: int(v * 0.8)))
    pad = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    pad.alpha_composite(shd, (0, 4))
    img.alpha_composite(pad.filter(ImageFilter.GaussianBlur(1.6)))
    img.alpha_composite(g, (0, 2))
    return img


if __name__ == "__main__":
    # the glyphs are read off the sources before they are written
    glyphs = {n: toolkit_glyph(n) for n in ("toolkit", "toolkit-pushed")}
    keys = {(w, p): key(w, p) for w in ("up", "down") for p in (False, True)}
    to_tga(plate(), "plate")
    to_tga(plate_face(), "plate-face")
    to_tga(socket(), "socket")
    to_tga(seat_drawer(), "seat-drawer")
    to_tga(seat_pager(), "seat-pager")
    to_tga(tray(), "tray")
    to_tga(groove(), "groove")
    to_tga(groove(True), "groove-sink")
    to_tga(fill_cap(), "fill-cap")
    to_tga(glass(), "glass")
    for (w, p), img in keys.items():
        to_tga(img, "key-" + w + ("-pushed" if p else ""))
    to_tga(key_highlight(), "key-highlight")
    to_tga(glyphs["toolkit"], "toolkit-glyph")
    to_tga(glyphs["toolkit-pushed"], "toolkit-glyph-pushed")
    print("media/bar: plate, plate-face, socket, tray, seat-drawer, seat-pager, groove, groove-sink, fill-cap,"
          " key-up(-pushed), key-down(-pushed), key-highlight, toolkit-glyph(-pushed)")
