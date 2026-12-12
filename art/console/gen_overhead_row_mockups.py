r"""Mockups: the overhead as ONE row of unit frames with ONE bar tier on top
(2026-12-12, the user's: "a single row of unit frames, and one action bar on
top (either above the pet frame, or for totems/stances just in the
center)"). Standing on the screen's foot (overheadEdge "bottom"), the
Reticule console lifted 20 over it. Built from gen_overhead.py's own art.

    Today   three tiers: focus and target of target, the pet, the tray
    A       one unit tier, the pet in the middle; the bar's tier centred
            over it whatever it holds (the pet's bar sits over the pet)
    B       one unit tier, the pet at the right end; its bar's tier over
            the pet, stances and totems centred over the row
    C       as A, the bar with no tier of its own: its icons set on the
            unit tier's top edge, the plate rising only round them

Each in four states: a hunter (focus, pet, target of target, the pet bar),
a warrior (focus, target of target, 3 stances), a shaman (target of target,
4 totems), the pet alone with its bar.

    python3 art/console/gen_overhead_row_mockups.py -> /workspace/overhead-row-mockup.png
"""
from PIL import Image, ImageDraw, ImageFont
from shapely.ops import unary_union

import gen_overhead as G

OUT = "/workspace/overhead-row-mockup.png"
FONT = "/usr/local/share/fonts/wow-art/MarcellusSC-Regular.ttf"
SCREEN_W, SCREEN_H = 1920, 1080
CONSOLE = (600, 905, 1320, 1068)        # base-screen.png: the console's box
CONSOLE_GAP = 17                        # its foot over the screen's, today
CLEAR = 20                              # over the overhead's top
DU, DT = G.DECK["unit"], G.DECK["tray"]

STATES = [
    ("Hunter: focus, pet, ToT + pet bar", ["focus", "pet", "targettarget"], 0, 10),
    ("Warrior: focus, ToT + 3 stances", ["focus", "targettarget"], 3, 0),
    ("Shaman: ToT + 4 totems", ["targettarget"], 4, 0),
    ("Pet alone + pet bar", ["pet"], 0, 10),
]


def order(units, look):
    """the unit tier's cells left to right"""
    pet = "pet" in units
    rest = [u for u in units if u != "pet"]
    if not pet:
        return rest
    if look == "B":
        return rest + ["pet"]
    if len(rest) == 2:
        return [rest[0], "pet", rest[1]]
    return rest + ["pet"] if rest else ["pet"]


def channel(cx, kind, y, half):
    h, c = G.DECK[kind], G.CHANNEL
    return (f'<rect x="{cx - half + h + c}" y="{y + c}" width="{2 * (half - h - c)}" height="{h - 2 * c}" '
            f'rx="2" fill="#0d0b07" opacity="0.65"/>')


def layout(cx, units, stances, pets, look):
    """(hanging SVG of the plate, cells and icons placed upright, total height)"""
    if look == "today":
        upper = [u for u in units if u != "pet"]
        decks = G.stack(len(upper), "pet" in units, stances, pets)
        total = sum(G.DECK[k] for k, *_ in decks)
        plate = [G.plate_svg(cx, decks)] + [channel(cx, k, y, h) for k, _, y, h in decks]
        parts = []
        rows = [r for r in (upper, ["pet"] if "pet" in units else []) if r]
        for kind, n, y, half in decks:
            yy = total - y - G.DECK[kind]
            if kind == "tray":
                parts.append(G.command_row(cx, yy, stances, pets))
                continue
            who = rows.pop(0)
            for rect, w in zip(G.cells(cx, kind, n, yy, half), who):
                parts.append(G.cell_svg(w, rect, G.UNITS[w]))
        return plate, parts, total
    row = order(units, look)
    n = len(row)
    rw = G.row_width(stances, pets)
    uhalf = G.deck_width("unit", n) // 2
    # the bar's tier: over the pet for its bar (B: wherever the pet is), else centred
    thalf = (rw + 2 * DT + 2 * G.MARGIN) // 2 if rw else 0
    bx = cx
    # the unit tier at least a ledge wider each side than the bar's (the
    # overhead's own growth rule); B's bar over the pet, wherever that lands
    for _ in range(3):
        if pets and "pet" in row and look == "B":
            r = G.cells(cx, "unit", n, 0, uhalf)[row.index("pet")]
            bx = (r[0] + r[2]) // 2
        if rw and look != "C":
            uhalf = max(uhalf, abs(bx - cx) + thalf + DU + G.LEDGE)
    total = DU + (DT if rw and look != "C" else (14 if rw else 0))
    # hanging coordinates: the unit tier at the edge (y 0), the bar's under it
    polys = [G.deck_poly(cx, "unit", 0, uhalf)]
    plate_extra = []
    if rw and look != "C":
        polys.append(G.deck_poly(bx, "tray", DU, thalf))
    plate = [f'<polygon points="{G.pts(G.outline(unary_union(polys)))}" fill="url(#navy)" '
             f'stroke="{G.GOLD_D}" stroke-width="1.6"/>', channel(cx, "unit", 0, uhalf)]
    if rw and look != "C":
        plate.append(channel(bx, "tray", DU, thalf))
    if rw and look == "C":
        # a low lip round the icons only, rising off the unit tier
        lw = rw + 12
        plate_extra.append(f'<rect x="{bx - lw // 2}" y="{DU - 2}" width="{lw}" height="16" rx="3" '
                           f'fill="url(#navy)" stroke="{G.GOLD_D}" stroke-width="1.6"/>')
    parts = []
    for rect, w in zip(G.cells(cx, "unit", n, total - DU, uhalf), row):
        parts.append(G.cell_svg(w, rect, G.UNITS[w]))
    if rw:
        ty = 0 if look != "C" else -G.TRAY_TOP - 2
        parts.append(G.command_row(bx, ty, stances, pets))
    return plate + plate_extra, parts, total


def body(cx, units, stances, pets, look):
    plate, parts, total = layout(cx, units, stances, pets, look)
    return (f'<g transform="translate(0,{total}) scale(1,-1)">' + "".join(plate) + "</g>" + "".join(parts)), total


def screen(units, stances, pets, look):
    base = Image.open(G.BASE).convert("RGBA").crop((0, 0, SCREEN_W, SCREEN_H))
    con = base.crop(CONSOLE)
    # the console's place cleared, then set back at its lifted foot
    plain = Image.open(G.BASE).convert("RGBA").crop((0, 0, SCREEN_W, SCREEN_H))
    plain.paste(base.crop((CONSOLE[0], 400, CONSOLE[2], 400 + CONSOLE[3] - CONSOLE[1])), CONSOLE[:2])
    W = 1300
    svg_body, total = body(W // 2, units, stances, pets, look)
    art = G.rsvg(G.svg(W, total + 4, svg_body, f"0 -4 {W} {total + 4}", 1))
    tallest = 90 if look == "today" else DU + DT
    foot = max(CONSOLE_GAP, tallest + CLEAR)
    plain.alpha_composite(con, (CONSOLE[0], SCREEN_H - foot - (CONSOLE[3] - CONSOLE[1])))
    plain.alpha_composite(art, (SCREEN_W // 2 - W // 2, SCREEN_H - total - 4))
    return plain, foot


def main():
    font = ImageFont.truetype(FONT, 22)
    small = ImageFont.truetype(FONT, 15)
    looks = [("today", "Today: three tiers"),
             ("A", "A  One unit tier, the pet in the middle; the bar's tier centred over it"),
             ("B", "B  One unit tier, the pet at the right; its bar over it, stances and totems centred"),
             ("C", "C  As A, the bar's icons set on the unit tier's top edge, no tier of their own")]
    cw, ch, zoom = 700, 175, 1.4         # the overhead and the console's foot, enlarged
    tw, th = int(cw * zoom), int(ch * zoom)
    lab = 56
    sheet = Image.new("RGB", (14 + len(STATES) * (tw + 10), 10 + len(looks) * (lab + th + 16)), "#0b0c10")
    d = ImageDraw.Draw(sheet)
    for r, (key, label) in enumerate(looks):
        y = 10 + r * (lab + th + 16)
        d.text((14, y), label, fill=G.TEXT, font=font)
        for c, (sname, units, st, pe) in enumerate(STATES):
            img, foot = screen(units, st, pe, key)
            x0 = SCREEN_W // 2 - cw // 2
            tile = img.crop((x0, SCREEN_H - ch, x0 + cw, SCREEN_H)).resize((tw, th), Image.LANCZOS)
            x = 14 + c * (tw + 10)
            sheet.paste(tile.convert("RGB"), (x, y + lab))
            d.text((x + 4, y + 32), "%s   ·   console foot %d" % (sname, foot), fill="#a09a88", font=small)
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()
