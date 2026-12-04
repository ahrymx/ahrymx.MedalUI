#!/usr/bin/env python3
"""A floating window's step's slant (window/shell.lua; 2026-12-04, the
user's: the step looked unrefined on floating windows, its wedge columns
stair-stepped and its rotated gold line jagged and kinked where it met the
foot and the rule).

    python3 art/window/gen_step.py   -> media/window/step-line.tga, step-fill.tga (64x256)

Both white on clear, for the window to colour (the line its edges' gold,
the fill its ink), drawn smooth: four times over and scaled down, as the
swell (gen_swell.py). Drawn for a window whose medallion is at its left
(the left strip's); the right strip's mirror them by tex coords.

The box is BOX_W x BOX_H points (K texels a point, its top rows of the
texture: the rest clear), over the step's far end: the step is STEP_LEN
long and BOX_H tall, its foot a point-wide line along its last row to the
slant's foot SLANT in from its end, the slant up from there to the window's
rule (the head's last row, a point under the step's top) at the step's
end. The box runs from a point before the slant's foot to a point past the
step's end, so the line takes up the foot before and the rule after it.
  line: the foot's last point, up the slant, the rule's first point: one
        line a point wide, its joints round
  fill: the step's ink, from the box's left to the slant (over the head
        above the rule, as the step's ink is)
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

SLANT = 6                            # the slant's run (shell.lua's SLANT)
BOX_W, BOX_H = SLANT + 2, 19         # the box; BOX_H the floating step's height (MEDAL - NUDGE + CLEAR - (TAB - 2))
K, SS = 8, 4                         # texels a point; oversampling
TEX_W, TEX_H = 64, 256
FOOT_Y = BOX_H - 0.5                 # the foot's middle: the step's last row
RULE_Y = 1.5                         # the rule's middle: the head's last row, a point under the step's top
X0, X1 = 1.0, 1.0 + SLANT            # the slant's foot and top, from the box's left
SLANT_W = 1.4                        # the slant's width in points


def px(points):
    return [(x * K * SS, y * K * SS) for x, y in points]


def render():
    big = (TEX_W * SS, TEX_H * SS)
    line, fill = Image.new("L", big, 0), Image.new("L", big, 0)
    ImageDraw.Draw(fill).polygon(px([(0, 0), (X1, 0), (X1, RULE_Y), (X0, FOOT_Y), (X0, BOX_H), (0, BOX_H)]), fill=255)
    d = ImageDraw.Draw(line)
    # the foot and the rule a point wide, as the flat ones they join; the
    # slant SLANT_W, so smoothed across the pixels it reads as heavy as they
    d.line(px([(-1, FOOT_Y), (X0, FOOT_Y)]), fill=255, width=K * SS)
    d.line(px([(X1, RULE_Y), (BOX_W + 1, RULE_Y)]), fill=255, width=K * SS)
    w = int(K * SS * SLANT_W)
    d.line(px([(X0, FOOT_Y), (X1, RULE_Y)]), fill=255, width=w)
    for x, y in ((X0, FOOT_Y), (X1, RULE_Y)):        # round joints
        r = w / 2
        d.ellipse([x * K * SS - r, y * K * SS - r, x * K * SS + r, y * K * SS + r], fill=255)
    out = []
    for m in (line, fill):
        a = m.resize((TEX_W, TEX_H), Image.LANCZOS)
        img = Image.new("RGBA", (TEX_W, TEX_H), (255, 255, 255, 0))
        img.putalpha(a)
        out.append(img)
    return out


def main():
    line, fill = render()
    out = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "window")
    for name, img in (("step-line", line), ("step-fill", fill)):
        export.to_tga(img, os.path.join(out, name + ".tga"))
        print(os.path.join(out, name + ".tga"))


if __name__ == "__main__":
    main()
