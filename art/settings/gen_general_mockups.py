r"""Mockups: /mui > Overview > General reworked (2026-12-13, the user's:
"Should the general tab become more customised rather than another ledger
menu ... the index is already so large"). Built from the /mui restyle's
parts (gen_dashboard_mockups.py, gen_wells_mockups.py).

Now: seven sections, six of them one option each, so seven index stops.
Every look groups them into three (Look, Behaviour, Preview) and draws the
visual choices as pickers: Theme as swatches, Font as each face written in
itself, Game menu as small pictures.

    A  grouped ledger   the page as it is, three wells, the pickers set in
                        the rows where the menus were
    B  cards            no ledger: a card per job, two columns; Look's card
                        wide across the top
    C  live sample      a sample plate at the top drawn in the chosen theme
                        and font, the pickers under it; Behaviour and
                        Preview as compact rows below

    python3 art/settings/gen_general_mockups.py  -> /workspace/general-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    FACE, GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, OUT,
    tiled, text, key, glyph, sunk, lit_edge)
from gen_wells_mockups import lane, deep, raised, rule, switch  # noqa: E402

PW, PH = 640, 640                       # a page, game units
CLASSES = [("Golden", (212, 178, 96)), ("Current class", None), ("Warrior", (198, 155, 109)),
           ("Paladin", (244, 140, 186)), ("Hunter", (170, 211, 114)), ("Rogue", (255, 244, 104)),
           ("Priest", (236, 236, 236)), ("Shaman", (0, 112, 221)), ("Mage", (63, 199, 235)),
           ("Warlock", (135, 136, 238)), ("Druid", (255, 124, 10))]
MINE = (244, 140, 186)                  # the sample's own class, for "Current class"
FACES = [("Marcellus SC", SERIF), ("Forum", PLAIN)]
SIMS = [("Party frames", "side-group"), ("Cooldowns", "side-timeless"), ("Rolls", "misc")]


def draw(im):
    return ImageDraw.Draw(im, "RGBA")


def gl(im, name, cx, cy, size, colour=GOLD_L, alpha=1.0):
    path = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
                        "WoW", "Interface", "AddOns", "MedalUI", "media", "strips", name + ".tga")
    glyph(im, name if os.path.exists(path) else "misc", cx, cy, size, colour, alpha)


# ------------------------------------------------------------------ the head
def head(im, x, y, w, index):
    """the page's crumb tab and its index, as the restyled pages'"""
    d = draw(im)
    raised(im, (x, y, x + w, y + 58))
    key(im, (x + 8, y + 6, x + 92, y + 28), "General", SERIF(13), GOLD_L, lit=True)
    text(d, (x + w - 12, y + 10), "(?)", PLAIN(12), DIM, "ra")
    # the index, a timeline: three stops
    ly = y + 50
    xs = []
    cx = x + 26
    for i, n in enumerate(index):
        tw = PLAIN(13).getlength(n) / S
        xs.append(cx + tw / 2)
        text(d, (cx, y + 31), n, PLAIN(13), GOLD_L if i == 0 else DIM)
        cx += tw + 46
    d.line(U(x + 14, ly, x + w - 14, ly), fill=GOLD_D + (140,), width=S)
    d.line(U(x + 14, ly, xs[0], ly), fill=GOLD + (255,), width=S)
    for i, mx in enumerate(xs):
        r = 3.5 if i == 0 else 2.5
        d.ellipse(U(mx - r, ly - r, mx + r, ly + r), fill=(GOLD_L if i == 0 else (24, 22, 18)) + (255,),
                  outline=GOLD + (255,), width=S)
    return y + 70


def band(im, x, y, w, title, count=None):
    """a section's raised cap, open"""
    d = draw(im)
    raised(im, (x, y, x + w, y + 26))
    cx, cy = x + 14, y + 13
    d.line([tuple(U(cx - 4, cy - 2)), tuple(U(cx, cy + 2)), tuple(U(cx + 4, cy - 2))], fill=GOLD + (255,), width=S)
    text(d, (x + 28, y + 6), title, SERIF(13), GOLD_L)
    if count:
        text(d, (x + w - 10, y + 7), count, PLAIN(12), DIM, "ra")
    return y + 26


# ------------------------------------------------------------------ pickers
def swatches(im, x, y, w, chosen=0, size=22, gap=6, names=False):
    d = draw(im)
    cx = x
    for i, (name, c) in enumerate(CLASSES):
        box = (cx, y, cx + size, y + size)
        sunk(im, (box[0] - 1, box[1] - 1, box[2] + 1, box[3] + 1), 200)
        if c is None:   # current class: half gold, half the class
            d.polygon([tuple(U(box[0] + 2, box[1] + 2)), tuple(U(box[2] - 2, box[1] + 2)),
                       tuple(U(box[0] + 2, box[3] - 2))], fill=GOLD + (255,))
            d.polygon([tuple(U(box[2] - 2, box[1] + 2)), tuple(U(box[2] - 2, box[3] - 2)),
                       tuple(U(box[0] + 2, box[3] - 2))], fill=MINE + (255,))
        else:
            d.rectangle(U(box[0] + 2, box[1] + 2, box[2] - 2, box[3] - 2), fill=c + (255,))
        if i == chosen:
            d.rectangle(U(box[0] - 3, box[1] - 3, box[2] + 3, box[3] + 3), outline=GOLD_L + (255,), width=S)
        cx += size + gap
        if cx + size > x + w:
            break
    if names:
        text(d, (x, y + size + 6), "Golden", PLAIN(12), GOLD_L)
        text(d, (x + 60, y + size + 6), "·  hover a swatch for its name", PLAIN(11), DIM)


def faces(im, x, y, w, chosen=0, h=40):
    d = draw(im)
    cw = (w - 8) / 2
    for i, (name, f) in enumerate(FACES):
        bx = x + i * (cw + 8)
        deep(im, (bx, y, bx + cw, y + h), 3)
        if i == chosen:
            lit_edge(im, (bx, y, bx + cw, y + h))
        text(d, (bx + cw / 2, y + h / 2 - 5), name, f(15), GOLD_L if i == chosen else TEXT, "mm")
        text(d, (bx + cw / 2, y + h / 2 + 11), "The quick brown fox" if i else "THE QUICK BROWN FOX", f(10), DIM,
             "mm")


def menu_pics(im, x, y, w, chosen=0, h=58):
    """Game menu: a small screen each, Docked (a panel down the left) and
    the game's own (a box in the middle); the medallion menu greyed, WIP"""
    d = draw(im)
    items = [("Docked", "docked"), ("The game's", "game"), ("Medallion (WIP)", "wip")]
    cw = (w - 16) / 3
    for i, (name, kind) in enumerate(items):
        bx = x + i * (cw + 8)
        deep(im, (bx, y, bx + cw, y + h), 3)
        sx0, sy0, sx1, sy1 = bx + 8, y + 7, bx + cw - 8, y + h - 18
        d.rectangle(U(sx0, sy0, sx1, sy1), fill=(40, 52, 58, 255 if kind != "wip" else 90))
        a = 255 if kind != "wip" else 80
        if kind == "docked":
            d.rectangle(U(sx0, sy0, sx0 + (sx1 - sx0) * 0.3, sy1), fill=(30, 27, 22, a), outline=GOLD_D + (a,))
            for k in range(4):
                yy = sy0 + 6 + k * 6
                d.line(U(sx0 + 4, yy, sx0 + (sx1 - sx0) * 0.3 - 4, yy), fill=GOLD + (a,), width=S)
        elif kind == "game":
            mx, my = (sx0 + sx1) / 2, (sy0 + sy1) / 2
            d.rectangle(U(mx - 12, my - 13, mx + 12, my + 13), fill=(20, 18, 16, a), outline=(150, 150, 150, a))
            for k in range(4):
                yy = my - 8 + k * 5.5
                d.rectangle(U(mx - 8, yy, mx + 8, yy + 3), fill=(150, 30, 20, a))
        else:
            mx, my = (sx0 + sx1) / 2, (sy0 + sy1) / 2
            d.ellipse(U(mx - 11, my - 11, mx + 11, my + 11), outline=GOLD + (a,), width=S)
        if i == chosen:
            lit_edge(im, (bx, y, bx + cw, y + h))
        text(d, (bx + cw / 2, y + h - 9), name, PLAIN(11), GOLD_L if i == chosen else (DIM if kind == "wip" else TEXT),
             "mm")


def scale(im, x0, x1, y, at=0.3, value="100%"):
    d = draw(im)
    lane(im, (x0, y + 6, x1 - 44, y + 11))
    fx = x0 + (x1 - 44 - x0) * at
    d.rectangle(U(x0 + 1, y + 7, fx, y + 10), fill=GOLD_D + (255,))
    d.rectangle(U(fx - 3, y + 2, fx + 3, y + 15), fill=GOLD + (255,), outline=(0, 0, 0, 200), width=S)
    text(d, (x1, y + 2), value, PLAIN(12), TEXT, "ra")


def row_label(d, x, y, name, line=None):
    text(d, (x, y), name, PLAIN(14), TEXT)
    if line:
        text(d, (x, y + 17), line, PLAIN(11), DIM)


def tool_keys(im, x, y, w, h=28):
    """Behaviour's two tools as keys side by side: their glyph and words"""
    d = draw(im)
    cw = (w - 8) / 2
    for i, (name, g, sub) in enumerate([("Bind keys", "keybind", "also /mdlui kb"),
                                        ("Edit unit frames", "character", "the frame editor")]):
        bx = x + i * (cw + 8)
        key(im, (bx, y, bx + cw, y + h))
        gl(im, g, bx + 16, y + h / 2, 14)
        text(d, (bx + 30, y + h / 2), name, PLAIN(13), TEXT, "lm")
        text(d, (bx + cw - 10, y + h / 2), sub, PLAIN(10), DIM, "rm")


def sim_tiles(im, x, y, w, on=(False, False, False), h=54):
    d = draw(im)
    cw = (w - 16) / 3
    for i, (name, g) in enumerate(SIMS):
        bx = x + i * (cw + 8)
        deep(im, (bx, y, bx + cw, y + h), 3)
        gl(im, g, bx + 18, y + 18, 16, GOLD_L if on[i] else (190, 176, 140))
        text(d, (bx + 32, y + 11), name, PLAIN(13), TEXT)
        text(d, (bx + 10, y + 32), "a small panel sets it", PLAIN(10), DIM)
        switch(im, bx + cw - 54, y + 28, on[i])


# ------------------------------------------------------------------ the looks
def page():
    im = Image.new("RGBA", tuple(U(PW, PH)))
    tiled(im, (0, 0, PW, PH), FACE)
    return im


def look_a():
    """A: the page as it is, three wells; the pickers where the menus were"""
    im = page()
    d = draw(im)
    x, w = 12, PW - 24
    y = head(im, x, 10, w, ["Look", "Behaviour", "Preview"])
    y = band(im, x, y, w, "Look", "3")
    deep(im, (x, y, x + w, y + 196))
    row_label(d, x + 14, y + 10, "Theme", "the accents' colour  ·  reload")
    swatches(im, x + 14, y + 44, w - 28, 0, 24, 7)
    rule(im, x + 8, x + w - 8, y + 80, 0.7)
    row_label(d, x + 14, y + 88, "Font", "every text MedalUI draws  ·  reload")
    faces(im, x + 220, y + 86, w - 234, 0, 40)
    rule(im, x + 8, x + w - 8, y + 136, 0.7)
    row_label(d, x + 14, y + 146, "Window scale", "this window; its grip makes it taller")
    scale(im, x + 330, x + w - 14, y + 150, 0.3, "100%")
    y += 210
    y = band(im, x, y, w, "Behaviour", "3")
    deep(im, (x, y, x + w, y + 124))
    row_label(d, x + 14, y + 10, "Game menu", "the menu Escape opens  ·  reload")
    menu_pics(im, x + 220, y + 8, w - 234, 0, 60)
    rule(im, x + 8, x + w - 8, y + 76, 0.7)
    tool_keys(im, x + 14, y + 86, w - 28)
    y += 138
    y = band(im, x, y, w, "Preview", "3")
    deep(im, (x, y, x + w, y + 70))
    sim_tiles(im, x + 8, y + 8, w - 16)
    return im


def look_b():
    """B: cards, two columns; Look's card wide across the top"""
    im = page()
    d = draw(im)
    x, w = 12, PW - 24
    y = head(im, x, 10, w, ["Look", "Behaviour", "Preview"])

    def card(box, title, g):
        x0, y0, x1, y1 = box
        raised(im, box)
        deep(im, (x0 + 6, y0 + 28, x1 - 6, y1 - 6), 3)
        gl(im, g, x0 + 16, y0 + 14, 14)
        text(d, (x0 + 30, y0 + 6), title, SERIF(13), GOLD_L)
        return x0 + 16, y0 + 38, x1 - 16

    lx, ly, rx = card((x, y, x + w, y + 168), "Look", "menu")
    text(d, (lx, ly), "Theme", PLAIN(13), TEXT)
    text(d, (lx + 52, ly + 1), "reload", PLAIN(10), DIM)
    swatches(im, lx + 110, ly - 4, rx - lx - 110, 0, 22, 6)
    text(d, (lx, ly + 40), "Font", PLAIN(13), TEXT)
    faces(im, lx + 110, ly + 30, rx - lx - 110, 0, 38)
    text(d, (lx, ly + 90), "Window scale", PLAIN(13), TEXT)
    scale(im, lx + 110, rx, ly + 90, 0.3, "100%")
    y += 180
    half = (w - 10) / 2
    lx, ly, rx = card((x, y, x + half, y + 178), "Game menu", "gamemenu")
    menu_pics(im, lx - 6, ly - 2, rx - lx + 12, 0, 70)
    text(d, (lx, ly + 84), "The menu Escape opens; its buttons", PLAIN(11), DIM)
    text(d, (lx, ly + 98), "stay the game's own. Reload.", PLAIN(11), DIM)
    lx, ly, rx = card((x + half + 10, y, x + w, y + 178), "Tools", "keybind")
    for i, (name, g, sub) in enumerate([("Bind keys", "keybind", "Point at a button, press a key"),
                                        ("Edit unit frames", "character", "Move and shape every frame")]):
        by = ly + i * 62
        key(im, (lx - 6, by, rx + 6, by + 30))
        gl(im, g, lx + 10, by + 15, 14)
        text(d, (lx + 24, by + 15), name, PLAIN(13), TEXT, "lm")
        text(d, (lx - 4, by + 40), sub, PLAIN(11), DIM)
    y += 190
    lx, ly, rx = card((x, y, x + w, y + 92), "Preview", "eye")
    sim_tiles(im, lx - 8, ly - 4, rx - lx + 16)
    return im


def look_c():
    """C: a live sample at the top in the chosen theme and font; the
    pickers under it; Behaviour and Preview as compact rows"""
    im = page()
    d = draw(im)
    x, w = 12, PW - 24
    y = head(im, x, 10, w, ["Look", "Behaviour", "Preview"])
    y = band(im, x, y, w, "Look", "3")
    deep(im, (x, y, x + w, y + 236))
    # the sample: a little window head and two rows, in the theme's colour
    sx0, sy0, sx1, sy1 = x + 14, y + 12, x + w - 14, y + 92
    raised(im, (sx0, sy0, sx1, sy1))
    accent = GOLD
    d.rectangle(U(sx0, sy0, sx1, sy0 + 24), fill=(46, 37, 20, 200))
    d.line(U(sx0, sy0 + 24, sx1, sy0 + 24), fill=accent + (255,), width=S)
    gl(im, "menu", sx0 + 14, sy0 + 12, 14, accent)
    text(d, (sx0 + 28, sy0 + 5), "MedalUI", SERIF(14), GOLD_L)
    text(d, (sx0 + 104, sy0 + 7), "how the windows will look", PLAIN(11), DIM)
    text(d, (sx0 + 14, sy0 + 32), "Quest tracker", SERIF(12), accent)
    text(d, (sx0 + 14, sy0 + 50), "Bride of the Embalmer  ·  0/1 Embalmer's Heart", SERIF(11), TEXT)
    d.rectangle(U(sx1 - 120, sy0 + 34, sx1 - 14, sy0 + 40), fill=(20, 18, 14, 255))
    d.rectangle(U(sx1 - 120, sy0 + 34, sx1 - 60, sy0 + 40), fill=accent + (255,))
    text(d, (sx1 - 14, sy0 + 62), "live: changes as you pick, kept on reload", PLAIN(10), DIM, "ra")
    yy = sy1 + 12
    text(d, (x + 14, yy + 4), "Theme", PLAIN(13), TEXT)
    swatches(im, x + 110, yy, w - 124, 0, 22, 6)
    yy += 36
    text(d, (x + 14, yy + 10), "Font", PLAIN(13), TEXT)
    faces(im, x + 110, yy, w - 124, 0, 36)
    yy += 48
    text(d, (x + 14, yy + 2), "Window scale", PLAIN(13), TEXT)
    scale(im, x + 110, x + w - 14, yy, 0.3, "100%")
    y += 250
    y = band(im, x, y, w, "Behaviour", "3")
    deep(im, (x, y, x + w, y + 104))
    text(d, (x + 14, y + 10), "Game menu", PLAIN(13), TEXT)
    menu_pics(im, x + 110, y + 6, w - 124, 0, 52)
    tool_keys(im, x + 14, y + 66, w - 28)
    y += 118
    y = band(im, x, y, w, "Preview", "3")
    deep(im, (x, y, x + w, y + 40))
    cw = (w - 28) / 3
    for i, (name, g) in enumerate(SIMS):
        bx = x + 14 + i * cw
        gl(im, g, bx + 8, y + 20, 14, (190, 176, 140))
        text(d, (bx + 20, y + 20), name, PLAIN(13), TEXT, "lm")
        switch(im, bx + cw - 60, y + 9, False)
    return im


LOOKS = [("A  Grouped ledger", "Three wells; the pickers sit in the rows where the menus were.", look_a),
         ("B  Cards", "A card per job, two columns; Look wide across the top.", look_b),
         ("C  Live sample", "A sample window in the chosen theme and font; the pickers under it.", look_c)]


if __name__ == "__main__":
    PAD, GAP, CAP = 24, 24, 50
    sheet = Image.new("RGBA", tuple(U(PAD * 2 + 3 * PW + 2 * GAP, PAD * 2 + CAP + PH)), (16, 15, 14, 255))
    d = draw(sheet)
    for i, (title, blurb, fn) in enumerate(LOOKS):
        x = PAD + i * (PW + GAP)
        text(d, (x, PAD - 4), title, SERIF(18), GOLD_L, engrave=False)
        text(d, (x + 2, PAD + 20), blurb, PLAIN(12), DIM, engrave=False)
        sheet.alpha_composite(fn(), tuple(U(x, PAD + CAP)))
    path = os.path.join(OUT, "general-mockup.png")
    sheet.convert("RGB").save(path)
    print(path, sheet.size)
