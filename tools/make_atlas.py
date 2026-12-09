"""Build the in-app class atlas: example tiles per class + measured confusions.

    python -B tools/make_atlas.py

Writes
  assets/atlas/<class>_<k>.png   4 validation tiles per class (never test tiles)
  assets/atlas/atlas.json        examples, and for each class the class it is
                                 most often mistaken for on the TEST split, with
                                 the rate, measured with the shipped checkpoint
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
import torch
from PIL import Image

sys.dont_write_bytecode = True
APP = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(APP / "tools"))
from export_model import import_training_repo, preprocess  # noqa: E402

PER_CLASS = 4
CHECKPOINT = APP.parent / "stain-shift-pathology" / "checkpoints" / "cnn_robust_s0.pt"


def main():
    m = import_training_repo(APP.parent / "stain-shift-pathology")
    net = m.SmallCNN(n_classes=len(m.CLASSES))
    net.load_state_dict(torch.load(CHECKPOINT, map_location="cpu", weights_only=True))
    net.eval()

    out = APP / "assets" / "atlas"
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.png"):
        old.unlink()

    val_x, val_y = m.load_split("val")
    rng = np.random.default_rng(7)
    examples = {}
    for c, name in enumerate(m.CLASSES):
        idx = rng.choice(np.flatnonzero(val_y == c), PER_CLASS, replace=False)
        files = []
        for k, i in enumerate(idx):
            f = f"{name.replace(' ', '_')}_{k}.png"
            Image.fromarray(val_x[i]).save(out / f)
            files.append(f"assets/atlas/{f}")
        examples[name] = files

    test_x, test_y = m.load_split("test")
    x = preprocess(test_x)
    with torch.no_grad():
        pred = np.concatenate([net(torch.from_numpy(x[i:i + 512])).argmax(1).numpy()
                               for i in range(0, len(x), 512)])
    n = len(m.CLASSES)
    cm = np.zeros((n, n), dtype=int)
    np.add.at(cm, (test_y, pred), 1)
    classes = []
    for c, name in enumerate(m.CLASSES):
        row = cm[c].copy()
        total = int(row.sum())
        recall = float(row[c] / total)
        row[c] = -1
        j = int(row.argmax())
        classes.append({
            "name": name,
            "examples": examples[name],
            "test_tiles": total,
            "test_recall": round(recall, 4),
            "most_confused_with": m.CLASSES[j],
            "most_confused_rate": round(float(cm[c, j] / total), 4),
        })
    meta = {
        "checkpoint": CHECKPOINT.name,
        "examples_from": "validation split (seed 7)",
        "confusions_from": "test split, argmax without abstention",
        "classes": classes,
    }
    (out / "atlas.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    for c in classes:
        print(f"{c['name']:20s} recall {c['test_recall']:.3f}  -> {c['most_confused_with']} "
              f"{c['most_confused_rate']:.3f}")


if __name__ == "__main__":
    main()
