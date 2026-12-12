r"""Mockups: the divider between the overhead's unit frames (2026-12-12, the
user's "improve the divider style/design", screenshot 2026-12-12_03-59-52).
The chamfered tiles (pick A), the borderless glyphs and the 1px ring as
built; only the divider differs.

    Today  the hollow pill: a gold outline, an etched diamond and grooves
    A  ingot     a solid gold bar, its ends cut at 45 as the tiles' corners,
                 lit down its left, shaded down its right, a dark diamond
                 sunk at its middle
    B  stud      no bar: a faceted gold lozenge at the middle, a gold
                 hairline above and below it fading out toward the row's
                 edges
    C  spine     a slim elongated hexagon, pointed at both ends, a gold rim
                 round the plate's brown, an engraved line down its middle

    python3 art/console/gen_overhead_divider_mockups.py -> /workspace/overhead-divider-mockup.png
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_overhead as G                 # noqa: E402
import gen_overhead_cell_mockups as M    # noqa: E402
import gen_overhead_diag_mockups as D    # noqa: E402

S, U = M.S, M.U
OUT = "/workspace/overhead-divider-mockup.png"
GOLD, GOLD_L, DARK = "#c4a557", "#f0d488", "#120c04"


def ingot(w, h):
    c = 2.5
    pts = f"{c},0 {w - c},0 {w},{c} {w},{h - c} {w - c},{h} {c},{h} 0,{h - c} 0,{c}"
    d = 1.8
    cx, cy = w / 2, h / 2
    return (f'<defs><linearGradient id="ig" x1="0" y1="0" x2="1" y2="0">'
            f'<stop offset="0" stop-color="#f0d488"/><stop offset="0.45" stop-color="#c4a557"/>'
            f'<stop offset="1" stop-color="#7a5f26"/></linearGradient></defs>'
            f'<polygon points="{pts}" fill="url(#ig)" stroke="{DARK}" stroke-width="0.6"/>'
            f'<path d="M{cx},{cy - d} L{cx + d},{cy} L{cx},{cy + d} L{cx - d},{cy} Z" fill="#1a1206"/>'
            f'<path d="M{cx},{cy + d} L{cx + d},{cy} " stroke="#f0d488" stroke-width="0.4" fill="none"/>')


def stud(w, h):
    cx, cy = w / 2, h / 2
    d, e = 2.6, 3.6
    return (f'<defs><linearGradient id="fade" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0" stop-color="{GOLD}" stop-opacity="0"/>'
            f'<stop offset="0.5" stop-color="{GOLD}" stop-opacity="1"/>'
            f'<stop offset="1" stop-color="{GOLD}" stop-opacity="0"/></linearGradient></defs>'
            f'<rect x="{cx - 0.5}" y="1" width="1" height="{h - 2}" fill="url(#fade)"/>'
            f'<path d="M{cx},{cy - e} L{cx + d},{cy} L{cx},{cy + e} L{cx - d},{cy} Z" fill="{GOLD}" '
            f'stroke="{DARK}" stroke-width="0.5"/>'
            f'<path d="M{cx},{cy - e} L{cx - d},{cy} L{cx},{cy} Z" fill="{GOLD_L}"/>'
            f'<path d="M{cx},{cy + e} L{cx + d},{cy} L{cx},{cy} Z" fill="#7a5f26"/>'
            f'<circle cx="{cx}" cy="{cy}" r="0.8" fill="{DARK}"/>')


def spine(w, h):
    cx = w / 2
    p = w / 2
    pts = f"{cx},0.5 {w - 0.6},{p} {w - 0.6},{h - p} {cx},{h - 0.5} 0.6,{h - p} 0.6,{p}"
    return (f'<polygon points="{pts}" fill="#000" fill-opacity="0.22" stroke="{GOLD}" stroke-width="1.1"/>'
            f'<line x1="{cx}" y1="{p + 1}" x2="{cx}" y2="{h - p - 1}" stroke="{DARK}" stroke-width="0.9"/>'
            f'<line x1="{cx + 0.6}" y1="{p + 1}" x2="{cx + 0.6}" y2="{h - p - 1}" stroke="{GOLD_L}" '
            f'stroke-opacity="0.4" stroke-width="0.4"/>')


def texture(fn, w, h):
    return G.rsvg(G.svg(w, h, fn(w, h), viewbox=f"0 0 {w} {h}", scale=S))


def with_divider(tex, inset):
    def pill(im, x, top, base, lean=0.0):
        im.alpha_composite(tex, (int(U(x)[0] - tex.width / 2), U(top + inset)[0]))
    return pill


LOOKS = [("Today: the hollow pill", None, 0),
         ("A  Ingot: a solid gold bar, its ends cut at 45 as the tiles' corners, a dark diamond sunk at its middle",
          (ingot, 5, 24), 3),
         ("B  Stud: a faceted gold lozenge at the middle, a hairline above and below fading toward the edges",
          (stud, 8, 28), 1),
         ("C  Spine: a slim hexagon pointed at both ends, gold-rimmed, an engraved line down its middle",
          (spine, 7, 26), 2)]


def main():
    W, H, pad, lab = 660, 40, 8, 16
    tw, th = U(W)[0], U(H)[0]
    sheet = Image.new("RGB", (pad * 2 + tw, pad + len(LOOKS) * (U(lab)[0] + 2 * (th + pad))), (11, 12, 16))
    d = ImageDraw.Draw(sheet)
    y = pad
    keep = D.pill
    for label, spec, inset in LOOKS:
        D.pill = keep if spec is None else with_divider(texture(*spec), inset)
        d.text((pad, y + 6), label, fill=M.TEXT, font=M.SERIF(8))
        y += U(lab)[0]
        for sname, cells, w in (M.STATES[0], M.STATES[2]):
            sheet.paste(D.scene(D.row_a, cells, w, W, H).convert("RGB"), (pad, y))
            y += th + pad
    D.pill = keep
    sheet.save(OUT)
    print(OUT, sheet.size)


if __name__ == "__main__":
    main()
