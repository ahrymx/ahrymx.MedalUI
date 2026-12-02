#!/usr/bin/env python3
"""Unbound bar 1's plate (2026-11-29, the user's pick "blackened iron, no
lips"): a dark hammered-bronze slab, its corners cut at 45 degrees, in a rim
of blackened iron with a warm glint, round the buttons and their two
strips; the gryphons stand on its foot. Every piece on it is cut into it:
each button, the drawer and the page stepper in a recess floored with the
plate's bronze, darker, the strips in channels, an engraved rule between.
No ornament, no band.

    python3 art/bars/gen_plate.py

Writes under media/bar/ (bars/free.lua lays them out):

  plate.tga, 256x256: the LEFT end in columns (the right end is the same
  art mirrored by texture coordinates):

    x   0.. 48  the end: shadow to EDGE_X, then the plate's cut corners and
                its side; it meets the holder at JOIN (48), unstretched
    x 246..250  the body: one column, stretched across the buttons

  The plate's shape fills rows TOP..BOT (224 rows: its height P in the
  game); the 16 rows above and below hold its shadow. Its face is hammered
  only in the end: the body column is the rim alone (its face clear), and
  the end's face fades out from FADE_A to FADE_B, over plate-face.

  pier.tga, 256x256: the pier behind each gryphon (the right one mirrored),
  in columns 0..PIER_W: its shadow to PIER_X, its cut outer corners, its
  inner side off to the right (under the plate's end). Its rows are the
  plate's; rows 124..132 are the same, the middle bars/free.lua stretches.

  plate-face.tga, 256x256: the face, tiling across. Its rows are the plate's
  TOP..BOT; its columns, TILE of the plate's own, from column FADE_A on: laid
  from there, it carries on the left end's face unbroken.

  (2026-11-29, the user's "cut into the plate") one surface: every piece in
  a recess cut into the plate's bronze (its floor the face, darker; shade
  under its top and left walls; a gold lip along its foot and right wall; a
  dark line round the cut; corners cut at 45 degrees).
  socket.tga: a button's recess, SOCK_PAD round its square.
  seat-drawer.tga, seat-pager.tga: the drawer's and the stepper's, SEAT_PAD
  round their boxes.
  groove.tga: a strip's channel in three pieces (left end, body column,
  right end mirrored): floor, lip and cut line, under the fill.
  groove-sink.tga: the channel's walls' shade, laid over the fill.
  rule.tga: the rim's engraved groove in one stretch, between the buttons
  and each strip, faded out at its ends.
  glass.tga: the cast bar's glass, laid over it: light along its top, shade
  under it (the same down every column).
  fill-cap.tga: the corners a strip's cut ends take off its fill, in the
  channel's floor, the lower cut lit, laid over the fill's ends.
  key-up/-down(-pushed), key-highlight: the stepper's two keys, flush with
  its box's left side, meeting at one seam; the chevrons on them.
  toolkit-glyph(-pushed): the drawer's toolkit without its disc.

bars/free.lua reads these numbers (PLATE_*, SOCK_*, SEAT_*, GROOVE_*, RULE_*):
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
EDGE_X = 16                 # the plate's outer edge, in the end's columns
CHAMFER = 24                # its corners cut this many columns (and rows) across
JOIN = 48                   # where the end meets the holder: the end is columns 0..JOIN
FADE_A, FADE_B = 40, 48     # the end's face fades out over plate-face: from past the cut corner (EDGE_X + CHAMFER)
TILE = 256                  # plate-face's period, in the plate's columns
UA = 224 / 80               # the plate's rows per game unit, at bar 1's default height
# (2026-11-29, the user's pick "B, the iron pier") a pier behind each gryphon,
# filling the gap between its chest and the plate: the same slab, its outer
# corners cut; its inner side runs off the image, under the plate's end
PIER_X, PIER_CUT, PIER_W = 16, 20, 96   # its outer edge, its corners' cut, the columns it uses

# the stepper's box and its keys, in game units
# (2026-11-29, the user's) a quarter narrower than they were (38, 15, 32)
BOX_W, BOX_H, KEY_W, BOX_R = 28.5, 32, 11.25, 5
DRAWER = 24
SOCK_PAD, SEAT_PAD = 1.5, 1.5

# (2026-11-29, the user's "blackened iron, no lips") the rim's metal: near
# black, a warm copper glint where the light catches it
IRON = [(0.0, (6, 5, 4)), (0.3, (22, 18, 15)), (0.52, (42, 35, 29)), (0.7, (74, 61, 49)),
        (0.85, (128, 104, 80)), (1.0, (206, 160, 112))]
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
    """the left end's outline, its corners cut at 45 degrees; its right side
    runs off the image's edge"""
    return [(EDGE_X + CHAMFER, TOP), (W + 40, TOP), (W + 40, BOT), (EDGE_X + CHAMFER, BOT),
            (EDGE_X, BOT - CHAMFER), (EDGE_X, TOP + CHAMFER)]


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


# the rim, in game units in from the plate's edge: a black edge, the iron
# bar, a dark groove, a fine inset line; the face from RIM_IN
RIM_EDGE, RIM_BAR, RIM_GROOVE, RIM_IN = 0.55, 4.3, 4.85, 5.35


def rim_ao(dist):
    """the face darkening in toward the rim, the moulding over it"""
    return 0.55 + 0.45 * np.clip((dist - RIM_IN) / 4.0, 0, 1)


# the face's field, over the plate's rows and one period of columns from
# FADE_A: the plate's left end and plate-face both read it
FIELD = hammered(H, TILE, UA)


def field_cols(cols):
    colour, hammer, fine = FIELD
    k = np.asarray(cols) % TILE
    return colour[:, k], hammer[:, k], fine[:, k]


# ------------------------------------------------------------ the plate
def plate():
    return slab(shape(), FADE_A, FADE_B)


def plate_foot():
    """(2026-12-02, the user's pick "A") the Zone tab's step row, hung from
    the wide map's foot: the plate's end, its top corner square (flush with
    the map's), its foot's cut as the plate's (CHAMFER: plate-face starts
    from FADE_A, where the cut ends); strips/zoneroute.lua lays it as
    bars/free.lua lays the plate's"""
    pts = [(EDGE_X, TOP), (W + 40, TOP), (W + 40, BOT), (EDGE_X + CHAMFER, BOT), (EDGE_X, BOT - CHAMFER)]
    return slab(pts, FADE_A, FADE_B)


def pier():
    """the pier: rows TOP..BOT as the plate's (bars/free.lua stretches its
    middle row to its height), its face its own, whole"""
    pts = [(PIER_X + PIER_CUT, TOP), (W + 40, TOP), (W + 40, BOT), (PIER_X + PIER_CUT, BOT),
           (PIER_X, BOT - PIER_CUT), (PIER_X, TOP + PIER_CUT)]
    img = slab(pts, None, None)
    a = np.array(img)
    a[:, PIER_W:] = 0
    a[124:132] = a[128][None]               # its middle rows the same: they stretch
    return Image.fromarray(a, "RGBA")


def slab(pts, fade_a, fade_b):
    """a slab of the outline pts: hammered face, iron rim, shadow; its face
    faded out from fade_a to fade_b (columns), or whole"""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m = poly(pts, W, H)
    mask = np.array(m).astype(np.float32) / 255
    inside = (mask > 0.5).astype(np.uint8)
    dist = cv2.distanceTransform(inside, cv2.DIST_L2, 5).astype(np.float32) / UA
    dist = cv2.GaussianBlur(dist, (0, 0), 0.6)
    gy, gx = np.gradient(dist)
    gl = np.sqrt(gx ** 2 + gy ** 2) + 1e-6
    nx_in, ny_in = gx / gl, gy / gl

    # its shadow on what is under it, down and soft: outside it only (the
    # body column's face is clear, for plate-face under it)
    sh = shift(m, 0, 6).filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * 0.8))
    sh = ImageChops.multiply(sh, ImageChops.invert(m))
    layer = flat((0, 0, 0, 0), W, H)
    layer.putalpha(sh)
    img.alpha_composite(layer)

    # the face: the field from FADE_A's phase, under the plate's light and
    # its rim's shade
    colour, hammer, fine = field_cols(np.arange(W) - (fade_a or 0))
    light = np.repeat(plate_light(np.arange(H, dtype=np.float32))[:, None], W, axis=1)
    face = lit_face(colour, hammer, fine, light)
    face *= rim_ao(dist)[..., None]

    # the rim: a black edge, a rounded bar of blackened iron, a groove, a
    # fine inset line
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
    glint = np.array([1.0, 0.8, 0.58], np.float32)
    for d0, d1, gain in ((RIM_EDGE, RIM_BAR, 1.0), (RIM_GROOVE, RIM_IN, 0.62)):
        on, lam, spec = bead(d0, d1)
        rim += (ramp((lam - 0.12) * gain * 1.12 + brushed, IRON) + spec[..., None] * 70 * glint) * on[..., None]
        cover += on
    dark = (((dist >= 0) & (dist < RIM_EDGE)) | ((dist >= RIM_BAR) & (dist < RIM_GROOVE))).astype(np.float32)
    rim += np.array([7, 5, 4], np.float32) * dark[..., None]
    cover = np.clip(cover + dark, 0, 1)

    # the face fades out from FADE_A to FADE_B, over plate-face (the rim stays)
    fade = (np.clip((fade_b - np.arange(W)) / (fade_b - fade_a), 0, 1)[None, :] if fade_a is not None
            else np.ones((1, W), np.float32))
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
    if fade_a is not None:
        a[:, 240:256] = a[:, 248][:, None]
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


# ------------------------------------------------------------ the recesses
# (2026-11-29, the user's "cut into the plate": one surface, no console in
# it) every piece sits in a recess cut into the plate's own bronze: its floor
# the face, darker; the light from the top left, so its top and left walls
# shade the floor and its foot and right wall catch the light, a gold lip;
# a dark line round the cut; corners cut at 45 degrees, as the stepper's
# keys and the strips' ends. Outside the cut the art is clear: the plate
# shows through.
HAIRLINE = 0.4              # a hairline's width, in game units
LIP = 0.6                   # the lit lip, in game units
EDGE = 0.35                 # the dark line round the cut
WALL = 1.4                  # how far in the walls' shade falls
FLOOR = 0.6                 # the floor's light, of the face's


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


def outside(m, dx=0.0, dy=0.0, grow=0):
    """what lies outside m (the image's own edges outside too), moved dx,
    dy, and grown grow pixels every way"""
    w, h = m.size
    p = int(abs(dx) + abs(dy) + grow) + 4
    big = Image.new("L", (w + 2 * p, h + 2 * p), 0)
    big.paste(m, (p, p))
    out = shift(ImageChops.invert(big), dx, dy)
    if grow:
        out = out.filter(ImageFilter.MaxFilter(2 * grow + 1))
    return out.crop((p, p, p + w, p + h))


def floor_colour():
    """the floor's mean colour: the strips' cut corners are painted in it"""
    colour, _, _ = hammered(64, 64, 4, seed=31)
    return tuple(int(v) for v in np.clip(colour.mean(axis=(0, 1)) * FLOOR, 0, 255))


def recess(w, h, ua, pts, seed, parts=("floor", "shade", "lip", "edge")):
    """the recess pts cut in a w x h image at ua pixels a game unit; parts
    picks what is drawn (a strip's shade is laid over its fill apart)"""
    m = octo_mask(w, h, pts)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if "floor" in parts:
        colour, hammer, fine = hammered(h, w, ua, seed)
        yy = np.linspace(0, 1, h, dtype=np.float32)[:, None]
        light = np.repeat(FLOOR * (1.08 - 0.16 * yy), w, axis=1)
        face = lit_face(colour, hammer * 0.6, fine, light)
        paint(img, m, Image.fromarray(np.clip(face, 0, 255).astype(np.uint8), "RGB").convert("RGBA"))
    if "shade" in parts:
        sh = outside(m, WALL * ua, WALL * ua).filter(ImageFilter.GaussianBlur(0.7 * ua))
        sh = ImageChops.multiply(sh, m).point(lambda v: int(v * 0.85))
        layer = flat((0, 0, 0, 0), w, h)
        layer.putalpha(sh)
        img.alpha_composite(layer)
    if "edge" in parts:
        ring = ImageChops.multiply(outside(m, grow=max(1, round(EDGE * ua))), m)
        paint(img, ring, flat((6, 4, 2, 200), w, h))
    if "lip" in parts:
        lip = ImageChops.multiply(outside(m, -LIP * ua, -LIP * ua), m)
        lip = ImageChops.subtract(lip, outside(m, grow=max(1, round(0.15 * ua))))
        # brighter along the foot than up the right wall
        yy = np.linspace(0, 1, h, dtype=np.float32)[:, None]
        rgb = ramp(np.repeat(0.76 + 0.14 * yy, w, axis=1), IRON)
        gold = Image.fromarray(rgb.astype(np.uint8), "RGB").convert("RGBA")
        paint(img, lip.point(lambda v: int(v * 0.9)), gold)
    return img


def cell(units_w, units_h, c, seed, w=128, h=128):
    """a recess the box fills (units_w x units_h)"""
    sx, sy = w / units_w, h / units_h
    return recess(w, h, min(sx, sy), octo((0, 0, units_w, units_h), c, sx, sy), seed)


def socket():
    """a button's recess: SOCK_PAD round its square, drawn for a 36 button"""
    u = 36 + 2 * SOCK_PAD
    return cell(u, u, 2.5, 41)


def seat_drawer():
    u = DRAWER + 2 * SEAT_PAD
    return cell(u, u, 3, 42)


def seat_pager():
    return cell(BOX_W + 2 * SEAT_PAD, BOX_H + 2 * SEAT_PAD, 3, 43)


def rule():
    """the rim's engraved groove in one stretch: a dark cut over a lit edge,
    faded out at its ends; 64 x 8, laid RULE_H high"""
    w, h = 64, 8
    img = np.zeros((h, w, 4), np.float32)
    rows = [(1, (6, 4, 2), 0.55), (2, (6, 4, 2), 0.85), (3, (6, 4, 2), 0.6),
            (4, (150, 120, 90), 0.75), (5, (100, 82, 64), 0.45)]
    x = (np.arange(w) + 0.5) / w
    fade = np.clip(np.minimum(x, 1 - x) / 0.12, 0, 1)
    fade = fade * fade * (3 - 2 * fade)
    for y, rgb, a in rows:
        img[y, :, :3] = rgb
        img[y, :, 3] = 255 * a * fade
    return Image.fromarray(img.astype(np.uint8), "RGBA")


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
    w, h = round(KEY_W * ua), round(half * ua)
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
    gw, gh = round((KEY_W - 4) * ua), round(6.5 * ua)
    c = ch.resize((gw, gh), Image.LANCZOS)
    x, y = round(2 * ua), round((half - 6.5) / 2 * ua + (0.5 * ua if pushed else 0))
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
    w, h = round(KEY_W * ua), round(BOX_H / 2 * ua)
    m = key_mask(w, h, ua, "up", 0, 0)
    img = flat((255, 226, 150, 0), w, h)
    img.putalpha(m.point(lambda v: int(v * 0.32)))
    return img.resize((64, 64), Image.LANCZOS)


# ------------------------------------------------------------ the grooves
# a strip's channel, cut as the recesses are: drawn for a 10 high strip,
# GROOVE_OUT of floor round it; its columns the left end (GROOVE_END of the
# 128: half its height), a body column at GROOVE_BODY, the right end the
# left mirrored. The strip's own corners are cut STRIP_CUT across, by
# fill-cap over its fill's ends; the channel's by as much, out by its pad.
GROOVE_OUT, GROOVE_END, GROOVE_BODY = 1.5, 32, (60, 64)
STRIP_CUT = 2.5


def groove(shade_only=False):
    """the channel: its floor, lip and cut line under the fill; shade_only:
    the walls' shade alone, laid over the fill so it lies sunk"""
    units = 10 + 2 * GROOVE_OUT
    ua = 64 / units
    w, h = 128, 64
    pts = octo((0, 0, 400, units), STRIP_CUT + GROOVE_OUT * 0.414, ua, ua)
    img = recess(w, h, ua, pts, 44, ("shade",) if shade_only else ("floor", "lip", "edge"))
    a = np.array(img)
    a[:, GROOVE_BODY[0]:] = a[:, (GROOVE_BODY[0] + GROOVE_BODY[1]) // 2][:, None]
    return Image.fromarray(a, "RGBA")


def fill_cap():
    """the left half of a strip's end, 5 x 10 of a 10 high strip: the two
    corners its cut takes off, in the channel's floor; the lower cut lit"""
    n = 64
    sx, sy = n / 5, n / 10
    c = STRIP_CUT
    ink = floor_colour()
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    for tri in (((0, 0), (c, 0), (0, c)), ((0, 10), (c, 10), (0, 10 - c))):
        pts = [(x * sx, y * sy) for x, y in tri]
        paint(img, octo_mask(n, n, pts), flat(ink + (255,), n, n))
    for (x0, y0), (x1, y1), rgb, a in (((c, 0), (0, c), (6, 4, 2), 200), ((0, 10 - c), (c, 10), (150, 120, 90), 200)):
        m = Image.new("L", (n * S, n * S), 0)
        ImageDraw.Draw(m).line(((x0 * sx * S, y0 * sy * S), (x1 * sx * S, y1 * sy * S)), fill=a,
                               width=round(2 * HAIRLINE * sy * S))
        paint(img, m.resize((n, n), Image.LANCZOS), flat(rgb + (255,), n, n))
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
    to_tga(plate_foot(), "plate-foot")
    to_tga(plate_face(), "plate-face")
    to_tga(pier(), "pier")
    to_tga(socket(), "socket")
    to_tga(seat_drawer(), "seat-drawer")
    to_tga(seat_pager(), "seat-pager")
    to_tga(rule(), "rule")
    to_tga(groove(), "groove")
    to_tga(groove(True), "groove-sink")
    to_tga(fill_cap(), "fill-cap")
    to_tga(glass(), "glass")
    for (w, p), img in keys.items():
        to_tga(img, "key-" + w + ("-pushed" if p else ""))
    to_tga(key_highlight(), "key-highlight")
    to_tga(glyphs["toolkit"], "toolkit-glyph")
    to_tga(glyphs["toolkit-pushed"], "toolkit-glyph-pushed")
    print("media/bar: plate, plate-foot, plate-face, pier, socket, rule, seat-drawer, seat-pager, groove, groove-sink, fill-cap,"
          " key-up(-pushed), key-down(-pushed), key-highlight, toolkit-glyph(-pushed)")
