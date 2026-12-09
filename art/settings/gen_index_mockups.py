r"""Mockups: the settings page's index row (2026-12-09, the user's: "upgrade
the style of the index row. Make it unique so it seems like a unique
element").

Now the index (window.lua's Chips: each section by name, diamonds between,
the one at the scroll's top lit by a glow) sits on the lower step of the
same lane as the tabs, so it reads as a second line of tabs. Four ways to
make it its own thing, one sheet:

    NOW  dim names on the tab lane's lower step, as shipped
    A    brass rule     a strip of brass under the lane, the names struck
                        dark into it; the one in view lighter, a notch
                        pointing up at it
    B    thumb tabs     small tabs hanging from the plaque's foot, as a
                        ledger's thumb index; the one in view longer, gold
    C    rivet rail     a raised iron strip in a dark channel, brass rivets
                        between the names; the one in view in a gold-inlaid
                        cartouche
    D    scale          a gold line ruled across, a tick a section, the
                        names over the ticks; a gold diamond on the line at
                        the one in view (it rides it as you scroll)

    python3 art/settings/gen_index_mockups.py  -> /workspace/index-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, tiled, text)
from gen_wells_mockups import lane, deep, raised, shade  # noqa: E402

PW, PH = 620, 236
NAMES = ["Editor", "Party frames", "Layout", "Size", "Health text", "Roles"]
LIT = 1
MORE = "+3"
BRASS_L, BRASS_M, BRASS_D = (214, 180, 112), (168, 134, 72), (104, 80, 40)


def grad(im, box, top, bottom):
    x0, y0, x1, y1 = U(*box)
    h = y1 - y0
    layer = Image.new("RGBA", (x1 - x0, h))
    d = ImageDraw.Draw(layer)
    for i in range(h):
        t = i / max(1, h - 1)
        c = tuple(int(top[k] + (bottom[k] - top[k]) * t) for k in range(3))
        d.line([0, i, x1 - x0, i], fill=c + (255,))
    im.alpha_composite(layer, (x0, y0))


def diamond(d, cx, cy, r, fill):
    d.polygon([tuple(U(cx, cy - r)), tuple(U(cx + r, cy)), tuple(U(cx, cy + r)), tuple(U(cx - r, cy))], fill=fill)


def glow(im, cx, cy, w, h, colour=(240, 200, 110), alpha=70):
    g = Image.new("RGBA", im.size)
    ImageDraw.Draw(g).ellipse(U(cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), fill=colour + (alpha,))
    im.alpha_composite(g.filter(ImageFilter.GaussianBlur(5 * S)))


def tabs(im, d, x, y):
    text(d, (x + 18, y + 7), "Position & look", SERIF(15), GOLD_L)
    d.line(U(x + 18, y + 26, x + 136, y + 26), fill=GOLD_L + (255,), width=S)
    for t, tx in (("Elements", 168), ("Visibility", 268), ("Auras", 366)):
        text(d, (x + tx, y + 7), t, SERIF(15), DIM)
    text(d, (x + PW - 52, y + 7), "(?)", PLAIN(13), DIM)


def widths(f, gap):
    return [f.getlength(n) / S for n in NAMES], gap


def section_below(im, d, x, w, y):
    """a section under the head, as shipped (cap over well), for context"""
    deep(im, (x + 6, y + 28, x + w - 6, y + 80))
    raised(im, (x, y, x + w, y + 28))
    text(d, (x + 30, y + 7), "Party frames", SERIF(13), GOLD_L)
    text(d, (x + 16, y + 36), "Movers only on mouseover", PLAIN(14), TEXT)
    text(d, (x + 16, y + 54), "Hide the party frames' tab until the pointer is over them.", PLAIN(12), DIM)


def panel(look):
    im = Image.new("RGBA", tuple(U(PW, PH)))
    tiled(im, (0, 0, PW, PH), FACE)
    d = ImageDraw.Draw(im, "RGBA")
    x, w = 10, PW - 20
    y = 10
    f = PLAIN(13)
    ws = [f.getlength(n) / S for n in NAMES]
    if look == "now":
        lane(im, (x, y, x + w, y + 58))
        tabs(im, d, x, y)
        cx, cy = x + 24, y + 32 + 13
        for i, n in enumerate(NAMES):
            if i == LIT:
                glow(im, cx + ws[i] / 2, cy, ws[i] + 30, 18)
            text(d, (cx, cy - 8), n, f, GOLD_L if i == LIT else DIM)
            cx += ws[i] + 18
            if i < len(NAMES) - 1:
                diamond(d, cx - 9, cy, 2.5, GOLD_D + (255,))
        text(d, (cx, cy - 8), MORE, PLAIN(12), GOLD)
        top = y + 58 + 14
    elif look == "a":
        lane(im, (x, y, x + w, y + 32))
        tabs(im, d, x, y)
        by0, by1 = y + 38, y + 62
        # the brass strip: its shadow, its body, a lit top, a dark foot, a screw each end
        sh = Image.new("RGBA", im.size)
        ImageDraw.Draw(sh).rectangle(U(x + 8, by1, x + w - 8, by1 + 3), fill=(0, 0, 0, 160))
        im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(2 * S)))
        grad(im, (x + 6, by0, x + w - 6, by1), BRASS_L, BRASS_D)
        d.line(U(x + 6, by0, x + w - 6, by0), fill=(255, 236, 180, 200), width=S)
        d.line(U(x + 6, by1, x + w - 6, by1), fill=(40, 28, 10, 255), width=S)
        for sx in (x + 16, x + w - 16):
            d.ellipse(U(sx - 4, (by0 + by1) / 2 - 4, sx + 4, (by0 + by1) / 2 + 4), fill=BRASS_D + (255,),
                      outline=(60, 44, 18, 255), width=S)
            d.line(U(sx - 3, (by0 + by1) / 2, sx + 3, (by0 + by1) / 2), fill=(50, 36, 14, 255), width=S)
        cx, cy = x + 34, (by0 + by1) / 2
        for i, n in enumerate(NAMES):
            if i == LIT:
                grad(im, (cx - 8, by0 + 2, cx + ws[i] + 8, by1 - 1), (250, 226, 160), (196, 160, 92))
                diamond(d, cx + ws[i] / 2, by1 + 1, 4, BRASS_L + (255,))
            # struck into the brass: dark, a lit edge under it
            text(d, (cx, cy - 8 + 1), n, f, (255, 238, 190, 90), engrave=False)
            text(d, (cx, cy - 8), n, f, (44, 30, 10, 255) if i == LIT else (62, 44, 18, 255), engrave=False)
            cx += ws[i] + 22
            if i < len(NAMES) - 1:
                d.line(U(cx - 11, by0 + 6, cx - 11, by1 - 6), fill=(80, 58, 24, 255), width=S)
                d.line(U(cx - 10, by0 + 6, cx - 10, by1 - 6), fill=(240, 214, 150, 140), width=S)
        text(d, (cx, cy - 8), MORE, PLAIN(12), (60, 42, 16, 255), engrave=False)
        top = by1 + 16
    elif look == "b":
        lane(im, (x, y, x + w, y + 34))
        tabs(im, d, x, y)
        cx = x + 20
        for i, n in enumerate(NAMES):
            tw = ws[i] + 20
            lit = i == LIT
            ty0, ty1 = y + 34, y + 34 + (26 if lit else 20)
            sh = Image.new("RGBA", im.size)
            ImageDraw.Draw(sh).rounded_rectangle(U(cx + 1, ty0, cx + tw + 1, ty1 + 2), radius=4 * S,
                                                 fill=(0, 0, 0, 150))
            im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(1.5 * S)))
            tab = Image.new("RGBA", im.size)
            td = ImageDraw.Draw(tab)
            td.rounded_rectangle(U(cx, ty0 - 6, cx + tw, ty1), radius=5 * S,
                                 fill=((70, 58, 36, 255) if lit else (40, 37, 33, 255)),
                                 outline=(GOLD + (255,)) if lit else (70, 64, 52, 255), width=S)
            im.alpha_composite(tab)
            d.line(U(cx + 1, ty0, cx + tw - 1, ty0), fill=(0, 0, 0, 200), width=S)
            text(d, (cx + 10, ty0 + (6 if lit else 3)), n, f, GOLD_L if lit else DIM)
            cx += tw + 4
        text(d, (cx + 6, y + 37), MORE, PLAIN(12), GOLD)
        top = y + 34 + 26 + 14
    elif look == "c":
        lane(im, (x, y, x + w, y + 32))
        tabs(im, d, x, y)
        cy0, cy1 = y + 38, y + 64
        deep(im, (x + 4, cy0, x + w - 4, cy1), shadow=3)
        raised(im, (x + 9, cy0 + 4, x + w - 9, cy1 - 4))
        cx, cy = x + 28, (cy0 + cy1) / 2
        for i, n in enumerate(NAMES):
            if i == LIT:
                bx0, bx1, by0, by1 = cx - 9, cx + ws[i] + 9, cy0 + 5, cy1 - 5
                c = 3
                d.polygon([tuple(U(*p)) for p in ((bx0 + c, by0), (bx1 - c, by0), (bx1, by0 + c), (bx1, by1 - c),
                                                  (bx1 - c, by1), (bx0 + c, by1), (bx0, by1 - c), (bx0, by0 + c))],
                          fill=(40, 32, 18, 255), outline=GOLD + (255,))
            text(d, (cx, cy - 8), n, f, GOLD_L if i == LIT else DIM)
            cx += ws[i] + 26
            if i < len(NAMES) - 1:
                rx = cx - 13
                d.ellipse(U(rx - 3, cy - 3, rx + 3, cy + 3), fill=BRASS_M + (255,), outline=(40, 30, 14, 255))
                d.ellipse(U(rx - 1.5, cy - 2, rx + 0.5, cy), fill=(255, 236, 180, 220))
        text(d, (cx, cy - 8), MORE, PLAIN(12), GOLD)
        top = cy1 + 14
    elif look == "d":
        lane(im, (x, y, x + w, y + 32))
        tabs(im, d, x, y)
        ly = y + 64
        cx = x + 24
        marks = []
        for i, n in enumerate(NAMES):
            mid = cx + ws[i] / 2
            marks.append(mid)
            text(d, (mid, y + 40), n, f, GOLD_L if i == LIT else DIM, "ma")
            cx += ws[i] + 22
        text(d, (cx, y + 40), MORE, PLAIN(12), GOLD)
        # the line ruled across: dark cut, gold over it; a tick a section; small ticks between
        d.line(U(x + 12, ly + 1, x + w - 12, ly + 1), fill=(0, 0, 0, 180), width=S)
        d.line(U(x + 12, ly, x + w - 12, ly), fill=GOLD_D + (255,), width=S)
        for i, m in enumerate(marks):
            d.line(U(m, ly - 5, m, ly), fill=GOLD_D + (255,), width=S)
            if i < len(marks) - 1:
                for k in (1, 2, 3):
                    t = m + (marks[i + 1] - m) * k / 4
                    d.line(U(t, ly - 2, t, ly), fill=GOLD_D + (160,), width=S)
        # the diamond at the one in view, a glow under it
        glow(im, marks[LIT], ly, 30, 12, alpha=90)
        diamond(d, marks[LIT], ly, 5, GOLD_L + (255,))
        diamond(d, marks[LIT], ly, 2.5, (90, 66, 24, 255))
        top = ly + 18
    section_below(im, d, x, w, top)
    return im


LOOKS = [("now", "Now", "Dim names on the tab lane's lower step: a second line of tabs."),
         ("a", "A  Brass rule", "A strip of brass, the names struck into it; a notch under the one in view."),
         ("b", "B  Thumb tabs", "Tabs hanging from the plaque, as a ledger's thumb index; the one in view longer."),
         ("c", "C  Rivet rail", "A raised strip in a channel, rivets between; the one in view in a gold cartouche."),
         ("d", "D  Scale", "A gold line ruled across, a tick a section; a diamond rides to the one in view.")]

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
    out = "/workspace/index-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
