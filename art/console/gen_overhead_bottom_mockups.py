r"""Mockups: the overhead at the screen's foot, standing on the console
(2026-12-12, the user's: "the overhead should be at the bottom of the
screen by default, leaving more space for enemy name plates"; flipped,
mockups first). Built from gen_overhead.py's own sums and art, so the decks
are the game's; only their order and the way up change.

    Today   hanging from the screen's top, as it is
    A       mirrored: the same stack turned upright. The widest deck (focus,
            target of target) at the foot on the console, the pet's over
            it, the tray of stances and pet bar on top
    B       the tray at the foot: the buttons nearest the bars, the pet's
            deck over it, focus and target of target on top. The decks
            below grow so the stack still steps in as it rises

Each shown with everything up (focus, ToT, pet, 3 stances, 10 pet slots)
and with the pet alone; a whole screen at the bottom shows the room freed.

    python3 art/console/gen_overhead_bottom_mockups.py -> /workspace/overhead-bottom-mockup.png
"""
import os

from PIL import Image, ImageDraw, ImageFont

import gen_overhead as G

OUT = "/workspace/overhead-bottom-mockup.png"
FONT = "/usr/local/share/fonts/wow-art/MarcellusSC-Regular.ttf"
SCREEN_W, SCREEN_H = 1920, 1080
CONSOLE_TOP = 915                 # base-screen.png: the console's top edge
GAP = 6                           # between the overhead's foot and the console
STATES = [("everything", ["pet", "focus", "targettarget"], 3, 10), ("pet alone", ["pet"], 0, 10)]


def order_stack(order, upper, stances, pets):
    """The decks top down in the order given ("upper", "pet", "tray"), each at
    least as wide as the one under it is plus its ledges (the overhead's
    growth rule, run the other way when the stack stands)."""
    decks = []
    rw = G.row_width(stances, pets)
    for k in order:
        if k == "upper" and upper:
            decks.append(["unit", upper, G.deck_width("unit", upper), "upper"])
        elif k == "pet" and "pet":
            decks.append(["unit", 1, G.deck_width("unit", 1), "pet"])
        elif k == "tray" and rw:
            decks.append(["tray", rw, rw + 2 * G.DECK["tray"] + 2 * G.MARGIN, "tray"])
    for i in range(len(decks) - 2, -1, -1):
        need = decks[i + 1][2] + 2 * G.DECK[decks[i][0]] + 2 * G.LEDGE
        decks[i][2] = max(decks[i][2], need)
    out, y = [], 0
    for kind, n, w, who in decks:
        out.append((kind, n, y, w // 2, who))
        y += G.DECK[kind]
    return out, y


def body(cx, decks, total, stances, pets, upright, upper_units):
    """The plate and channels drawn hanging, then turned upright as a whole;
    the cells and icons placed at their turned y, the right way up."""
    plate = [G.plate_svg(cx, [(k, n, y, h) for k, n, y, h, _ in decks])]
    for kind, n, y, half, _ in decks:
        h, c = G.DECK[kind], G.CHANNEL
        plate.append(f'<rect x="{cx - half + h + c}" y="{y + c}" width="{2 * (half - h - c)}" height="{h - 2 * c}" '
                     f'rx="2" fill="#0d0b07" opacity="0.65"/>')
    out = [f'<g transform="translate(0,{total}) scale(1,-1)">' + "".join(plate) + "</g>" if upright
           else "".join(plate)]
    for kind, n, y, half, who in decks:
        yy = total - y - G.DECK[kind] if upright else y
        if kind == "tray":
            out.append(G.command_row(cx, yy, stances, pets))
            continue
        units = upper_units if who == "upper" else ["pet"]
        for rect, w in zip(G.cells(cx, kind, n, yy, half), units):
            out.append(G.cell_svg(w, rect, G.UNITS[w]))
    return "".join(out)


def look(name, units, stances, pets):
    upper_units = [u for u in units if u != "pet"]
    upper = len(upper_units)
    if name == "today":
        decks, total = order_stack(["upper", "pet", "tray"], upper, stances, pets)
        return decks, total, False, upper_units
    if name == "A":
        decks, total = order_stack(["upper", "pet", "tray"], upper, stances, pets)
        return decks, total, True, upper_units
    decks, total = order_stack(["tray", "pet", "upper"], upper, stances, pets)
    return decks, total, True, upper_units


def screen(name, units, stances, pets):
    """The whole screen with the overhead where the look puts it."""
    base = Image.open(G.BASE).convert("RGBA").crop((0, 0, SCREEN_W, SCREEN_H))
    decks, total, upright, upper_units = look(name, units, stances, pets)
    W = 1200
    art = G.rsvg(G.svg(W, total + 4, body(W // 2, decks, total, stances, pets, upright, upper_units),
                       f"0 0 {W} {total + 4}", 1))
    y = 0 if name == "today" else CONSOLE_TOP - GAP - total
    base.alpha_composite(art, (SCREEN_W // 2 - W // 2, y))
    return base, y, total


def main():
    font = ImageFont.truetype(FONT, 22)
    small = ImageFont.truetype(FONT, 16)
    looks = [("today", "Today: hanging from the top"),
             ("A", "A  Mirrored: widest deck on the console, tray on top"),
             ("B", "B  Tray at the foot, nearest the bars; focus and ToT on top")]
    crop_w, crop_h, k = 1100, 330, 2
    col_w = crop_w * k // 2
    rows = []
    for key, label in looks:
        tiles = []
        for sname, units, st, pe in STATES:
            img, y, total = screen(key, units, st, pe)
            top = 0 if key == "today" else CONSOLE_TOP + 150 - crop_h
            x0 = SCREEN_W // 2 - crop_w // 2
            tiles.append((sname, img.crop((x0, top, x0 + crop_w, top + crop_h)).resize((col_w, crop_h * k // 2))))
        whole = screen(key, *STATES[0][1:])[0].resize((SCREEN_W // 4, SCREEN_H // 4))
        rows.append((label, tiles, whole))
    lab = 34
    row_h = lab + crop_h * k // 2 + 24
    sheet = Image.new("RGB", (2 * col_w + SCREEN_W // 4 + 60, len(rows) * row_h + 20), "#0b0c10")
    d = ImageDraw.Draw(sheet)
    for r, (label, tiles, whole) in enumerate(rows):
        y = 10 + r * row_h
        d.text((14, y), label, fill=G.TEXT, font=font)
        for c, (sname, tile) in enumerate(tiles):
            x = 14 + c * (col_w + 10)
            sheet.paste(tile.convert("RGB"), (x, y + lab))
            d.text((x + 8, y + lab + 6), sname, fill="#a09a88", font=small)
        wx = 14 + 2 * (col_w + 10)
        sheet.paste(whole.convert("RGB"), (wx, y + lab))
        d.text((wx + 8, y + lab + 6), "whole screen", fill="#a09a88", font=small)
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()
