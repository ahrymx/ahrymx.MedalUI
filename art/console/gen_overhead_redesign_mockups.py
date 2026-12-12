r"""Mockups: full redesigns of the overhead's two rows (2026-12-12, the
user's: "looks clunky and unrefined ... maybe the action bar row should look
a little different rather than the same surface stacked on top"). The
overhead's palette kept (its brown, its gold, class fills); the real spell
icons cut from the user's screenshots (2026-12-12_02-49-58, 02-25-50).

    Today  the framed plate, the bar's plate stacked on it
    A  shelf    the unit row one slim plate, its cells compartments with
                ridges between; the bar no plate at all: its icons stand
                on a gold rail rising off the pet's compartment, each in a
                gold rim, the world showing between
    B  glass    the unit row as A; the bar a strip of dark glass with a
                gold hairline along its top and its ends cut at 45 degrees
                into the row, its icons flush in it
    C  tab      the bar a tab of the row, one outline: its shoulders slope
                down into the row; its face sunk (a lane), the icons in it

Each look for three states: the hunter's pet alone with seven slots, the
hunter with everything (focus, target of target, pet, ten slots), the
shaman (target of target, Shadowfiend, six totems, centred).

    python3 art/console/gen_overhead_redesign_mockups.py -> /workspace/overhead-redesign-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MEDIA = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media")
FONTS = os.path.join(MEDIA, "fonts")
OUT = "/workspace/overhead-redesign-mockup.png"
S = 3                                   # pixels a game unit

GOLD, GOLD_D, GOLD_L = (196, 165, 87), (138, 112, 52), (240, 212, 136)
BROWN_T, BROWN_B = (47, 39, 19), (72, 60, 31)
INK, TEXT, PCT = (10, 8, 5), (242, 234, 210), (232, 201, 110)

DU = 30                                 # the unit row's height
CELL_H = 22
GAP, MARGIN, SIDE = 4, 4, 6
ICON, IGAP = 22, 2


def U(*v):
    return [int(round(x * S)) for x in v]


def font(name, n):
    return ImageFont.truetype(os.path.join(FONTS, name), int(n * S))


SERIF = lambda n: font("MarcellusSC-Regular.ttf", n)   # noqa: E731
PLAIN = lambda n: font("Forum-Regular.ttf", n)         # noqa: E731


def draw(im):
    return ImageDraw.Draw(im, "RGBA")


def text(im, xy, s, f, fill, anchor="la"):
    d = draw(im)
    x, y = U(*xy)
    for dx, dy in ((-S, 0), (S, 0), (0, -S), (0, S)):
        d.text((x + dx // 2, y + dy // 2), s, font=f, fill=(0, 0, 0, 220), anchor=anchor)
    d.text((x, y), s, font=f, fill=fill, anchor=anchor)


# ------------------------------------------------------------ the icons
def cut_icons():
    h = Image.open("/workspace/2026-12-12_02-49-58.png").convert("RGBA")
    hunter = [h.crop((int(64 + i * 32.25), 27, int(64 + i * 32.25) + 25, 52)) for i in range(7)]
    sh = Image.open("/workspace/2026-12-12_02-25-50.png").convert("RGBA")
    shaman = [sh.crop((int(226.5 + i * 31.25), 31, int(226.5 + i * 31.25) + 24, 55)) for i in range(6)]
    return hunter, shaman


HUNTER_ICONS, SHAMAN_ICONS = cut_icons()


def paste_icon(im, src, x, y, size):
    im.alpha_composite(src.resize(tuple(U(size, size)), Image.LANCZOS), tuple(U(x, y)))


# ------------------------------------------------------------ the cells
CHIP = {"focus": "target", "tot": "friend", "pet": "paw"}


def chip(im, x, y, h, who):
    d = draw(im)
    d.ellipse(U(x, y, x + h, y + h), fill=(12, 10, 7, 255), outline=GOLD + (255,), width=S)
    g = Image.open(os.path.join(MEDIA, "overhead", "icon-%s.tga" % CHIP[who])).convert("RGBA").crop((0, 0, 18, 18))
    gs = g.resize(tuple(U(h * 0.8, h * 0.8)), Image.LANCZOS)
    solid = Image.new("RGBA", gs.size, GOLD_L + (255,))
    solid.putalpha(gs.convert("L").point(lambda v: max(0, min(255, (v - 60) * 3))))
    im.alpha_composite(solid, tuple(U(x + h * 0.1, y + h * 0.1)))


def bars(im, x0, y0, x1, y1, cell):
    who, name, hc, hv, pc, pv = cell
    d = draw(im)
    ph = 3
    d.rectangle(U(x0, y0, x1, y1), fill=(6, 5, 4, 255))
    a = U(x0, y0, x0 + (x1 - x0) * hv, y1 - ph - 1)
    top = tuple(min(255, int(c * 1.12)) for c in hc)
    for i in range(a[3] - a[1]):
        k = i / max(1, a[3] - a[1])
        c = tuple(int(top[j] + (hc[j] - top[j]) * k) for j in range(3))
        d.line([a[0], a[1] + i, a[2], a[1] + i], fill=c + (255,))
    d.rectangle(U(x0, y1 - ph, x0 + (x1 - x0) * pv, y1), fill=pc + (255,))
    text(im, (x0 + 4, y0 + 1), name, SERIF(10), TEXT)
    text(im, (x1 - 4, y0 + 1), "%d%%" % round(hv * 100), PLAIN(11), PCT, anchor="ra")


def cell(im, x0, y0, x1, c, sunk=True):
    """a compartment's contents: the chip, then the bars"""
    h = CELL_H
    chip(im, x0 + 1, y0 + 2, h - 4, c[0])
    bars(im, x0 + h, y0 + 2, x1 - 2, y0 + h - 2, c)


# ------------------------------------------------------------ the surfaces
def gradient(im, box, top, foot, mask=None):
    layer = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(layer)
    a = U(*box)
    for i in range(a[1], a[3]):
        k = (i - a[1]) / max(1, a[3] - a[1])
        d.line([a[0], i, a[2], i], fill=tuple(int(top[j] + (foot[j] - top[j]) * k) for j in range(3)) + (255,))
    if mask is not None:
        layer.putalpha(Image.composite(layer.split()[3], Image.new("L", im.size, 0), mask))
    im.alpha_composite(layer)


def shadow(im, poly, blur=3, alpha=150):
    sh = Image.new("RGBA", im.size)
    ImageDraw.Draw(sh).polygon([tuple(U(x, y)) for x, y in poly], fill=(0, 0, 0, alpha))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(blur * S)))


def poly_mask(im, poly):
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).polygon([tuple(U(x, y)) for x, y in poly], fill=255)
    return m


def outline(im, pts_, colour, width=1, closed=False):
    d = draw(im)
    p = [tuple(U(x, y)) for x, y in pts_]
    if closed:
        p.append(p[0])
    d.line(p, fill=colour, width=int(width * S), joint="curve")


def unit_row(im, cx, base, w, cells, cut=6, tab=None):
    """the unit row standing on the screen's foot: a slim plate, gold framed,
    its top corners cut; its cells compartments, ridges between. tab:
    (left, right, height, shoulder) of look C's tab, drawn in one outline."""
    x0, x1, top = cx - w / 2, cx + w / 2, base - DU
    if tab:
        tl, tr, th, sh = tab
        ty = top - th
        poly = [(x0, base + 4)]
        if tl <= x0 + 0.5:                       # the tab meets the row's left end: one side
            poly += [(x0, ty + cut), (x0 + cut, ty)]
        else:
            poly += [(x0, top + cut), (x0 + cut, top), (tl - sh, top), (tl, ty)]
        if tr >= x1 - 0.5:
            poly += [(x1 - cut, ty), (x1, ty + cut)]
        else:
            poly += [(tr, ty), (tr + sh, top), (x1 - cut, top), (x1, top + cut)]
        poly += [(x1, base + 4)]
    else:
        poly = [(x0, base + 4), (x0, top + cut), (x0 + cut, top), (x1 - cut, top), (x1, top + cut), (x1, base + 4)]
    shadow(im, poly, 3, 170)
    gradient(im, (x0, top - (tab[2] if tab else 0), x1, base), BROWN_T, BROWN_B, poly_mask(im, poly))
    outline(im, poly[1:-1], GOLD + (255,), 1.6)
    # a lit hairline just inside the top
    inner = [(x + (0.9 if x < cx else -0.9), y + 0.9) for x, y in poly[1:-1]]
    outline(im, inner, GOLD_L + (90,), 0.6)
    n = len(cells)
    floor = w - 2 * SIDE - 2 * MARGIN
    cw = (floor - (n - 1) * GAP) / n
    left = cx - (n * cw + (n - 1) * GAP) / 2
    cy = top + 4
    out = []
    for i, c in enumerate(cells):
        a = left + i * (cw + GAP)
        # the compartment: sunk ink, its top in shadow
        d = draw(im)
        d.rectangle(U(a, cy, a + cw, cy + CELL_H), fill=(14, 11, 6, 235))
        d.line(U(a, cy, a + cw, cy), fill=(0, 0, 0, 200), width=S)
        d.line(U(a, cy + CELL_H, a + cw, cy + CELL_H), fill=GOLD_D + (200,), width=S)
        cell(im, a, cy, a + cw, c)
        if i:
            # the ridge: a raised gold line in the gap, the row's height
            rx = a - GAP / 2
            d.line(U(rx - 1, top + 2, rx - 1, base), fill=(0, 0, 0, 160), width=S)
            d.line(U(rx, top + 2, rx, base), fill=GOLD + (255,), width=S)
            d.line(U(rx + 1, top + 2, rx + 1, base), fill=(0, 0, 0, 120), width=S)
        out.append((a, a + cw))
    return out, top


def icons_row(im, icons, x, y, rim=False):
    for i, ic in enumerate(icons):
        ix = x + i * (ICON + IGAP)
        if rim:
            d = draw(im)
            d.rectangle(U(ix - 1.5, y - 1.5, ix + ICON + 1.5, y + ICON + 1.5), fill=(0, 0, 0, 255))
            d.rectangle(U(ix - 1, y - 1, ix + ICON + 1, y + ICON + 1), outline=GOLD + (255,), width=S)
        paste_icon(im, ic, ix, y, ICON)
        draw(im).rectangle(U(ix, y, ix + ICON, y + ICON), outline=(0, 0, 0, 230), width=S)


def bar_span(n):
    return n * (ICON + IGAP) - IGAP


# ------------------------------------------------------------ the bar, three ways
def bar_shelf(im, icons, right, top, pet_left):
    """A: no plate; a gold rail rising off the row, the icons standing on it"""
    bw = bar_span(len(icons))
    x1 = right - 6
    x0 = min(pet_left + 6, x1 - bw)
    ix = x1 - bw if x0 < pet_left + 6 else x0 + (x1 - x0 - bw) / 2
    rail = top - 2
    shadow(im, [(ix - 3, rail - ICON - 4), (ix + bw + 3, rail - ICON - 4), (ix + bw + 3, rail), (ix - 3, rail)], 2.5, 120)
    d = draw(im)
    d.rectangle(U(ix - 4, rail, ix + bw + 4, rail + 2), fill=GOLD + (255,))
    d.line(U(ix - 4, rail, ix + bw + 4, rail), fill=GOLD_L + (255,), width=S)
    for px in (ix - 4, ix + bw + 2):
        d.rectangle(U(px, rail, px + 2, top + 1), fill=GOLD_D + (255,))
    icons_row(im, icons, ix, rail - ICON - 2, rim=True)


def bar_glass(im, icons, right, top, pet_left, centred=None):
    """B: a strip of dark glass, a gold hairline along its top, its ends cut
    at 45 degrees down into the row"""
    bw = bar_span(len(icons))
    h = ICON + 6
    if centred is not None:
        x0, x1 = centred - bw / 2 - 6, centred + bw / 2 + 6
    else:
        x1 = right - 2
        x0 = min(pet_left + 2, x1 - bw - 12)
    poly = [(x0 - h, top + 1), (x0, top - h), (x1, top - h), (x1 + (h if centred is not None else 0), top + 1)]
    if centred is None:
        poly = [(x0 - h, top + 1), (x0, top - h), (x1, top - h), (x1, top + 1)]
    shadow(im, poly, 2, 130)
    layer = Image.new("RGBA", im.size)
    gradient(layer, (x0 - h, top - h, x1 + h, top + 1), (30, 28, 26), (4, 4, 6), poly_mask(im, poly))
    layer.putalpha(layer.split()[3].point(lambda v: int(v * 0.86)))
    im.alpha_composite(layer)
    # the sheen: a pale band down the glass's top third
    sheen = Image.new("RGBA", im.size)
    gradient(sheen, (x0 - h, top - h, x1 + h, top - h + 9), (255, 250, 235), (255, 250, 235), poly_mask(im, poly))
    sheen.putalpha(sheen.split()[3].point(lambda v: int(v * 0.07)))
    im.alpha_composite(sheen)
    outline(im, [poly[0], poly[1], poly[2], poly[3]], GOLD_D + (230,), 1)
    outline(im, [poly[1], poly[2]], GOLD_L + (255,), 1)
    ix = x0 + ((x1 - x0) - bw) / 2
    icons_row(im, icons, ix, top - h + 3)


def bar_tab(im, icons, tl, tr, ty):
    """C's tab face: a sunk lane, the icons in it"""
    bw = bar_span(len(icons))
    d = draw(im)
    lx0, lx1 = tl + 4, tr - 6
    d.rectangle(U(lx0, ty + 3, lx1, ty + 3 + ICON + 4), fill=(8, 6, 3, 220))
    d.line(U(lx0, ty + 3, lx1, ty + 3), fill=(0, 0, 0, 230), width=S)
    d.line(U(lx0, ty + 7 + ICON, lx1, ty + 7 + ICON), fill=GOLD_D + (220,), width=S)
    icons_row(im, icons, lx0 + ((lx1 - lx0) - bw) / 2, ty + 5)


# ------------------------------------------------------------ the states
FOCUS = ("focus", "Lady Sacrolash", (64, 140, 200), 0.60, (60, 110, 220), 0.8)
TANK = ("tot", "Main Tank", (199, 156, 110), 0.88, (200, 40, 40), 0.5)
BIRD = ("pet", "Bird of Prey", (60, 160, 60), 1.0, (220, 120, 50), 1.0)
AHRY = ("tot", "Ahry", (0, 112, 222), 1.0, (40, 70, 220), 0.9)
FIEND = ("pet", "Shadowfiend", (150, 150, 150), 0.75, (60, 110, 220), 0.9)

STATES = [
    ("Hunter: the pet, seven slots", [BIRD], HUNTER_ICONS, True),
    ("Hunter: focus, target of target, pet, ten slots", [FOCUS, TANK, BIRD], HUNTER_ICONS + HUNTER_ICONS[:3], True),
    ("Shaman: target of target, Shadowfiend, totems", [AHRY, FIEND], SHAMAN_ICONS, False),
]


def width(n):
    return n * 200 + (n - 1) * GAP + 2 * SIDE + 2 * MARGIN


def scene(look, cells, icons, over_pet, W=700, H=82):
    im = Image.new("RGBA", tuple(U(W, H)))
    d = draw(im)
    for i in range(im.height):
        k = i / im.height
        d.line([0, i, im.width, i], fill=(int(34 - 12 * k), int(42 - 14 * k), int(42 - 16 * k), 255))
    cx, base = W / 2, H
    n = len(cells)
    w = width(n)
    bw = bar_span(len(icons))
    if look == "C":
        # the tab: over the pet's compartment (as wide, longer bars toward the centre), else centred
        right = cx + w / 2
        cw = (w - 2 * SIDE - 2 * MARGIN - (n - 1) * GAP) / n
        pet_left = right - SIDE - MARGIN - cw - GAP / 2 if n > 1 else cx - w / 2
        if over_pet and n == 1:
            tl, tr = cx - w / 2, right            # the pet alone: the tab is the whole row
        elif over_pet:
            tr = right
            tl = min(pet_left + 8, tr - bw - 16)
        else:
            tl, tr = cx - bw / 2 - 10, cx + bw / 2 + 10
        th = ICON + 10
        unit_row(im, cx, base, w, cells, tab=(tl, tr, th, 10))
        bar_tab(im, icons, tl, tr, base - DU - th)
        return im
    spans, top = unit_row(im, cx, base, w, cells)
    pet_left = spans[-1][0] if over_pet else None
    right = cx + w / 2
    if look == "A":
        if over_pet:
            bar_shelf(im, icons, right, top, pet_left)
        else:
            bar_shelf(im, icons, cx + bw / 2 + 6, top, cx - bw / 2 - 6)
    elif look == "B":
        if over_pet:
            bar_glass(im, icons, right, top, pet_left)
        else:
            bar_glass(im, icons, None, top, None, centred=cx)
    return im


def today(path, W=700, H=82):
    src = Image.open(path).convert("RGBA")
    k = min(U(W)[0] / src.width, U(H)[0] / src.height)
    t = src.resize((int(src.width * k), int(src.height * k)), Image.LANCZOS)
    im = Image.new("RGBA", tuple(U(W, H)), (20, 24, 24, 255))
    im.alpha_composite(t, ((im.width - t.width) // 2, im.height - t.height))
    return im


def main():
    looks = [("today", "Today"),
             ("A", "A  Shelf: the row one slim plate of compartments; the bar no plate, its icons on a gold rail"),
             ("B", "B  Glass: the bar a strip of dark glass, a gold hairline on top, its ends cut into the row"),
             ("C", "C  Tab: the bar a tab of the row, one outline, its shoulders sloping down; its face a sunk lane")]
    W, H, pad, lab = 700, 82, 10, 24
    tw, th = U(W)[0], U(H)[0]
    sheet = Image.new("RGB", (pad + 3 * (tw + pad), pad + len(looks) * (U(lab)[0] + th + pad)), (11, 12, 16))
    d = ImageDraw.Draw(sheet)
    shots = ["2026-12-12_02-49-58.png", "2026-12-12_02-39-38.png", "2026-12-12_02-25-50.png"]
    for r, (key, label) in enumerate(looks):
        y = pad + r * (U(lab)[0] + th + pad)
        d.text((pad, y + 8), label, fill=TEXT, font=SERIF(11))
        for c, (sname, cells, icons, over) in enumerate(STATES):
            img = today("/workspace/" + shots[c], W, H) if key == "today" else scene(key, cells, icons, over, W, H)
            x = pad + c * (tw + pad)
            sheet.paste(img.convert("RGB"), (x, y + U(lab)[0]))
            if r == 0:
                d.text((x + 8, y + U(lab)[0] + 8), sname, fill=(170, 164, 148), font=SERIF(8))
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()
