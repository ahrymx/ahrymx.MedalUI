r"""Mockups: the long resource bar when its resource is at 0 (2026-12-10, the
user's: "have the long resource bar have a animation for when the resource
is at 0"; "create mockups first").

The row as it is drawn (bars/power.lua): segments 1px apart on the ink, each
a status bar in its colour over a back of that colour at 0.18. Three colours
(Maelstrom, combo points, Water Shield); each loop two points, then spent, then
the empty look. Four looks, each WoW-shaped (alpha and translation only):

    NOW      nothing: the backs at 0.18
    A        breathe: the empty backs breathe in their hue, 0.18 to 0.34
    B        sweep:   a soft light runs along the empty row, once a second and a half
    C        beckon:  the first segment, the next to fill, pulses; the rest still
    D        embers:  a flash as the last is spent, then the row's top edge
                      glows in its hue, faintly, breathing

    python3 art/bars/gen_empty_mockups.py  -> /workspace/resource-empty-mockup.gif
"""
import math
import os
import subprocess
import tempfile

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media")
BAR = Image.open(os.path.join(ROOT, "bar.tga")).convert("RGBA")
FONT = ImageFont.truetype(os.path.join(ROOT, "fonts", "Forum-Regular.ttf"), 26)
SMALL = ImageFont.truetype(os.path.join(ROOT, "fonts", "Forum-Regular.ttf"), 18)

S = 3                         # the scale
W, H, GAP = 452, 10, 1        # the row (ns.barLow), the gap (SEGMENT_GAP)
INK = (18, 17, 16)
EMPTY = 0.18
ROWS = [("Maelstrom Weapon", (0.00, 0.50, 1.00), 5),
        ("Combo points", (1.00, 0.96, 0.41), 5),
        ("Water Shield", (0.30, 0.80, 0.95), 3)]
LOOKS = [("now", "Now", "nothing: the backs at 0.18"),
         ("a", "A  Breathe", "the empty backs breathe in their hue"),
         ("b", "B  Sweep", "a soft light runs along the empty row"),
         ("c", "C  Beckon", "the first segment, the next to fill, pulses"),
         ("d", "D  Embers", "a flash as the last is spent, then a breathing top edge")]
FPS, LOOP = 20, 4.0
SPENT = 1.0                   # when the last point goes


def shade():
    """the bar texture's light down its height, 0..1 per row of pixels"""
    col = BAR.resize((1, H * S), Image.LANCZOS).convert("L")
    return [col.getpixel((0, y)) / 255 for y in range(H * S)]


SHADE = shade()


def seg(d, x0, x1, y0, rgb, k, top=0.0):
    """a segment at k of its colour (the fill shaded like the texture)"""
    for y in range(H * S):
        v = SHADE[y] if k > 0.5 else 1.0
        kk = k * (0.55 + 0.45 * v)
        if top and y < 2 * S:
            kk = min(1.0, kk + top * (1 - y / (2 * S)))
        c = tuple(int(255 * min(1.0, rgb[i] * kk) + INK[i] * (1 - min(1.0, kk)) * (kk < 1)) for i in range(3))
        d.line([(x0, y0 + y), (x1 - 1, y0 + y)], fill=c)


def row(d, ox, oy, look, rgb, n, t):
    """the row at time t: two lit before SPENT, then the empty look"""
    sw = (W - (n - 1) * GAP) / n
    after = t - SPENT
    lit = 2 if after < 0 else 0
    for i in range(n):
        x0 = ox + int(i * (sw + GAP) * S)
        x1 = ox + int((i * (sw + GAP) + sw) * S)
        k, top = EMPTY, 0.0
        if i < lit:
            k = 1.0
        elif after >= 0:
            if look == "a":
                k = EMPTY + 0.16 * (0.5 - 0.5 * math.cos(2 * math.pi * after / 2.0))
            elif look == "b":
                p = (after % 1.5) / 1.5 * (W + 160) - 80     # the light's centre, row px
                mid = (i * (sw + GAP) + sw / 2)
                k = EMPTY + 0.30 * math.exp(-((mid - p) / 70) ** 2)
            elif look == "c" and i == 0:
                k = EMPTY + 0.42 * (0.5 - 0.5 * math.cos(2 * math.pi * after / 1.2))
            elif look == "d":
                flash = max(0.0, 1 - after / 0.35)
                k = EMPTY + 0.45 * flash
                top = 0.10 + 0.22 * (0.5 - 0.5 * math.cos(2 * math.pi * after / 2.0))
        if look == "b" and after >= 0:
            # the light drawn across the segment, not one value a segment
            for xx in range(x0, x1):
                rx = (xx - ox) / S
                p = (after % 1.5) / 1.5 * (W + 160) - 80
                kk = EMPTY + 0.30 * math.exp(-((rx - p) / 60) ** 2)
                for y in range(H * S):
                    c = tuple(int(255 * rgb[j] * kk + INK[j] * (1 - kk)) for j in range(3))
                    d.point((xx, oy + y), fill=c)
            continue
        seg(d, x0, x1, oy, rgb, k, top)


def frame(t):
    PAD, TITLE, ROWH, LGAP = 36, 70, 40, 40
    lookh = TITLE + len(ROWS) * ROWH * S // 3 * 1 + 0
    lookh = TITLE + len(ROWS) * 46
    im = Image.new("RGB", (PAD * 2 + W * S + 220, PAD + len(LOOKS) * (lookh + LGAP)), (12, 11, 10))
    d = ImageDraw.Draw(im)
    for li, (k, title, blurb) in enumerate(LOOKS):
        y = PAD + li * (lookh + LGAP)
        d.text((PAD, y), title, font=FONT, fill=(240, 212, 136))
        d.text((PAD + 190, y + 6), blurb, font=SMALL, fill=(150, 140, 120))
        for ri, (name, rgb, n) in enumerate(ROWS):
            ry = y + TITLE - 20 + ri * 46
            d.rectangle([PAD - 6, ry - 6, PAD + W * S + 6, ry + H * S + 6], fill=INK)
            row(d, PAD, ry, k, rgb, n, t)
            d.text((PAD + W * S + 22, ry + 2), name, font=SMALL, fill=(150, 140, 120))
    state = "2 points" if t < SPENT else "empty"
    d.text((im.width - PAD - 120, 10), "%.1fs  %s" % (t, state), font=SMALL, fill=(110, 104, 92))
    return im


if __name__ == "__main__":
    out = "/workspace/resource-empty-mockup.gif"
    with tempfile.TemporaryDirectory() as tmp:
        n = int(FPS * LOOP)
        for f in range(n):
            frame(f / FPS).save(os.path.join(tmp, "%03d.png" % f))
        pal = os.path.join(tmp, "pal.png")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-framerate", str(FPS), "-i",
                        os.path.join(tmp, "%03d.png"), "-vf", "palettegen=max_colors=256", pal], check=True)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-framerate", str(FPS), "-i",
                        os.path.join(tmp, "%03d.png"), "-i", pal, "-lavfi",
                        "paletteuse=dither=sierra2_4a", "-loop", "0", out], check=True)
        frame(SPENT + 0.15).save("/tmp/claude-1000/-workspace/3a5d5752-b8b5-4807-a03e-fa1d722235a5/scratchpad/e1.png")
        frame(SPENT + 1.0).save("/tmp/claude-1000/-workspace/3a5d5752-b8b5-4807-a03e-fa1d722235a5/scratchpad/e2.png")
    print(out)
