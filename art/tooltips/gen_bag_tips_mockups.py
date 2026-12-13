r"""Mockups: the equipment tooltips over the bags (2026-12-13, the user's:
"Equipment tooltips in bags can be improved", with the bags on the right of
the screen and on the left). Today: the tooltip and its comparison stand
over the bags (on the left, the comparison covers the grid; the panel's
shade lets the icons show through); the game's "If you replace this item,
the following stat changes will occur" stands as a long list in the
equipped one; other addons' lines (F1-Forever, the BiS line, ItemTree,
Changed in Forever) run on in a mixed column; the spell power lines carry
an odd indent.

    A  tidy        beside the bags, never over them, the panel opaque; the
                   changes a compact "Against equipped" grid in the hovered
                   item's own tooltip (the equipped one keeps only its own);
                   the stats' bullets in one column; the other addons' lines
                   gathered in a dim band at the foot, small
    B  one card    the hovered item and the equipped one as two columns of
                   one panel beside the bags, the stats row by row with the
                   change between them; the other addons' lines under both

    python3 art/tooltips/gen_bag_tips_mockups.py  -> /workspace/bag-tips-mockup.png
"""
import os

from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONTS = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "fonts")
S = 2


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), int(size * S))


SERIF = lambda n: font("MarcellusSC-Regular.ttf", n)   # noqa: E731
PLAIN = lambda n: font("Forum-Regular.ttf", n)         # noqa: E731

PANEL = (20, 23, 31)
EDGE = (150, 96, 130)            # the theme's edge (the user's paladin pink)
RULE = (120, 80, 110)
BLUE = (80, 150, 240)            # rare
TEXT = (232, 228, 220)
DETAIL = (200, 196, 186)
CAPTION = (150, 146, 138)
GREEN = (90, 220, 90)
RED = (235, 80, 70)
GOLD = (230, 190, 80)
PURPLE = (190, 160, 255)
EXTRA = (120, 170, 230)
DIAMOND = (235, 170, 90)


def U(*v):
    return [int(round(x * S)) for x in v]


def d_(im):
    return ImageDraw.Draw(im, "RGBA")


def t(d, xy, s, f, fill=TEXT, anchor="la"):
    d.text(tuple(U(*xy)), s, font=f, fill=fill, anchor=anchor)


def rule(d, x0, x1, y, a=160):
    d.line(U(x0, y, x1, y), fill=RULE + (a,), width=S)


def bullet(d, x, y):
    pts = [(x, y - 3), (x + 3, y), (x, y + 3), (x - 3, y)]
    d.polygon([tuple(U(*p)) for p in pts], fill=DIAMOND + (255,))


# ------------------------------------------------------------------ scene
def scene(w, h, bags_right):
    im = Image.new("RGBA", tuple(U(w, h)), (70, 52, 36, 255))
    d = d_(im)
    for y in range(0, U(h)[0], 6):
        d.line([0, y, U(w)[0], y], fill=(80 + (y // 6) % 9, 58, 38, 255), width=3)
    # the bags window
    bw, bh = 300, 300
    bx = w - bw - 20 if bags_right else 20
    by = 60
    d.rectangle(U(bx, by, bx + bw, by + bh), fill=(26, 26, 28, 255), outline=(70, 66, 60, 255), width=S)
    d.ellipse(U(bx - 12, by - 22, bx + 30, by + 20), fill=(30, 26, 30, 255), outline=(150, 120, 90, 255), width=S)
    cols = [(60, 110, 200), (180, 40, 40), (80, 140, 60), (60, 100, 200), (120, 100, 70), (200, 160, 60)]
    for r in range(5):
        for c in range(6):
            x, y = bx + 50 + c * 40, by + 30 + r * 46
            d.rectangle(U(x, y, x + 34, y + 34), fill=cols[(r + c) % 6] + (255,), outline=(20, 20, 20, 255), width=S)
    return im, (bx, by, bx + bw, by + bh)


def panel(im, box, shade=255):
    x0, y0, x1, y1 = box
    sh = Image.new("RGBA", im.size)
    d_(sh).rectangle(U(x0 + 3, y0 + 5, x1 + 3, y1 + 5), fill=(0, 0, 0, 150))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(5 * S)))
    d = d_(im)
    d.rectangle(U(*box), fill=PANEL + (shade,), outline=EDGE + (255,), width=S)
    return d


def icon(d, x, y, colour=(170, 170, 180)):
    d.rectangle(U(x, y, x + 34, y + 34), fill=colour + (255,), outline=EDGE + (255,), width=S)


ITEM = {"name": "Hammer of the Grand Crusader", "ilvl": 63, "req": 58, "locked": True,
        "dps": "40", "dmg": "86 - 130 Damage", "speed": "Speed 2.70",
        "stats": ["+10 Stamina", "+26 Intellect", "+17 Spirit"],
        "green": [("+135", "Healing Power"), ("+45", "Spell Damage Power")],
        "enchant": "Frostbrand 5 (18 min)"}
WORN = {"name": "Hand of the Zealous", "ilvl": 60, "req": 55, "locked": False,
        "dps": "38.2", "dmg": "113 - 170 Damage", "speed": "Speed 3.70",
        "stats": ["+22 Stamina", "+16 Intellect"],
        "green": [("+1.0%", "Critical Strike Chance"), ("+68", "Spell Power")],
        "enchant": "Windfury 4 (50 min)"}
DELTA = [("DPS", "+1.8"), ("Intellect", "+10"), ("Spirit", "+17"), ("Healing", "+67"),
         ("Stamina", "-12"), ("Spell Damage", "-23"), ("Crit", "-1%")]


def wrap(s, f, w):
    words, lines, cur = s.split(), [], ""
    for wd in words:
        nxt = (cur + " " + wd).strip()
        if f.getlength(nxt) / S > w and cur:
            lines.append(cur)
            cur = wd
        else:
            cur = nxt
    return lines + [cur]


def head(d, x, y, w, it):
    icon(d, x, y)
    t(d, (x + 4, y + 38), "iLvl %d" % it["ilvl"], PLAIN(10), DETAIL)
    lines = wrap(it["name"].upper(), SERIF(15), w - 46)
    for i, l in enumerate(lines):
        t(d, (x + 46, y - 2 + i * 18), l, SERIF(15), BLUE)
    y += 18 * (len(lines) - 1)
    t(d, (x + 46, y + 18), "Mace · Two-Hand", PLAIN(13), (180, 200, 230))
    t(d, (x + 46, y + 34), "Soulbound" + (" · Locked" if it["locked"] else ""), PLAIN(12), CAPTION)
    t(d, (x + w, y + 34), "Requires Level %d" % it["req"], PLAIN(12), TEXT, "ra")
    return y + 56


def body(d, x, y, w, it):
    t(d, (x, y), it["dps"] + " Damage per Second", SERIF(15), TEXT)
    y += 20
    t(d, (x, y), it["dmg"] + "  ·  " + it["speed"], PLAIN(12), CAPTION)
    y += 18
    for s in it["stats"]:
        bullet(d, x + 4, y + 7)
        t(d, (x + 14, y), s, PLAIN(13), TEXT)
        y += 17
    rule(d, x, x + w, y + 3, 90)
    y += 8
    for v, n in it["green"]:
        bullet(d, x + 4, y + 7)
        t(d, (x + 14, y), v, PLAIN(13), GREEN if "%" not in v else (240, 150, 90))
        vw = PLAIN(13).getlength(v) / S
        t(d, (x + 18 + vw, y), n, PLAIN(13), (150, 230, 150) if "%" not in v else (240, 180, 120))
        y += 17
    y += 2
    t(d, (x, y), it["enchant"], PLAIN(12), GREEN)
    return y + 18


def delta_grid(d, x, y, w):
    t(d, (x, y), "AGAINST EQUIPPED", SERIF(10), CAPTION)
    t(d, (x + w, y), "Hand of the Zealous", PLAIN(11), BLUE, "ra")
    y += 16
    half = (w - 12) / 2
    for i, (n, v) in enumerate(DELTA):
        cx = x + (i % 2) * (half + 12)
        cy = y + (i // 2) * 16
        col = GREEN if v.startswith("+") else RED
        t(d, (cx, cy), n, PLAIN(12), DETAIL)
        t(d, (cx + half, cy), v, PLAIN(12), col, "ra")
    return y + ((len(DELTA) + 1) // 2) * 16 + 4


def foot_band(d, x0, x1, y, lines, right=None):
    d.rectangle(U(x0 + 1, y, x1 - 1, y + 8 + 13 * len(lines)), fill=(14, 16, 22, 255))
    yy = y + 4
    for l, r in lines:
        t(d, (x0 + 12, yy), l, PLAIN(10), EXTRA if not l.startswith("WH") else GOLD)
        if r:
            t(d, (x1 - 12, yy), r, PLAIN(10), CAPTION, "ra")
        yy += 13
    return yy + 4


def tip_a(im, x, y, w, it, hovered, tag=None):
    """look A: a tidy tooltip; its height found by drawing it twice"""
    def draw_it(d, x, y):
        yy = head(d, x + 12, y + 12, w - 24, it)
        rule(d, x + 1, x + w - 1, yy)
        yy = body(d, x + 14, yy + 8, w - 28, it)
        if hovered:
            rule(d, x + 14, x + w - 14, yy, 90)
            yy = delta_grid(d, x + 14, yy + 6, w - 28)
        t(d, (x + 14, yy + 2), "Vendor", PLAIN(12), GOLD)
        t(d, (x + w - 14, yy + 2), "7g 19s 78c" if hovered else "—", PLAIN(12), TEXT, "ra")
        yy += 20
        lines = ([("F1-Forever Inventory · Ahry Medalluin", "Bags 1"), ("WH BiS · Shaman Restoration", "Great"),
                  ("ItemTree: Upgrade for your weapon (Restoration)", ""), ("Changed in Forever", "")]
                 if hovered else [("F1-Forever Inventory · Ahry Medalluin", "Equipped 1"),
                                  ("ItemTree: Keep", ""), ("New in Forever", "")])
        yy = foot_band(d, x, x + w, yy, lines)
        return yy
    probe = Image.new("RGBA", im.size)
    hgt = draw_it(d_(probe), x, y) - y + 2
    d = panel(im, (x, y, x + w, y + hgt))
    if tag:
        d.rectangle(U(x + 10, y - 16, x + 92, y), fill=(60, 30, 50, 255), outline=EDGE + (255,), width=S)
        t(d, (x + 51, y - 8), tag, SERIF(10), (240, 200, 220), "mm")
    draw_it(d, x, y)
    return hgt


def card_b(im, x, y, w):
    """look B: one panel, two columns, the change between them"""
    col = (w - 36) / 2
    hgt = 286
    d = panel(im, (x, y, x + w, y + hgt))
    d.line(U(x + w / 2, y + 8, x + w / 2, y + 62), fill=RULE + (120,), width=S)
    for i, it in enumerate((ITEM, WORN)):
        cx = x + 12 + i * (w / 2)
        icon(d, cx, y + 12)
        for j, l in enumerate(wrap(it["name"].upper(), SERIF(11), col - 46)):
            t(d, (cx + 42, y + 8 + j * 14), l, SERIF(11), BLUE)
        t(d, (cx + 42, y + 38), "iLvl %d · Requires %d" % (it["ilvl"], it["req"]), PLAIN(11), CAPTION)
        if i == 1:
            d.rectangle(U(cx + 42, y + 52, cx + 108, y + 62), fill=(60, 30, 50, 255), outline=EDGE + (255,), width=S)
            t(d, (cx + 75, y + 57), "EQUIPPED", SERIF(8), (240, 200, 220), "mm")
    rule(d, x + 1, x + w - 1, y + 68)
    rows = [("Damage per second", "40", "38.2", "+1.8"), ("Stamina", "10", "22", "-12"),
            ("Intellect", "26", "16", "+10"), ("Spirit", "17", "—", "+17"),
            ("Healing Power", "135", "68", "+67"), ("Spell Damage", "45", "68", "-23"),
            ("Critical Strike", "—", "1.0%", "-1%")]
    yy = y + 76
    for n, a, b, dv in rows:
        t(d, (x + 14, yy), n, PLAIN(12), DETAIL)
        t(d, (x + w / 2 - 34, yy), a, PLAIN(13), TEXT, "ra")
        t(d, (x + w / 2, yy), dv, PLAIN(12), GREEN if dv.startswith("+") else RED, "ma")
        t(d, (x + w / 2 + 34, yy), b, PLAIN(13), CAPTION)
        yy += 18
    t(d, (x + 14, yy + 4), "Frostbrand 5 (18 min)", PLAIN(11), GREEN)
    t(d, (x + w - 14, yy + 4), "Windfury 4 (50 min)", PLAIN(11), GREEN, "ra")
    yy += 22
    foot_band(d, x, x + w, yy, [("F1-Forever Inventory · Ahry Medalluin", "Bags 1 · Equipped 1"),
                                ("WH BiS · Shaman Restoration", "Great"),
                                ("ItemTree: Upgrade for your weapon (Restoration)", "Vendor 7g 19s 78c")])
    return hgt


W, H = 900, 520
TW = 260


def today(bags_right):
    im, bag = scene(W, H, bags_right)
    # over the bags, see-through
    x = bag[0] - TW + 40 if bags_right else bag[0] + 150
    for i, (it, hov) in enumerate(((ITEM, True), (WORN, False)) if bags_right else ((WORN, False), (ITEM, True))):
        xx = x + i * TW
        d = panel(im, (xx, 70, xx + TW, 470), shade=200)
        yy = head(d, xx + 12, 82, TW - 24, it)
        body(d, xx + 14, yy + 8, TW - 28, it)
        if not hov:
            yy = 330
            t(d, (xx + 14, yy), "If you replace this item, the following stat", PLAIN(11), GOLD)
            t(d, (xx + 14, yy + 13), "changes will occur:", PLAIN(11), GOLD)
            for j, (n, v) in enumerate(DELTA):
                t(d, (xx + 14, yy + 28 + j * 13), v + " " + n, PLAIN(11), GREEN if v.startswith("+") else RED)
    return im


def look_a(bags_right):
    im, bag = scene(W, H, bags_right)
    gap = 6
    if bags_right:
        x2 = bag[0] - gap - TW
        x1 = x2 - gap - TW
        tip_a(im, x1, 60, TW, WORN, False, "EQUIPPED")
        tip_a(im, x2, 60, TW, ITEM, True)
    else:
        x1 = bag[2] + gap
        tip_a(im, x1, 60, TW, ITEM, True)
        tip_a(im, x1 + TW + gap, 60, TW, WORN, False, "EQUIPPED")
    return im


def look_b(bags_right):
    im, bag = scene(W, H, bags_right)
    w = 400
    x = bag[0] - 6 - w if bags_right else bag[2] + 6
    card_b(im, x, 60, w)
    return im


ROWS = [("Today", "Over the bags, see-through; the changes a long list in the equipped one.", today),
        ("A  Tidy", "Beside the bags, opaque; the changes a grid in the hovered tooltip; addons' lines in a foot band.", look_a),
        ("B  One card", "Both items in one panel beside the bags, row by row, the change between them.", look_b)]

if __name__ == "__main__":
    PAD, GAP, TOP = 20, 20, 44
    pw, ph = U(W, H)
    sheet = Image.new("RGBA", (U(PAD * 2)[0] + 2 * pw + U(GAP)[0],
                               U(PAD)[0] + 3 * (U(TOP)[0] + ph) + 3 * U(GAP)[0]), (40, 34, 30, 255))
    d = d_(sheet)
    for r, (name, blurb, fn) in enumerate(ROWS):
        y = U(PAD)[0] + r * (U(TOP)[0] + ph + U(GAP)[0])
        d.text((U(PAD)[0], y), name, font=SERIF(16), fill=(240, 212, 135))
        d.text((U(PAD)[0], y + U(20)[0]), blurb, font=PLAIN(12), fill=(200, 190, 170))
        for c, right in enumerate((True, False)):
            x = U(PAD)[0] + c * (pw + U(GAP)[0])
            sheet.alpha_composite(fn(right), (x, y + U(TOP)[0]))
    out = "/workspace/bag-tips-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
