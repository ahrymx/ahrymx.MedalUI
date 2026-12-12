r"""Mockups: a zoom slider on the Zone tab's map (2026-12-12, the user's: "a
slider that appears as you zoom in on the zone tabs map"). The map is a
stand-in (painted noise, a route, your arrow); the frame, plate and gold are
the house's (art/settings/gen_*_mockups.py; media/bags, media/window).

The map zooms from the fit (1x) in to 4x, then onto the minimap's own five
steps (strips/zoneroute.lua). At the fit or wider the slider is gone; wheeled
in, it fades in, and dragging it zooms. Each look is drawn at 2.3x on the
zone's map, then close in on the minimap (step 3 of 5).

    A  rail       a slim vertical rail inside the map's right edge, a sunk
                  lane with gold fill below the knob, a lozenge knob, + and
                  - caps; the minimap's part of the rail in a second tone
    B  scale      a horizontal scale along the map's top, notches for each
                  zoom, a round bezel knob, "Zone" and "Close" at its ends,
                  the reading on the knob
    C  dial       a quarter-ring in the top-right corner, the knob riding
                  it, the reading in the corner's medallion

    python3 art/strips/gen_zoom_slider_mockups.py  -> /workspace/zoom-slider-mockup.png
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "settings"))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, PLATE, GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, tiled, nine, text, glyph)

INK = (14, 12, 10)
MW, MH = 360, 300               # the map's frame
STOPS = 4 + 5                   # the slider's steps: the zone's 1x..4x (four), the minimap's five


def draw(im):
    return ImageDraw.Draw(im, "RGBA")


# ------------------------------------------------------------------ the map
def painted(w, h, seed, close=False):
    """a stand-in for the zone's painted map: soft fields of green and
    brown, a road, a lake; close in, the minimap's flatter colours"""
    random.seed(seed)
    small = Image.new("RGB", (w // 12 + 2, h // 12 + 2))
    px = small.load()
    for y in range(small.height):
        for x in range(small.width):
            n = random.random()
            if close:
                px[x, y] = (int(70 + 30 * n), int(86 + 30 * n), int(52 + 20 * n))
            else:
                px[x, y] = (int(96 + 50 * n), int(104 + 40 * n), int(62 + 26 * n))
    im = small.resize(tuple(U(w, h)), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3 * S)).convert("RGBA")
    d = draw(im)
    d.ellipse(U(w * 0.62, h * 0.14, w * 0.92, h * 0.38), fill=(52, 86, 112, 230))
    pts = [(-10, h * 0.7), (w * 0.3, h * 0.6), (w * 0.55, h * 0.66), (w + 10, h * 0.48)]
    d.line([tuple(U(*p)) for p in pts], fill=(150, 126, 84, 255), width=4 * S if close else 3 * S)
    return im


def route(im, w, h):
    d = draw(im)
    cx, cy = w / 2, h / 2
    stops = [(cx + 60, cy - 50, "1"), (cx - 70, cy - 20, "2"), (cx + 30, cy + 70, "?")]
    last = (cx, cy)
    for x, y, _ in stops:
        for t in range(0, 20):
            if t % 2 == 0:
                a = (last[0] + (x - last[0]) * t / 20, last[1] + (y - last[1]) * t / 20)
                b = (last[0] + (x - last[0]) * (t + 1) / 20, last[1] + (y - last[1]) * (t + 1) / 20)
                d.line([tuple(U(*a)), tuple(U(*b))], fill=(255, 220, 120, 210), width=2 * S)
        last = (x, y)
    for x, y, n in stops:
        d.ellipse(U(x - 10, y - 10, x + 10, y + 10), fill=INK + (235,), outline=GOLD + (255,), width=2 * S)
        text(d, (x, y), n, SERIF(12), GOLD_L, "mm", engrave=False)
    d.polygon([tuple(U(cx, cy - 11)), tuple(U(cx + 8, cy + 8)), tuple(U(cx, cy + 3)), tuple(U(cx - 8, cy + 8))],
              fill=(250, 220, 90, 255), outline=(0, 0, 0, 255))


def framed(seed, close):
    im = Image.new("RGBA", tuple(U(MW + 20, MH + 20)))
    tiled(im, (0, 0, MW + 20, MH + 20), FACE)
    nine(im, PLATE, (0, 0, MW + 20, MH + 20), 64, 14)
    m = painted(MW, MH, seed, close)
    route(m, MW, MH)
    im.alpha_composite(m, tuple(U(10, 10)))
    d = draw(im)
    d.rectangle(U(10, 10, MW + 10, MH + 10), outline=(0, 0, 0, 220), width=S)
    return im


def reading(z):
    """the slider's place (0..1) and its words for a zoom: the zone's 1..4x
    on the first part, the minimap's steps on the rest"""
    if z[0] == "zone":
        x = z[1]
        return (x - 1) / 3 * (3 / (STOPS - 1)), "%.1f×" % x
    return (3 + z[1]) / (STOPS - 1), "Close %d/5" % z[1]


ZONE_PART = 3 / (STOPS - 1)     # the zone's share of the travel


# ------------------------------------------------------------------ looks
def look_a(im, z):
    """the rail: inside the right edge"""
    d = draw(im)
    x = 10 + MW - 22
    y0, y1 = 10 + 34, 10 + MH - 34
    at, words = reading(z)
    # the plate under it, a slim cut plate
    d.rounded_rectangle(U(x - 9, y0 - 26, x + 9, y1 + 26), radius=4 * S, fill=INK + (200,), outline=GOLD_D + (255,),
                        width=S)
    # the lane
    d.rectangle(U(x - 2, y0, x + 2, y1), fill=(6, 5, 4, 255))
    zy = y1 - (y1 - y0) * ZONE_PART
    d.rectangle(U(x - 2, zy, x + 2, y1), outline=(0, 0, 0, 0))
    ky = y1 - (y1 - y0) * at
    d.rectangle(U(x - 1, ky, x + 1, y1), fill=GOLD + (255,))
    # the minimap's part: notches in a second tone
    for i in range(STOPS):
        ny = y1 - (y1 - y0) * i / (STOPS - 1)
        c = (120, 170, 190, 255) if i > 3 else GOLD_D + (255,)
        d.line([tuple(U(x + 4, ny)), tuple(U(x + 7, ny))], fill=c, width=S)
    d.line([tuple(U(x - 7, zy)), tuple(U(x + 7, zy))], fill=GOLD_L + (180,), width=S)
    # the knob: a lozenge
    d.polygon([tuple(U(x, ky - 7)), tuple(U(x + 7, ky)), tuple(U(x, ky + 7)), tuple(U(x - 7, ky))],
              fill=GOLD + (255,), outline=(0, 0, 0, 255))
    d.polygon([tuple(U(x, ky - 7)), tuple(U(x - 7, ky)), tuple(U(x, ky))], fill=GOLD_L + (255,))
    text(d, (x, y0 - 16), "+", SERIF(15), GOLD_L, "mm", engrave=False)
    text(d, (x, y1 + 15), "–", SERIF(15), GOLD_L, "mm", engrave=False)
    # the reading beside the knob
    tw = PLAIN(12).getlength(words) / S
    d.rounded_rectangle(U(x - 16 - tw - 10, ky - 9, x - 12, ky + 9), radius=3 * S, fill=INK + (220,),
                        outline=GOLD_D + (255,), width=S)
    text(d, (x - 16 - tw / 2 - 3, ky), words, PLAIN(12), TEXT, "mm", engrave=False)


def look_b(im, z):
    """the scale: along the top"""
    d = draw(im)
    y = 10 + 22
    x0, x1 = 10 + 56, 10 + MW - 56
    at, words = reading(z)
    d.rounded_rectangle(U(10 + 8, y - 14, 10 + MW - 8, y + 14), radius=4 * S, fill=INK + (205,),
                        outline=GOLD_D + (255,), width=S)
    text(d, (10 + 30, y), "Zone", PLAIN(11), DIM, "mm", engrave=False)
    text(d, (10 + MW - 30, y), "Close", PLAIN(11), DIM, "mm", engrave=False)
    d.line([tuple(U(x0, y)), tuple(U(x1, y))], fill=(6, 5, 4, 255), width=3 * S)
    kx = x0 + (x1 - x0) * at
    d.line([tuple(U(x0, y)), tuple(U(kx, y))], fill=GOLD + (255,), width=S)
    zx = x0 + (x1 - x0) * ZONE_PART
    for i in range(STOPS):
        nx = x0 + (x1 - x0) * i / (STOPS - 1)
        c = (120, 170, 190, 255) if i > 3 else GOLD_D + (255,)
        d.line([tuple(U(nx, y + 4)), tuple(U(nx, y + 8))], fill=c, width=S)
    d.line([tuple(U(zx, y - 8)), tuple(U(zx, y + 8))], fill=GOLD_L + (170,), width=S)
    d.ellipse(U(kx - 9, y - 9, kx + 9, y + 9), fill=INK + (255,), outline=GOLD + (255,), width=2 * S)
    d.ellipse(U(kx - 3, y - 3, kx + 3, y + 3), fill=GOLD_L + (255,))
    tw = PLAIN(12).getlength(words) / S
    d.rounded_rectangle(U(kx - tw / 2 - 6, y + 14, kx + tw / 2 + 6, y + 31), radius=3 * S, fill=INK + (220,),
                        outline=GOLD_D + (255,), width=S)
    text(d, (kx, y + 22), words, PLAIN(12), TEXT, "mm", engrave=False)


def look_c(im, z):
    """the dial: a quarter-ring in the top-right corner"""
    d = draw(im)
    cx, cy, r = 10 + MW - 4, 10 + 4, 64
    at, words = reading(z)
    d.pieslice(U(cx - r - 14, cy - r - 14, cx + r + 14, cy + r + 14), 90, 180, fill=INK + (200,))
    d.arc(U(cx - r - 14, cy - r - 14, cx + r + 14, cy + r + 14), 90, 180, fill=GOLD_D + (255,), width=S)
    d.arc(U(cx - r, cy - r, cx + r, cy + r), 90, 180, fill=(6, 5, 4, 255), width=4 * S)
    # filled from the bottom (zone 1x) round to the left (close 5)
    a0, a1 = 90, 90 + 90 * at
    d.arc(U(cx - r, cy - r, cx + r, cy + r), a0, a1, fill=GOLD + (255,), width=2 * S)
    for i in range(STOPS):
        a = math.radians(90 + 90 * i / (STOPS - 1))
        c = (120, 170, 190, 255) if i > 3 else GOLD_D + (255,)
        p0 = (cx + (r + 5) * math.cos(a), cy + (r + 5) * math.sin(a))
        p1 = (cx + (r + 9) * math.cos(a), cy + (r + 9) * math.sin(a))
        d.line([tuple(U(*p0)), tuple(U(*p1))], fill=c, width=S)
    a = math.radians(a1)
    kx, ky = cx + r * math.cos(a), cy + r * math.sin(a)
    d.ellipse(U(kx - 8, ky - 8, kx + 8, ky + 8), fill=INK + (255,), outline=GOLD + (255,), width=2 * S)
    d.ellipse(U(kx - 3, ky - 3, kx + 3, ky + 3), fill=GOLD_L + (255,))
    # the corner's medallion, the reading in it
    mx, my = cx - 22, cy + 22
    d.ellipse(U(mx - 20, my - 20, mx + 20, my + 20), fill=INK + (240,), outline=GOLD + (255,), width=2 * S)
    parts = words.split(" ")
    if len(parts) == 1:
        text(d, (mx, my), words, SERIF(12), GOLD_L, "mm", engrave=False)
    else:
        text(d, (mx, my - 6), parts[0], PLAIN(9), DIM, "mm", engrave=False)
        text(d, (mx, my + 6), parts[1], SERIF(11), GOLD_L, "mm", engrave=False)


def look_b2(im, z, variant):
    """the bare bar (2026-12-12, the user's: "B, but more minimal and
    modern ... just a bar with a marker where it switches; no text")"""
    d = draw(im)
    at, _ = reading(z)
    x0, x1 = 10 + 40, 10 + MW - 40
    y = 10 + 16
    zx = x0 + (x1 - x0) * ZONE_PART
    kx = x0 + (x1 - x0) * at
    if variant == 1:
        # 1: a hairline on a soft dark pill, the fill gold, a small round knob,
        # the switch a short upright tick
        d.rounded_rectangle(U(x0 - 10, y - 7, x1 + 10, y + 7), radius=7 * S, fill=(0, 0, 0, 120))
        d.line([tuple(U(x0, y)), tuple(U(x1, y))], fill=(255, 255, 255, 60), width=2 * S)
        d.line([tuple(U(x0, y)), tuple(U(kx, y))], fill=GOLD + (255,), width=2 * S)
        d.line([tuple(U(zx, y - 4)), tuple(U(zx, y + 4))], fill=(255, 255, 255, 150), width=S)
        d.ellipse(U(kx - 5, y - 5, kx + 5, y + 5), fill=GOLD_L + (255,), outline=(0, 0, 0, 200), width=S)
    elif variant == 2:
        # 2: a thicker bar, no plate; the zone's part and the minimap's part
        # two tones, a gap between them as the marker; the knob a slim bar
        g = 3
        d.rounded_rectangle(U(x0, y - 2, zx - g / 2, y + 2), radius=2 * S, fill=(0, 0, 0, 140))
        d.rounded_rectangle(U(zx + g / 2, y - 2, x1, y + 2), radius=2 * S, fill=(0, 0, 0, 140))
        d.rounded_rectangle(U(x0, y - 2, min(kx, zx - g / 2), y + 2), radius=2 * S, fill=GOLD + (255,))
        if kx > zx:
            d.rounded_rectangle(U(zx + g / 2, y - 2, kx, y + 2), radius=2 * S, fill=GOLD_L + (255,))
        d.rounded_rectangle(U(kx - 2, y - 7, kx + 2, y + 7), radius=2 * S, fill=(255, 255, 255, 255),
                            outline=(0, 0, 0, 160), width=S)
    else:
        # 3: a hairline flush along the map's top edge, under the frame; the
        # switch a small diamond on the line; the knob a short gold bar
        y = 10 + 3
        d.line([tuple(U(10, y)), tuple(U(10 + MW, y))], fill=(0, 0, 0, 150), width=3 * S)
        kxx = 10 + MW * at
        zxx = 10 + MW * ZONE_PART
        d.line([tuple(U(10, y)), tuple(U(kxx, y))], fill=GOLD + (255,), width=3 * S)
        d.polygon([tuple(U(zxx, y - 3)), tuple(U(zxx + 3, y)), tuple(U(zxx, y + 3)), tuple(U(zxx - 3, y))],
                  fill=(255, 255, 255, 200))
        d.rectangle(U(kxx - 6, y - 3, kxx + 6, y + 3), fill=GOLD_L + (255,), outline=(0, 0, 0, 200), width=S)


LOOKS_OLD = [
    ("A  Rail", "A slim rail inside the map's right edge: a sunk lane, gold below", "a lozenge knob; + and – caps; the minimap's steps in blue.", look_a),
    ("B  Scale", "A horizontal scale along the map's top, a notch a step, a round", "bezel knob, Zone and Close at its ends, the reading under the knob.", look_b),
    ("C  Dial", "A quarter-ring in the top-right corner, the knob riding it,", "the reading in the corner's medallion.", look_c),
]
LOOKS = [
    ("B1  Hairline", "A soft dark pill, a hairline across it, gold up to a small round knob;",
     "the switch a short upright tick.", lambda im, z: look_b2(im, z, 1)),
    ("B2  Two parts", "No plate: the bar in two parts, zone and minimap, the gap between", "them the marker; gold fill, a slim white knob.", lambda im, z: look_b2(im, z, 2)),
    ("B3  Edge line", "A line flush along the map's top edge; gold up to a short knob;",
     "the switch a small diamond on the line.", lambda im, z: look_b2(im, z, 3)),
]
ZOOMS = [("zone", 2.3), ("close", 3)]

if __name__ == "__main__":
    PAD, GAP, TOP = 24, 26, 58
    pw, ph = U(MW + 20, MH + 20)
    rows = len(LOOKS)
    sheet = Image.new("RGBA", (U(PAD * 2)[0] + 2 * pw + U(GAP)[0] + U(150)[0],
                               U(PAD)[0] + rows * (U(TOP)[0] + ph + U(GAP)[0])), (58, 44, 34, 255))
    d = draw(sheet)
    for r, (name, b1, b2, fn) in enumerate(LOOKS):
        y = U(PAD)[0] + r * (U(TOP)[0] + ph + U(GAP)[0])
        x = U(PAD)[0]
        text(d, (x / S, y / S), name, SERIF(16), GOLD_L, engrave=False)
        text(d, (x / S, y / S + 22), b1, PLAIN(10), (200, 190, 170), engrave=False)
        text(d, (x / S, y / S + 36), b2, PLAIN(10), (200, 190, 170), engrave=False)
        for i, z in enumerate(ZOOMS):
            im = framed(7, z[0] == "close")
            fn(im, z)
            sheet.alpha_composite(im, (x + i * (pw + U(GAP)[0]), y + U(TOP)[0]))
        # the reveal: at the fit it is gone; a small note beside each row
        nx = x + 2 * (pw + U(GAP)[0])
        text(d, (nx / S, y / S + TOP + 10), "At 1× or wider:", PLAIN(11), (200, 190, 170), engrave=False)
        text(d, (nx / S, y / S + TOP + 26), "no slider.", PLAIN(11), (200, 190, 170), engrave=False)
        text(d, (nx / S, y / S + TOP + 50), "Wheeled in: it fades", PLAIN(11), (200, 190, 170), engrave=False)
        text(d, (nx / S, y / S + TOP + 66), "in; dragged, it zooms.", PLAIN(11), (200, 190, 170), engrave=False)
    out = "/workspace/zoom-slider-b-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
