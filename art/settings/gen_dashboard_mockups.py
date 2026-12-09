r"""Mockups: the /mui Dashboard (Overview > Dashboard, plan of 2026-12-09).

Three looks for the player's trays of shortcuts, each on one sheet: the
settings window on the dashboard (the logo and the Ko-fi key over the
trays, a tile's right-click menu open), and beside it the sidebar with a
page's right-click menu open ("Add to <tray>").

    A  tiles       a key per shortcut: its medallion over its name, a grid
    B  plaques     wide rows, two a line: a glyph well, the name, the line under
    C  medallions  round keys in a lane cut in the tray, the name under each

Composited from the game's own art (media/bags: the face, plate, key;
media/window: the bezel; media/strips: the glyphs) and the medal
(assets/medalui-icon.svg), at twice the game's size.

    python3 art/settings/gen_dashboard_mockups.py  -> /workspace/dashboard-mockup-{a,b,c}.png
"""
import io
import os
import subprocess

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MEDIA = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media")
FONTS = os.path.join(MEDIA, "fonts")
OUT = "/workspace"
S = 2                                   # pixels a game unit

GOLD, GOLD_L, GOLD_D = (212, 178, 96), (240, 212, 135), (138, 112, 52)
TEXT, DIM, CUT = (232, 226, 210), (150, 144, 128), (10, 10, 10)
WARM = (230, 140, 120)


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), int(size * S))


SERIF = lambda n: font("MarcellusSC-Regular.ttf", n)   # noqa: E731
PLAIN = lambda n: font("Forum-Regular.ttf", n)         # noqa: E731


def tex(path):
    return Image.open(os.path.join(MEDIA, path)).convert("RGBA")


FACE, PLATE, KEY = tex("bags/face.tga"), tex("bags/plate.tga"), tex("bags/key.tga")
HEAD = tex("bags/head.tga")
BEZEL = tex("window/bezel-l.tga")
LOGO = Image.open(io.BytesIO(subprocess.run(
    ["rsvg-convert", "-w", "512", "-h", "512", os.path.join(ROOT, "assets", "medalui-icon.svg")],
    capture_output=True, check=True).stdout)).convert("RGBA")


def U(*v):
    return [int(round(x * S)) for x in v]


# ------------------------------------------------------------------ drawing
def tiled(im, box, t):
    x0, y0, x1, y1 = U(*box)
    layer = Image.new("RGBA", (x1 - x0, y1 - y0))
    for y in range(0, y1 - y0, t.height):
        for x in range(0, x1 - x0, t.width):
            layer.alpha_composite(t, (x, y))
    im.alpha_composite(layer, (x0, y0))


def nine(im, t, box, b, drawn=None):
    """the plate as a frame: its top-left corner and edges (b texture
    pixels), mirrored for the right and the foot; the middle stretched"""
    x0, y0, x1, y1 = U(*box)
    d = int((drawn or b / S) * S)
    w, h = t.size
    corner = t.crop((0, 0, b, b)).resize((d, d), Image.LANCZOS)
    top = t.crop((b, 0, w // 2, b)).resize((max(1, x1 - x0 - 2 * d), d), Image.LANCZOS)
    left = t.crop((0, b, b, h // 2)).resize((d, max(1, y1 - y0 - 2 * d)), Image.LANCZOS)
    mid = t.crop((b, b, w // 2, h // 2)).resize((max(1, x1 - x0 - 2 * d), max(1, y1 - y0 - 2 * d)), Image.LANCZOS)
    FL, FT = Image.FLIP_LEFT_RIGHT, Image.FLIP_TOP_BOTTOM
    im.alpha_composite(mid, (x0 + d, y0 + d))
    im.alpha_composite(corner, (x0, y0))
    im.alpha_composite(corner.transpose(FL), (x1 - d, y0))
    im.alpha_composite(corner.transpose(FT), (x0, y1 - d))
    im.alpha_composite(corner.transpose(FL).transpose(FT), (x1 - d, y1 - d))
    im.alpha_composite(top, (x0 + d, y0))
    im.alpha_composite(top.transpose(FT), (x0 + d, y1 - d))
    im.alpha_composite(left, (x0, y0 + d))
    im.alpha_composite(left.transpose(FL), (x1 - d, y0 + d))


def three(im, t, box, end):
    """t across: its ends `end` texture pixels, the middle stretched"""
    x0, y0, x1, y1 = U(*box)
    h = y1 - y0
    k = h / t.height
    e = int(end * k)
    parts = [(0, end, x0, x0 + e), (end, t.width - end, x0 + e, x1 - e), (t.width - end, t.width, x1 - e, x1)]
    for sx, ex, dx, ex2 in parts:
        if ex2 - dx > 0:
            im.alpha_composite(t.crop((sx, 0, ex, t.height)).resize((ex2 - dx, h), Image.LANCZOS), (dx, y0))


def glyph(im, name, cx, cy, size, colour=GOLD_L, alpha=1.0):
    g = tex("strips/%s.tga" % name).resize(tuple(U(size, size)), Image.LANCZOS)
    a = g.split()[3].point(lambda v: int(v * alpha))
    solid = Image.new("RGBA", g.size, colour + (255,))
    solid.putalpha(a)
    im.alpha_composite(solid, (U(cx)[0] - g.width // 2, U(cy)[0] - g.height // 2))


def text(d, xy, s, f, fill=TEXT, anchor="la", engrave=True):
    x, y = U(*xy)
    if engrave:
        d.text((x, y - S), s, font=f, fill=CUT + (200,), anchor=anchor)
    d.text((x, y), s, font=f, fill=fill, anchor=anchor)


def sunk(im, box, alpha=150):
    """ink sunk in the plate: a dark well, its cut edges"""
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0, x1, y1 = U(*box)
    d.rectangle([x0, y0, x1, y1], fill=(8, 8, 8, alpha))
    d.line([x0, y0, x1, y0], fill=(0, 0, 0, 220), width=S)
    d.line([x0, y0, x0, y1], fill=(0, 0, 0, 220), width=S)
    d.line([x0, y1, x1, y1], fill=(255, 245, 220, 30), width=S)
    d.line([x1, y0, x1, y1], fill=(255, 245, 220, 30), width=S)


def lit_edge(im, box):
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0, x1, y1 = U(*box)
    d.rectangle([x0, y0, x1, y1], outline=GOLD + (200,), width=S)


def medallion(im, cx, cy, size, g, lit=False):
    d = ImageDraw.Draw(im, "RGBA")
    r = size / 2
    x0, y0, x1, y1 = U(cx - r, cy - r, cx + r, cy + r)
    d.ellipse([x0, y0, x1, y1], fill=(14, 14, 16, 255))
    glyph(im, g, cx, cy, size * 0.5, GOLD_L if lit else (214, 196, 150))
    b = BEZEL.resize((x1 - x0, y1 - y0), Image.LANCZOS)
    im.alpha_composite(b, (x0, y0))


def logo(im, cx, cy, size):
    l = LOGO.resize(tuple(U(size, size)), Image.LANCZOS)
    im.alpha_composite(l, (U(cx)[0] - l.width // 2, U(cy)[0] - l.height // 2))


def key(im, box, label=None, f=None, fill=TEXT, lit=False):
    three(im, KEY, box, 32)
    if lit:
        lit_edge(im, box)
    if label:
        d = ImageDraw.Draw(im, "RGBA")
        x0, y0, x1, y1 = box
        text(d, ((x0 + x1) / 2, (y0 + y1) / 2), label, f or PLAIN(12), fill, "mm")


def heart(im, cx, cy, s, colour=WARM):
    d = ImageDraw.Draw(im, "RGBA")
    x, y = U(cx, cy)
    r = int(s * S / 4)
    d.ellipse([x - 2 * r, y - r * 2, x, y], fill=colour)
    d.ellipse([x, y - r * 2, x + 2 * r, y], fill=colour)
    d.polygon([(x - 2 * r, y - r), (x + 2 * r, y - r), (x, y + 2 * r)], fill=colour)


# ------------------------------------------------------------------ the window
W, H = 900, 640
SIDE = 200
HEAD_H = 40

CATS = [("Overview", "menu", ["Dashboard", "Modules", "General", "Tutorials"]),
        ("Shared", "channels", 5), ("Console", "skills", 4), ("Overhead", "chevron-up", 1),
        ("Cooldowns", "side-timeless", 4), ("Unit frames", "character", 6), ("Interface", "view-full", 8),
        ("Extensions", "misc", 2)]


def shell(im, title_sub):
    tiled(im, (0, 0, W, H), FACE)
    nine(im, PLATE, (0, 0, W, H), 64, 28)
    three(im, HEAD, (0, 0, W, HEAD_H + 8), 96)
    d = ImageDraw.Draw(im, "RGBA")
    medallion(im, 26, 24, 44, "menu", True)
    text(d, (56, 16), "MedalUI", SERIF(15), GOLD_L)
    text(d, (125, 19), title_sub, PLAIN(11), DIM)
    key(im, (W - 40, 12, W - 14, 30), "×", PLAIN(14), DIM)


def sidebar(im, open_cat, rows, lit_row, y0=HEAD_H + 22, x0=14):
    d = ImageDraw.Draw(im, "RGBA")
    sunk(im, (x0, y0 - 8, x0 + SIDE - 10, H - 50), 90)
    y = y0
    spots = {}
    for name, g, items in CATS:
        glyph(im, g if os.path.exists(os.path.join(MEDIA, "strips", g + ".tga")) else "misc", x0 + 16, y + 9, 14)
        text(d, (x0 + 30, y + 3), name, SERIF(12), GOLD if name == open_cat else DIM)
        if name != open_cat:
            n = len(items) if isinstance(items, list) else items
            text(d, (x0 + SIDE - 22, y + 4), "%d ›" % n, PLAIN(10), DIM, "ra")
            y += 26
            continue
        y += 24
        for r in (rows if rows else items):
            if r == lit_row:
                key(im, (x0 + 22, y - 2, x0 + SIDE - 16, y + 18), lit=True)
            text(d, (x0 + 40, y + 2), r, PLAIN(12), TEXT if r == lit_row else DIM)
            spots[r] = (x0 + 22, y - 2, x0 + SIDE - 16, y + 18)
            y += 22
        d.line(U(x0 + 26, y - 4 - 22 * len(rows or items), x0 + 26, y - 8), fill=GOLD + (220,), width=2 * S // 2)
        y += 6
    return spots


def menu(im, x, y, w, title, entries):
    """an iron menu on a plate: entries (label, kind): kind 'tick', 'item',
    'sub', 'warm', 'rule'"""
    h = 30 + sum(4 if k == "rule" else 20 for _, k in entries) + 8
    d = ImageDraw.Draw(im, "RGBA")
    shadow = Image.new("RGBA", im.size)
    ImageDraw.Draw(shadow).rectangle(U(x + 6, y + 8, x + w + 6, y + h + 8), fill=(0, 0, 0, 110))
    im.alpha_composite(shadow)
    tiled(im, (x, y, x + w, y + h), FACE)
    nine(im, PLATE, (x, y, x + w, y + h), 64, 14)
    text(d, (x + 14, y + 10), title, SERIF(11), GOLD)
    d.line(U(x + 12, y + 26, x + w - 12, y + 26), fill=GOLD_D + (160,), width=S)
    yy = y + 32
    for label, k in entries:
        if k == "rule":
            d.line(U(x + 12, yy + 2, x + w - 12, yy + 2), fill=(0, 0, 0, 150), width=S)
            yy += 4
            continue
        if k == "hover":
            key(im, (x + 6, yy - 1, x + w - 6, yy + 18), lit=True)
        if k == "tick":
            glyph(im, "check", x + 18, yy + 9, 12, GOLD_L)
        colour = WARM if k == "warm" else TEXT if k in ("tick", "hover") else (205, 198, 180)
        text(d, (x + 30, yy + 2), label, PLAIN(12), colour)
        if k == "sub":
            text(d, (x + w - 14, yy + 2), "›", PLAIN(13), DIM, "ra")
        yy += 20


def hero(im, bx, by, bw):
    """the dashboard's head: the medal, its name, a line, the Ko-fi key"""
    d = ImageDraw.Draw(im, "RGBA")
    sunk(im, (bx, by, bx + bw, by + 96), 110)
    # a warm light behind the medal
    from PIL import ImageFilter
    glow = Image.new("RGBA", im.size)
    ImageDraw.Draw(glow).ellipse(U(bx + 58 - 40, by + 48 - 40, bx + 58 + 40, by + 48 + 40), fill=(220, 160, 60, 70))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(14 * S)))
    logo(im, bx + 58, by + 48, 84)
    text(d, (bx + 112, by + 20), "MedalUI", SERIF(26), GOLD_L)
    text(d, (bx + 114, by + 54), "Your shortcuts, in trays of your own.  Right-click a page in the", PLAIN(12), DIM)
    text(d, (bx + 114, by + 70), "sidebar to add it.", PLAIN(12), DIM)
    text(d, (bx + bw - 14, by + 12), "0.104.1", PLAIN(11), DIM, "ra")
    kx = bx + bw - 176
    key(im, (kx, by + 52, bx + bw - 14, by + 78))
    heart(im, kx + 18, by + 66, 9)
    text(d, (kx + 30, by + 58), "Support on Ko-fi", PLAIN(13), TEXT)


TRAYS = [
    ("Favourites", [("Bar", "Console", "skills"), ("Raid", "Unit frames", "character"),
                    ("Unit-frame editor", "Window", "edit"), ("Cooldown Manager", "Window", "legacy"),
                    ("Quests", "Interface", "quests")]),
    ("Raid night", [("Auras", "Shared", "side-auras"), ("Click Casting", "Window", "mouse"),
                    ("Meter", "Window", "side-meter"), ("Boss", "Unit frames", "pvp")]),
]


def tray_head(im, d, x, y, w, name, n):
    text(d, (x + 4, y), name, SERIF(14), GOLD)
    nw = d.textlength(name, font=SERIF(14)) / S
    text(d, (x + nw + 12, y + 3), "%d" % n, PLAIN(11), DIM)
    d.line(U(x + nw + 28, y + 10, x + w - 80, y + 10), fill=GOLD_D + (120,), width=S)
    text(d, (x + w - 4, y + 2), "+ Add a window", PLAIN(11), DIM, "ra")


def look_a(im, bx, by, bw):
    """tiles: a key per shortcut, its medallion over its name"""
    d = ImageDraw.Draw(im, "RGBA")
    y = by
    TW, TH, G = 118, 92, 10
    spot = None
    for name, items in TRAYS:
        tray_head(im, d, bx, y, bw, name, len(items))
        y += 24
        sunk(im, (bx, y, bx + bw, y + TH + 16), 90)
        x = bx + 8
        for i, (n, crumb, g) in enumerate(items):
            box = (x, y + 8, x + TW, y + 8 + TH)
            nine(im, PLATE, box, 64, 10)
            hover = name == "Favourites" and i == 1
            if hover:
                lit_edge(im, box)
                spot = box
            medallion(im, x + TW / 2, y + 38, 40, g, hover)
            text(d, (x + TW / 2, y + 64), n, PLAIN(12), TEXT, "ma")
            text(d, (x + TW / 2, y + 80), crumb, PLAIN(10), DIM, "ma")
            x += TW + G
        y += TH + 16 + 18
    new_tray(im, d, bx, y, bw)
    return spot


def look_b(im, bx, by, bw):
    """plaques: wide rows, two a line, a glyph well, the name, the line under"""
    d = ImageDraw.Draw(im, "RGBA")
    y = by
    PW, PH, G = (bw - 26) / 2, 40, 8
    spot = None
    for name, items in TRAYS:
        tray_head(im, d, bx, y, bw, name, len(items))
        y += 24
        rows = (len(items) + 1) // 2
        sunk(im, (bx, y, bx + bw, y + rows * (PH + G) + 10), 90)
        for i, (n, crumb, g) in enumerate(items):
            col, row = i % 2, i // 2
            x0 = bx + 8 + col * (PW + 10)
            y0 = y + 8 + row * (PH + G)
            box = (x0, y0, x0 + PW, y0 + PH)
            three(im, KEY, box, 32)
            hover = name == "Favourites" and i == 1
            if hover:
                lit_edge(im, box)
                spot = box
            sunk(im, (x0 + 6, y0 + 5, x0 + 36, y0 + PH - 5), 200)
            glyph(im, g, x0 + 21, y0 + PH / 2, 18, GOLD_L if hover else (214, 196, 150))
            text(d, (x0 + 46, y0 + 5), n, SERIF(13), TEXT)
            text(d, (x0 + 46, y0 + 22), crumb + ("  ·  opens the window" if crumb == "Window" else "  ·  page"), PLAIN(10), DIM)
            text(d, (x0 + PW - 12, y0 + 11), "›", PLAIN(15), DIM, "ra")
        y += rows * (PH + G) + 10 + 18
    new_tray(im, d, bx, y, bw)
    return spot


def look_c(im, bx, by, bw):
    """medallions: round keys in a lane cut in the tray, the name under"""
    d = ImageDraw.Draw(im, "RGBA")
    y = by
    M, STEP = 58, 112
    spot = None
    for name, items in TRAYS:
        tray_head(im, d, bx, y, bw, name, len(items))
        y += 24
        tiled(im, (bx, y, bx + bw, y + 104), FACE)
        nine(im, PLATE, (bx, y, bx + bw, y + 104), 64, 14)
        sunk(im, (bx + 14, y + 14, bx + bw - 14, y + 54), 120)
        x = bx + 14 + STEP / 2
        for i, (n, crumb, g) in enumerate(items):
            hover = name == "Favourites" and i == 1
            if hover:
                glow = Image.new("RGBA", im.size)
                ImageDraw.Draw(glow).ellipse(U(x - 36, y + 34 - 36, x + 36, y + 34 + 36), fill=(220, 170, 70, 50))
                im.alpha_composite(glow)
                spot = (x - 30, y + 4, x + 30, y + 64)
            medallion(im, x, y + 34, M, g, hover)
            text(d, (x, y + 68), n, PLAIN(12), GOLD_L if hover else TEXT, "ma")
            text(d, (x, y + 84), crumb, PLAIN(10), DIM, "ma")
            x += STEP
        y += 104 + 18
    new_tray(im, d, bx, y, bw)
    return spot


def new_tray(im, d, bx, y, bw):
    x0, y0, x1, y1 = U(bx, y, bx + bw, y + 34)
    for x in range(x0, x1, 10 * S // 2):
        d.line([x, y0, min(x + 4 * S, x1), y0], fill=GOLD_D + (160,), width=S)
        d.line([x, y1, min(x + 4 * S, x1), y1], fill=GOLD_D + (160,), width=S)
    for yy in range(y0, y1, 10 * S // 2):
        d.line([x0, yy, x0, min(yy + 4 * S, y1)], fill=GOLD_D + (160,), width=S)
        d.line([x1, yy, x1, min(yy + 4 * S, y1)], fill=GOLD_D + (160,), width=S)
    text(d, (bx + bw / 2, y + 10), "+  New tray", SERIF(12), DIM, "ma")


def sheet(key_, title, fn, blurb):
    PAD, GAP, SIDE_W = 24, 24, 250
    im = Image.new("RGBA", tuple(U(PAD + W + GAP + SIDE_W + PAD, PAD + 40 + H + PAD)), (16, 15, 14, 255))
    d = ImageDraw.Draw(im, "RGBA")
    text(d, (PAD, PAD - 4), "%s  —  %s" % (key_.upper(), title), SERIF(18), GOLD_L, engrave=False)
    text(d, (PAD + 4, PAD + 20), blurb, PLAIN(12), DIM, engrave=False)
    # the window on the dashboard
    win = Image.new("RGBA", tuple(U(W, H)))
    shell(win, "Settings  ·  0.104.1")
    sidebar(win, "Overview", None, "Dashboard")
    bx, by, bw = SIDE + 22, HEAD_H + 16, W - SIDE - 44
    # the page's head, as the others': its crumb on the lane
    dd = ImageDraw.Draw(win, "RGBA")
    hero(win, bx, by, bw)
    spot = fn(win, bx, by + 112, bw)
    # a tile's right-click menu
    if spot:
        mx = spot[2] - 10 if spot[2] - 10 + 172 < W - 20 else spot[0] - 172 + 30
        menu(win, mx, spot[1] + 22, 172, "Raid  ·  Unit frames", [
            ("Open", "hover"), ("Move to", "sub"), ("Move left", "item"), ("Move right", "item"),
            ("", "rule"), ("Remove", "warm")])
    im.alpha_composite(win, tuple(U(PAD, PAD + 40)))
    # beside: the sidebar on another page, a row's right-click menu
    sx = PAD + W + GAP
    side = Image.new("RGBA", tuple(U(SIDE_W, H)))
    tiled(side, (0, 0, SIDE_W, H), FACE)
    nine(side, PLATE, (0, 0, SIDE_W, H), 64, 20)
    ds = ImageDraw.Draw(side, "RGBA")
    text(ds, (16, 14), "In the sidebar", SERIF(13), GOLD)
    text(ds, (16, 32), "right-click any page", PLAIN(11), DIM)
    spots = sidebar(side, "Unit frames", ["General", "Party", "Raid", "Battleground", "Boss", "Arena"],
                    "Party", y0=64, x0=10)
    r = spots["Raid"]
    lit_edge(side, (r[0], r[1], r[2] - 22, r[3]))
    menu(side, 54, r[3] + 6, 186, "Raid", [
        ("Favourites", "tick"), ("Raid night", "item"), ("", "rule"), ("Add to a new tray…", "item"),
        ("Open", "item")])
    text(ds, (16, H - 74), "A tick: it is in that tray.", PLAIN(11), DIM)
    text(ds, (16, H - 58), "Picked again, it comes out.", PLAIN(11), DIM)
    im.alpha_composite(side, tuple(U(sx, PAD + 40)))
    path = os.path.join(OUT, "dashboard-mockup-%s.png" % key_)
    im.convert("RGB").save(path)
    print(path, im.size)


if __name__ == "__main__":
    sheet("a", "Tiles", look_a, "A key per shortcut: its medallion over its name and where it is. Trays are sunk wells.")
    sheet("b", "Plaques", look_b, "Wide rows, two a line, as the game menu's cards: a glyph well, the name, what it opens.")
    sheet("c", "Medallions", look_c, "Round keys in a lane cut in each tray's plate, as the Tutorials' cards.")
