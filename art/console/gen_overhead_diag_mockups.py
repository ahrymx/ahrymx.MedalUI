r"""Mockups: the overhead's unit frames with diagonal edges, fitted into the
row rather than seated in wells (2026-12-12, the user's: "The unitframes
should gain diagonal edges, and fit seamlessly rather than looking seated").
The row's plate, the pill dividers, the square chips and the palette as
built; the bar's tab left out (it does not change).

    Today  the cell a black well, a gold foot, the bars inset in it
    A  chamfered   each cell a tile with its four corners cut at 45, the
                   bars running to its edges and cut with it; no well, no
                   foot: a hairline of the plate's light round it
    B  slanted     each cell a parallelogram, its sides leaning as the
                   plate's cut corners do; the pills lean with the gaps;
                   the outer ends square to the row's sides
    C  interlocked the cells' facing sides diagonal and parallel, the
                   gap between them a slanted channel holding the pill; the
                   outer ends square

Each for focus + target of target + pet, the pet alone, and a hurt row.

    python3 art/console/gen_overhead_diag_mockups.py -> /workspace/overhead-diag-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_overhead_cell_mockups as M  # noqa: E402

S, U, draw, text = M.S, M.U, M.draw, M.text
GOLD, GOLD_D, GOLD_L, TEXT, PCT = M.GOLD, M.GOLD_D, M.GOLD_L, M.TEXT, M.PCT
DU, SIDE, MARGIN = M.DU, M.SIDE, M.MARGIN
GAP = 10
MEDIA = M.MEDIA
OUT = "/workspace/overhead-diag-mockup.png"
CHIP = {"focus": "target", "tot": "friend", "pet": "paw"}


def poly_mask(size, pts):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon([tuple(U(x, y)) for x, y in pts], fill=255)
    return m


def clip(im, layer, mask):
    layer.putalpha(Image.composite(layer.split()[3], Image.new("L", im.size, 0), mask))
    im.alpha_composite(layer)


def chip(im, x, y, h, who):
    src = Image.open(os.path.join(MEDIA, "overhead", "icon-%s.tga" % CHIP[who])).convert("RGBA").crop((0, 0, 72, 72))
    im.alpha_composite(src.resize(tuple(U(h, h)), Image.LANCZOS), tuple(U(x, y)))


def pill(im, x, top, base, lean=0.0):
    """the built pill, leaning by lean (units across over its height)"""
    src = Image.open(os.path.join(MEDIA, "overhead", "divider-pill.tga")).convert("RGBA").crop((0, 0, 32, 96))
    h = (base - top) - 6
    p = src.resize(tuple(U(8, h)), Image.LANCZOS)
    if lean:
        k = lean / h
        p = p.transform((p.width + int(abs(lean) * S), p.height), Image.AFFINE,
                        (1, k, -k * p.height if k > 0 else 0, 0, 1, 0), Image.BICUBIC)
    im.alpha_composite(p, (int(U(x)[0] - p.width / 2), U(top + 3)[0]))


def contents(im, shape, x0, x1, y0, y1, c, chip_x):
    """the bars and text inside shape (a polygon), the chip at chip_x"""
    who, name, hc, hv, pc, pv = c
    m = poly_mask(im.size, shape)
    lay = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(lay, "RGBA")
    d.rectangle(U(x0 - 8, y0, x1 + 8, y1), fill=(9, 7, 4, 255))
    bx0 = chip_x + (y1 - y0) + 1
    ph = 3
    span = (x1 + 6) - bx0
    M.fill_tex(lay, (bx0, y0, bx0 + span, y1 - ph - 1), M.LACQUER, hc, hv)
    d.line(U(bx0, y1 - ph - 0.5, x1 + 8, y1 - ph - 0.5), fill=(0, 0, 0, 255), width=S)
    M.fill_tex(lay, (bx0, y1 - ph, bx0 + span, y1), M.BAR, tuple(int(v * 0.85) for v in pc), pv)
    sh = Image.new("RGBA", im.size)
    M.gradient(sh, (bx0, y0, bx0 + span * hv, y0 + 5), (255, 252, 235), (255, 252, 235))
    sh.putalpha(sh.split()[3].point(lambda v: int(v * 0.14)))
    lay.alpha_composite(sh)
    clip(im, lay, m)
    chip(im, chip_x, y0, y1 - y0, who)
    text(im, (bx0 + 3, y0 + 1.5), name, M.SERIF(10), TEXT)
    text(im, (x1 - 6, y0 + 1), "%d%%" % round(hv * 100), M.PLAIN(11), PCT, anchor="ra")
    # the hairline of the plate's light round the shape
    pts = [tuple(U(x, y)) for x, y in shape] + [tuple(U(*shape[0]))]
    draw(im).line(pts, fill=(0, 0, 0, 200), width=S)
    lit = [tuple(U(x + 0.25, y + 0.9)) for x, y in shape if y > (y0 + y1) / 2]
    if len(lit) >= 2:
        draw(im).line(lit, fill=GOLD_L + (120,), width=S // 2)


def spans(x0, x1, n):
    floor = (x1 - x0) - 2 * SIDE - 2 * MARGIN
    cw = (floor - (n - 1) * GAP) / n
    left = x0 + SIDE + MARGIN
    return [(left + i * (cw + GAP), left + i * (cw + GAP) + cw) for i in range(n)]


def row_today(im, x0, x1, top, base, cells):
    sp = spans(x0, x1, len(cells))
    for i, ((a, b), c) in enumerate(zip(sp, cells)):
        if i:
            pill(im, a - GAP / 2, top, base)
        M.cell_today(im, a, b, top + 4, c)
        # today's square chip over the old mockup's round one
        draw(im).rectangle(U(a + 0.5, top + 4.5, a + M.CELL_H - 1, top + 4 + M.CELL_H - 0.5), fill=(14, 11, 6, 255))
        chip(im, a + 1, top + 5, M.CELL_H - 2, c[0])


def row_a(im, x0, x1, top, base, cells, cut=4):
    sp = spans(x0, x1, len(cells))
    y0, y1 = top + 3, base - 2
    for i, ((a, b), c) in enumerate(zip(sp, cells)):
        if i:
            pill(im, a - GAP / 2, top, base)
        shape = [(a + cut, y0), (b - cut, y0), (b, y0 + cut), (b, y1 - cut), (b - cut, y1), (a + cut, y1),
                 (a, y1 - cut), (a, y0 + cut)]
        contents(im, shape, a, b, y0, y1, c, a + 1.5)


def row_b(im, x0, x1, top, base, cells, lean=6):
    n = len(cells)
    sp = spans(x0, x1, n)
    y0, y1 = top + 3, base - 2
    for i, ((a, b), c) in enumerate(zip(sp, cells)):
        la = a if i == 0 else a + lean / 2     # the outer ends square to the row's sides
        lb = a if i == 0 else a - lean / 2
        ra = b if i == n - 1 else b + lean / 2
        rb = b if i == n - 1 else b - lean / 2
        if i:
            pill(im, a - GAP / 2, top, base, lean=lean)
        shape = [(la, y0), (ra, y0), (rb, y1), (lb, y1)]
        contents(im, shape, a, b, y0, y1, c, max(la, lb) + 1.5)


def row_c(im, x0, x1, top, base, cells, lean=10):
    n = len(cells)
    sp = spans(x0, x1, n)
    y0, y1 = top + 3, base - 2
    for i, ((a, b), c) in enumerate(zip(sp, cells)):
        la = a if i == 0 else a + lean / 2
        lb = a if i == 0 else a - lean / 2
        ra = b if i == n - 1 else b + lean / 2
        rb = b if i == n - 1 else b - lean / 2
        shape = [(la, y0), (ra, y0), (rb, y1), (lb, y1)]
        contents(im, shape, a, b, y0, y1, c, max(la, lb) + 1.5)
        if i:
            # the channel: a sunk slanted groove the pill sits in
            gx = a - GAP / 2
            ch = [(gx - 3 + lean / 2, y0), (gx + 3 + lean / 2, y0), (gx + 3 - lean / 2, y1), (gx - 3 - lean / 2, y1)]
            lay = Image.new("RGBA", im.size)
            ImageDraw.Draw(lay).polygon([tuple(U(x, y)) for x, y in ch], fill=(0, 0, 0, 90))
            im.alpha_composite(lay)
            pill(im, gx, top, base, lean=lean)


LOOKS = [
    ("Today", row_today),
    ("A  Chamfered: each cell a tile, its four corners cut at 45; the bars run to its edges; no well, no gold foot", row_a),
    ("B  Slanted: each cell a parallelogram leaning as the plate's cut corners do; the pills lean with the gaps", row_b),
    ("C  Interlocked: the facing sides diagonal and parallel, a sunk slanted channel holding the pill", row_c),
]


def scene(fn, cells, w, W=660, H=40):
    im = Image.new("RGBA", tuple(U(W, H)))
    d = draw(im)
    for i in range(im.height):
        k = i / im.height
        d.line([0, i, im.width, i], fill=(int(20 + 10 * k), int(44 - 8 * k), int(50 - 10 * k), 255))
    x0, x1 = (W - w) / 2, (W + w) / 2
    top = M.plate(im, x0, x1, H)
    fn(im, x0, x1, top, H, cells)
    return im


def main():
    W, H, pad, lab = 660, 40, 8, 16
    tw, th = U(W)[0], U(H)[0]
    sheet = Image.new("RGB", (pad * 2 + tw, pad + len(LOOKS) * (U(lab)[0] + len(M.STATES) * (th + pad))), (11, 12, 16))
    d = ImageDraw.Draw(sheet)
    y = pad
    for label, fn in LOOKS:
        d.text((pad, y + 6), label, fill=TEXT, font=M.SERIF(8))
        y += U(lab)[0]
        for sname, cells, w in M.STATES:
            sheet.paste(scene(fn, cells, w, W, H).convert("RGB"), (pad, y))
            d.text((pad + 8, y + 6), sname, fill=(150, 146, 132), font=M.SERIF(6))
            y += th + pad
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()
