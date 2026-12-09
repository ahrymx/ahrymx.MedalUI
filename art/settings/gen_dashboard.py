r"""The /mui Dashboard's art (options/dashboard.lua; the user's pick A of
/workspace/dashboard-mockup-a.png, 2026-12-09):

    media/options/logo.tga   MedalUI's medal (assets/medalui-icon.svg) at
                             256, shown at 84 in the dashboard's head
    media/options/heart.tga  the Ko-fi key's heart, white (coloured by
                             vertex), 32

    python3 art/settings/gen_dashboard.py
"""
import io
import os
import subprocess
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "console"))
import export  # noqa: E402

MEDIA = os.path.join(ROOT, "WoW", "Interface", "AddOns", "MedalUI", "media", "options")


def logo():
    png = subprocess.run(["rsvg-convert", "-w", "256", "-h", "256",
                          os.path.join(ROOT, "assets", "medalui-icon.svg")],
                         capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(png)).convert("RGBA")


def heart():
    big = 256
    im = Image.new("RGBA", (big, big))
    d = ImageDraw.Draw(im)
    r = big * 0.24
    cy = big * 0.38
    d.ellipse([big / 2 - 2 * r, cy - r, big / 2, cy + r], fill=(255, 255, 255, 255))
    d.ellipse([big / 2, cy - r, big / 2 + 2 * r, cy + r], fill=(255, 255, 255, 255))
    d.polygon([(big / 2 - 2 * r + 4, cy + r * 0.35), (big / 2 + 2 * r - 4, cy + r * 0.35),
               (big / 2, big * 0.9)], fill=(255, 255, 255, 255))
    return im.resize((32, 32), Image.LANCZOS)


if __name__ == "__main__":
    export.to_tga(logo(), os.path.join(MEDIA, "logo.tga"))
    export.to_tga(heart(), os.path.join(MEDIA, "heart.tga"))
    print("logo.tga, heart.tga")
