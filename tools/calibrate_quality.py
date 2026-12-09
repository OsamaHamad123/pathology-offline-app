"""Calibrate the app's cheap tile-quality warnings (not-H&E, blurry, exposure).

    .venv/Scripts/python -B tools/calibrate_quality.py

Metrics are computed on the 64x64 uint8 RGB tile the model sees, with exactly
the arithmetic the Dart code must reproduce (see DEFINITIONS). Thresholds are
chosen on the validation split and their rates measured on the test split.
Writes results/quality_calibration.json.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import torch  # noqa: E402

APP = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(APP / "tools"))
from export_model import import_training_repo, preprocess, softmax  # noqa: E402

TEMP, THRESH = 0.85, 0.8978574003766989
PCTS = [0.1, 1, 5, 50, 95, 99]
SAT_MIN = 0.15

DEFINITIONS = {
    "Y": "0.299*R + 0.587*G + 0.114*B (float, 0..255)",
    "sharpness": "variance (population, /N) of L = Y[i-1,j]+Y[i+1,j]+Y[i,j-1]+Y[i,j+1]-4*Y[i,j] "
                 "over the 62x62 interior pixels",
    "brightness": "mean of Y over all 4096 pixels",
    "sat": "mx=max(R,G,B), mn=min(R,G,B); sat=(mx-mn)/mx if mx>0 else 0",
    "coloured": "sat >= 0.15",
    "he_like": "coloured AND G < R AND G < B",
    "coloured_fraction": "count(coloured) / 4096",
    "he_fraction": "count(he_like) / max(count(coloured), 1)",
}


# ---------------------------------------------------------------- metrics
def metrics(tiles: np.ndarray) -> dict[str, np.ndarray]:
    t = tiles.astype(np.float64)
    r, g, b = t[..., 0], t[..., 1], t[..., 2]
    y = 0.299 * r + 0.587 * g + 0.114 * b
    lap = (y[:, :-2, 1:-1] + y[:, 2:, 1:-1] + y[:, 1:-1, :-2] + y[:, 1:-1, 2:]
           - 4 * y[:, 1:-1, 1:-1])
    mx, mn = t.max(-1), t.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.where(mx > 0, mx, 1), 0.0)
    col = sat >= SAT_MIN
    he = col & (g < r) & (g < b)
    ncol = col.sum((1, 2))
    return {
        "sharpness": lap.reshape(len(t), -1).var(1),
        "brightness": y.mean((1, 2)),
        "coloured_fraction": ncol / 4096.0,
        "he_fraction": he.sum((1, 2)) / np.maximum(ncol, 1),
    }


# ---------------------------------------------------------------- transforms
def grayscale(x):
    t = x.astype(np.float64)
    y = 0.299 * t[..., 0] + 0.587 * t[..., 1] + 0.114 * t[..., 2]
    y = np.clip(np.rint(y), 0, 255).astype(np.uint8)
    return np.repeat(y[..., None], 3, -1)


def gauss_blur(x, sigma):
    rad = int(np.ceil(3 * sigma))
    k = np.exp(-0.5 * (np.arange(-rad, rad + 1) / sigma) ** 2)
    k /= k.sum()
    t = x.astype(np.float64)
    p = np.pad(t, ((0, 0), (rad, rad), (0, 0), (0, 0)), mode="reflect")
    t = sum(k[i] * p[:, i:i + 64] for i in range(2 * rad + 1))
    p = np.pad(t, ((0, 0), (0, 0), (rad, rad), (0, 0)), mode="reflect")
    t = sum(k[i] * p[:, :, i:i + 64] for i in range(2 * rad + 1))
    return np.clip(np.rint(t), 0, 255).astype(np.uint8)


def to_u8(t):
    return np.clip(np.rint(t), 0, 255).astype(np.uint8)


CONDITIONS = {
    "clean": lambda x: x,
    "grayscale": grayscale,
    "hue_GBR": lambda x: np.ascontiguousarray(x[..., [1, 2, 0]]),
    "hue_BRG": lambda x: np.ascontiguousarray(x[..., [2, 0, 1]]),
    "inverted": lambda x: 255 - x,
    "blur_s1": lambda x: gauss_blur(x, 1.0),
    "blur_s2": lambda x: gauss_blur(x, 2.0),
    "blur_s3": lambda x: gauss_blur(x, 3.0),
    "dark_x0.35": lambda x: to_u8(x.astype(np.float64) * 0.35),
    "washed_out_0.35": lambda x: to_u8(255 - (255 - x.astype(np.float64)) * 0.35),
}
TRANSFORM_NOTES = {
    "hue": "hue rotation done as channel permutation: hue_GBR = (R,G,B)->(G,B,R), "
           "hue_BRG = (R,G,B)->(B,R,G)",
    "grayscale": "Y rounded to uint8, replicated to 3 channels",
    "blur": "separable Gaussian, radius ceil(3*sigma), numpy reflect padding (edge not repeated), "
            "rounded to uint8",
    "exposure": "dark = x*0.35; washed_out = 255-(255-x)*0.35; rounded, clipped",
}


def chunked(f, x, net=None, bs=1024):
    """Apply transform f to tiles x in chunks; return metrics (and logits if net)."""
    ms, lg = [], []
    for i in range(0, len(x), bs):
        t = f(x[i:i + bs])
        ms.append(metrics(t))
        if net is not None:
            lg.append(logits_of(net, t))
    M = {k: np.concatenate([d[k] for d in ms]) for k in ms[0]}
    return M, (np.concatenate(lg) if net is not None else None)


def pct(v):
    return {str(p): round(float(np.percentile(v, p)), 4) for p in PCTS}


def rate(mask):
    return round(100.0 * float(np.mean(mask)), 2) if len(mask) else None


# ---------------------------------------------------------------- model
def load_model(m):
    net = m.SmallCNN(n_classes=9)
    sd = torch.load(APP.parent / "stain-shift-pathology/checkpoints/cnn_robust_s0.pt",
                    map_location="cpu", weights_only=True)
    net.load_state_dict(sd)
    return net.eval()


@torch.no_grad()
def logits_of(net, tiles, bs=1024):
    out = [net(torch.from_numpy(preprocess(tiles[i:i + bs]))).numpy()
           for i in range(0, len(tiles), bs)]
    return np.concatenate(out)


def model_stats(lg, y, mask):
    if mask.sum() == 0:
        return {"n": 0}
    p = softmax(lg[mask], TEMP)
    pred, conf = p.argmax(1), p.max(1)
    ans = conf >= THRESH
    wrong = pred != y[mask]
    return {"n": int(mask.sum()), "acc": round(float(1 - wrong.mean()), 4),
            "coverage": round(float(ans.mean()), 4),
            "risk": round(float(wrong[ans].mean()), 4) if ans.any() else None}


# ---------------------------------------------------------------- rules
def flag_not_he(M, th):
    return (M["coloured_fraction"] >= th["not_he_c"]) & (M["he_fraction"] < th["not_he_h"])


def flag_gray(M, th):
    if th.get("gray_c") is None:
        return np.zeros(len(M["brightness"]), bool)
    return (M["coloured_fraction"] < th["gray_c"]) & (M["brightness"] < th["gray_bmax"])


def flag_blur(M, th):
    return M["sharpness"] < th["blur_s"]


def flag_blur_coloured(M, th):
    return (M["sharpness"] < th["blur_s2"]) & (M["coloured_fraction"] >= th["blur_min_coloured"])


def flag_blur_tissue(M, th):
    """Blur warning suppressed when the model's top class is background (index 1)."""
    return (M["sharpness"] < th["blur_s3"]) & (M["_pred"] != 1)


def flag_dark(M, th):
    return M["brightness"] < th["b_lo"]


def flag_washed(M, th):
    return M["brightness"] > th["b_hi"]


def max_class_rate(mask, y):
    return max(float(np.mean(mask[y == k])) for k in np.unique(y))


def choose(Mv, yv, negs_v):
    th = {}
    # (a) not H&E: grid; constraint every class <=1% on val clean; maximise mean detection
    best = None
    for c in [0.01, 0.02, 0.05, 0.1, 0.15, 0.2, 0.3]:
        for h in np.round(np.arange(0.05, 0.96, 0.05), 2):
            t = {"not_he_c": c, "not_he_h": float(h)}
            if max_class_rate(flag_not_he(Mv, t), yv) > 0.01:
                continue
            det = np.mean([flag_not_he(negs_v[k], t).mean() for k in ("hue_GBR", "hue_BRG", "inverted")])
            if best is None or det > best[0] + 1e-12:
                best = (det, t)
    th.update(best[1])
    # grayscale: coloured_fraction < gc AND brightness < bm ; class constraint <=1% for the
    # union with the not-H&E rule
    bestg = None
    for gc in [0.005, 0.01, 0.02, 0.05]:
        for bm in range(100, 256, 5):
            t = dict(th, gray_c=gc, gray_bmax=float(bm))
            if max_class_rate(flag_not_he(Mv, t) | flag_gray(Mv, t), yv) > 0.01:
                continue
            det = flag_gray(negs_v["grayscale"], t).mean()
            if bestg is None or det > bestg[0] + 1e-12:
                bestg = (det, t)
    if bestg is not None and bestg[0] > 0:
        th.update(gray_c=bestg[1]["gray_c"], gray_bmax=bestg[1]["gray_bmax"])
    else:
        th.update(gray_c=None, gray_bmax=None)
    # (b) blur: 2nd percentile of val clean sharpness (<=2% flagged overall)
    th["blur_s"] = float(np.percentile(Mv["sharpness"], 2))
    # (b') variant: only coloured tissue; s chosen as 2nd pct among those tiles
    th["blur_min_coloured"] = 0.2
    sel = Mv["coloured_fraction"] >= 0.2
    th["blur_s2"] = float(np.percentile(Mv["sharpness"][sel], 2))
    # (b'') variant: skip tiles the model calls background; s = 2nd pct of val clean
    # sharpness among tiles whose predicted class is not background
    th["blur_s3"] = float(np.percentile(Mv["sharpness"][Mv["_pred"] != 1], 2))
    # (c) exposure: 0.5 / 99.5 percentiles of val brightness (<=1% total)
    th["b_lo"] = float(np.percentile(Mv["brightness"], 0.5))
    th["b_hi"] = float(np.percentile(Mv["brightness"], 99.5))
    return {k: (round(v, 4) if isinstance(v, float) else v) for k, v in th.items()}


RULES = {
    "not_he": flag_not_he, "grayscale_rule": flag_gray, "blurry": flag_blur,
    "blurry_coloured_only": flag_blur_coloured,
    "blurry_tissue_only": flag_blur_tissue, "too_dark": flag_dark, "washed_out": flag_washed,
}


def main():
    m = import_training_repo(APP.parent / "stain-shift-pathology")
    classes = list(m.CLASSES)
    xv, yv = m.load_split("val")
    xt, yt = m.load_split("test")
    net = load_model(m)
    negs_v = {k: chunked(f, xv)[0] for k, f in CONDITIONS.items()}
    negs_v["clean"], lv = chunked(CONDITIONS["clean"], xv, net)
    negs_v["clean"]["_pred"] = lv.argmax(1)
    negs_t, logits_t = {}, {}
    for k, f in CONDITIONS.items():
        negs_t[k], logits_t[k] = chunked(f, xt, net)
        negs_t[k]["_pred"] = logits_t[k].argmax(1)
    th = choose(negs_v["clean"], yv, negs_v)

    dist = {}
    for split, M, y in (("val", negs_v["clean"], yv), ("test", negs_t["clean"], yt)):
        dist[split] = {met: {"all": pct(v), **{classes[k]: pct(v[y == k]) for k in range(9)}}
                       for met, v in M.items() if not met.startswith('_')}
    dist["test_shifted"] = {cond: {met: pct(v) for met, v in M.items() if not met.startswith('_')}
                            for cond, M in negs_t.items() if cond != "clean"}

    test_rates = {}
    for rule, f in RULES.items():
        r = {cond: rate(f(M, th)) for cond, M in negs_t.items()}
        fc = f(negs_t["clean"], th)
        r["clean_per_class"] = {classes[k]: rate(fc[yt == k]) for k in range(9)}
        if rule.startswith("blurry"):
            for s in ("blur_s1", "blur_s2", "blur_s3"):
                fs = f(negs_t[s], th)
                r[s + "_per_class"] = {classes[k]: rate(fs[yt == k]) for k in range(9)}
        test_rates[rule] = r
    any_w = {cond: rate(np.any([f(M, th) for f in (flag_not_he, flag_gray, flag_blur, flag_dark,
                                                   flag_washed)], 0))
             for cond, M in negs_t.items()}
    test_rates["any_warning"] = any_w
    val_rates = {rule: {"clean": rate(f(negs_v["clean"], th)),
                        "clean_max_class": round(100 * max_class_rate(f(negs_v["clean"], th), yv), 2)}
                 for rule, f in RULES.items()}

    relevant = {"clean": [flag_not_he, flag_gray, flag_blur, flag_dark, flag_washed],
                "grayscale": [flag_not_he, flag_gray], "hue_GBR": [flag_not_he],
                "hue_BRG": [flag_not_he], "inverted": [flag_not_he],
                "blur_s1": [flag_blur], "blur_s2": [flag_blur], "blur_s3": [flag_blur],
                "dark_x0.35": [flag_dark], "washed_out_0.35": [flag_washed]}
    model_on = {}
    for cond, fs in relevant.items():
        lg = logits_t[cond]
        fl = np.any([f(negs_t[cond], th) for f in fs], 0)
        model_on[cond] = {"rules": [f.__name__ for f in fs],
                          "all": model_stats(lg, yt, np.ones(len(yt), bool)),
                          "flagged": model_stats(lg, yt, fl),
                          "not_flagged": model_stats(lg, yt, ~fl)}
        if cond.startswith("blur"):
            fl2 = flag_blur_coloured(negs_t[cond], th)
            model_on[cond]["flagged_coloured_only_rule"] = model_stats(lg, yt, fl2)
            model_on[cond]["not_flagged_coloured_only_rule"] = model_stats(lg, yt, ~fl2)
            fl3 = flag_blur_tissue(negs_t[cond], th)
            model_on[cond]["flagged_tissue_only_rule"] = model_stats(lg, yt, fl3)
            model_on[cond]["not_flagged_tissue_only_rule"] = model_stats(lg, yt, ~fl3)

    out = {
        "definitions": DEFINITIONS, "transforms": TRANSFORM_NOTES,
        "rules": {
            "not_he": "coloured_fraction >= not_he_c AND he_fraction < not_he_h",
            "grayscale_rule": "coloured_fraction < gray_c AND brightness < gray_bmax (null = no clean rule)",
            "blurry": "sharpness < blur_s",
            "blurry_coloured_only": "sharpness < blur_s2 AND coloured_fraction >= blur_min_coloured",
            "blurry_tissue_only": "sharpness < blur_s3 AND model argmax != background",
            "too_dark": "brightness < b_lo", "washed_out": "brightness > b_hi",
        },
        "thresholds": th, "chosen_on": "val",
        "selection": {"not_he": "grid c x h; every class <=1% on val clean; max mean detection of "
                                "hue_GBR/hue_BRG/inverted on val",
                      "grayscale_rule": "grid; union with not_he keeps every class <=1% on val clean",
                      "blur_s": "2nd percentile of val clean sharpness",
                      "blur_s2": "2nd percentile of val clean sharpness among tiles with "
                                 "coloured_fraction >= 0.2",
                      "blur_s3": "2nd pct of val clean sharpness among tiles the model does "
                                 "not predict as background",
                      "b_lo/b_hi": "0.5th / 99.5th percentile of val clean brightness"},
        "val_rates_pct": val_rates,
        "test_rates_pct": test_rates,
        "model_on_flagged": model_on,
        "model_rule": f"p = softmax(logits/{TEMP}); answer iff max p >= {THRESH}; "
                      "risk = wrong among answered",
        "n": {"val": int(len(yv)), "test": int(len(yt))},
        "distributions_percentiles": dist,
    }
    (APP / "results").mkdir(exist_ok=True)
    (APP / "results/quality_calibration.json").write_text(json.dumps(out, indent=1))
    print(json.dumps({"thresholds": th, "val": val_rates, "test": test_rates,
                      "model": model_on}, indent=1))


if __name__ == "__main__":
    main()
