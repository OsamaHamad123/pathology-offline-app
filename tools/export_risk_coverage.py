"""Coverage vs selective accuracy of the SHIPPED int8 ONNX model on the PathMNIST test set.

    .venv/Scripts/python -B tools/export_risk_coverage.py

For ~100 thresholds t on the top probability p = softmax(logits / T), T from
model_meta.json, measures on all 7,180 test tiles:
  coverage            share of tiles answered (max p >= t)
  selective_accuracy  share of answered tiles that are correct
The shipped threshold (model_meta.json) is added as its own point, and checked
against results/export_report.json. Also measures the 15-bin expected
calibration error (ECE) at T = 1 and at the shipped T, and records the split
sizes read from the dataset file.

Writes assets/model_card/risk_coverage.json (read by the app's How it works
and Model card pages). The training repository is imported read-only.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np  # noqa: E402

APP = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(APP / "tools"))
from export_model import (import_training_repo, preprocess, run,  # noqa: E402
                          session, softmax)

N_THRESHOLDS = 100
LO, HI = 0.40, 0.999   # the range the app's threshold slider spans
ECE_BINS = 15


def training_repo() -> Path:
    """The sibling training repository; also found from a git worktree of this app."""
    for parent in APP.parents:
        cand = parent / "stain-shift-pathology"
        if (cand / "src" / "model.py").exists():
            return cand
    sys.exit("Cannot find the stain-shift-pathology repository next to this app")


def ece(p: np.ndarray, y: np.ndarray, bins: int = ECE_BINS) -> float:
    """Expected calibration error of the top probability, equal-width bins."""
    conf, correct = p.max(1), (p.argmax(1) == y)
    edges = np.linspace(0, 1, bins + 1)
    total = 0.0
    for lo, hi in zip(edges[:-1], edges[1:]):
        sel = (conf > lo) & (conf <= hi)
        if sel.any():
            total += sel.mean() * abs(correct[sel].mean() - conf[sel].mean())
    return float(total)


def main():
    meta = json.loads((APP / "assets" / "model" / "model_meta.json").read_text(encoding="utf-8"))
    temp = float(meta["abstain"]["temperature"])
    shipped = float(meta["abstain"]["threshold"])
    variant = meta["default_variant"]
    model_file = APP / meta["variants"][variant]["file"]

    m = import_training_repo(training_repo())
    splits = {s: int(len(m.load_split(s)[1])) for s in ("train", "val", "test")}
    test_x, test_y = m.load_split("test")

    sess = session(model_file)
    logits = run(sess, preprocess(test_x))
    assert logits.shape == (len(test_y), len(meta["classes"])), logits.shape
    p = softmax(logits, temp)
    conf, correct = p.max(1), (p.argmax(1) == test_y)

    def point(t: float) -> dict:
        ans = conf >= t
        n = int(ans.sum())
        return {"threshold": round(float(t), 6),
                "coverage": round(float(ans.mean()), 6),
                "selective_accuracy": round(float(correct[ans].mean()), 6) if n else None,
                "answered": n}

    thresholds = sorted(set(np.round(np.linspace(LO, HI, N_THRESHOLDS), 6).tolist()))
    points = [point(t) for t in thresholds]
    ship = point(shipped)
    ship["threshold"] = shipped
    points = sorted(points + [ship], key=lambda d: d["threshold"])

    # The shipped point must match what the export script measured.
    rep = json.loads((APP / "results" / "export_report.json").read_text(encoding="utf-8"))
    ref = rep["selective_on_test"][variant]
    assert abs(ship["coverage"] - ref["coverage"]) < 1e-6, (ship, ref)
    assert abs((1 - ship["selective_accuracy"]) - ref["risk"]) < 1e-6, (ship, ref)

    out = {
        "generated_by": "tools/export_risk_coverage.py",
        "model": {"file": meta["variants"][variant]["file"], "variant": variant,
                  "version": meta["version"], "sha256": meta["variants"][variant]["sha256"]},
        "data": "PathMNIST 64x64 test split (MedMNIST v2)",
        "test_tiles": int(len(test_y)),
        "splits": splits,
        "temperature": temp,
        "score": "max softmax(logits / T)",
        "accuracy_all": round(float(correct.mean()), 6),
        "ece_15_bins": {"t1": round(ece(softmax(logits, 1.0), test_y), 6),
                        "shipped_t": round(ece(p, test_y), 6)},
        "shipped": ship,
        "points": points,
    }
    dst = APP / "assets" / "model_card" / "risk_coverage.json"
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(json.dumps(out, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(f"{len(points)} points; accuracy {out['accuracy_all']:.4f}; shipped {ship}")
    print(f"coverage at t={LO}: {points[0]['coverage']:.4f}; at t={HI}: {points[-1]['coverage']:.4f}")
    print(f"ECE(15) T=1: {out['ece_15_bins']['t1']:.4f}  T={temp}: {out['ece_15_bins']['shipped_t']:.4f}")
    print(f"splits {splits}")


if __name__ == "__main__":
    main()
