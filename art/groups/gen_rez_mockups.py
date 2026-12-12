r"""Mockups: a dead member's cell while a resurrection is cast on them
(2026-12-12, the user's: "an indicator ... if the member is being
targetted/casted on with a revival spell"). The game's report:
UnitHasIncomingResurrection, INCOMING_RESURRECT_CHANGED.

Each look on the dead look as it is (dead.lua: the dead colour, the
vignette, the dark-gold line, the wings beside the timer, the name), on a
raid cell (160x40) and the console's party cell (129x43), at two moments of
its breath; the plain dead cell beside them:

    A  halo     the wings gold, a soft gold light breathing behind them;
                the timer's place "Reviving"
    B  dawn     a gold light rising from the cell's foot, the line gold;
                wings and timer as they are
    C  sigil    a gold rez sigil (a sunburst) on the cell's right, a ring
                round it widening and fading; the rest as it is

    python3 art/groups/gen_rez_mockups.py  -> /workspace/rez-mockup.png
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

from gen_dead import bar_surface
from gen_groups import GOLD, GOLD_D, font

HERE = os.path.dirname(os.path.abspath(__file__))
MEDIA = os.path.join(HERE, "..", "..", "WoW", "Interface", "AddOns", "MedalUI", "media")
OUT = "/workspace/rez-mockup.png"
S = 3
GOLD_B = (255, 226, 140)
WINGS = Image.open(os.path.join(MEDIA, "dead-wings.tga")).convert("RGBA")
CELLS = [("Raid cell 160x40", 160, 40, ("Thalric", (64, 199, 235), "1:12")),
         ("Party cell 129x43", 129, 43, ("Velis", (255, 245, 105), "0:38"))]


def tinted(img, colour):
    """the wings in a colour, their alpha kept"""
    solid = Image.new("RGBA", img.size, colour + (255,))
    solid.putalpha(img.split()[3])
    return solid


def soft(size, box, colour, alpha, blur):
    layer = Image.new("RGBA", size)
    ImageDraw.Draw(layer).ellipse(box, fill=colour + (alpha,))
    return layer.filter(ImageFilter.GaussianBlur(blur))


def sigil(d, cx, cy, r, colour):
    """a sunburst: a disc, eight rays"""
    for i in range(8):
        a = i * math.pi / 4
        k = 1.0 if i % 2 == 0 else 0.72
        d.line([(cx + math.cos(a) * r * 0.45, cy + math.sin(a) * r * 0.45),
                (cx + math.cos(a) * r * k, cy + math.sin(a) * r * k)], fill=colour, width=max(1, int(r * 0.16)))
    d.ellipse([cx - r * 0.34, cy - r * 0.34, cx + r * 0.34, cy + r * 0.34], fill=colour)


def cell(w, h, who, look, t):
    """one cell at S: the dead look, then the look's indicator at breath t (0..1)"""
    base = Image.new("RGBA", (w, h))
    bar_surface(base, 0, 0, w, h, "dead")
    im = base.resize((w * S, h * S), Image.Resampling.NEAREST)
    W, H = im.size
    d = ImageDraw.Draw(im, "RGBA")
    breath = 0.5 - 0.5 * math.cos(t * 2 * math.pi)
    name, col, timer = who
    icon, ts, ns_ = 18, 10, 11
    cy, cx = H // 2, W // 2
    top = cy - (ns_ + 2) * S // 2
    bot = cy + (icon + 2) * S // 2
    ft, fn = font(ts * S), font(ns_ * S)
    rez = look is not None
    if look == "dawn":
        g = Image.new("RGBA", (W, H))
        gd = ImageDraw.Draw(g)
        for y in range(H):
            k = max(0.0, (y - H * 0.25) / (H * 0.75))
            gd.line([(0, y), (W, y)], fill=GOLD_B + (int((60 + 70 * breath) * k ** 1.6),))
        im.alpha_composite(g)
        d.rectangle([S, S, W - S - 1, H - S - 1], outline=GOLD + (255,), width=S)
    label = "Reviving" if look == "halo" else timer
    tw = ft.getlength(label)
    ix = int(cx - (tw + 4 * S) / 2 - icon * S / 2)
    iy = top - icon * S // 2
    if look == "halo":
        im.alpha_composite(soft(im.size, [ix - 6 * S, iy - 5 * S, ix + icon * S + 6 * S, iy + icon * S + 5 * S],
                                GOLD_B, int(110 + 90 * breath), 5 * S))
    wings = WINGS.resize((icon * S, icon * S), Image.Resampling.LANCZOS)
    if look == "halo":
        wings = tinted(wings, GOLD_B)
    im.alpha_composite(wings, (ix, iy))
    d = ImageDraw.Draw(im, "RGBA")
    tx = ix + icon * S + 4 * S
    tc = GOLD_B if look == "halo" else (225, 218, 200)
    d.text((tx + S, top + S), label, font=ft, fill=(0, 0, 0), anchor="lm")
    d.text((tx, top), label, font=ft, fill=tc, anchor="lm")
    nc = tuple(int(c * 0.85) for c in col)
    d.text((cx + S, bot + S), name, font=fn, fill=(0, 0, 0), anchor="mm")
    d.text((cx, bot), name, font=fn, fill=nc, anchor="mm")
    if look == "sigil":
        sx, sy, r = W - 16 * S, cy, 8 * S
        ring = 1 + 0.9 * t
        d.ellipse([sx - r * ring, sy - r * ring, sx + r * ring, sy + r * ring],
                  outline=GOLD_B + (int(200 * (1 - t)),), width=S)
        im.alpha_composite(soft(im.size, [sx - r * 1.3, sy - r * 1.3, sx + r * 1.3, sy + r * 1.3], GOLD_B,
                                int(70 + 60 * breath), 4 * S))
        d = ImageDraw.Draw(im, "RGBA")
        sigil(d, sx, sy, r, GOLD_B + (255,))
    del rez
    return im


LOOKS = [(None, "Dead now", "as today: no rez shown"),
         ("halo", "A  Halo", "wings gold, a gold light breathing behind them; \"Reviving\" for the timer"),
         ("dawn", "B  Dawn", "a gold light rising from the foot, the line gold; wings and timer kept"),
         ("sigil", "C  Sigil", "a gold sunburst at the right, a ring widening from it; the rest kept")]


def main():
    pad, colw = 18 * S, 190 * S
    rowh = 70 * S
    Wt = pad + colw * 2 * 2 + pad
    Ht = pad + 26 * S + len(LOOKS) * rowh
    sheet = Image.new("RGBA", (Wt, Ht), (32, 35, 42, 255))
    d = ImageDraw.Draw(sheet)
    for c, (label, w, h, who) in enumerate(CELLS):
        for k, t in enumerate((0.15, 0.6)):
            x = pad + (c * 2 + k) * colw
            d.text((x, pad), "%s · %s" % (label, "breath low" if k == 0 else "breath high"), font=font(9 * S),
                   fill=(160, 160, 160))
    for r, (look, name, blurb) in enumerate(LOOKS):
        y = pad + 26 * S + r * rowh
        d.text((pad, y), name, font=font(12 * S), fill=GOLD)
        d.text((pad + 90 * S, y + 2 * S), blurb, font=font(9 * S), fill=(190, 182, 160))
        for c, (label, w, h, who) in enumerate(CELLS):
            for k, t in enumerate((0.15, 0.6)):
                x = pad + (c * 2 + k) * colw
                sheet.alpha_composite(cell(w, h, who, look, t), (x, y + 18 * S))
    sheet.convert("RGB").save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()
