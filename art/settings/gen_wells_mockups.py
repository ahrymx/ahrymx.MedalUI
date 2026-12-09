r"""Mockups: a settings section's heading and its well (2026-12-09, the
user's: "the juxtaposition between the shallow etched wells and the deep
wells look a bit off").

Now each section's heading is a lane (I.Lane: a faint floor, a 1-unit cut)
and its rows an I.Sunk straight under it (a dark ink well, a 6-unit shade):
two depths butted at one edge. Five ways, one sheet:

    NOW  lane over sunk, as shipped
    A    one well     heading and rows one recess; the heading a lighter
                      shelf in it over an etched rule
    B    raised cap   the heading a raised plate over the well, its foot
                      casting a shadow into it
    C    terrace      the lane runs round the rows; the deep well cut
                      inside it, inset on three sides: a step, not a seam
    D    all etched   the rows lane-deep too, an etched rule between rows;
                      the deep wells kept for trays and the sidebar

    python3 art/settings/gen_wells_mockups.py  -> /workspace/wells-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, tiled, text)

INK = (18, 17, 16)
PW, PH = 600, 300                # a panel, game units


def shade(im, box, side, depth, alpha):
    """a soft dark falling from one side of box, depth units in"""
    x0, y0, x1, y1 = U(*box)
    w, h = x1 - x0, y1 - y0
    g = Image.new("L", (w, h), 0)
    dg = ImageDraw.Draw(g)
    n = int(depth * S)
    for i in range(n):
        a = int(alpha * (1 - i / n))
        if side == "top":
            dg.line([0, i, w, i], fill=a)
        else:
            dg.line([i, 0, i, h], fill=a)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    layer.putalpha(g)
    im.alpha_composite(layer, (x0, y0))


def lane(im, box):
    """I.Lane: a faint floor, a 3-unit shade, a dark top and left, a lit foot and right"""
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0, x1, y1 = U(*box)
    d.rectangle([x0, y0, x1, y1], fill=(10, 9, 9, 43))
    shade(im, box, "top", 3, 79)
    shade(im, box, "left", 2, 43)
    d.line([x0, y0, x1, y0], fill=(0, 0, 0, 128), width=S)
    d.line([x0, y0, x0, y1], fill=(0, 0, 0, 97), width=S)
    d.line([x0, y1 - S + 1, x1, y1 - S + 1], fill=(255, 237, 199, 28), width=S)
    d.line([x1 - S + 1, y0, x1 - S + 1, y1], fill=(255, 237, 199, 18), width=S)


def deep(im, box, shadow=6):
    """I.Sunk: ink over the iron, a dark top and left, a 6-unit shade, a lit lip"""
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0, x1, y1 = U(*box)
    d.rectangle([x0 - S, y0 - S, x1 + S, y1 + S], outline=(0, 0, 0, 90), width=S)
    d.rectangle([x0, y0, x1, y1], fill=INK + (158,))
    shade(im, box, "top", shadow, 77)
    shade(im, box, "left", 4, 77)
    d.line([x0, y0, x1, y0], fill=(0, 0, 0, 153), width=S)
    d.line([x0, y0, x0, y1], fill=(0, 0, 0, 153), width=S)
    d.line([x0, y1, x1, y1], fill=(255, 242, 217, 22), width=S)
    d.line([x1, y0, x1, y1], fill=(255, 242, 217, 22), width=S)


def raised(im, box):
    """a plate standing off the iron: a lit top, a dark foot, its shadow under"""
    x0, y0, x1, y1 = U(*box)
    sh = Image.new("RGBA", im.size)
    ImageDraw.Draw(sh).rectangle([x0 + S, y1, x1 - S, y1 + 3 * S], fill=(0, 0, 0, 150))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(2 * S)))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle([x0, y0, x1, y1], fill=(255, 240, 210, 14))
    d.line([x0, y0, x1, y0], fill=(255, 238, 205, 60), width=S)
    d.line([x0, y0, x0, y1], fill=(255, 238, 205, 30), width=S)
    d.line([x0, y1, x1, y1], fill=(0, 0, 0, 170), width=S)
    d.line([x1, y0, x1, y1], fill=(0, 0, 0, 110), width=S)


def rule(im, x0, x1, y, alpha=1.0):
    """an etched line: dark over lit"""
    d = ImageDraw.Draw(im, "RGBA")
    a, b, yy = U(x0, x1, y)
    d.line([a, yy, b, yy], fill=(0, 0, 0, int(150 * alpha)), width=S)
    d.line([a, yy + S, b, yy + S], fill=(255, 240, 210, int(22 * alpha)), width=S)


def switch(im, x, y, on=False):
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0, x1, y1 = U(x, y, x + 46, y + 22)
    d.rounded_rectangle([x0, y0, x1, y1], radius=3 * S, fill=(14, 13, 12, 255), outline=(60, 54, 42, 255), width=S)
    cx = x + (34 if on else 12)
    d.ellipse(U(cx - 7, y + 4, cx + 7, y + 18), fill=(GOLD if on else (190, 182, 160)) + (255,))


def head_words(d, x, y, title, chip=None, count=None, folded=False, right=0):
    cx, cy = x + 15, y + HEAD / 2
    pts = [(cx - 2, cy - 4), (cx + 2, cy), (cx - 2, cy + 4)] if folded else [(cx - 4, cy - 2), (cx, cy + 2), (cx + 4, cy - 2)]
    d.line([tuple(U(*p)) for p in pts], fill=GOLD + (255,), width=S)
    text(d, (x + 30, y + 7), title, SERIF(13), GOLD_L)
    if chip:
        f = PLAIN(10)
        tw = f.getlength(chip) / S
        cx = x + 30 + SERIF(13).getlength(title) / S + 10
        ImageDraw.Draw(d._image, "RGBA").rectangle(U(cx, y + 7, cx + tw + 10, y + 21),
                                                    outline=(61, 54, 42, 255), width=S)
        text(d, (cx + 5, y + 8), chip, f, DIM)
    if count:
        text(d, (right - 10, y + 8), count, PLAIN(12), DIM, "ra")


def option(im, d, x, y, w, name, line, on=False):
    text(d, (x + 14, y + 8), name, PLAIN(14), TEXT)
    text(d, (x + 14, y + 26), line, PLAIN(12), DIM)
    switch(im, x + w - 60, y + 12, on)


ROWS = [("Movers only on mouseover", "Hide the party frames' tab, the grip that moves them, until the pointer is over them.", False),
        ("Show in a raid", "Keep the party frames while the raid frames show.", True)]
ROW_H = 46
HEAD = 28


def panel(look):
    im = Image.new("RGBA", tuple(U(PW, PH)))
    tiled(im, (0, 0, PW, PH), FACE)
    d = ImageDraw.Draw(im, "RGBA")
    x, w = 10, PW - 20
    # the tab rail and the intro, as shipped
    lane(im, (x, 8, x + w, 40))
    text(d, (x + 18, 15), "Position & look", SERIF(15), GOLD_L)
    d.line(U(x + 18, 34, x + 136, 34), fill=GOLD_L + (255,), width=S)
    for t, tx in (("Elements", 168), ("Visibility", 268), ("Auras", 366)):
        text(d, (x + tx, 15), t, SERIF(15), DIM)
    text(d, (x, 50), "The party frames, under their Party tab; in a raid they give way to the raid frames.",
         PLAIN(12), DIM)
    y = 72
    # a folded section, then an open one of two rows
    for title, chip, count, rows in (("Editor", None, "1 option", []), ("Party frames", "Shared", "2", ROWS)):
        folded = not rows
        body = len(rows) * ROW_H
        if look == "now":
            lane(im, (x, y, x + w, y + HEAD))
            if rows:
                deep(im, (x + 2, y + HEAD, x + w - 2, y + HEAD + body))
        elif look == "a":
            deep(im, (x, y, x + w, y + HEAD + body))
            ImageDraw.Draw(im, "RGBA").rectangle(U(x + 1, y + 1, x + w - 1, y + HEAD), fill=(255, 240, 210, 9))
            if rows:
                rule(im, x + 8, x + w - 8, y + HEAD)
        elif look == "b":
            if rows:
                deep(im, (x + 4, y + HEAD - 2, x + w - 4, y + HEAD + body))
            raised(im, (x, y, x + w, y + HEAD))
        elif look == "c":
            pad = 5 if rows else 0
            lane(im, (x, y, x + w, y + HEAD + body + pad))
            if rows:
                deep(im, (x + 6, y + HEAD, x + w - 6, y + HEAD + body), shadow=4)
        elif look == "d":
            lane(im, (x, y, x + w, y + HEAD + body))
            if rows:
                rule(im, x + 8, x + w - 8, y + HEAD, 0.8)
        head_words(d, x, y, title, chip, count, folded, x + w)
        ry = y + HEAD
        for i, (n, line, on) in enumerate(rows):
            option(im, d, x + 2, ry, w - 4, n, line, on)
            if look == "d" and i < len(rows) - 1:
                rule(im, x + 14, x + w - 14, ry + ROW_H, 0.6)
            ry += ROW_H
        y += HEAD + body + (5 if look == "c" and rows else 0) + 10
    return im


LOOKS = [("now", "Now", "A lane heading over a deep well, butted: two depths at one seam."),
         ("a", "A  One well", "Heading and rows one recess; the heading a lighter shelf over an etched rule."),
         ("b", "B  Raised cap", "The heading a plate standing off the iron, its shadow falling into the well."),
         ("c", "C  Terrace", "The lane runs round the rows; the deep well cut inside it, inset: a step."),
         ("d", "D  All etched", "Rows lane-deep too, etched rules between; deep wells kept for trays.")]

if __name__ == "__main__":
    PAD, GAP, TOP = 24, 20, 46
    cols = 2
    rows = (len(LOOKS) + cols - 1) // cols
    sheet = Image.new("RGBA", tuple(U(PAD * 2 + cols * PW + (cols - 1) * GAP,
                                      PAD + rows * (TOP + PH + GAP))), (16, 15, 14, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    for i, (k, name, blurb) in enumerate(LOOKS):
        cx = PAD + (i % cols) * (PW + GAP)
        cy = PAD + (i // cols) * (TOP + PH + GAP)
        text(d, (cx, cy), name, SERIF(17), GOLD_L, engrave=False)
        text(d, (cx, cy + 22), blurb, PLAIN(12), DIM, engrave=False)
        sheet.alpha_composite(panel(k), tuple(U(cx, cy + TOP)))
    out = "/workspace/wells-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
