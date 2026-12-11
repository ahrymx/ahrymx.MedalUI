#!/usr/bin/env python3
"""Mockups of the Rolls split (2026-12-11, the user's: "moving the roll
window into the loot tab. A more minimal window instead for choosing roll
choice"; picked: a Rolls view in the Loot tab, one card per owed roll).

Top: three looks for the card stack, each with three owed rolls (the
third with Need refused). Bottom: the side panel's Loot tab in its Rolls
view at the panel's real width (460: chatLeft 66 + chatWidth 394), the
die lit in the column.

    python3 art/strips/gen_rolls_split_mockups.py  -> /workspace/rolls-split-mockup.png
"""
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONTS = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "fonts")
SERIF = os.path.join(FONTS, "MarcellusSC-Regular.ttf")
FORUM = os.path.join(FONTS, "Forum-Regular.ttf")
if not os.path.exists(FORUM):
    FORUM = SERIF
OUT = "/workspace/rolls-split-mockup.png"

S = 3
BG = (40, 31, 24)
INK = (16, 14, 12)
PANE = (30, 27, 22)
PLATE = (24, 22, 19)
WELL = (13, 10, 6)
GOLD = (196, 165, 87)
GOLD_D = (138, 112, 52)
GOLD_B = (255, 226, 140)
TEXT = (242, 234, 210)
DIM = (178, 168, 140)
OFF = (107, 99, 84)
RED = (200, 68, 58)
GREEN = (107, 199, 92)
LIGHT = (255, 242, 204)
EPIC = (163, 53, 238)
RARE = (0, 112, 221)
UNCOMMON = (30, 255, 0)
CLASS = {"Mage": (63, 199, 235), "Priest": (255, 255, 255), "Warrior": (198, 155, 109),
         "Rogue": (255, 244, 104), "Paladin": (244, 140, 186), "Hunter": (170, 211, 114)}

ROLLS = [
    {"name": "Crimson Shocker", "q": EPIC, "meta": "66 · Wand", "up": "+6 over yours", "left": 47, "of": 60,
     "icon": (150, 40, 40), "can": (1, 1, 1, 0, 0)},
    {"name": "Choker of Enlightenment", "q": EPIC, "meta": "66 · Neck", "up": "+3 over yours", "left": 31, "of": 60,
     "icon": (60, 90, 160), "can": (1, 1, 1, 1, 0)},
    {"name": "Lava Core", "q": UNCOMMON, "meta": "Reagent", "up": None, "left": 12, "of": 60,
     "icon": (200, 110, 30), "can": (0, 1, 1, 0, 0)},
]
WORDS = ["Need", "Greed", "Pass", "Mog", "Shard"]


def font(px, face=SERIF):
    return ImageFont.truetype(face, max(1, int(px * S)))


class Canvas:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w * S, h * S), BG + (255,))

    def layer(self, fn):
        lay = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        fn(ImageDraw.Draw(lay))
        self.im.alpha_composite(lay)

    def rect(self, x, y, w, h, fill=None, edge=None, width=1, radius=0):
        def f(d):
            box = [x * S, y * S, (x + w) * S - 1, (y + h) * S - 1]
            if radius:
                d.rounded_rectangle(box, radius * S, fill=fill, outline=edge, width=int(width * S) if edge else 0)
            else:
                d.rectangle(box, fill=fill, outline=edge, width=int(width * S) if edge else 0)
        self.layer(f)

    def vgrad(self, x, y, w, h, top, bottom):
        for i in range(int(h * S)):
            t = i / max(1, h * S - 1)
            c = tuple(int(top[k] + (bottom[k] - top[k]) * t) for k in range(len(top)))
            self.layer(lambda d, i=i, c=c: d.line([(x * S, y * S + i), ((x + w) * S - 1, y * S + i)], fill=c))

    def text(self, x, y, s, px, color, face=SERIF, anchor="la"):
        self.layer(lambda d: d.text((x * S, y * S), s, font=font(px, face), fill=color, anchor=anchor))

    def width(self, s, px, face=SERIF):
        return ImageDraw.Draw(self.im).textlength(s, font=font(px, face)) / S

    def line(self, x0, y0, x1, y1, color, w=1):
        self.layer(lambda d: d.line([(x0 * S, y0 * S), (x1 * S, y1 * S)], fill=color, width=max(1, int(w * S))))

    def ellipse(self, x, y, w, h, fill=None, edge=None, width=1):
        self.layer(lambda d: d.ellipse([x * S, y * S, (x + w) * S - 1, (y + h) * S - 1], fill=fill, outline=edge,
                                       width=int(width * S) if edge else 0))

    def poly(self, pts, fill):
        self.layer(lambda d: d.polygon([(a * S, b * S) for a, b in pts], fill=fill))


def glyph(c, kind, x, y, size, color):
    """The choices' glyphs: a die, a coin, a cross, a mirror, a shard."""
    if kind == 0:
        c.rect(x, y, size, size, edge=color, width=1, radius=size * 0.2)
        p = size * 0.13
        for dx, dy in ((0.28, 0.28), (0.72, 0.72), (0.5, 0.5), (0.72, 0.28), (0.28, 0.72)):
            c.ellipse(x + size * dx - p / 2, y + size * dy - p / 2, p, p, fill=color)
    elif kind == 1:
        c.ellipse(x, y, size, size, edge=color, width=1)
        c.ellipse(x + size * 0.3, y + size * 0.3, size * 0.4, size * 0.4, fill=color)
    elif kind == 2:
        c.line(x + 1, y + 1, x + size - 1, y + size - 1, color, 1.4)
        c.line(x + size - 1, y + 1, x + 1, y + size - 1, color, 1.4)
    elif kind == 3:
        c.ellipse(x + size * 0.15, y, size * 0.7, size * 0.8, edge=color, width=1)
        c.line(x + size * 0.5, y + size * 0.8, x + size * 0.5, y + size, color)
    else:
        c.poly([(x + size / 2, y), (x + size, y + size / 2), (x + size / 2, y + size), (x, y + size / 2)], color)


def icon(c, x, y, size, r):
    c.rect(x - 1, y - 1, size + 2, size + 2, fill=r["q"])
    c.vgrad(x, y, size, size, tuple(min(255, int(v * 1.3)) for v in r["icon"]) + (255,),
            tuple(int(v * 0.45) for v in r["icon"]) + (255,))
    c.ellipse(x + size * 0.25, y + size * 0.2, size * 0.5, size * 0.5, fill=(255, 255, 255, 40))


def clock(s):
    return "0:%02d" % s


def timebar(c, x, y, w, h, r, inside=True):
    c.rect(x, y, w, h, fill=WELL)
    f = r["left"] / r["of"]
    late = r["left"] <= 10
    col = RED if late else GOLD
    c.vgrad(x, y, max(1, w * f), h, tuple(min(255, int(v * 1.15)) for v in col) + (255,),
            tuple(int(v * 0.6) for v in col) + (255,))
    if inside and h >= 9:
        c.text(x + w - 3, y + h / 2 + 0.5, clock(r["left"]), h - 3, LIGHT, FORUM, "rm")


def key(c, x, y, lit=False):
    """The card's key to everyone's rolls: a small square with the ledger glyph."""
    c.rect(x, y, 14, 14, fill=PLATE, edge=GOLD_B if lit else GOLD_D, width=1)
    for i in range(3):
        c.line(x + 3.5, y + 4 + i * 3, x + 10.5 - (i == 2) * 3, y + 4 + i * 3, GOLD)


def drag_title(c, x, y, w):
    """No title band: a 4px grip of dots along the stack's top, the drag."""
    for i in range(7):
        c.ellipse(x + w / 2 - 12 + i * 4, y + 1, 1.6, 1.6, fill=GOLD_D)


# ------------------------------------------------------------ look A: tiles
def look_a(c, x, y):
    W = 270
    c.text(x, y - 16, "A  ·  Tile cards", 11, GOLD_B)
    c.text(x, y - 5, "the current card, slimmed: tiles beside the item, the clock inside the bar", 7, DIM)
    yy = y + 4
    drag_title(c, x, yy - 4, W)
    for r in ROLLS:
        h = 62
        c.rect(x, yy, W, h, fill=PANE, edge=GOLD_D)
        c.line(x + 1, yy + 1, x + W - 2, yy + 1, (255, 226, 140, 50))
        icon(c, x + 8, yy + 8, 32, r)
        c.text(x + 47, yy + 9, r["name"], 10.5, r["q"], FORUM)
        meta = r["meta"] + (("  ·  " + r["up"]) if r["up"] else "")
        c.text(x + 47, yy + 23, meta, 8, DIM, FORUM)
        if r["up"]:
            mw = c.width(r["meta"] + "  ·  ", 8, FORUM)
            c.text(x + 47 + mw, yy + 23, r["up"], 8, GREEN, FORUM)
        key(c, x + W - 21, yy + 7)
        # tiles: Need Greed Pass (+Mog)
        bx = x + W - 8
        tiles = [i for i in range(5) if i < 3 or r["can"][i]]
        tw = 30
        bx = x + W - 8 - len(tiles) * (tw + 3) + 3
        for i in tiles:
            on = r["can"][i]
            c.rect(bx, yy + 33, tw, 24, fill=PLATE, edge=GOLD_D if on else (70, 64, 54))
            glyph(c, i, bx + tw / 2 - 5, yy + 35.5, 10, GOLD if on else OFF)
            c.text(bx + tw / 2, yy + 53.5, WORDS[i], 6.5, TEXT if on else OFF, FORUM, "ms")
            bx += tw + 3
        timebar(c, x + 8, yy + 45, x + W - 8 - len(tiles) * 33 - (x + 8) - 4, 10, r)
        yy += h + 3
    return yy


# ------------------------------------------------------------ look B: slim rows
def look_b(c, x, y):
    W = 300
    c.text(x, y - 16, "B  ·  Slim rows", 11, GOLD_B)
    c.text(x, y - 5, "one line each: square keys on the right, a hairline timer along the foot", 7, DIM)
    yy = y + 4
    drag_title(c, x, yy - 4, W)
    for r in ROLLS:
        h = 36
        c.rect(x, yy, W, h, fill=PANE, edge=GOLD_D)
        icon(c, x + 5, yy + 4, 26, r)
        tiles = [i for i in range(5) if i < 3 or r["can"][i]]
        kx = x + W - 6 - len(tiles) * 25
        c.text(x + 37, yy + 6, r["name"], 10, r["q"], FORUM)
        meta = r["meta"] + (("  ·  ") if r["up"] else "")
        c.text(x + 37, yy + 19, meta, 7.5, DIM, FORUM)
        if r["up"]:
            c.text(x + 37 + c.width(meta, 7.5, FORUM), yy + 19, r["up"], 7.5, GREEN, FORUM)
        c.text(kx - 8, yy + 21, clock(r["left"]), 8, RED if r["left"] <= 10 else LIGHT, FORUM, "rs")
        for i in tiles:
            on = r["can"][i]
            c.rect(kx, yy + 6, 22, 22, fill=PLATE, edge=GOLD_D if on else (70, 64, 54))
            glyph(c, i, kx + 5, yy + 11, 12, GOLD if on else OFF)
            kx += 25
        # the timer: a hairline along the card's foot
        f = r["left"] / r["of"]
        c.rect(x + 1, yy + h - 3, W - 2, 2, fill=WELL)
        c.rect(x + 1, yy + h - 3, (W - 2) * f, 2, fill=RED if r["left"] <= 10 else GOLD)
        yy += h + 2
    c.text(x + W, yy + 4, "the key to everyone's rolls: a right-click on a card, or its icon's tip", 6.5, DIM,
           FORUM, "ra")
    return yy + 12


# ------------------------------------------------------------ look C: one plate
def look_c(c, x, y):
    W = 280
    c.text(x, y - 16, "C  ·  One plate", 11, GOLD_B)
    c.text(x, y - 5, "the cards joined in one framed plate, worded buttons, each its own timer", 7, DIM)
    yy = y + 4
    h = 46
    total = len(ROLLS) * h + 14
    c.rect(x, yy, W, total, fill=PLATE, edge=GOLD_D)
    c.line(x + 1, yy + 1, x + W - 2, yy + 1, (255, 226, 140, 60))
    c.text(x + 8, yy + 3, "3 to roll", 7, GOLD, SERIF)
    key(c, x + W - 18, yy + 2)
    yy += 14
    for n, r in enumerate(ROLLS):
        if n:
            c.line(x + 6, yy, x + W - 6, yy, (138, 112, 52, 120))
        icon(c, x + 7, yy + 6, 28, r)
        c.text(x + 42, yy + 6, r["name"], 10, r["q"], FORUM)
        meta = r["meta"] + (("  ·  ") if r["up"] else "")
        c.text(x + 42, yy + 18, meta, 7.5, DIM, FORUM)
        if r["up"]:
            c.text(x + 42 + c.width(meta, 7.5, FORUM), yy + 18, r["up"], 7.5, GREEN, FORUM)
        bx = x + 42
        tiles = [i for i in range(5) if i < 3 or r["can"][i]]
        for i in tiles:
            on = r["can"][i]
            w = c.width(WORDS[i], 7.5, FORUM) + 18
            c.rect(bx, yy + 29, w, 13, fill=PANE, edge=GOLD_D if on else (70, 64, 54), radius=2)
            glyph(c, i, bx + 3, yy + 31.5, 8, GOLD if on else OFF)
            c.text(bx + 14, yy + 35.8, WORDS[i], 7.5, TEXT if on else OFF, FORUM, "lm")
            bx += w + 3
        timebar(c, bx + 4, yy + 31, x + W - 8 - bx - 4, 9, r)
        yy += h
    return yy + 4


# ---------------------------------------------------- the Loot tab, Rolls view
def loot_tab(c, x, y):
    W, H = 460, 330
    COL = 30
    c.text(x, y - 16, "The side panel's Loot tab in its Rolls view (460 wide, as in game)", 11, GOLD_B)
    c.text(x, y + H + 4, "what the window held, less the card: the kinds' menus, the item rail, everyone's rolls, "
           "the foot", 7, DIM)
    c.rect(x, y, W, H, fill=INK, edge=GOLD_D)
    # side tabs strip on top
    tabs = ["Quests", "Zone", "Loot", "Meter"]
    tx = x + 6
    for t in tabs:
        tw = c.width(t, 8.5) + 18
        lit = t == "Loot"
        c.rect(tx, y + 4, tw, 16, fill=PANE if lit else PLATE, edge=GOLD if lit else GOLD_D)
        c.text(tx + tw / 2, y + 12.5, t, 8.5, GOLD_B if lit else DIM, SERIF, "mm")
        tx += tw + 3
    body_x, body_y = x + 6, y + 26
    body_w = W - 12 - COL - 10
    # column on the right: whose, die (lit), ladder, clear
    cx = x + W - COL - 6
    c.rect(cx, body_y, COL, H - 32, fill=PLATE)
    c.line(cx - 1, body_y, cx - 1, y + H - 6, GOLD_D)
    c.ellipse(cx + 8, body_y + 6, 14, 14, edge=GOLD_D)
    c.rect(cx + 3, body_y + 26, COL - 6, COL - 6, fill=(60, 48, 26), edge=GOLD_B)
    glyph(c, 0, cx + 9, body_y + 32, 12, GOLD_B)
    c.text(cx + COL + 4, body_y + 33, "lit: Rolls", 7, GOLD_B, FORUM, "lm")
    for i, q in enumerate([(255, 128, 0), EPIC, RARE, UNCOMMON, (255, 255, 255), (157, 157, 157)]):
        c.rect(cx + 10, body_y + 60 + i * 9, 10, 7, fill=q if i < 4 else (q[0] // 3, q[1] // 3, q[2] // 3))
    # kinds row
    kx = body_x
    for word, badge, on in (("Bosses", "2", True), ("Elites", "", False), ("Misc", "1", False)):
        kw = (body_w - 8) / 3
        c.rect(kx, body_y, kw, 20, fill=PANE if on else PLATE, edge=GOLD if on else GOLD_D)
        c.text(kx + 8, body_y + 10.5, word, 8.5, GOLD_B if on else DIM, SERIF, "lm")
        if badge:
            c.ellipse(kx + kw - 30, body_y + 5, 10, 10, fill=GOLD_D)
            c.text(kx + kw - 25, body_y + 10.5, badge, 6.5, TEXT, FORUM, "mm")
        c.poly([(kx + kw - 13, body_y + 8), (kx + kw - 7, body_y + 8), (kx + kw - 10, body_y + 12)], GOLD)
        kx += kw + 4
    c.text(body_x + 2, body_y + 26, "Ragnaros", 10, GOLD_B)
    c.text(body_x + body_w, body_y + 27, "3m ago", 7.5, DIM, FORUM, "ra")
    # rail
    ry = body_y + 42
    rx = body_x + 2
    items = [ROLLS[0], ROLLS[1], ROLLS[2],
             {"name": "Onslaught Girdle", "q": EPIC, "icon": (120, 90, 50)},
             {"name": "Band of Accuria", "q": EPIC, "icon": (160, 140, 60)}]
    for n, r in enumerate(items):
        if n == 0:
            pw = 120
            c.rect(rx, ry, pw, 22, fill=(48, 40, 26), edge=GOLD)
            icon(c, rx + 2, ry + 2, 18, r)
            c.text(rx + 24, ry + 11.5, r["name"], 8, r["q"], FORUM, "lm")
            rx += pw + 4
        else:
            icon(c, rx + 2, ry + 2, 18, r)
            if n == 3:
                c.ellipse(rx - 1, ry - 1, 9, 9, fill=INK)
                glyph(c, 1, rx + 0.5, ry + 0.5, 6, GOLD)
            rx += 26
        c.text(rx - (14 if n else 66), ry + 28, ["0:47", "0:31", "0:12", "2m", "2m"][n], 6, DIM, FORUM, "ma")
    # ledger
    ly = ry + 40
    c.line(body_x, ly - 4, body_x + body_w, ly - 4, (138, 112, 52, 140))
    groups = [("need", 0, [("Aelwen", "Mage", 87, True), ("Brakka", "Warrior", 54, False)]),
              ("greed", 1, [("You", "Priest", 71, False), ("Sorn", "Rogue", None, False)]),
              ("pass", 2, [("Hestia", "Paladin", None, False)])]
    for word, g, rows in groups:
        glyph(c, g, body_x + 2, ly + 1, 9, GOLD)
        c.text(body_x + 16, ly + 5.5, "%s · %d" % (word, len(rows)), 8, GOLD, SERIF, "lm")
        c.line(body_x + 16 + c.width("%s · %d" % (word, len(rows)), 8) + 6, ly + 5.5, body_x + body_w, ly + 5.5,
               (138, 112, 52, 100))
        ly += 15
        for name, cls, roll, first in rows:
            if name == "You":
                c.ellipse(body_x + 4, ly + 5, 5, 5, fill=CLASS[cls])
            c.text(body_x + 14, ly + 7, name, 9, CLASS[cls], FORUM, "lm")
            bx0 = body_x + 110
            bw = body_w - 110 - 30
            if roll is None:
                c.text(bx0, ly + 7, "choosing…" if word != "pass" else "pass", 8, DIM, FORUM, "lm")
            else:
                c.rect(bx0, ly + 4, bw, 7, fill=WELL)
                col = GOLD if first else (107, 90, 58)
                c.vgrad(bx0, ly + 4, bw * roll / 100, 7, tuple(min(255, int(v * 1.2)) for v in col) + (255,),
                        tuple(int(v * 0.6) for v in col) + (255,))
                c.text(body_x + body_w - 2, ly + 7, str(roll), 9, GOLD_B if first else TEXT, FORUM, "rm")
            ly += 18
        ly += 4
    # foot
    fy = y + H - 26
    c.line(body_x, fy - 2, body_x + body_w, fy - 2, GOLD_D)
    c.text(body_x + 2, fy + 8, "2 need   2 greed   1 pass", 8, DIM, FORUM, "lm")
    c.text(body_x + body_w - 24, fy + 8, "0:47", 8.5, LIGHT, FORUM, "rm")
    c.rect(body_x + body_w - 16, fy + 1, 16, 16, fill=PLATE, edge=GOLD_D)
    c.poly([(body_x + body_w - 12, fy + 11), (body_x + body_w - 4, fy + 11), (body_x + body_w - 8, fy + 6)], GOLD)


def main():
    c = Canvas(1000, 640)
    c.text(20, 14, "Rolls split  ·  card stack (pick one)  and  the Loot tab's Rolls view", 14, GOLD_B)
    look_a(c, 20, 62)
    look_b(c, 320, 62)
    look_c(c, 650, 62)
    loot_tab(c, 20, 300)
    notes = [
        "Each card leaves once you choose (or the roll ends); the stack hides when none is left.",
        "The stack keeps the old window's place, scale and text size; drag it by any card's blank.",
        "The key (the ruled square) opens the side panel's Loot tab in its Rolls view, on that item.",
        "Look B has no key of its own: right-click a card for it.",
        "In the Loot tab the die switches between the log and Rolls; lit while Rolls shows.",
        "The kinds' menus open beside the side panel, away from the screen's edge.",
    ]
    for i, n in enumerate(notes):
        c.text(510, 320 + i * 16, "·  " + n, 8.5, DIM, FORUM)
    c.im.convert("RGB").save(OUT)
    print(OUT, c.im.size)


if __name__ == "__main__":
    main()
