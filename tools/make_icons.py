"""Draws the app icon, the in-app brand mark and the Android launcher assets.

Design system section 5.1: a flat eosin tile (rounded square) with five
haematoxylin nuclei, and the live camera's white corner brackets around the
centre nucleus: "tissue under a viewfinder". Three flat colours, no
gradients, no text, so it survives small sizes. The adaptive icon puts the
tile on a solid ink plate (#14121A). Everything is drawn here, so the icon
has no third-party artwork. Run from the repository root:

    python tools/make_icons.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

APP = Path(__file__).resolve().parents[1]
RES = APP / "android" / "app" / "src" / "main" / "res"
SS = 4  # supersampling factor

INK = (0x14, 0x12, 0x1A)       # adaptive background, dark-theme ink
EOSIN = (0xF2, 0x7A, 0xA6)     # tile
NUCLEUS = (0x3B, 0x2A, 0x7A)   # haematoxylin
WHITE = (255, 255, 255)

# Nuclei in tile coordinates (0..1): centre, then four around it.
# (x, y, rx, ry): different sizes and a slight tilt of shape, no stroke.
NUCLEI = [
    (0.50, 0.50, 0.085, 0.070),
    (0.19, 0.20, 0.070, 0.055),
    (0.82, 0.21, 0.055, 0.070),
    (0.20, 0.81, 0.060, 0.050),
    (0.80, 0.80, 0.075, 0.060),
]
RETICLE = 0.40    # side of the bracket square, fraction of the tile side
BRACKET = 0.13    # length of each bracket arm
STROKE = 0.06     # stroke weight, fraction of the tile side


def tile(side: int, mono: bool = False) -> Image.Image:
    """The tile with nuclei and brackets on transparency, side x side.

    With [mono], a single white silhouette (Android 13 themed icons): the
    tile is left out, nuclei and brackets remain.
    """
    S = side * SS
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if not mono:
        d.rounded_rectangle([0, 0, S - 1, S - 1], radius=S * 0.18, fill=EOSIN)
    for x, y, rx, ry in NUCLEI:
        d.ellipse(
            [(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S],
            fill=WHITE if mono else NUCLEUS,
        )
    w = max(1, round(S * STROKE))
    lo, hi = (0.5 - RETICLE / 2) * S, (0.5 + RETICLE / 2) * S
    arm = BRACKET * S
    for cx, sx in ((lo, 1), (hi, -1)):
        for cy, sy in ((lo, 1), (hi, -1)):
            d.line([(cx, cy), (cx + sx * arm, cy)], fill=WHITE, width=w)
            d.line([(cx, cy), (cx, cy + sy * arm)], fill=WHITE, width=w)
            # Round the joint.
            r = w / 2
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=WHITE)
    return im.resize((side, side), Image.LANCZOS)


def foreground(size: int, mono: bool = False) -> Image.Image:
    """Adaptive-icon layer: 108 dp canvas; the tile's corners stay inside
    the 66 dp safe circle (side 48 % of the canvas)."""
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    t = tile(round(size * 0.48), mono)
    o = (size - t.width) // 2
    out.alpha_composite(t, (o, o))
    return out


def legacy(size: int, radius: float = 0.22) -> Image.Image:
    """Pre-adaptive launcher icon and store art: the tile on an ink plate."""
    S = size * SS
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(out).rounded_rectangle(
        [0, 0, S - 1, S - 1], radius=S * radius, fill=INK
    )
    t = tile(round(S * 0.62))
    o = (S - t.width) // 2
    out.alpha_composite(t, (o, o))
    return out.resize((size, size), Image.LANCZOS)


def main():
    (APP / "assets" / "brand").mkdir(parents=True, exist_ok=True)
    tile(512).save(APP / "assets" / "brand" / "mark.png", optimize=True)
    legacy(512).save(APP / "docs" / "icon.png", optimize=True)
    # Play store art: full square, the store applies its own mask.
    legacy(512, radius=0).save(APP / "docs" / "icon_store_512.png", optimize=True)
    for dens, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        d = RES / f"mipmap-{dens}"
        d.mkdir(exist_ok=True)
        legacy(px).save(d / "ic_launcher.png", optimize=True)
        fg = px * 108 // 48
        foreground(fg).save(d / "ic_launcher_foreground.png", optimize=True)
        foreground(fg, mono=True).save(d / "ic_launcher_monochrome.png", optimize=True)
    print("icons written")


if __name__ == "__main__":
    main()
