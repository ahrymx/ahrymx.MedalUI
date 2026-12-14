r"""Mockups: F1 Forever's /f1 window in MedalUI's iron (2026-12-13, the user's:
"Can medalUI re-skin f1 forever without touching its addon folders?" ...
"go ahead with mockups"). Its layout stays its own (ForeverDBWindow, 1100 x
765: a header bar, a nav bar of pages, a search, a list on the left, the
entry on the right); only its dress changes. Drawn at 0.6 of its size.

    today  F1 Forever's own: flat near-black panels, 1px grey borders, blue
           accents (#4ea8de) on the tab, the selected row and hovers
    A  iron throughout   the /mui plate, cut corners, a bronze head with the
           title in gold; the nav an iron key strip, the held page a gold
           line at its foot; list and entry sunk wells; the selected row a
           faint gold fill with a gold edge; its blues all gold
    B  frame only        the plate, head, close, search boxes and scroll
           bars in the iron; inside, F1's own panels kept, its blues swapped
           for gold (the least it can break when F1 changes)
    C  ledger            as A, the list and entry on raised plates with
           engraved heads; the held page a chamfered tab hanging from the
           head; the selected row marked by a gold bar at its left

    python3 art/settings/gen_f1_mockups.py  -> /workspace/f1-skin-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, text, key, three, HEAD, medallion)
from gen_wells_mockups import lane, rule, deep, raised  # noqa: E402
from gen_quick_mockups import window_plate, scene, draw  # noqa: E402

W, H = 660, 460                       # the window, at 0.6
HEAD_H = 30
NAV = ["Items", "NPCs", "Quests", "Objects", "Recipes", "Fish", "Journal", "BiS"]
LIST = [("Hand of the Zealous", (163, 53, 238)), ("Hammer of the Grand Crusader", (163, 53, 238)),
        ("Hammer of Bestial Fury", (0, 112, 221)), ("Mace of Unending Life", (163, 53, 238)),
        ("Mining Pick", (255, 255, 255)), ("Ironfoe", (163, 53, 238)), ("Hand of Edward the Odd", (163, 53, 238)),
        ("Blackhand Doomsaw", (163, 53, 238)), ("Earthshaker", (163, 53, 238)), ("Stoneshaker", (0, 112, 221))]
STATS = [("Two-Hand Mace", ""), ("113 - 170 Damage", "Speed 3.70"), ("(38.2 damage per second)", ""),
         ("+12 Stamina", ""), ("+19 Intellect", ""), ("Equip: +45 Spell Damage", "")]
DROPS = [("Grand Crusader Dathrohan", "Stratholme", "4.2%"), ("Balnazzar", "Stratholme", "3.9%"),
         ("Scarlet Commander", "Stratholme", "0.1%")]
F, FS, FH = PLAIN(10), PLAIN(9), SERIF(11)
BLUE, BLUE_D = (78, 168, 222), (22, 76, 112)
SEL = 1                               # the selected row


def tw(s, f=F):
    return draw(Image.new("RGBA", (1, 1))).textlength(s, font=f) / S


# ------------------------------------------------------------------ content
def entry(im, x0, y0, x1, accent, heads):
    """the right panel's words: the entry's name, its stats, a Dropped by table"""
    d = draw(im)
    text(d, (x0 + 10, y0 + 8), "Hand of the Zealous", SERIF(14), (190, 120, 245), engrave=False)
    text(d, (x0 + 10, y0 + 28), "Item level 60  ·  Requires level 55", FS, DIM, engrave=False)
    y = y0 + 46
    for l, r in STATS:
        text(d, (x0 + 14, y), l, F, (30, 255, 0) if l.startswith("Equip") else TEXT, engrave=False)
        if r:
            text(d, (x1 - 14, y), r, F, TEXT, "ra", engrave=False)
        y += 14
    y += 8
    heads(im, x0 + 8, y, x1 - 8, "Dropped by")
    y += 22
    cols = [x0 + 14, x0 + 180, x1 - 14]
    for label, cx, a in (("Name", cols[0], "la"), ("Zone", cols[1], "la"), ("Chance", cols[2], "ra")):
        text(d, (cx, y), label, FS, DIM, a, engrave=False)
    y += 15
    for i, (n, z, c) in enumerate(DROPS):
        if i % 2 == 0:
            d.rectangle(U(x0 + 8, y - 2, x1 - 8, y + 12), fill=(255, 240, 210, 8))
        text(d, (cols[0], y), n, F, accent, engrave=False)
        text(d, (cols[1], y), z, F, TEXT, engrave=False)
        text(d, (cols[2], y), c, F, TEXT, "ra", engrave=False)
        y += 15


def rows(im, x0, y0, x1, sel_fill, sel_edge, bar=False):
    d = draw(im)
    y = y0
    for i, (n, q) in enumerate(LIST):
        box = (x0, y, x1, y + 17)
        if i == SEL:
            if sel_fill:
                d.rectangle(U(*box), fill=sel_fill)
            if sel_edge:
                d.rectangle(U(*box), outline=sel_edge, width=S)
            if bar:
                d.rectangle(U(x0, y + 2, x0 + 2, y + 15), fill=GOLD_L + (255,))
        d.rectangle(U(x0 + 5, y + 3, x0 + 16, y + 14), fill=(40, 36, 30, 255), outline=(0, 0, 0, 255), width=S)
        text(d, (x0 + 21, y + 3), n, F, q, engrave=False)
        y += 19


# ------------------------------------------------------------------ today
def today(base, ox, oy):
    d = draw(base)
    bx = (ox, oy, ox + W, oy + H)
    d.rectangle(U(*bx), fill=(10, 10, 12, 255), outline=(46, 46, 53, 255), width=S)
    d.rectangle(U(ox + 1, oy + 1, ox + W - 1, oy + HEAD_H), fill=(5, 5, 6, 255))
    d.line(U(ox, oy + HEAD_H, ox + W, oy + HEAD_H), fill=BLUE + (255,), width=S)
    text(d, (ox + 12, oy + 8), "F1 Forever", PLAIN(13), (69, 217, 223), engrave=False)
    d.rectangle(U(ox + 160, oy + 7, ox + 420, oy + 23), fill=(19, 19, 22, 255), outline=(40, 40, 46, 255), width=S)
    text(d, (ox + 166, oy + 10), "Search everything...", FS, (110, 110, 120), engrave=False)
    d.rectangle(U(ox + 430, oy + 7, ox + 520, oy + 23), fill=(19, 19, 22, 255), outline=(40, 40, 46, 255), width=S)
    text(d, (ox + 475, oy + 10), "Raid discoveries", FS, TEXT, "ma", engrave=False)
    text(d, (ox + W - 14, oy + 6), "×", PLAIN(14), (200, 200, 200), "ra", engrave=False)
    x = ox + 12
    for i, n in enumerate(NAV):
        w = tw(n, F) + 18
        fill, edge = ((22, 76, 112, 255), (45, 134, 196, 255)) if i == 0 else ((19, 19, 22, 255), (40, 40, 46, 255))
        d.rectangle(U(x, oy + 38, x + w, oy + 56), fill=fill, outline=edge, width=S)
        text(d, (x + w / 2, oy + 42), n, F, TEXT, "ma", engrave=False)
        x += w + 4
    d.rectangle(U(ox + 12, oy + 64, ox + 200, oy + 80), fill=(19, 19, 22, 255), outline=(40, 40, 46, 255), width=S)
    text(d, (ox + 18, oy + 67), "Filter items...", FS, (110, 110, 120), engrave=False)
    lp, rp = (ox + 12, oy + 88, ox + 212, oy + H - 30), (ox + 220, oy + 88, ox + W - 12, oy + H - 30)
    for b in (lp, rp):
        d.rectangle(U(*b), fill=(14, 14, 17, 255), outline=(32, 32, 37, 255), width=S)
    d.rectangle(U(lp[0] + 1, lp[1] + 1, lp[2] - 1, lp[1] + 18), fill=(19, 19, 22, 255))
    text(d, (lp[0] + 8, lp[1] + 4), "Items  ·  2,481", FS, (240, 241, 244), engrave=False)
    rows(base, lp[0] + 4, lp[1] + 24, lp[2] - 4, BLUE_D + (255,), BLUE + (255,))

    def heads(im, x0, y, x1, label):
        dd = draw(im)
        text(dd, (x0 + 4, y), label, PLAIN(11), (240, 241, 244), engrave=False)
        dd.line(U(x0, y + 16, x1, y + 16), fill=(40, 40, 46, 255), width=S)
    entry(base, rp[0], rp[1], rp[2], BLUE, heads)
    d.rectangle(U(ox + 220, oy + H - 24, ox + 520, oy + H - 8), fill=(19, 19, 22, 255), outline=(40, 40, 46, 255), width=S)
    text(d, (ox + 226, oy + H - 21), "/f1 item 19908", FS, (150, 150, 160), engrave=False)


# ------------------------------------------------------------------ the looks
def iron_head(base, ox, oy, title="F1 Forever"):
    three(base, HEAD, (ox, oy, ox + W, oy + HEAD_H + 6), 96)
    d = draw(base)
    medallion(base, ox + 20, oy + 17, 30, "help", True)
    text(d, (ox + 42, oy + 9), title, SERIF(13), GOLD_L)
    lane(base, (ox + 170, oy + 8, ox + 420, oy + 24))
    text(d, (ox + 178, oy + 11), "Search everything...", FS, DIM)
    key(base, (ox + 428, oy + 7, ox + 522, oy + 25), "Raid discoveries", FS)
    key(base, (ox + W - 30, oy + 8, ox + W - 10, oy + 24), "×", PLAIN(12), DIM)


def key_strip(base, ox, y, held):
    """the nav as one recessed strip of iron keys; the held one lit, a gold foot"""
    x0, x1 = ox + 12, ox + W - 12
    lane(base, (x0, y, x1, y + 20))
    d = draw(base)
    kw = (x1 - x0) / len(NAV)
    for i, n in enumerate(NAV):
        a = x0 + i * kw
        if i == held:
            key(base, (a + 1, y + 1, a + kw - 1, y + 19))
            d.rectangle(U(a + 8, y + 16, a + kw - 8, y + 17.5), fill=GOLD_L + (255,))
        elif i:
            d.line(U(a, y + 5, a, y + 15), fill=(60, 54, 42, 255), width=S)
        text(d, (a + kw / 2, y + 4), n, F, GOLD_L if i == held else DIM, "ma")


def sunk_heads(im, x0, y, x1, label):
    d = draw(im)
    text(d, (x0 + 4, y), label.upper(), SERIF(10), GOLD)
    rule(im, x0, x1, y + 16)


def look_a(base, ox, oy):
    window_plate(base, (ox, oy, ox + W, oy + H))
    iron_head(base, ox, oy)
    key_strip(base, ox, oy + 40, 0)
    d = draw(base)
    lane(base, (ox + 12, oy + 66, ox + 212, oy + 82))
    text(d, (ox + 18, oy + 69), "Filter items...", FS, DIM)
    lp, rp = (ox + 12, oy + 90, ox + 212, oy + H - 30), (ox + 220, oy + 90, ox + W - 12, oy + H - 30)
    for b in (lp, rp):
        deep(base, b)
    text(d, (lp[0] + 8, lp[1] + 5), "ITEMS  ·  2,481", SERIF(9), GOLD)
    rule(base, lp[0] + 4, lp[2] - 4, lp[1] + 18)
    rows(base, lp[0] + 4, lp[1] + 24, lp[2] - 4, GOLD + (34,), GOLD + (200,))
    entry(base, rp[0], rp[1], rp[2], GOLD_L, sunk_heads)
    lane(base, (ox + 220, oy + H - 24, ox + 520, oy + H - 8))
    text(d, (ox + 226, oy + H - 21), "/f1 item 19908", FS, DIM)


def look_b(base, ox, oy):
    window_plate(base, (ox, oy, ox + W, oy + H))
    iron_head(base, ox, oy)
    d = draw(base)
    # inside: F1's own panels, its blues swapped for gold
    x = ox + 12
    for i, n in enumerate(NAV):
        w = tw(n, F) + 18
        fill, edge = ((60, 48, 20, 255), GOLD + (255,)) if i == 0 else ((19, 19, 22, 255), (40, 40, 46, 255))
        d.rectangle(U(x, oy + 40, x + w, oy + 58), fill=fill, outline=edge, width=S)
        text(d, (x + w / 2, oy + 44), n, F, TEXT, "ma", engrave=False)
        x += w + 4
    lane(base, (ox + 12, oy + 66, ox + 212, oy + 82))
    text(d, (ox + 18, oy + 69), "Filter items...", FS, DIM)
    lp, rp = (ox + 12, oy + 90, ox + 212, oy + H - 30), (ox + 220, oy + 90, ox + W - 12, oy + H - 30)
    for b in (lp, rp):
        d.rectangle(U(*b), fill=(14, 14, 17, 235), outline=(32, 32, 37, 255), width=S)
    d.rectangle(U(lp[0] + 1, lp[1] + 1, lp[2] - 1, lp[1] + 18), fill=(19, 19, 22, 255))
    text(d, (lp[0] + 8, lp[1] + 4), "Items  ·  2,481", FS, (240, 241, 244), engrave=False)
    rows(base, lp[0] + 4, lp[1] + 24, lp[2] - 4, (60, 48, 20, 255), GOLD + (255,))

    def heads(im, x0, y, x1, label):
        dd = draw(im)
        text(dd, (x0 + 4, y), label, PLAIN(11), (240, 241, 244), engrave=False)
        dd.line(U(x0, y + 16, x1, y + 16), fill=(40, 40, 46, 255), width=S)
    entry(base, rp[0], rp[1], rp[2], GOLD_L, heads)
    lane(base, (ox + 220, oy + H - 24, ox + 520, oy + H - 8))
    text(d, (ox + 226, oy + H - 21), "/f1 item 19908", FS, DIM)


def look_c(base, ox, oy):
    window_plate(base, (ox, oy, ox + W, oy + H))
    iron_head(base, ox, oy)
    d = draw(base)
    # the pages: chamfered tabs hanging from the head, the held one lit
    x = ox + 14
    for i, n in enumerate(NAV):
        w = tw(n, F) + 22
        held = i == 0
        poly = [(x, oy + 36), (x + w, oy + 36), (x + w, oy + 50), (x + w - 5, oy + 55), (x + 5, oy + 55), (x, oy + 50)]
        d.polygon([tuple(U(*p)) for p in poly], fill=(46, 38, 24, 255) if held else (20, 18, 15, 230),
                  outline=(GOLD if held else (70, 62, 46)) + (255,))
        text(d, (x + w / 2, oy + 39), n, F, GOLD_L if held else DIM, "ma")
        x += w + 3
    lane(base, (ox + 12, oy + 64, ox + 212, oy + 80))
    text(d, (ox + 18, oy + 67), "Filter items...", FS, DIM)
    lp, rp = (ox + 12, oy + 88, ox + 212, oy + H - 30), (ox + 220, oy + 88, ox + W - 12, oy + H - 30)
    for b in (lp, rp):
        raised(base, b)
        three(base, HEAD, (b[0], b[1], b[2], b[1] + 20), 96)
    text(d, (lp[0] + 8, lp[1] + 5), "ITEMS  ·  2,481", SERIF(9), GOLD_L)
    text(d, (rp[0] + 8, rp[1] + 5), "ENTRY", SERIF(9), GOLD_L)
    rows(base, lp[0] + 4, lp[1] + 26, lp[2] - 4, (255, 240, 210, 16), None, bar=True)
    entry(base, rp[0], rp[1] + 18, rp[2], GOLD_L, sunk_heads)
    lane(base, (ox + 220, oy + H - 24, ox + 520, oy + H - 8))
    text(d, (ox + 226, oy + H - 21), "/f1 item 19908", FS, DIM)


# ------------------------------------------------------------------ sheet
def main():
    PAD, CAP = 24, 26
    cw, ch = W + 2 * PAD, H + CAP + 2 * PAD
    sheet = Image.new("RGBA", tuple(U(2 * cw, 2 * ch)), (0, 0, 0, 255))
    looks = [("Today: F1 Forever's own", today), ("A  Iron throughout", look_a),
             ("B  Frame only, F1's panels kept (blues to gold)", look_b), ("C  Ledger: raised plates, hanging tabs", look_c)]
    for i, (name, fn) in enumerate(looks):
        cx, cy = (i % 2) * cw, (i // 2) * ch
        cell = scene(cw, ch)
        text(draw(cell), (PAD, 8), name, SERIF(13), GOLD_L)
        fn(cell, PAD, CAP + PAD // 2)
        sheet.alpha_composite(cell, tuple(U(cx, cy)))
    sheet.convert("RGB").save("/workspace/f1-skin-mockup.png")


if __name__ == "__main__":
    main()
