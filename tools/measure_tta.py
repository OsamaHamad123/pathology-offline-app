"""Measure dihedral test-time augmentation (8 views) for the app's PyTorch model.

    .venv/Scripts/python -B tools/measure_tta.py

Fusions: (i) mean of softmax(logits/T) over views; (ii) softmax(mean logits / T).
Metrics at the app threshold, plus fusion (i) at a threshold picked on val to
match no-TTA val coverage. Shifts come from the training repo's shifts.py
(read-only import). Writes results/tta_report.json.
"""
from __future__ import annotations

import json
import sys
import time
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import torch  # noqa: E402

APP = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(APP / "tools"))
from export_model import import_training_repo, preprocess, softmax  # noqa: E402

TEMP, THRESH = 0.85, 0.8978574003766989


def views(x):
    """8 dihedral views of NHWC tiles: identity, flipH, flipV, flipHV, then same after transpose."""
    out = []
    for base in (x, x.transpose(0, 2, 1, 3)):
        out += [base, base[:, :, ::-1], base[:, ::-1], base[:, ::-1, ::-1]]
    return [np.ascontiguousarray(v) for v in out]


@torch.no_grad()
def logits_of(net, tiles, bs=1024):
    return np.concatenate([net(torch.from_numpy(preprocess(tiles[i:i + bs]))).numpy()
                           for i in range(0, len(tiles), bs)])


def all_view_logits(net, x):
    return np.stack([logits_of(net, v) for v in views(x)])  # (8, N, 9)


def fuse(L):
    p0 = softmax(L[0], TEMP)
    p_i = np.mean([softmax(l, TEMP) for l in L], 0)
    p_ii = softmax(L.mean(0), TEMP)
    return {"no_tta": p0, "tta_mean_prob": p_i, "tta_mean_logit": p_ii}


def stats(p, y, thr=THRESH):
    pred, conf = p.argmax(1), p.max(1)
    ans = conf >= thr
    wrong = pred != y
    return {"acc": round(float(1 - wrong.mean()), 4), "coverage": round(float(ans.mean()), 4),
            "risk": round(float(wrong[ans].mean()), 4) if ans.any() else None}


def thr_for_coverage(conf, cov):
    """Threshold t such that mean(conf >= t) ~= cov."""
    return float(np.quantile(conf, 1 - cov))


def agreement(L, p_fused, y, thr=THRESH):
    fused = p_fused.argmax(1)
    agree = (L.argmax(2) == fused[None]).mean(0)
    ans = p_fused.max(1) >= thr
    out = {}
    for name, sel in (("8of8", agree == 1.0), ("lt8of8", agree < 1.0)):
        s = sel & ans
        out[name] = {"share_of_all": round(float(sel.mean()), 4),
                     "n_answered": int(s.sum()),
                     "acc_answered": round(float((fused[s] == y[s]).mean()), 4) if s.any() else None,
                     "acc_all": round(float((fused[sel] == y[sel]).mean()), 4) if sel.any() else None}
    return out


def main():
    m = import_training_repo(APP.parent / "stain-shift-pathology")
    import shifts  # training repo src (read-only)
    torch.set_num_threads(max(1, torch.get_num_threads()))
    net = m.SmallCNN(n_classes=9)
    net.load_state_dict(torch.load(APP.parent / "stain-shift-pathology/checkpoints/cnn_robust_s0.pt",
                                   map_location="cpu", weights_only=True))
    net.eval()
    xv, yv = m.load_split("val")
    xt, yt = m.load_split("test")

    # val: matched-coverage threshold for fusion (i)
    Fv = fuse(all_view_logits(net, xv))
    cov_v = float((Fv["no_tta"].max(1) >= THRESH).mean())
    thr_i = thr_for_coverage(Fv["tta_mean_prob"].max(1), cov_v)
    thr_ii = thr_for_coverage(Fv["tta_mean_logit"].max(1), cov_v)

    t0 = time.time()
    res = {}
    for name, level in shifts.conditions():
        x, failed = shifts.apply(xt, name, level)
        L = all_view_logits(net, x)
        F = fuse(L)
        key = name if name == "clean" else f"{name}{level}"
        r = {k: stats(p, yt) for k, p in F.items()}
        r["tta_mean_prob_matched_cov"] = stats(F["tta_mean_prob"], yt, thr_i)
        r["tta_mean_logit_matched_cov"] = stats(F["tta_mean_logit"], yt, thr_ii)
        r["agreement_tta_mean_prob"] = agreement(L, F["tta_mean_prob"], yt)
        if failed:
            r["stain_tiles_unchanged"] = int(failed)
        res[key] = r
        print(key, {k: r[k] for k in ("no_tta", "tta_mean_prob", "tta_mean_logit",
                                      "tta_mean_prob_matched_cov")}, flush=True)
    elapsed = time.time() - t0

    # timing, 1 thread
    torch.set_num_threads(1)
    x1 = torch.from_numpy(preprocess(xt[:1]))
    x8 = torch.from_numpy(preprocess(np.stack(views(xt[:1]))[:, 0]))
    tm = {}
    with torch.no_grad():
        for name, x in (("batch1", x1), ("batch8", x8)):
            for _ in range(20):
                net(x)
            ts = []
            for _ in range(200):
                s = time.perf_counter()
                net(x)
                ts.append(time.perf_counter() - s)
            tm[name + "_median_ms"] = round(1000 * float(np.median(ts)), 3)
    tm["ratio_batch8_over_batch1"] = round(tm["batch8_median_ms"] / tm["batch1_median_ms"], 2)

    out = {
        "model": "cnn_robust_s0.pt (PyTorch, CPU)",
        "rule": f"p = softmax(logits/{TEMP}); answer iff max p >= {THRESH}",
        "views": "identity, flipH, flipV, flipHV, and the same four after transpose (8 dihedral)",
        "fusions": {"tta_mean_prob": "mean_v softmax(logits_v/T)",
                    "tta_mean_logit": "softmax(mean_v logits_v / T)"},
        "matched_coverage": {"val_no_tta_coverage": round(cov_v, 4),
                             "tta_mean_prob_threshold": round(thr_i, 6),
                             "tta_mean_logit_threshold": round(thr_ii, 6),
                             "note": "thresholds chosen on val to match no-TTA val coverage"},
        "shifts": "training repo src/shifts.py conditions() (stain/blur/jpeg/noise levels 1-3)",
        "test": res,
        "agreement_note": "fraction of the 8 views whose argmax equals the fused argmax; "
                          "acc_answered uses the app threshold on the fused prob",
        "compute": {"forward_passes": 8, "compute_factor": "8x per tile",
                    "cpu_1thread_timing": tm, "eval_wall_seconds": round(elapsed, 1)},
        "n_test": int(len(yt)),
    }
    (APP / "results/tta_report.json").write_text(json.dumps(out, indent=1))


if __name__ == "__main__":
    main()
