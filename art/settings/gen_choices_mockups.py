r"""Mockups: the footer buttons' choice dialogs (ns.window.Choices; 2026-12-13,
the user's: "Improved styles of these menus?" over the professions' Filter
and Show). Today's: a flat ink box, a gold hairline, keys split evenly so
long words spill out of them ("Known and unknown").

Each look shows Filter (two choices and the two level toggles) and Show (two
choices), over its button in the professions band. Every look sizes to its
words, so nothing spills, and is drawn in the /mui iron (the cut plate,
engraved heading, lanes and switches of art/settings/gen_*_mockups.py).

    A  iron strip     the plate with cut corners; the choices one joined
                      strip of keys in a lane, each as wide as its word;
                      the toggles below a rule, as /mui's switch rows
    B  context list   the plate as a menu: a small heading per group, a
                      row per choice with a diamond lit on the one in use,
                      a row per toggle with a tick; the hovered row lit
    C  sliding pill   the choices a sunk lane with a raised gold pill under
                      the one in use; the toggles chips with a tick inside

    python3 art/settings/gen_choices_mockups.py  -> /workspace/choices-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_dashboard_mockups import (  # noqa: E402
    GOLD, GOLD_L, GOLD_D, TEXT, DIM, S, SERIF, PLAIN, U, text, key, glyph)
from gen_wells_mockups import lane, rule, switch, deep, raised  # noqa: E402
from gen_quick_mockups import window_plate, tick, scene, draw  # noqa: E402

INK = (16, 14, 12)
F = PLAIN(13)
HF = SERIF(10)

FILTER = ("Filter", [("All recipes", True), ("Have materials", False)],
          [("Hide under level", True), ("Hide above level", False)])
SHOW = ("Show", [("Known and unknown", True), ("Known only", False)], [])


def tw(s, f=F):
    return f.getlength(s) / S


def notch(im, cx, y):
    """a gold diamond under the plate, its upper half the iron"""
    d = draw(im)
    pts = [(cx - 6, y), (cx, y + 6), (cx + 6, y)]
    d.polygon([tuple(U(*p)) for p in pts], fill=(40, 36, 30, 255))
    d.line([tuple(U(*pts[0])), tuple(U(*pts[1])), tuple(U(*pts[2]))], fill=GOLD + (230,), width=S)


def band(im, x, y, w, lit):
    """the professions band under it: Filter, Show, Overview"""
    names = ["Filter", "Show", "Overview"]
    bw = (w - 8) / 3
    boxes = []
    for i, n in enumerate(names):
        b = (x + i * (bw + 4), y, x + i * (bw + 4) + bw, y + 24)
        key(im, b, n, SERIF(12), GOLD_L if n == lit else TEXT, lit=(n == lit))
        boxes.append(b)
    return {n: b for n, b in zip(names, boxes)}


def heading(im, x, y, s):
    text(draw(im), (x, y), s.upper(), HF, (170, 150, 110))


# ------------------------------------------------------------------ A
def look_a(spec, cx, foot):
    title, choices, toggles = spec
    pad, kh = 12, 24
    widths = [tw(c) + 26 for c, _ in choices]
    strip = sum(widths)
    tog_w = max([tw(t) + 70 for t, _ in toggles] or [0])
    w = max(strip, tog_w, 150) + 2 * pad
    h = 30 + kh + (12 + 30 * len(toggles) if toggles else 0) + 12
    box = (cx - w / 2, foot - 8 - h, cx + w / 2, foot - 8)

    def draw_it(im):
        window_plate(im, box)
        x0, y0 = box[0] + pad, box[1]
        heading(im, x0, y0 + 10, title)
        lane(im, (x0 - 2, y0 + 28, x0 + strip + 2, y0 + 30 + kh))
        x = x0
        for (c, on), cw in zip(choices, widths):
            key(im, (x, y0 + 30, x + cw, y0 + 28 + kh), c, F, GOLD_L if on else DIM, lit=on)
            x += cw
        y = y0 + 30 + kh + 8
        if toggles:
            rule(im, x0, box[2] - pad, y)
            y += 6
            for t, on in toggles:
                text(draw(im), (x0, y + 6), t, F, TEXT if on else DIM)
                switch(im, box[2] - pad - 46, y + 3, on)
                y += 30
        notch(im, cx, box[3])
    return draw_it


# ------------------------------------------------------------------ B
def look_b(spec, cx, foot, hover=None):
    title, choices, toggles = spec
    pad, rh = 10, 24
    w = max([tw(c) for c, _ in choices + toggles]) + 2 * pad + 34
    w = max(w, 150)
    n = len(choices) + len(toggles)
    h = 8 + 18 + len(choices) * rh + ((10 + 18 + len(toggles) * rh) if toggles else 0) + 8
    box = (cx - w / 2, foot - 8 - h, cx + w / 2, foot - 8)

    def draw_it(im):
        window_plate(im, box)
        d = draw(im)
        x0, x1 = box[0] + 6, box[2] - 6
        y = box[1] + 8
        heading(im, x0 + 8, y + 2, title)
        y += 18

        def row(label, on, kind, i):
            nonlocal y
            if label == hover:
                d.rectangle(U(x0, y, x1, y + rh - 1), fill=GOLD + (34,))
                d.line([tuple(U(x0, y)), tuple(U(x0, y + rh - 1))], fill=GOLD_L + (255,), width=2 * S)
            if kind == "radio":
                c = (x0 + 16, y + rh / 2)
                pts = [(c[0], c[1] - 5), (c[0] + 5, c[1]), (c[0], c[1] + 5), (c[0] - 5, c[1])]
                d.polygon([tuple(U(*p)) for p in pts], fill=(GOLD_L + (255,)) if on else (12, 11, 10, 255),
                          outline=(GOLD if on else (90, 80, 60)) + (255,))
            else:
                tick(im, x0 + 9, y + rh / 2 - 7, on)
            text(d, (x0 + 32, y + 5), label, F, TEXT if on else DIM)
            y += rh
        for i, (c, on) in enumerate(choices):
            row(c, on, "radio", i)
        if toggles:
            y += 4
            rule(im, x0 + 6, x1 - 6, y)
            y += 6
            heading(im, x0 + 8, y + 2, "Hide")
            y += 18
            for i, (t, on) in enumerate(toggles):
                row(t.replace("Hide ", "").capitalize(), on, "tick", i)
        notch(im, cx, box[3])
    return draw_it


# ------------------------------------------------------------------ C
def look_c(spec, cx, foot):
    title, choices, toggles = spec
    pad = 12
    widths = [tw(c) + 28 for c, _ in choices]
    strip = sum(widths) + 8
    chips = [tw(t) + 36 for t, _ in toggles]
    w = max(strip, sum(chips) + 6 * max(0, len(chips) - 1), 150) + 2 * pad
    h = 30 + 30 + (14 + 26 if toggles else 0) + 12
    box = (cx - w / 2, foot - 8 - h, cx + w / 2, foot - 8)

    def draw_it(im):
        window_plate(im, box)
        d = draw(im)
        x0, y0 = box[0] + pad, box[1]
        heading(im, x0, y0 + 10, title)
        lx0 = cx - strip / 2
        deep(im, (lx0, y0 + 28, lx0 + strip, y0 + 56), shadow=4)
        x = lx0 + 4
        for (c, on), cw in zip(choices, widths):
            if on:
                d.rounded_rectangle(U(x, y0 + 31, x + cw, y0 + 53), radius=3 * S, fill=(92, 74, 38, 255),
                                    outline=GOLD + (255,), width=S)
                raised(im, (x + 1, y0 + 32, x + cw - 1, y0 + 52))
            text(d, (x + cw / 2, y0 + 42), c, F, GOLD_L if on else DIM, "mm")
            x += cw
        if toggles:
            y = y0 + 64
            x = cx - (sum(chips) + 6 * (len(chips) - 1)) / 2
            for (t, on), cw in zip(toggles, chips):
                d.rounded_rectangle(U(x, y, x + cw, y + 24), radius=12 * S,
                                    fill=((60, 48, 26, 255) if on else (14, 13, 12, 255)),
                                    outline=(GOLD if on else (78, 68, 50)) + (255,), width=S)
                cxx = x + 14
                if on:
                    d.line([tuple(U(cxx - 4, y + 12)), tuple(U(cxx - 1, y + 16)), tuple(U(cxx + 5, y + 8))],
                           fill=GOLD_L + (255,), width=2 * S)
                else:
                    d.ellipse(U(cxx - 4, y + 8, cxx + 4, y + 16), outline=(110, 98, 74, 255), width=S)
                text(d, (x + 26, y + 5), t, F, GOLD_L if on else DIM)
                x += cw + 6
        notch(im, cx, box[3])
    return draw_it


# ------------------------------------------------------------------ sheet
PW, PH = 420, 250


def panel(fn, spec, which, **kw):
    im = scene(PW, PH)
    boxes = band(im, 140, PH - 34, PW - 160, which)
    bx = boxes[which]
    cx = (bx[0] + bx[2]) / 2
    fn(spec, cx, bx[1], **kw)(im)
    # the button again over the plate's shadow
    band(im, 140, PH - 34, PW - 160, which)
    return im


def today(spec, which):
    """as it is now: a flat ink box, keys split evenly"""
    im = scene(PW, PH)
    boxes = band(im, 140, PH - 34, PW - 160, which)
    bx = boxes[which]
    cx = (bx[0] + bx[2]) / 2
    title, choices, toggles = spec
    w = 240
    h = 28 + 22 + (26 if toggles else 0) + 12
    box = (cx - w / 2, bx[1] - 8 - h, cx + w / 2, bx[1] - 8)
    d = draw(im)
    d.rectangle(U(*box), fill=(20, 17, 12, 255), outline=GOLD + (255,), width=S)
    text(d, (box[0] + 12, box[1] + 10), title.upper(), PLAIN(9), DIM, engrave=False)
    for r, items in enumerate([choices] + ([toggles] if toggles else [])):
        kw = (w - 24) / len(items)
        for i, (c, on) in enumerate(items):
            b = (box[0] + 12 + i * kw, box[1] + 28 + r * 26, box[0] + 12 + (i + 1) * kw, box[1] + 50 + r * 26)
            d.rectangle(U(*b), fill=(30, 26, 20, 255), outline=(GOLD if on else (90, 80, 60)) + (255,), width=S)
            text(d, ((b[0] + b[2]) / 2, b[1] + 11), c, PLAIN(11), TEXT if on else DIM, "mm", engrave=False)
    notch(im, cx, box[3])
    return im


COLS = [
    ("Today", "Even keys, words spill; flat ink.", lambda s, w: today(s, w)),
    ("A  Iron strip", "Keys sized to their words in a lane; switches below.", lambda s, w: panel(look_a, s, w)),
    ("B  Context list", "A menu: diamonds for the choice, ticks for the hides.",
     lambda s, w: panel(look_b, s, w, hover="Have materials" if w == "Filter" else None)),
    ("C  Sliding pill", "A sunk lane, a gold pill under the choice; tick chips.", lambda s, w: panel(look_c, s, w)),
]

if __name__ == "__main__":
    PAD, GAP, TOP = 20, 20, 44
    pw, ph = U(PW, PH)
    sheet = Image.new("RGBA", (U(PAD * 2)[0] + 4 * pw + 3 * U(GAP)[0],
                               U(PAD)[0] + 2 * (U(TOP)[0] + ph) + U(PAD + GAP)[0]), (58, 44, 34, 255))
    d = ImageDraw.Draw(sheet, "RGBA")
    for r, (spec, which) in enumerate(((FILTER, "Filter"), (SHOW, "Show"))):
        y = U(PAD)[0] + r * (U(TOP)[0] + ph + U(GAP)[0])
        for i, (name, blurb, fn) in enumerate(COLS):
            x = U(PAD)[0] + i * (pw + U(GAP)[0])
            if r == 0:
                text(d, (x / S, y / S), name, SERIF(16), GOLD_L, engrave=False)
                text(d, (x / S, y / S + 22), blurb, PLAIN(11), (200, 190, 170), engrave=False)
            sheet.alpha_composite(fn(spec, which), (x, y + U(TOP)[0]))
    out = "/workspace/choices-mockup.png"
    sheet.convert("RGB").save(out)
    print(out, sheet.size)
