"""Draws the app icon, the in-app brand mark and the Android launcher assets.

The mark is a round tissue tile in H&E colours (eosin-pink cytoplasm,
haematoxylin-purple nuclei) under a 3x3 grid with one highlighted cell: one
tile classified, and the tissue map. Everything is drawn here, so the icon has
no third-party artwork. Run from the repository root:

    python tools/make_icons.py
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

APP = Path(__file__).resolve().parents[1]
RES = APP / "android" / "app" / "src" / "main" / "res"
SS = 4  # supersampling factor
PURPLE, MAGENTA = (74, 47, 122), (176, 72, 127)
NUCLEUS = (59, 31, 102)


def gradient(size: int) -> Image.Image:
    t = np.linspace(0, 1, size)
    tt = (t[None, :] + t[:, None]) / 2
    rgb = [(a + (b - a) * tt) for a, b in zip(PURPLE, MAGENTA)]
    return Image.fromarray(np.dstack(rgb).astype(np.uint8), "RGB")


def mark(size: int, mono: bool = False) -> Image.Image:
    """The round tile on a transparent background, size x size."""
    S = size * SS
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    disk = Image.new("L", (S, S), 0)
    m = S * 0.04
    ImageDraw.Draw(disk).ellipse([m, m, S - m, S - m], fill=255)

    # Cytoplasm: soft radial pink.
    yy, xx = np.mgrid[0:S, 0:S] / S - 0.5
    r = np.sqrt(xx ** 2 + yy ** 2) / 0.5
    a = np.array([250, 214, 230]); b = np.array([229, 136, 182])
    tissue = (a + (b - a) * np.clip(r, 0, 1)[..., None]).astype(np.uint8)
    fill = Image.fromarray(tissue, "RGB").convert("RGBA")
    if mono:
        fill = Image.new("RGBA", (S, S), (255, 255, 255, 255))
    im.paste(fill, (0, 0), disk)

    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(3)
    nuclei = []
    while len(nuclei) < 16:
        x, y = rng.uniform(0.16, 0.84, 2)
        if (x - 0.5) ** 2 + (y - 0.5) ** 2 > 0.33 ** 2:
            continue
        if any((x - u) ** 2 + (y - v) ** 2 < 0.135 ** 2 for u, v in nuclei):
            continue
        nuclei.append((x, y))
    for x, y in nuclei:
        rx, ry = rng.uniform(0.035, 0.05), rng.uniform(0.026, 0.04)
        box = [(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S]
        d.ellipse(box, fill=(0, 0, 0, 0) if mono else NUCLEUS + (255,))

    # Grid and the highlighted cell.
    lines = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lines)
    w = int(S * 0.014)
    line = (255, 255, 255, 170) if not mono else (0, 0, 0, 0)
    for k in (1, 2):
        p = m + (S - 2 * m) * k / 3
        ld.line([(p, 0), (p, S)], fill=line, width=w)
        ld.line([(0, p), (S, p)], fill=line, width=w)
    c0 = m + (S - 2 * m) / 3
    c1 = m + 2 * (S - 2 * m) / 3
    ld.rounded_rectangle([c0, c0, c1, c1], radius=S * 0.03,
                         outline=(255, 255, 255, 255) if not mono else (0, 0, 0, 0),
                         width=int(S * 0.03))
    lines.putalpha(Image.fromarray(np.minimum(np.array(lines.getchannel("A")), np.array(disk))))
    if mono:
        # In monochrome, cut the grid out of the white silhouette instead.
        cut = Image.new("L", (S, S), 0)
        cd = ImageDraw.Draw(cut)
        for k in (1, 2):
            p = m + (S - 2 * m) * k / 3
            cd.line([(p, 0), (p, S)], fill=255, width=w)
            cd.line([(0, p), (S, p)], fill=255, width=w)
        alpha = np.array(im.getchannel("A")).astype(int) - np.array(cut)
        im.putalpha(Image.fromarray(np.clip(alpha, 0, 255).astype(np.uint8)))
    else:
        im = Image.alpha_composite(im, lines)
    return im.resize((size, size), Image.LANCZOS)


def legacy(size: int) -> Image.Image:
    S = size * SS
    bg = gradient(S).convert("RGBA")
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=S * 0.22, fill=255)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(bg, (0, 0), mask)
    mk = mark(int(S * 0.72))
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sh = Image.new("RGBA", mk.size, (20, 8, 40, 110))
    sh.putalpha(Image.fromarray((np.array(mk.getchannel("A")) * 0.45).astype(np.uint8)))
    o = (S - mk.width) // 2
    shadow.paste(sh, (o, o + S // 40), sh)
    out = Image.alpha_composite(out, shadow.filter(ImageFilter.GaussianBlur(S / 60)))
    out.alpha_composite(mk, (o, o))
    return out.resize((size, size), Image.LANCZOS)


def foreground(size: int, mono: bool = False) -> Image.Image:
    """Adaptive-icon layer: 108dp canvas, mark inside the 66dp safe circle."""
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mk = mark(int(size * 0.60), mono)
    o = (size - mk.width) // 2
    out.alpha_composite(mk, (o, o))
    return out


def main():
    (APP / "assets" / "brand").mkdir(parents=True, exist_ok=True)
    mark(512).save(APP / "assets" / "brand" / "mark.png", optimize=True)
    legacy(512).save(APP / "docs" / "icon.png", optimize=True)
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
