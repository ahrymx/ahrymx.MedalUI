#!/usr/bin/env python3
"""Mockups of the player's threat on the Reticule (2026-12-11, the user's:
"improve the way threat is shown ... currently, it shows behind the
health").

Today the console's combat aura (console/frame.lua's UpdateConsoleAura) is
a filled glow under the art: red with threat, it shows through every
window, so the health bar's empty part glows red. Each look here draws the
player's window at 83% health, out of threat and in it, at 3x.

    python3 art/console/gen_threat_mockups.py   -> /workspace/threat-mockup.png
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONT = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "fonts", "MarcellusSC-Regular.ttf")
OUT = "/workspace/threat-mockup.png"

S = 3
W, HP, PW = 208, 32, 10                 # the window, its health and power
INK = (18, 17, 16, 255)
PLATE = (40, 32, 20, 255)
GOLD = (196, 165, 87, 255)
GOLD_D = (138, 112, 52, 255)
GOLD_HI = (255, 240, 176, 255)
TEXT = (242, 234, 210, 255)
DIM = (190, 178, 150, 255)
BG = (52, 40, 30, 255)
HEALTH = (24, 92, 190)
POWER = (20, 40, 160)
RED = (230, 31, 20)
AMBER = (255, 209, 0)


def font(px):
    return ImageFont.truetype(FONT, int(px * S))


def blend(im, draw_fn):
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(layer), layer)
    im.alpha_composite(layer)


def glow(im, box, colour, alpha, radius, inside=True):
    """A soft glow round a box: filled (today's) or only outside it."""
    l, t, r, b = [v * S for v in box]
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).rectangle([l, t, r, b], fill=colour + (int(255 * alpha),))
    layer = layer.filter(ImageFilter.GaussianBlur(radius * S))
    if not inside:
        cut = Image.new("L", im.size, 255)
        ImageDraw.Draw(cut).rectangle([l, t, r, b], fill=0)
        a = Image.composite(layer.split()[3], Image.new("L", im.size, 0), cut)
        layer.putalpha(a)
    im.alpha_composite(layer)


def frame(im, x, y, health=0.83, threat=False, look="now", t=0.0):
    """The player's window at x, y (its top left), art pixels."""
    d = ImageDraw.Draw(im)
    plate = (x - 10, y - 8, x + W + 10, y + HP + PW + 8)
    # the aura under the art
    if look == "now" and threat:
        glow(im, (x - 2, y - 2, x + W + 2, y + HP + PW + 2), RED, 0.85, 4, inside=True)
    d = ImageDraw.Draw(im)
    # the plate, its window cut out (where the aura shows through today)
    mask_plate = Image.new("RGBA", im.size, (0, 0, 0, 0))
    md = ImageDraw.Draw(mask_plate)
    md.rectangle([v * S for v in plate], fill=PLATE)
    md.rectangle([x * S, y * S, (x + W) * S, (y + HP + PW) * S], fill=(0, 0, 0, 0))
    if look != "now" and threat:
        # A, B and C: the aura only round the outside of the plate
        glow(im, (plate[0] - 3, plate[1] - 3, plate[2] + 3, plate[3] + 3), RED, 1.0, 5, inside=False)
    im.alpha_composite(mask_plate)
    d = ImageDraw.Draw(im)
    d.rectangle([v * S for v in plate], outline=GOLD_D, width=S)
    # the window: the empty part is ink, see-through to the aura today
    if not (look == "now" and threat):
        d.rectangle([x * S, y * S, (x + W) * S, (y + HP) * S], fill=INK)
    else:
        # today: the empty part shows the red under it
        d.rectangle([x * S, y * S, (x + W * health) * S, (y + HP) * S], fill=INK)
    hw = W * health
    # health: class fill shaded toward its foot
    for j in range(HP * S):
        k = 1 - 0.35 * j / (HP * S)
        d.line([(x * S, y * S + j), ((x + hw) * S, y * S + j)],
               fill=(int(HEALTH[0] * k), int(HEALTH[1] * k), int(HEALTH[2] * k), 255))
    d.line([(x * S, y * S), ((x + hw) * S, y * S)], fill=(255, 255, 255, 90), width=S)
    d.rectangle([x * S, (y + HP) * S, (x + W) * S, (y + HP + PW) * S], fill=INK)
    d.rectangle([x * S, (y + HP + 1) * S, (x + W) * S, (y + HP + PW) * S], fill=POWER + (255,))

    if threat and look == "rim":
        # A: a red rim inside the window, glowing inward, over the health
        blend(im, lambda dd, _: None)
        layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for i in range(7):
            a = int(200 * (1 - i / 7) ** 2 * (0.75 + 0.25 * t))
            ld.rectangle([(x + i * 0.6) * S, (y + i * 0.6) * S, (x + W - i * 0.6) * S, (y + HP + PW - i * 0.6) * S],
                         outline=RED + (a,), width=S)
        im.alpha_composite(layer)
        d = ImageDraw.Draw(im)
        d.rectangle([x * S, y * S, (x + W) * S, (y + HP + PW) * S], outline=RED + (255,), width=2 * S)
    if threat and look == "badge":
        # B: a red badge at the window's outer end, the swords in it; the
        # level badge beside it unchanged
        bx, by = x - 10 - 16, y + 6
        layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse([(bx - 4) * S, (by - 4) * S, (bx + 22) * S, (by + 22) * S],
                                      fill=RED + (150,))
        layer = layer.filter(ImageFilter.GaussianBlur(3 * S))
        im.alpha_composite(layer)
        d = ImageDraw.Draw(im)
        d.ellipse([bx * S, by * S, (bx + 18) * S, (by + 18) * S], fill=(70, 10, 8, 255), outline=GOLD, width=S)
        c = (bx + 9) * S, (by + 9) * S
        for sgn in (1, -1):
            # a blade from a hilt at the foot to a point at the top
            d.line([(c[0] - 5 * S * sgn, c[1] + 5 * S), (c[0] + 4 * S * sgn, c[1] - 5 * S)], fill=GOLD_HI, width=2 * S)
            d.line([(c[0] - 6 * S * sgn - 2 * S, c[1] + 2 * S), (c[0] - 2 * S * sgn, c[1] + 4 * S)], fill=GOLD, width=2 * S)
        d.text(((bx + 9) * S, (by + 26) * S), "AGGRO", font=font(6), fill=RED + (255,), anchor="mm")
    if threat and look == "band":
        # C: a red band along the window's top over the health, and the
        # name in red; the plate's top edge lit red
        layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for j in range(6 * S):
            a = int(230 * (1 - j / (6 * S)) ** 1.5)
            ld.line([(x * S, y * S + j), ((x + W) * S, y * S + j)], fill=RED + (a,))
        im.alpha_composite(layer)
        d = ImageDraw.Draw(im)
        d.line([(plate[0] * S, plate[1] * S), (plate[2] * S, plate[1] * S)], fill=RED + (255,), width=2 * S)

    # the words
    d = ImageDraw.Draw(im)
    name_fill = (255, 90, 70, 255) if (threat and look == "band") else TEXT
    d.text(((x + 8) * S, (y + HP / 2) * S), "Ahry", font=font(15), fill=name_fill, anchor="lm",
           stroke_width=S, stroke_fill=(0, 0, 0, 255))
    d.text(((x + W - 8) * S, (y + HP / 2) * S), f"{int(health * 100)}%", font=font(13), fill=TEXT, anchor="rm",
           stroke_width=S, stroke_fill=(0, 0, 0, 255))
    d.text(((x + W / 2) * S, (y + HP + PW / 2 + 0.5) * S), "4225 | 100%", font=font(9), fill=TEXT, anchor="mm",
           stroke_width=S, stroke_fill=(0, 0, 0, 255))
    # the level badge
    d.rectangle([(x + 2) * S, (y + HP + 1) * S, (x + 22) * S, (y + HP + PW - 1) * S], fill=INK, outline=GOLD_D, width=S)
    d.text(((x + 12) * S, (y + HP + PW / 2) * S), "60", font=font(8), fill=TEXT, anchor="mm")


LOOKS = [
    ("Now", "the combat aura is a filled glow under the art: red shows through the health bar's empty part", "now"),
    ("A  Rim", "the aura only round the outside; with threat a red rim inside the window, glowing inward over it, "
     "breathing", "rim"),
    ("B  Badge", "the aura only round the outside; with threat a red badge with crossed swords at the "
     "window's outer end", "badge"),
    ("C  Band", "the aura only round the outside; with threat a red light down from the window's top, the "
     "name red, the plate's top edge red", "band"),
]


def main():
    col = W + 80
    rowh = HP + PW + 44
    img = Image.new("RGBA", ((60 + 2 * col + 40) * S, (24 + len(LOOKS) * (rowh + 40)) * S), BG)
    d = ImageDraw.Draw(img)
    y = 18
    for title, desc, look in LOOKS:
        d.text((24 * S, y * S), title, font=font(14), fill=GOLD_HI)
        d.text((24 * S, (y + 17) * S), desc, font=font(8), fill=DIM)
        y += 42
        d.text(((60) * S, (y - 6) * S), "in combat, no threat", font=font(8), fill=DIM)
        d.text(((60 + col) * S, (y - 6) * S), "with threat", font=font(8), fill=(255, 120, 100, 255))
        frame(img, 60, y + 12, threat=False, look=look)
        frame(img, 60 + col, y + 12, threat=True, look=look, t=1.0)
        y += rowh + 6
    img.convert("RGB").save(OUT)
    print(OUT, img.size)


if __name__ == "__main__":
    main()
