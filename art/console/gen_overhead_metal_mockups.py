r"""Mockups: the overhead (console/overhead.lua, pick B's one row) in the
shapes of the /mui and roll-card restyle, its own colours kept (2026-12-12,
the user's: "the window style we've implemented recently on the loot rolls
and /mui menu would look good for the shape, but the colour palette should
remain as it is (class based, golden)").

The iron kit's pieces (media/bags: face, plate, key, socket, head;
media/window: the bezel) recoloured: the face into the overhead's brown
(NAVY_TOP..NAVY_BOTTOM), the frame and the metal into its gold. The cells
keep their class fills. Standing on the screen's foot, as it does now.

    A  framed plate, sunk wells   one framed plate a tier, cut corners; each
                                  cell sunk in a well, its chip in a round
                                  bezel; the bar's icons each in a socket
    B  raised keys                each cell a raised plate on the tier; the
                                  bar's icons as keys in a sunk lane
    C  crest                      as A, the bar's tier the window's head band
                                  (the roll cards' and settings' head), its
                                  icons set in it

Each shown for the hunter and the shaman of the user's screenshots
(2026-12-12_02-27-34 / 02-25-50), and as today for comparison.

    python3 art/console/gen_overhead_metal_mockups.py -> /workspace/overhead-metal-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "settings"))
from gen_dashboard_mockups import FACE, PLATE, KEY, HEAD, S, SERIF, PLAIN, U, tiled, three, text, tex  # noqa: E402

OUT = "/workspace/overhead-metal-mockup.png"
SOCKET = tex("bags/socket.tga")
BEZEL_S = tex("window/bezel-s.tga")

# the overhead's own palette (art/console/gen_overhead.py)
GOLD, GOLD_D, GOLD_L = (196, 165, 87), (138, 112, 52), (232, 201, 110)
BROWN_T, BROWN_B = (47, 39, 19), (72, 60, 31)
INK, TEXT = (18, 17, 16), (242, 234, 210)

DU, DT = 30, 30
CELL_H = DU - 8
GAP, ICON = 4, 22

# ------------------------------------------------------------ recolouring
def ramp(t, lo, hi, gamma=1.0):
    """grey t (by its luminance) onto lo..hi, alpha kept"""
    g = t.convert("LA")
    lum = g.split()[0].point(lambda v: int(255 * (v / 255) ** gamma))
    out = Image.merge("RGB", [lum.point(lambda v, a=a, b=b: int(a + (b - a) * v / 255)) for a, b in zip(lo, hi)])
    out.putalpha(t.split()[3])
    return out


FACE_B = ramp(FACE, (16, 13, 7), (108, 90, 50), 0.9)          # the iron as the brown
PLATE_G = ramp(PLATE, (10, 8, 4), (250, 222, 140), 0.8)       # the frame as the gold
KEY_G = ramp(KEY, (14, 11, 6), (200, 170, 96), 1.1)
HEAD_G = ramp(HEAD, (30, 22, 8), (236, 200, 112), 0.9)
SOCKET_G = ramp(SOCKET, (8, 6, 3), (230, 196, 110), 0.9)
BEZEL_G = ramp(BEZEL_S, (8, 6, 3), (240, 206, 120), 0.9)


def draw(im):
    return ImageDraw.Draw(im, "RGBA")


# ------------------------------------------------------------ the people
HUNTER = {
    "cells": [("focus", "Aen", (171, 212, 115), 1.0, (40, 60, 220), 0.72),
              ("friend", "Aen", (171, 212, 115), 1.0, (40, 60, 220), 0.72),
              ("paw", "Bird of Prey", (64, 160, 60), 0.72, (220, 120, 60), 1.0)],
    "icons": [(150, 40, 30), (180, 110, 40), (40, 140, 160), (200, 80, 20), (90, 110, 120), (120, 120, 130),
              (150, 160, 170)],
    "over_pet": True,
}
SHAMAN = {
    "cells": [("friend", "Ahry", (0, 112, 222), 1.0, (40, 60, 220), 0.9),
              ("paw", "Shadowfiend", (150, 150, 150), 0.75, (60, 110, 220), 0.9)],
    "icons": [(150, 50, 30), (170, 170, 40), (220, 110, 30), (110, 170, 220), (200, 120, 220), (110, 110, 110)],
    "over_pet": False,
}
CHIPS = {"focus": "target", "friend": "friend", "paw": "paw"}   # media/overhead/icon-*.tga


def layout(p, cell_w=210):
    """(unit tier width, tray width, tray centre) in game units, as Fit"""
    n = len(p["cells"])
    uw = n * cell_w + (n - 1) * GAP + 2 * DU + 2 * 4
    tw = len(p["icons"]) * (ICON + 2) - 2 + 2 * DT + 2 * 4
    tx = 0
    if p["over_pet"]:
        for _ in range(8):
            cw = (uw - 2 * DU - 8 - (n - 1) * GAP) / n
            left = -(n * cw + (n - 1) * GAP) / 2
            tx = left + (n - 1) * (cw + GAP) + cw / 2
            need = 2 * (abs(tx) + tw / 2) + 2 * DU + 2 * 10
            if need <= uw:
                break
            uw = need
    return uw, tw, tx


# ------------------------------------------------------------ the pieces
def icon(im, x, y, size, colour):
    d = draw(im)
    a = U(x, y, x + size, y + size)
    top = tuple(min(255, c + 60) for c in colour)
    for i in range(a[3] - a[1]):
        k = i / max(1, a[3] - a[1])
        c = tuple(int(top[j] + (colour[j] - top[j]) * k) for j in range(3))
        d.line([a[0], a[1] + i, a[2], a[1] + i], fill=c + (255,))
    d.rectangle(a, outline=(0, 0, 0, 220), width=S)


def chip(im, x, y, h, name, round_=False):
    """the role/unit glyph at a cell's left"""
    if round_:
        d = draw(im)
        d.ellipse(U(x, y, x + h, y + h), fill=(12, 10, 7, 255), outline=GOLD + (255,), width=S)
        d.arc(U(x + 1, y + 1, x + h - 1, y + h - 1), 200, 340, fill=GOLD_L + (200,), width=S)
    else:
        d = draw(im)
        d.rectangle(U(x, y, x + h, y + h), fill=(14, 12, 9, 255), outline=GOLD_D + (255,), width=S)
    # the art fills the texture's top-left 18 (the game's texcoords)
    g = tex("overhead/icon-%s.tga" % CHIPS[name]).crop((0, 0, 18, 18))
    if g is not None:
        # the texture holds its own dark square: the glyph is what is bright
        gs = g.resize(tuple(U(h * 0.8, h * 0.8)), Image.LANCZOS)
        solid = Image.new("RGBA", gs.size, GOLD_L + (255,))
        solid.putalpha(gs.convert("L").point(lambda v: max(0, min(255, (v - 60) * 3))))
        im.alpha_composite(solid, tuple(U(x + h * 0.1, y + h * 0.1)))


def bars(im, x0, y0, x1, y1, cell):
    """the cell's health and power, the name and percentage over them"""
    _, name, hc, hv, pc, pv = cell
    d = draw(im)
    ph = 3
    hy1 = y1 - ph - 1
    d.rectangle(U(x0, y0, x1, y1), fill=(8, 8, 8, 255))
    hx = x0 + (x1 - x0) * hv
    top = tuple(min(255, int(c * 1.08)) for c in hc)
    a = U(x0, y0, hx, hy1)
    for i in range(a[3] - a[1]):
        k = i / max(1, a[3] - a[1])
        c = tuple(int(top[j] + (hc[j] - top[j]) * k) for j in range(3))
        d.line([a[0], a[1] + i, a[2], a[1] + i], fill=c + (255,))
    d.rectangle(U(x0, y1 - ph, x0 + (x1 - x0) * pv, y1), fill=pc + (255,))
    text(d, (x0 + 4, y0 + 1), name, SERIF(10), TEXT)
    text(d, (x1 - 4, y0 + 1), "%d%%" % round(hv * 100), PLAIN(11), TEXT, anchor="ra")


CUT = 7          # the frame's corner cut, in game units


def cut_mask(size, box, cut):
    """the tier's shape: a rectangle with its top corners cut"""
    m = Image.new("L", size, 0)
    x0, y0, x1, y1 = U(*box)
    c = U(cut)[0]
    ImageDraw.Draw(m).polygon([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1), (x0, y1), (x0, y0 + c)], fill=255)
    return m


def frame_tier(im, cx, y, w, h, base, top_y, band=False):
    """a tier: the overhead's brown, the iron's grain faint in it, inside a
    gold frame with cut top corners; its foot runs past the screen's"""
    x0, x1 = cx - w / 2, cx + w / 2
    foot = base + 12
    layer = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(layer)
    a = U(x0, y, x1, foot)
    for i in range(a[1], min(a[3], layer.height)):
        k = (i - a[1]) / max(1, a[3] - a[1])
        c = tuple(int(BROWN_T[j] + (BROWN_B[j] - BROWN_T[j]) * k) for j in range(3))
        d.line([a[0], i, a[2], i], fill=c + (255,))
    grain = Image.new("RGBA", im.size)
    tiled(grain, (x0, y, x1, foot), FACE_B)
    layer = Image.blend(layer, Image.alpha_composite(layer, grain), 0.35)
    if band:
        # the window's head band, in the gold, filling the tier
        three(layer, HEAD_G, (x0, y, x1, y + h), 96)
    mask = cut_mask(im.size, (x0, y, x1, foot), CUT)
    shadow = Image.new("RGBA", im.size, (0, 0, 0, 0))
    shadow.putalpha(mask.point(lambda v: int(v * 0.6)))
    im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(3 * S)))
    layer.putalpha(mask)
    im.alpha_composite(layer)
    # the frame: a gold rim, lit above, darker down the sides, a dark line inside
    d = draw(im)
    X0, Y0, X1, Y1 = U(x0, y, x1, foot)
    c = U(CUT)[0]
    outer = [(X0, Y1), (X0, Y0 + c), (X0 + c, Y0), (X1 - c, Y0), (X1, Y0 + c), (X1, Y1)]
    d.line(outer, fill=GOLD + (255,), width=2 * S, joint="curve")
    i1 = 2 * S
    inner = [(X0 + i1, Y1), (X0 + i1, Y0 + c + i1 // 2), (X0 + c + i1 // 2, Y0 + i1), (X1 - c - i1 // 2, Y0 + i1),
             (X1 - i1, Y0 + c + i1 // 2), (X1 - i1, Y1)]
    d.line(inner, fill=(20, 15, 6, 230), width=S)
    d.line([(X0 + c, Y0), (X1 - c, Y0)], fill=GOLD_L + (255,), width=S)


def plate(im, box):
    """a cell's plate standing on the tier: gold-edged, lit above, its shadow under"""
    x0, y0, x1, y1 = box
    sh = Image.new("RGBA", im.size)
    ImageDraw.Draw(sh).rectangle(U(x0 + 1, y1, x1 - 1, y1 + 2), fill=(0, 0, 0, 170))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(S)))
    d = draw(im)
    d.rectangle(U(x0, y0, x1, y1), fill=(20, 16, 8, 255), outline=GOLD_D + (255,), width=S)
    d.line(U(x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=GOLD_L + (170,), width=S)
    d.line(U(x0 + 1, y1 - 1, x1 - 1, y1 - 1), fill=(0, 0, 0, 200), width=S)


def well(im, box):
    """a cell's well sunk in the tier: ink, a shade under its top, a gold lip below"""
    x0, y0, x1, y1 = box
    d = draw(im)
    d.rectangle(U(x0, y0, x1, y1), fill=(8, 7, 5, 235))
    sh = Image.new("RGBA", im.size)
    a = U(x0, y0, x1, y0 + 3)
    ImageDraw.Draw(sh).rectangle(a, fill=(0, 0, 0, 160))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(S)))
    d.line(U(x0, y0, x1, y0), fill=(0, 0, 0, 220), width=S)
    d.line(U(x0, y1, x1, y1), fill=GOLD_D + (230,), width=S)
    d.line(U(x1, y0, x1, y1), fill=GOLD_D + (140,), width=S)


# ------------------------------------------------------------ the looks
def scene(p, look, W=900, H=96):
    im = Image.new("RGBA", tuple(U(W, H)), (0, 0, 0, 0))
    # the world behind: a dusk gradient
    d = draw(im)
    for i in range(im.height):
        k = i / im.height
        d.line([0, i, im.width, i], fill=(int(36 - 14 * k), int(44 - 16 * k), int(44 - 18 * k), 255))
    cx, base = W / 2, H
    uw, tw, tx = layout(p)
    k = min(1.0, (W - 20) / uw)
    uw, tw, tx = uw * k, tw, tx * k
    uy, ty = base - DU, base - DU - DT
    n = len(p["cells"])
    # the bar's tier first: the unit tier sits over its foot
    tcx = cx + tx
    if look == "C":
        frame_tier(im, tcx, ty, tw, DT + 8, base, ty, band=True)
    else:
        frame_tier(im, tcx, ty, tw, DT + 8, base, ty)
    frame_tier(im, cx, uy, uw, DU, base, uy)
    # the bar's icons
    rw = len(p["icons"]) * (ICON + 2) - 2
    x = tcx - rw / 2
    for c in p["icons"]:
        iy = ty + 5
        if look in ("A", "C"):
            s = SOCKET_G.resize(tuple(U(ICON + 6, ICON + 6)), Image.LANCZOS)
            im.alpha_composite(s, tuple(U(x - 3, iy - 3)))
            icon(im, x + 1, iy + 1, ICON - 2, c)
        else:
            three(im, KEY_G, (x - 1, iy - 1, x + ICON + 1, iy + ICON + 1), 32)
            icon(im, x + 2, iy + 2, ICON - 4, c)
        x += ICON + 2
    if look == "B":
        pass
    # the cells
    floor = uw - 2 * DU - 8
    cw = (floor - (n - 1) * GAP) / n
    left = cx - (n * cw + (n - 1) * GAP) / 2
    cy0 = uy + 5
    for i, cell in enumerate(p["cells"]):
        x0 = left + i * (cw + GAP)
        x1 = x0 + cw
        ch = CELL_H - 2
        if look == "B":
            plate(im, (x0, cy0 - 1, x1, cy0 + ch + 1))
            chip(im, x0 + 2, cy0 + 1, ch - 2, cell[0], round_=False)
            bars(im, x0 + ch + 2, cy0 + 1, x1 - 3, cy0 + ch - 1, cell)
        else:
            well(im, (x0, cy0 - 1, x1, cy0 + ch + 1))
            chip(im, x0 + 1, cy0, ch, cell[0], round_=True)
            bars(im, x0 + ch + 3, cy0 + 2, x1 - 2, cy0 + ch - 1, cell)
            # the gold line round the bars, the class's lit edge
    return im


def today(path, W=900, H=96):
    src = Image.open(path).convert("RGBA")
    w, h = src.size
    k = min(U(W)[0] / w, U(H)[0] / h)
    t = src.resize((int(w * k), int(h * k)), Image.LANCZOS)
    im = Image.new("RGBA", tuple(U(W, H)), (20, 24, 24, 255))
    im.alpha_composite(t, ((im.width - t.width) // 2, im.height - t.height))
    return im


def main():
    looks = [("today", "Today"),
             ("A", "A  Framed plate: each tier the plate's frame in gold, cells sunk in wells, chips in round "
                   "bezels, icons in sockets"),
             ("B", "B  Raised keys: each cell a raised plate on the tier, the bar's icons as gold keys"),
             ("C", "C  Crest: as A, the bar's tier the head band, its icons set in sockets")]
    W, H = 900, 96
    pad, lab = 12, 26
    tw, th = U(W)[0], U(H)[0]
    sheet = Image.new("RGB", (pad + 2 * (tw + pad), pad + len(looks) * (U(lab)[0] + th + pad)), (11, 12, 16))
    d = ImageDraw.Draw(sheet)
    for r, (key, label) in enumerate(looks):
        y = pad + r * (U(lab)[0] + th + pad)
        d.text((pad, y + 6), label, fill=TEXT, font=SERIF(11))
        for c, (p, shot) in enumerate([(HUNTER, "2026-12-12_02-27-34.png"), (SHAMAN, "2026-12-12_02-25-50.png")]):
            img = today("/workspace/" + shot, W, H) if key == "today" else scene(p, key, W, H)
            sheet.paste(img.convert("RGB"), (pad + c * (tw + pad), y + U(lab)[0]))
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()
