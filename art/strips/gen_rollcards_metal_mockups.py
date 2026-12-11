r"""Mockups: the roll cards (strips/rollcards.lua) in the iron of the /mui
restyle (2026-12-11, the user's: "in the metallic style we use on the most
recent restyles"). Built from the same parts as the settings window: the
iron face, the plate's frame, sunk wells, raised plates, the keys, the
bezels, etched rules (art/settings/gen_*_mockups.py; media/bags, media/window).

Each look shows the same three owed rolls (Need refused on the reagent, the
neck with Mog, the reagent's time short and red), at the game's size x2:

    A  plates on iron    the stack one iron plate in the window's frame;
                         each roll a raised plate; the icon in a socket;
                         the choices keys (glyph only); the time in a lane
    B  slots in iron     each roll a slot sunk into the iron; the choices
                         round bezels; the time a gold line along the
                         slot's foot, the clock beside the choices
    C  head band         the window's bronze head over the stack ("3 to
                         roll", the drag); the rolls split by etched rules;
                         the choices keys in one sunk lane, the time a dial
                         ring round the icon

    python3 art/strips/gen_rollcards_metal_mockups.py  -> /workspace/rollcards-metal-mockup.png
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "settings"))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, PLATE, KEY, HEAD, BEZEL, GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U,
    tiled, nine, three, text, tex)
from gen_wells_mockups import deep, lane, raised, rule  # noqa: E402

SOCKET = tex("bags/socket.tga")
BEZEL_S = tex("window/bezel-s.tga")
RED, GREEN, WELL = (214, 74, 60), (120, 205, 100), (12, 10, 8)
EPIC, UNCOMMON = (163, 53, 238), (30, 255, 0)

ROLLS = [
    {"name": "Crimson Shocker", "q": EPIC, "meta": "66 · Wand · BoP", "up": "+6 over yours", "left": 47, "of": 60,
     "icon": (150, 40, 40), "can": ("need", "greed", "pass")},
    {"name": "Choker of Enlightenment", "q": EPIC, "meta": "66 · Neck · BoP", "up": "+3 over yours", "left": 31,
     "of": 60, "icon": (60, 90, 160), "can": ("need", "mog", "greed", "pass")},
    {"name": "Lava Core", "q": UNCOMMON, "meta": "Reagent", "up": None, "left": 8, "of": 60,
     "icon": (200, 110, 30), "can": ("need-", "greed", "pass")},
]
W = 290                       # the stack's width (the cards' 270, a frame round them)


# ------------------------------------------------------------------ pieces
def draw(im):
    return ImageDraw.Draw(im, "RGBA")


def glyph(im, kind, cx, cy, size, colour):
    """the choices' glyphs: a die, a coin, a cross, a mirror"""
    d = draw(im)
    r = size / 2
    x0, y0, x1, y1 = U(cx - r, cy - r, cx + r, cy + r)
    w = max(1, int(1.3 * S))
    if kind == "need":
        d.rounded_rectangle([x0, y0, x1, y1], radius=int(size * 0.22 * S), outline=colour, width=w)
        for dx, dy in ((0.28, 0.28), (0.72, 0.72), (0.5, 0.5), (0.72, 0.28), (0.28, 0.72)):
            px, py = U(cx - r + size * dx, cy - r + size * dy)
            p = int(size * 0.08 * S)
            d.ellipse([px - p, py - p, px + p, py + p], fill=colour)
    elif kind == "greed":
        d.ellipse([x0, y0, x1, y1], outline=colour, width=w)
        a, b, c, e = U(cx - r * 0.4, cy - r * 0.4, cx + r * 0.4, cy + r * 0.4)
        d.ellipse([a, b, c, e], fill=colour)
    elif kind == "pass":
        d.ellipse([x0, y0, x1, y1], outline=colour, width=w)
        k = r * 0.68
        d.line(U(cx - k, cy + k, cx + k, cy - k), fill=colour, width=w)
    elif kind == "mog":
        a, b, c, e = U(cx - r * 0.7, cy - r, cx + r * 0.7, cy + r * 0.55)
        d.ellipse([a, b, c, e], outline=colour, width=w)
        d.line(U(cx, cy + r * 0.55, cx, cy + r), fill=colour, width=w)


def item(im, x, y, size, r):
    """the item's icon: its colour falling dark, a glint, its quality's edge"""
    d = draw(im)
    x0, y0, x1, y1 = U(x, y, x + size, y + size)
    top = tuple(min(255, int(v * 1.3)) for v in r["icon"])
    bot = tuple(int(v * 0.4) for v in r["icon"])
    for i in range(y1 - y0):
        t = i / max(1, y1 - y0 - 1)
        d.line([x0, y0 + i, x1, y0 + i], fill=tuple(int(top[k] + (bot[k] - top[k]) * t) for k in range(3)) + (255,))
    a, b, c, e = U(x + size * 0.25, y + size * 0.18, x + size * 0.75, y + size * 0.62)
    d.ellipse([a, b, c, e], fill=(255, 255, 255, 38))
    d.rectangle([x0, y0, x1, y1], outline=r["q"] + (255,), width=S)


def socket(im, x, y, size, r):
    """the icon set in the iron: the bag's socket round it"""
    pad = 4
    s = SOCKET.resize(tuple(U(size + 2 * pad, size + 2 * pad)), Image.LANCZOS)
    im.alpha_composite(s, tuple(U(x - pad, y - pad)))
    item(im, x, y, size, r)


def key(im, box, kind, lit=False, off=False, round_=False):
    """a choice: a key (or a bezel) with its glyph alone"""
    x0, y0, x1, y1 = box
    if round_:
        cx, cy, rr = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2
        a, b, c, e = U(cx - rr, cy - rr, cx + rr, cy + rr)
        draw(im).ellipse([a, b, c, e], fill=(14, 13, 12, 255))
        im.alpha_composite(BEZEL_S.resize((c - a, e - b), Image.LANCZOS), (a, b))
        if lit:
            draw(im).ellipse([a, b, c, e], outline=GOLD_L + (230,), width=S)
        if off:
            draw(im).ellipse([a, b, c, e], fill=(10, 9, 8, 150))
    else:
        three(im, KEY, box, 32)
        if lit:
            draw(im).rectangle(U(*box), outline=GOLD + (220,), width=S)
        if off:
            draw(im).rectangle(U(*box), fill=(10, 9, 8, 120))
    colour = (96, 90, 80, 255) if off else (GOLD_L if lit else (222, 204, 160)) + (255,)
    glyph(im, kind.rstrip("-"), (x0 + x1) / 2, (y0 + y1) / 2, 11 if round_ else 12, colour)


def keys(im, r, right, y, size=(26, 20), gap=3, round_=False, lit=None):
    """the choices, right to left from `right`; returns their left edge"""
    w, h = size
    x = right - len(r["can"]) * (w + gap) + gap
    for i, k in enumerate(r["can"]):
        bx = x + i * (w + gap)
        key(im, (bx, y, bx + w, y + h), k, lit=(lit == k), off=k.endswith("-"), round_=round_)
    return x


def clock(r):
    return "0:%02d" % r["left"]


def timebar(im, box, r):
    """the time left in a lane: a gold fill falling darker, red when short"""
    x0, y0, x1, y1 = box
    lane(im, box)
    share = r["left"] / r["of"]
    col = RED if r["left"] <= 10 else GOLD
    fx1 = x0 + 1 + (x1 - x0 - 2) * share
    a, b, c, e = U(x0 + 1, y0 + 1, fx1, y1 - 1)
    d = draw(im)
    for i in range(e - b):
        t = i / max(1, e - b - 1)
        d.line([a, b + i, c, b + i], fill=tuple(int(v * (1.1 - 0.5 * t)) for v in col) + (255,))
    d.line([a, b, c, b], fill=(255, 245, 210, 70), width=1)


def words(im, x, y, r, right):
    """the name in its quality; the meta and the upgrade under it"""
    d = draw(im)
    text(d, (x, y), "[%s]" % r["name"], PLAIN(13), r["q"])
    text(d, (x, y + 16), r["meta"], PLAIN(11), DIM)
    if r["up"]:
        mx = x + PLAIN(11).getlength(r["meta"]) / S + 8
        d.polygon([tuple(U(mx, y + 23)), tuple(U(mx + 4, y + 19)), tuple(U(mx + 8, y + 23))], fill=GREEN + (255,))
        text(d, (mx + 11, y + 16), r["up"], PLAIN(11), GREEN)


def ledger_key(im, x, y, lit=False):
    """the key to everyone's rolls: a small sunk square, three gold lines"""
    deep(im, (x, y, x + 14, y + 14), shadow=2)
    d = draw(im)
    for i in range(3):
        d.line(U(x + 3.5, y + 4 + i * 3, x + 10.5 - (i == 2) * 3, y + 4 + i * 3),
               fill=(GOLD_L if lit else GOLD) + (255,), width=S)


def grip(im, cx, y):
    d = draw(im)
    for i in range(7):
        a, b = U(cx - 12 + i * 4, y)
        d.ellipse([a, b, a + 2 * S, b + 2 * S], fill=(0, 0, 0, 160))
        d.ellipse([a, b - S // 2, a + 2 * S - 1, b + 2 * S - 1 - S // 2], fill=GOLD_D + (255,))


def frame(im, h, head=False):
    """the stack: the iron face in the window's plate frame"""
    tiled(im, (0, 0, W, h), FACE)
    nine(im, PLATE, (0, 0, W, h), 64, 14)
    if head:
        three(im, HEAD, (0, 0, W, 30), 96)


def glow(im, h, colour=EPIC):
    """the quality's glow outside the stack, as today"""
    g = Image.new("RGBA", im.size)
    pad = 10
    draw(g).rectangle(U(pad, pad, W + pad, h + pad), outline=colour + (150,), width=4 * S)
    im.alpha_composite(g.filter(ImageFilter.GaussianBlur(5 * S)))


# ------------------------------------------------------------------ looks
CARD_A = 66


def look_a(im):
    h = 14 + len(ROLLS) * (CARD_A + 5) - 5 + 10
    frame(im, h)
    grip(im, W / 2, 6)
    y = 14
    for i, r in enumerate(ROLLS):
        x0, x1 = 10, W - 10
        raised(im, (x0, y, x1, y + CARD_A))
        socket(im, x0 + 8, y + 8, 32, r)
        words(im, x0 + 48, y + 7, r, x1 - 26)
        ledger_key(im, x1 - 21, y + 7, lit=(i == 0))
        left = keys(im, r, x1 - 7, y + CARD_A - 27, lit="greed" if i == 1 else None)
        bar = (x0 + 8, y + CARD_A - 20, left - 40, y + CARD_A - 13)
        timebar(im, bar, r)
        text(draw(im), (left - 35, y + CARD_A - 23), clock(r), SERIF(11), RED if r["left"] <= 10 else TEXT)
        y += CARD_A + 5
    return h


CARD_B = 64


def look_b(im):
    h = 14 + len(ROLLS) * (CARD_B + 6) - 6 + 10
    frame(im, h)
    grip(im, W / 2, 6)
    y = 14
    for i, r in enumerate(ROLLS):
        x0, x1 = 10, W - 10
        deep(im, (x0, y, x1, y + CARD_B), shadow=5)
        item(im, x0 + 8, y + 8, 32, r)
        words(im, x0 + 48, y + 7, r, x1 - 26)
        ledger_key(im, x1 - 21, y + 7)
        left = keys(im, r, x1 - 7, y + CARD_B - 28, size=(22, 22), round_=True,
                    lit="need" if i == 0 else None)
        text(draw(im), (left - 6, y + CARD_B - 24), clock(r), SERIF(11), RED if r["left"] <= 10 else TEXT, "ra")
        # the time: a gold line along the slot's foot, red when short
        share = r["left"] / r["of"]
        col = RED if r["left"] <= 10 else GOLD
        d = draw(im)
        d.line(U(x0 + 1, y + CARD_B - 2, x1 - 1, y + CARD_B - 2), fill=(0, 0, 0, 200), width=2 * S)
        d.line(U(x0 + 1, y + CARD_B - 2, x0 + 1 + (x1 - x0 - 2) * share, y + CARD_B - 2), fill=col + (255,),
               width=2 * S)
        y += CARD_B + 6
    return h


CARD_C = 68


def ring(im, cx, cy, rr, r):
    """the time a ring round the icon, running down clockwise"""
    d = draw(im)
    a, b, c, e = U(cx - rr, cy - rr, cx + rr, cy + rr)
    d.ellipse([a, b, c, e], outline=(0, 0, 0, 200), width=3 * S)
    share = r["left"] / r["of"]
    col = RED if r["left"] <= 10 else GOLD
    d.arc([a, b, c, e], -90, -90 + 360 * share, fill=col + (255,), width=3 * S)


def look_c(im):
    head = 30
    h = head + len(ROLLS) * CARD_C + 8
    frame(im, h, head=True)
    d = draw(im)
    text(d, (14, 8), "Rolls", SERIF(14), GOLD_L)
    text(d, (66, 10), "3 to roll", PLAIN(11), DIM)
    ledger_key(im, W - 30, 8, lit=True)
    grip(im, W / 2 + 40, 14)
    y = head + 2
    for i, r in enumerate(ROLLS):
        x0, x1 = 10, W - 10
        if i:
            rule(im, x0 + 6, x1 - 6, y)
        cx, cy = x0 + 27, y + CARD_C / 2
        ring(im, cx, cy, 22, r)
        item(im, cx - 15, cy - 15, 30, r)
        words(im, x0 + 56, y + 6, r, x1)
        n = len(r["can"])
        lx = x1 - 6 - n * 27 - 4 - 30
        lane(im, (lx, y + CARD_C - 28, x1 - 6, y + CARD_C - 6))
        text(draw(im), (lx + 5, y + CARD_C - 24), clock(r), SERIF(11), RED if r["left"] <= 10 else TEXT)
        keys(im, r, x1 - 8, y + CARD_C - 26, size=(24, 18), lit="greed" if i == 1 else None)
        y += CARD_C
    return h


LOOKS = [
    ("A  Plates on iron", "Each roll a raised plate on the window's iron; the icon set in a socket;",
     "the choices keys, glyph only; the time in a sunk lane, the clock beside it.", look_a),
    ("B  Slots in iron", "Each roll a slot sunk into the iron; the choices round bezels;",
     "the time a gold line along the slot's foot, the clock beside the choices.", look_b),
    ("C  Head band", "The window's bronze head over the stack: its name, what's owed, the ledger key;",
     "rolls split by etched rules; the time a ring round the icon; keys in one lane.", look_c),
]

if __name__ == "__main__":
    PAD, GAP, TOP = 24, 34, 58
    panels = []
    for name, b1, b2, fn in LOOKS:
        im = Image.new("RGBA", tuple(U(W + 24, 300)))
        h = fn(Image.new("RGBA", (1, 1))) if False else None
        sub = Image.new("RGBA", tuple(U(W, 300)))
        h = fn(sub)
        sub = sub.crop((0, 0, sub.width, U(h)[0]))
        out = Image.new("RGBA", tuple(U(W + 24, h + 24)))
        g = Image.new("RGBA", out.size)
        draw(g).rectangle(U(9, 9, W + 15, h + 15), outline=EPIC + (200,), width=6 * S)
        out.alpha_composite(g.filter(ImageFilter.GaussianBlur(5 * S)))
        out.alpha_composite(sub, tuple(U(12, 12)))
        panels.append((name, b1, b2, out))
    pw = max(p[3].width for p in panels)
    ph = max(p[3].height for p in panels)
    sheet = Image.new("RGBA", (U(PAD * 2)[0] + len(panels) * pw + (len(panels) - 1) * U(GAP)[0],
                               U(PAD + TOP + PAD)[0] + ph), (58, 44, 34, 255))
    d = draw(sheet)
    for i, (name, b1, b2, p) in enumerate(panels):
        cx = U(PAD)[0] + i * (pw + U(GAP)[0])
        text(d, (cx / S, PAD), name, SERIF(16), GOLD_L, engrave=False)
        text(d, (cx / S, PAD + 22), b1, PLAIN(10), (200, 190, 170), engrave=False)
        text(d, (cx / S, PAD + 36), b2, PLAIN(10), (200, 190, 170), engrave=False)
        sheet.alpha_composite(p, (cx, U(PAD + TOP)[0]))
    out = "/workspace/rollcards-metal-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
