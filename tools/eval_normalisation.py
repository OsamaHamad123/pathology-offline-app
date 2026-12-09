"""Should the app stain-normalise tiles before the shipped model? Measure it.

    .venv/Scripts/python -B tools/eval_normalisation.py

For the shipped ONNX models (int8 and fp32, assets/model/) on the 7,180
PathMNIST test tiles, clean and under every shift of the training repo's
src/shifts.py, compares three preprocessing arms applied to the (shifted) tile
just before the model, exactly as the app would apply them on the phone:

- none:     raw tiles (what the app does today);
- reinhard: Reinhard colour transfer to a fixed target (l-alpha-beta mean/std);
- macenko:  Macenko stain normalisation to a fixed target (tiles whose stains
            cannot be estimated are left unchanged and counted).

Both targets are fitted on 2,000 training tiles with the training repo's
normalize_batch.fit_targets (seed 0), the same targets its study used.

Reports accuracy, coverage at the shipped threshold (p = softmax(logits/T)),
and selective accuracy (accuracy among answered tiles). As a reference it also
reports the study's models trained *with* normalisation (cnn_reinhard_s0,
cnn_macenko_s0, PyTorch) on their own normalised inputs: accuracy only, since
the shipped temperature and threshold belong to cnn_robust_s0.

The training repo is imported read-only (sys.dont_write_bytecode). Writes
results/normalisation_eval.json.
"""
from __future__ import annotations

import json
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import onnxruntime as ort  # noqa: E402
import torch  # noqa: E402

APP = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(APP / "tools"))
from export_model import import_training_repo, preprocess, softmax  # noqa: E402

RESEARCH = APP.parent / "stain-shift-pathology"
if not (RESEARCH / "src").exists():  # running from a git worktree of the app
    RESEARCH = Path(r"C:\Users\OsamaHamad\research\stain-shift-pathology")

META = json.loads((APP / "assets/model/model_meta.json").read_text(encoding="utf-8"))
TEMP = 0.85
THRESH = 0.8978574003766989
ARMS = ("none", "reinhard", "macenko")


def session(path: Path) -> ort.InferenceSession:
    opts = ort.SessionOptions()
    opts.log_severity_level = 3
    return ort.InferenceSession(str(path), opts, providers=["CPUExecutionProvider"])


def onnx_logits(sess, tiles, batch=512):
    x = preprocess(tiles)
    return np.concatenate([sess.run(["logits"], {"tile": x[i:i + batch]})[0]
                           for i in range(0, len(x), batch)])


@torch.no_grad()
def torch_logits(net, tiles, batch=1024):
    return np.concatenate([net(torch.from_numpy(preprocess(tiles[i:i + batch]))).numpy()
                           for i in range(0, len(tiles), batch)])


def stats(logits, y):
    p = softmax(logits, TEMP)
    pred, conf = p.argmax(1), p.max(1)
    ans = conf >= THRESH
    ok = pred == y
    return {"accuracy": round(float(ok.mean()), 4),
            "coverage": round(float(ans.mean()), 4),
            "selective_accuracy": round(float(ok[ans].mean()), 4) if ans.any() else None}


def per_tile_ms(fn, tiles, n=500):
    t0 = time.perf_counter()
    for t in tiles[:n]:
        fn(t)
    return round(1000 * (time.perf_counter() - t0) / n, 4)


def main():
    m = import_training_repo(RESEARCH)
    import normalize_batch as nb  # training repo src (read-only)
    import shifts
    import stain

    train_x, _ = m.load_split("train")
    targets = nb.fit_targets(train_x)
    del train_x
    test_x, test_y = m.load_split("test")

    sessions = {v: session(APP / META["variants"][v]["file"]) for v in ("int8", "fp32")}
    refs = {}
    for arm in ("reinhard", "macenko"):
        net = m.SmallCNN(n_classes=9)
        net.load_state_dict(torch.load(RESEARCH / f"checkpoints/cnn_{arm}_s0.pt",
                                       map_location="cpu", weights_only=True))
        refs[arm] = net.eval()

    res, unchanged = {}, {}
    t_start = time.time()
    for name, level in shifts.conditions():
        cond = name if name == "clean" else f"{name}{level}"
        shifted, fail_shift = shifts.apply(test_x, name, level)
        res[cond] = {v: {} for v in sessions}
        res[cond]["reference_trained_with_normalisation"] = {}
        unchanged[cond] = {"shift": int(fail_shift)}
        for arm in ARMS:
            x, failed = nb.normalize(shifted, arm, targets)
            if arm == "macenko":
                unchanged[cond]["macenko"] = int(failed)
            for v, s in sessions.items():
                res[cond][v][arm] = stats(onnx_logits(s, x), test_y)
            if arm in refs:
                acc = float((torch_logits(refs[arm], x).argmax(1) == test_y).mean())
                res[cond]["reference_trained_with_normalisation"][f"cnn_{arm}_s0"] = round(acc, 4)
        print(cond, {a: res[cond]["int8"][a] for a in ARMS}, flush=True)

    # Deltas vs no normalisation (percentage points, accuracy).
    deltas = {}
    for v in sessions:
        deltas[v] = {arm: {c: round(100 * (res[c][v][arm]["accuracy"] - res[c][v]["none"]["accuracy"]), 2)
                           for c in res} for arm in ("reinhard", "macenko")}
    summary = {}
    for v in sessions:
        summary[v] = {}
        for arm in ARMS:
            shifted_acc = [res[c][v][arm]["accuracy"] for c in res if c != "clean"]
            stain_acc = [res[c][v][arm]["accuracy"] for c in res if c.startswith("stain")]
            summary[v][arm] = {"clean_accuracy": res["clean"][v][arm]["accuracy"],
                               "mean_accuracy_12_shifts": round(float(np.mean(shifted_acc)), 4),
                               "mean_accuracy_3_stain_shifts": round(float(np.mean(stain_acc)), 4),
                               "worst_accuracy_12_shifts": round(float(np.min(shifted_acc)), 4)}

    timing = {
        "reinhard": per_tile_ms(lambda t: stain.reinhard_normalize(
            t, targets["reinhard_mean"], targets["reinhard_std"]), test_x),
        "macenko": per_tile_ms(lambda t: _macenko_or_raw(stain, t, targets), test_x),
    }

    out = {
        "question": "Does on-device stain normalisation before the shipped model help?",
        "model": f"{META['source_checkpoint']} as shipped (assets/model, ONNX int8 and fp32)",
        "rule": f"p = softmax(logits/{TEMP}); answer iff max p >= {THRESH}",
        "targets": {"fitted_on": "2,000 random training tiles, seed 0 (training repo "
                                 "normalize_batch.fit_targets)",
                    "reinhard_mean": [round(float(a), 6) for a in targets["reinhard_mean"]],
                    "reinhard_std": [round(float(a), 6) for a in targets["reinhard_std"]],
                    "macenko_he": [[round(float(a), 6) for a in r] for r in targets["macenko_he"]],
                    "macenko_max_c": [round(float(a), 6) for a in targets["macenko_max_c"]]},
        "shifts": "training repo src/shifts.py conditions(): clean + stain/blur/jpeg/noise levels 1-3",
        "n_test": int(len(test_y)),
        "summary": summary,
        "accuracy_delta_pp_vs_none": deltas,
        "test": res,
        "tiles_left_unchanged": unchanged,
        "desktop_ms_per_tile_numpy": timing,
        "reference_note": "cnn_reinhard_s0 / cnn_macenko_s0 are the study's models trained on "
                          "normalised tiles (PyTorch), each fed its own normalisation; accuracy only. "
                          "They are not the shipped model.",
        "eval_wall_seconds": round(time.time() - t_start, 1),
    }
    (APP / "results/normalisation_eval.json").write_text(json.dumps(out, indent=1) + "\n",
                                                          encoding="utf-8")


def _macenko_or_raw(stain, t, targets):
    try:
        return stain.macenko_normalize(t, targets["macenko_he"], targets["macenko_max_c"])
    except ValueError:
        return t


if __name__ == "__main__":
    main()
