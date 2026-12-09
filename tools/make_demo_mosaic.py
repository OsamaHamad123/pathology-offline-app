"""Builds the tissue-map demo image: a 6x6 mosaic of real PathMNIST test tiles.

The layout is hand-drawn so neighbouring tiles share a class, which looks a
little like a region of tissue, and every one of the nine classes appears.
Because each cell is a known test tile, the app can show the ground truth next
to the model's map. It is still a mosaic of separate tiles, not a real slide.

    python tools/make_demo_mosaic.py [--source-repo ../stain-shift-pathology]

Writes assets/demo/mosaic_6x6.png (384x384) and assets/demo/mosaic_6x6.json.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

APP = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(APP / "tools"))
from export_model import TILE, import_training_repo  # noqa: E402

# A adipose, B background, D debris, L lymphocytes, M mucus, U smooth muscle,
# N normal mucosa, S cancer-associated stroma, T tumour epithelium
LAYOUT = [
    "AAUUNN",
    "AUUSNN",
    "BSTTTL",
    "BMTTLL",
    "MMDTSL",
    "MMSUUA",
]
CODE = {"A": "adipose", "B": "background", "D": "debris", "L": "lymphocytes",
        "M": "mucus", "U": "smooth muscle", "N": "normal mucosa", "S": "stroma",
        "T": "tumour epithelium"}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source-repo", type=Path, default=APP.parent / "stain-shift-pathology")
    ap.add_argument("--seed", type=int, default=7)
    args = ap.parse_args()

    m = import_training_repo(args.source_repo)
    x, y = m.load_split("test")
    rng = np.random.default_rng(args.seed)
    grid = len(LAYOUT)
    canvas = np.zeros((grid * TILE, grid * TILE, 3), np.uint8)
    labels, indices = [], []
    for r, row in enumerate(LAYOUT):
        for c, ch in enumerate(row):
            cls = m.CLASSES.index(CODE[ch])
            i = int(rng.choice(np.flatnonzero(y == cls)))
            canvas[r * TILE:(r + 1) * TILE, c * TILE:(c + 1) * TILE] = x[i]
            labels.append(cls)
            indices.append(i)

    out = APP / "assets" / "demo"
    out.mkdir(parents=True, exist_ok=True)
    Image.fromarray(canvas).save(out / "mosaic_6x6.png", optimize=True)
    meta = {
        "grid": grid,
        "tile": TILE,
        "labels": labels,
        "source": "PathMNIST test split (MedMNIST v2, CC BY 4.0)",
        "test_indices": indices,
    }
    (out / "mosaic_6x6.json").write_text(json.dumps(meta, indent=1) + "\n")
    print(f"wrote {out / 'mosaic_6x6.png'} with classes {sorted(set(labels))}")


if __name__ == "__main__":
    main()
