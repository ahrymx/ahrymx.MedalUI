r"""Mockups: the top Edge Draw and its quick-settings windows (2026-12-12, the
user's: "option panel windows for group unit frames, overhead frames, and
the long resource bar ... a new edge draw on the top"). Built from the
/mui restyle's parts (art/settings/gen_*_mockups.py; media/bags,
media/window).

The top rail is the left draw's, turned to hang from the top edge: tabs side
by side, its ends angled back to the edge, the open window's tab lit. Each
look shows the group frames window opened from it; the bottom row shows the
other two windows' rows in look A (the rows are the same in every look).

    A  hanging plate   the window hangs from the rail itself, flush under
                       its lit tab; a medallion and the name on the iron
    B  head band       a floating window a little below the rail, the
                       bronze head band of the bags and /mui with its
                       glyph, name and close
    C  tab tongue      the lit tab runs down into the window's top as one
                       piece: the tab is the window's head

    python3 art/settings/gen_quick_mockups.py  -> /workspace/quick-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, PLATE, HEAD, GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U,
    tiled, nine, three, text, medallion, key, glyph)
from gen_wells_mockups import lane, rule, switch  # noqa: E402

INK = (16, 14, 12)
W = 300                         # a window's width
ROW = 30                        # a row's height
SEC, CH, RAIL = 46, 14, 40      # a tab's width, the rail's chamfer, its height
TABS = [("side-group", "Group frames"), ("chevron-up", "Overhead"), ("side-two", "Resource bar")]

WINDOWS = {
    "groups": ("side-group", "Group frames", "Unit Frames > Party", [
        ("choice", "Power bars on", "Mana users"),
        ("switch", "Mana in full colour", True),
        ("slider", "Red below", 0.4, "20%"),
        ("switch", "Fade the healthy", True),
        ("slider", "From health", 0.8, "90%"),
        ("switch", "Party: include yourself", False),
        ("buttons", "Edit the party frames", "Edit the raid frames"),
    ]),
    "overhead": ("chevron-up", "Overhead", "Console > Overhead", [
        ("segment", "Screen edge", ["Bottom", "Top"], 0),
        ("ticks", "Frames", [("Pet", True), ("Focus", True), ("ToT", True)]),
        ("ticks", "Bars", [("Pet", True), ("Stance", True), ("Totem", True)]),
        ("slider", "Opacity", 1.0, "100%"),
        ("choice", "Action-bar row", "Always"),
        ("buttons", "Edit the overhead frames", None),
    ]),
    "resource": ("side-two", "Resource bar", "Console > Cast Bars", [
        ("choice", "Shows", "Class resource"),
        ("switch", "Prioritise resource in instances", True),
        ("switch", "Sweep when empty", True),
        ("switch", "Sounds", True),
        ("switch", "Only in combat or instances", True),
        ("switch", "Also as it empties", True),
        ("switch", "Repeat with the sweep", False),
    ]),
}


def draw(im):
    return ImageDraw.Draw(im, "RGBA")


# ------------------------------------------------------------------ controls
def slider(im, x0, x1, y, at, value):
    lane(im, (x0, y + 12, x1 - 40, y + 17))
    d = draw(im)
    fx = x0 + (x1 - 40 - x0) * at
    d.rectangle(U(x0 + 1, y + 13, fx, y + 16), fill=GOLD_D + (255,))
    d.rectangle(U(fx - 3, y + 8, fx + 3, y + 21), fill=GOLD + (255,), outline=(0, 0, 0, 200), width=S)
    text(d, (x1, y + 7), value, PLAIN(12), TEXT, "ra")


def dropdown(im, x0, x1, y, value):
    key(im, (x0, y + 4, x1, y + 26))
    d = draw(im)
    text(d, (x0 + 8, y + 8), value, PLAIN(12), TEXT)
    glyph(im, "chevron-down", x1 - 10, y + 15, 10, GOLD)


def tick(im, x, y, on):
    d = draw(im)
    d.rectangle(U(x, y, x + 14, y + 14), fill=(12, 11, 10, 255), outline=(78, 68, 50, 255), width=S)
    if on:
        d.line([tuple(U(x + 3, y + 7)), tuple(U(x + 6, y + 11)), tuple(U(x + 11, y + 3))], fill=GOLD_L + (255,),
               width=2 * S)


def row(im, x0, x1, y, r):
    d = draw(im)
    kind = r[0]
    if kind == "buttons":
        w = (x1 - x0 - 6) / 2 if r[2] else x1 - x0
        key(im, (x0, y + 3, x0 + w, y + 27), r[1], PLAIN(12))
        if r[2]:
            key(im, (x1 - w, y + 3, x1, y + 27), r[2], PLAIN(12))
        return
    text(d, (x0, y + 8), r[1], PLAIN(13), TEXT)
    if kind == "switch":
        switch(im, x1 - 46, y + 4, r[2])
    elif kind == "slider":
        slider(im, x1 - 150, x1, y, r[2], r[3])
    elif kind == "choice":
        dropdown(im, x1 - 130, x1, y, r[2])
    elif kind == "segment":
        n, w = len(r[2]), 62
        for i, s in enumerate(r[2]):
            bx = x1 - (n - i) * w
            key(im, (bx, y + 4, bx + w - 2, y + 26), s, PLAIN(12), GOLD_L if i == r[3] else DIM, lit=(i == r[3]))
    elif kind == "ticks":
        x = x1
        for name, on in reversed(r[2]):
            tw = PLAIN(12).getlength(name) / S
            x -= tw + 26
            tick(im, x, y + 8, on)
            text(d, (x + 19, y + 8), name, PLAIN(12), TEXT if on else DIM)


def rows(im, x0, x1, y, spec):
    for i, r in enumerate(spec):
        if i:
            rule(im, x0, x1, y, 0.6)
        row(im, x0, x1, y, r)
        y += ROW
    return y


def foot(im, x0, x1, y, where):
    d = draw(im)
    rule(im, x0, x1, y + 4)
    text(d, (x0, y + 14), where, PLAIN(11), DIM)
    key(im, (x1 - 104, y + 10, x1, y + 32), "All options  ›", PLAIN(12), GOLD_L)
    return y + 38


def body_h(spec):
    return len(spec) * ROW


# ------------------------------------------------------------------ the rail
def rail(im, cx, lit, top=0):
    """the left draw turned to hang from the top: ink, its ends angled
    back to the edge, a gold rule between the tabs, the lit tab's wash and
    a gold bar along the edge"""
    n = len(TABS)
    w = n * SEC + 2 * CH
    x0 = cx - w / 2
    d = draw(im)
    pts = [(x0, top), (x0 + w, top), (x0 + w - CH, top + RAIL), (x0 + CH, top + RAIL)]
    d.polygon([tuple(U(*p)) for p in pts], fill=INK + (236,))
    d.line([tuple(U(*p)) for p in (pts[1], pts[2], pts[3], pts[0])], fill=GOLD + (230,), width=S)
    tabs = []
    for i, (g, name) in enumerate(TABS):
        tx = x0 + CH + i * SEC
        if i:
            d.line([tuple(U(tx, top + 8)), tuple(U(tx, top + RAIL - 8))], fill=GOLD_D + (200,), width=S)
        on = i == lit
        if on:
            d.rectangle(U(tx + 1, top, tx + SEC - 1, top + RAIL - 1), fill=GOLD + (34,))
            d.rectangle(U(tx + 4, top, tx + SEC - 4, top + 2), fill=GOLD_L + (255,))
        glyph(im, g, tx + SEC / 2, top + RAIL / 2, 24, GOLD_L if on else (170, 160, 138))
        tabs.append((tx, tx + SEC))
    return tabs


def scene(w, h):
    im = Image.new("RGBA", tuple(U(w, h)))
    d = draw(im)
    for y in range(U(h)[1] if False else U(h)[0]):
        k = y / U(h)[0]
        d.line([0, y, U(w)[0], y], fill=(int(28 + 20 * k), int(36 + 18 * k), int(40 + 10 * k), 255))
    d.line([0, 0, U(w)[0], 0], fill=(0, 0, 0, 255), width=S)
    return im


def shadow(im, box):
    sh = Image.new("RGBA", im.size)
    draw(sh).rectangle(U(*box), fill=(0, 0, 0, 170))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6 * S)))


def cut_plate(im, box, c=8, top_cut=True):
    """the iron in the plate's frame, its corners cut"""
    x0, y0, x1, y1 = box
    tiled(im, box, FACE)
    nine(im, PLATE, box, 64, 14)
    d = draw(im)
    for (ax, ay, sx, sy) in ((x0, y1, 1, -1), (x1, y1, -1, -1)) + (((x0, y0, 1, 1), (x1, y0, -1, 1)) if top_cut else ()):
        poly = [(ax, ay), (ax + sx * c, ay), (ax, ay + sy * c)]
        d.polygon([tuple(U(*p)) for p in poly], fill=(0, 0, 0, 0))
        im.paste((0, 0, 0, 0), None, mask=None) if False else None
        d.line([tuple(U(ax + sx * c, ay)), tuple(U(ax, ay + sy * c))], fill=GOLD + (230,), width=S)


def clear_corners(im, box, c=8, top=True):
    x0, y0, x1, y1 = box
    m = Image.new("L", im.size, 255)
    dm = ImageDraw.Draw(m)
    corners = [(x0, y1, 1, -1), (x1, y1, -1, -1)] + ([(x0, y0, 1, 1), (x1, y0, -1, 1)] if top else [])
    for ax, ay, sx, sy in corners:
        dm.polygon([tuple(U(ax, ay)), tuple(U(ax + sx * c, ay)), tuple(U(ax, ay + sy * c))], fill=0)
    return m


def window_plate(base, box, top_cut=True):
    layer = Image.new("RGBA", base.size)
    x0, y0, x1, y1 = box
    tiled(layer, box, FACE)
    nine(layer, PLATE, box, 64, 14)
    m = clear_corners(layer, box, 8, top_cut)
    a = Image.composite(layer.split()[3], Image.new("L", layer.size, 0), m)
    layer.putalpha(a)
    shadow(base, (x0 + 4, y0 + 6, x1 - 4, y1 + 4))
    base.alpha_composite(layer)
    d = draw(base)
    for ax, ay, sx, sy in [(x0, y1, 1, -1), (x1, y1, -1, -1)] + ([(x0, y0, 1, 1), (x1, y0, -1, 1)] if top_cut else []):
        d.line([tuple(U(ax + sx * 8, ay)), tuple(U(ax, ay + sy * 8))], fill=GOLD + (230,), width=S)


# ------------------------------------------------------------------ looks
SW, SH = 420, 420


def look_a(spec_id="groups"):
    g, name, where, spec = WINDOWS[spec_id]
    im = scene(SW, SH)
    cx = SW / 2
    h = 46 + body_h(spec) + 40
    box = (cx - W / 2, RAIL - 2, cx + W / 2, RAIL - 2 + h)
    window_plate(im, box, top_cut=False)
    tabs = rail(im, cx, 0)
    d = draw(im)
    x0, x1 = box[0] + 16, box[2] - 16
    medallion(im, x0 + 14, box[1] + 24, 28, g, lit=True)
    text(d, (x0 + 36, box[1] + 15), name, SERIF(15), GOLD_L)
    glyph(im, "close", x1 - 6, box[1] + 22, 12, DIM)
    rule(im, x0, x1, box[1] + 42)
    y = rows(im, x0, x1, box[1] + 46, spec)
    foot(im, x0, x1, y, where)
    return im


def look_b(spec_id="groups"):
    g, name, where, spec = WINDOWS[spec_id]
    im = scene(SW, SH)
    cx = SW / 2
    h = 34 + 6 + body_h(spec) + 40
    top = RAIL + 10
    box = (cx - W / 2, top, cx + W / 2, top + h)
    window_plate(im, box)
    three(im, HEAD, (box[0] + 3, top + 3, box[2] - 3, top + 33), 96)
    rail(im, cx, 0)
    d = draw(im)
    x0, x1 = box[0] + 16, box[2] - 16
    glyph(im, g, x0 + 8, top + 18, 18, GOLD_L)
    text(d, (x0 + 24, top + 10), name, SERIF(15), GOLD_L)
    glyph(im, "close", x1 - 4, top + 18, 12, TEXT)
    y = rows(im, x0, x1, top + 40, spec)
    foot(im, x0, x1, y, where)
    return im


def look_c(spec_id="groups"):
    g, name, where, spec = WINDOWS[spec_id]
    im = scene(SW, SH)
    cx = SW / 2
    n = len(TABS)
    rx0 = cx - (n * SEC + 2 * CH) / 2
    tx0 = rx0 + CH
    top = RAIL + 12
    h = 34 + body_h(spec) + 40
    box = (cx - W / 2, top, cx + W / 2, top + h)
    window_plate(im, box)
    tabs = rail(im, cx, 0)
    d = draw(im)
    # the tongue: the lit tab's ink and gold run down into the window's head
    t0, t1 = tabs[0]
    d.rectangle(U(t0 + 1, RAIL - 1, t1 - 1, top + 26), fill=INK + (255,))
    d.line([tuple(U(t0 + 1, RAIL - 1)), tuple(U(t0 + 1, top + 26))], fill=GOLD + (230,), width=S)
    d.line([tuple(U(t1 - 1, RAIL - 1)), tuple(U(t1 - 1, top + 26))], fill=GOLD + (230,), width=S)
    d.rectangle(U(t0 + 1, RAIL - 1, t1 - 1, top + 26), fill=GOLD + (14,))
    glyph(im, g, (t0 + t1) / 2, RAIL / 2, 24, GOLD_L)
    x0, x1 = box[0] + 16, box[2] - 16
    text(d, (t1 + 10, top + 8), name, SERIF(15), GOLD_L)
    glyph(im, "close", x1 - 4, top + 15, 12, DIM)
    rule(im, x0, x1, top + 30)
    y = rows(im, x0, x1, top + 34, spec)
    foot(im, x0, x1, y, where)
    return im


LOOKS = [
    ("A  Hanging plate", "Hangs from the rail itself, flush under its lit tab;",
     "a medallion and the name on the iron, a rule under them.", look_a),
    ("B  Head band", "Floats a little below the rail with a shadow; the bronze",
     "head band of the bags and /mui: glyph, name, close.", look_b),
    ("C  Tab tongue", "The lit tab runs down into the window's top as one piece:",
     "the tab is the window's head, the name beside it.", look_c),
]

if __name__ == "__main__":
    PAD, GAP, TOP = 24, 26, 58
    panels = [(n, a, b, fn()) for n, a, b, fn in LOOKS]
    more = [("Overhead (look A)", "Screen edge, its frames and bars, opacity, the row.", "", look_a("overhead")),
            ("Resource bar (look A)", "What the row shows, the sweep, the sounds.", "", look_a("resource"))]
    pw, ph = panels[0][3].size
    cols = 3
    sheet = Image.new("RGBA", (U(PAD * 2)[0] + cols * pw + (cols - 1) * U(GAP)[0],
                               U(PAD)[0] + 2 * (U(TOP)[0] + ph) + U(PAD + GAP)[0]), (58, 44, 34, 255))
    d = draw(sheet)
    for r, group in enumerate((panels, more)):
        y = U(PAD)[0] + r * (U(TOP)[0] + ph + U(GAP)[0])
        for i, (name, b1, b2, p) in enumerate(group):
            x = U(PAD)[0] + i * (pw + U(GAP)[0])
            text(d, (x / S, y / S), name, SERIF(16), GOLD_L, engrave=False)
            text(d, (x / S, y / S + 22), b1, PLAIN(10), (200, 190, 170), engrave=False)
            text(d, (x / S, y / S + 36), b2, PLAIN(10), (200, 190, 170), engrave=False)
            sheet.alpha_composite(p, (x, y + U(TOP)[0]))
    out = "/workspace/quick-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
