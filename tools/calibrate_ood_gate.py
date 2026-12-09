"""Calibrate the app's input gate: refuse images that are not H&E tissue tiles.

    .venv/Scripts/python -B tools/calibrate_ood_gate.py

Three stages, cheapest first (the Dart port is lib/.../domain/services/input_gate.dart):

  1. colour   reject when the pixels are not H&E pink/purple (computed on the
              whole selected region; for a single tile that is the tile).
  2. exposure warn when a tile is far darker / brighter / blurrier than any
              training tile.
  3. model    out-of-distribution score from the 9 logits the app already
              gets (no change to the shipped model); warn above one
              threshold, reject above a stricter one.

Every threshold is chosen on data:
  * in-distribution: PathMNIST val (fit) and test (report),
  * "photo-like" in-distribution: the same tiles with random white balance,
    exposure, gamma, blur and noise; a phone photo of a real slide varies
    like this, so stage 1 may reject only a small share of them,
  * negatives (no downloads): CIFAR-10 (data_batch_1 = fit, test_batch =
    report), greyscale and colour-jittered CIFAR, and synthetic families
    (solid colours, gradients, noise, keyboards, text, screens, skin), drawn
    with a different seed for fit and report.

Writes results/ood_gate_eval.json, the generated Dart constants
lib/features/classifier/domain/services/input_gate_params.g.dart and the
numpy-vs-Dart parity fixtures test/fixtures/input_gate/.
"""
from __future__ import annotations

import itertools
import json
import pickle
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np  # noqa: E402
import onnxruntime as ort  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter, ImageFont  # noqa: E402

APP = Path(__file__).resolve().parents[1]
# The sibling repositories live next to the app (also when run from a git worktree).
RESEARCH = next(p for p in APP.parents if (p / "stain-shift-pathology").is_dir())
PATHMNIST = RESEARCH / "stain-shift-pathology/data/pathmnist/pathmnist_64.npz"   # read only
CIFAR = RESEARCH / "selective-prediction-cifar10/data/cifar-10-batches-py"       # read only
MODEL_DIR = APP / "assets/model"
OUT_JSON = APP / "results/ood_gate_eval.json"
OUT_DART = APP / "lib/features/classifier/domain/services/input_gate_params.g.dart"
FIX_DIR = APP / "test/fixtures/input_gate"
TILE = 64
N_SYN = 1000          # tiles per synthetic family and split
BG = 1                # index of the "background" class

# Budgets on the in-distribution *validation* tiles (fit split). The test
# split is only measured, never used to choose anything.
BUDGET_STAGE1_VAL = 0.002          # <= 0.2% of clean val tiles rejected by colour
BUDGET_STAGE1_PHOTO = 0.03         # <= 3% of photo-like val tiles rejected by colour
Q_DARK, Q_BRIGHT, Q_BLUR = 0.05, 99.95, 0.1   # stage-2 percentiles of val
Q_OOD_WARN, Q_OOD_REJECT = 99.5, 99.95        # stage-3 percentiles of val
BAND_QS = [(0.05, 99.95), (0.5, 99.5), (1.0, 99.0), (2.0, 98.0)]  # candidate hue bands

# Pixel definitions shared with Dart (keep in sync with input_gate.dart).
CHROMA_SAT = 0.15     # a pixel is "coloured" when (max-min)/max >= this
CHROMA_MIN_MAX = 40   # ... and max(R,G,B) >= this (very dark pixels have no reliable hue)
DARK_Y = 40.0         # a pixel is "very dark" when luma < this
DEFINITIONS = {
    "Y": "0.299*R + 0.587*G + 0.114*B (float64)",
    "magenta": "min(R,B) - G (integer); H&E pixels, even bare glass, have G below both R and B",
    "stain_fraction": "share of pixels with magenta >= stain_delta",
    "coloured": f"mx=max(R,G,B), mn=min(R,G,B); mx >= {CHROMA_MIN_MAX} and (mx-mn)/mx >= {CHROMA_SAT}",
    "hue": "HSV hue in degrees: mx==R: 60*(((G-B)/c) mod 6); mx==G: 60*((B-R)/c+2); else 60*((R-G)/c+4); c=mx-mn",
    "off_hue_fraction": "share of pixels that are coloured and whose hue is outside [hue_lo, hue_hi]",
    "dark_fraction": f"share of pixels with Y < {DARK_Y}",
    "brightness": "mean Y over the tile",
    "sharpness": "population variance of the 4-neighbour Laplacian of Y over interior pixels "
                 "(same as tools/calibrate_quality.py)",
}


# ------------------------------------------------------------------ data
def load_pathmnist():
    with np.load(PATHMNIST, allow_pickle=False) as d:
        return ({s: d[f"{s}_images"] for s in ("val", "test")},
                {s: d[f"{s}_labels"].ravel().astype(np.int64) for s in ("val", "test")})


def load_cifar(name: str) -> np.ndarray:
    with open(CIFAR / name, "rb") as f:
        b = pickle.load(f, encoding="bytes")  # local CIFAR-10 python batch (trusted, offline)
    x = b[b"data"].reshape(-1, 3, 32, 32).transpose(0, 2, 3, 1)
    # 32 -> 64: the app's area-average resize on an enlargement is pixel
    # replication (every 64-grid pixel covers a quarter of one source pixel).
    return np.ascontiguousarray(x.repeat(2, 1).repeat(2, 2))


def area_down(img: np.ndarray, size: int = TILE) -> np.ndarray:
    """(H, W, 3) -> (size, size, 3) by block averaging (H, W multiples of size)."""
    h, w, _ = img.shape
    f = h // size
    x = img.astype(np.float64).reshape(size, f, size, w // size, 3).mean((1, 3))
    return np.clip(np.rint(x), 0, 255).astype(np.uint8)


def u8(x):
    return np.clip(np.rint(x), 0, 255).astype(np.uint8)


# ------------------------------------------------------------------ photo-like ID shift
def photo_like(x: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """White balance (per-channel gain 0.85-1.15), exposure (0.8-1.2),
    gamma (0.8-1.25), optional blur, sensor noise (sigma 0-4)."""
    n = len(x)
    t = x.astype(np.float64) / 255.0
    gains = rng.uniform(0.85, 1.15, (n, 1, 1, 3))
    expo = rng.uniform(0.8, 1.2, (n, 1, 1, 1))
    gamma = rng.uniform(0.8, 1.25, (n, 1, 1, 1))
    t = np.clip(t * gains * expo, 0, 1) ** gamma
    out = t * 255.0 + rng.normal(0, 1, t.shape) * rng.uniform(0, 4, (n, 1, 1, 1))
    out = u8(out)
    blur = rng.random(n) < 0.3
    for i in np.where(blur)[0]:
        out[i] = np.asarray(Image.fromarray(out[i]).filter(ImageFilter.GaussianBlur(rng.uniform(0.5, 1.2))))
    return out


# ------------------------------------------------------------------ negatives
def cifar_gray(x):
    y = 0.299 * x[..., 0] + 0.587 * x[..., 1] + 0.114 * x[..., 2]
    return np.repeat(u8(y)[..., None], 3, -1)


def cifar_jitter(x, rng):
    out = np.empty_like(x)
    for i in range(len(x)):
        hsv = np.asarray(Image.fromarray(x[i]).convert("HSV")).astype(np.int32)
        hsv[..., 0] = (hsv[..., 0] + rng.integers(0, 256)) % 256
        hsv[..., 1] = np.clip(hsv[..., 1] * rng.uniform(0.5, 1.8), 0, 255)
        out[i] = np.asarray(Image.fromarray(hsv.astype(np.uint8), "HSV").convert("RGB"))
    return out


def wb(img, rng, lo=0.8, hi=1.2):
    """Random camera white balance + exposure on a float image."""
    return img * rng.uniform(lo, hi, 3) * rng.uniform(0.8, 1.2)


def syn_solid(rng):
    c = rng.uniform(0, 255, 3)
    return u8(np.ones((TILE, TILE, 3)) * c + rng.normal(0, 2, (TILE, TILE, 3)))


def syn_gradient(rng):
    a, b = rng.uniform(0, 255, 3), rng.uniform(0, 255, 3)
    th = rng.uniform(0, 2 * np.pi)
    yy, xx = np.mgrid[0:TILE, 0:TILE] / (TILE - 1)
    s = (np.cos(th) * xx + np.sin(th) * yy)
    s = (s - s.min()) / max(s.max() - s.min(), 1e-9)
    return u8(a + (b - a) * s[..., None] + rng.normal(0, 1.5, (TILE, TILE, 3)))


def syn_noise(rng):
    if rng.random() < 0.5:
        return rng.integers(0, 256, (TILE, TILE, 3), dtype=np.uint8)
    c = rng.uniform(30, 225, 3)
    return u8(c + rng.normal(0, rng.uniform(10, 60), (TILE, TILE, 3)))


_FONTS = {}


def font(size):
    if size not in _FONTS:
        _FONTS[size] = ImageFont.load_default(size=size)
    return _FONTS[size]


LETTERS = "QWERTYUIOPASDFGHJKLZXCVBNM1234567890"


def syn_keyboard(rng):
    """A camera photo of a computer keyboard, framed tightly or loosely."""
    S = 512
    dark = rng.random() < 0.6
    base = rng.uniform(10, 45) if dark else rng.uniform(170, 235)
    keyc = rng.uniform(25, 70) if dark else rng.uniform(200, 250)
    ink = rng.uniform(200, 250) if dark else rng.uniform(20, 70)
    im = Image.new("RGB", (S, S), (int(base),) * 3)
    d = ImageDraw.Draw(im)
    k = int(rng.uniform(40, 110))
    gap = max(3, k // 8)
    y = -int(rng.uniform(0, k))
    while y < S:
        x = -int(rng.uniform(0, k))
        while x < S:
            w = k * (1 if rng.random() < 0.85 else int(rng.integers(2, 4)))
            d.rounded_rectangle([x, y, x + w - gap, y + k - gap], radius=k // 8,
                                fill=(int(keyc),) * 3)
            d.text((x + k * 0.2, y + k * 0.15), LETTERS[rng.integers(len(LETTERS))],
                   fill=(int(ink),) * 3, font=font(max(10, int(k * 0.4))))
            x += w
        y += k
    if rng.random() < 0.3:   # RGB backlight on gaming keyboards
        tint = rng.uniform(0.5, 1.5, 3)
    else:
        tint = np.ones(3)
    im = im.filter(ImageFilter.GaussianBlur(rng.uniform(0, 3)))
    a = wb(np.asarray(im).astype(np.float64) * tint, rng)
    a = a + rng.normal(0, rng.uniform(1, 5), a.shape)
    return area_down(u8(a))


WORDS = ["the", "tissue", "sample", "report", "data", "image", "model", "of", "and", "slide",
         "a", "result", "patient", "page", "table", "figure", "notes", "in", "with", "for"]


def syn_text(rng):
    """Printed or handwritten-looking text on paper, photographed."""
    S = 512
    paper = rng.uniform(200, 255, 3) * np.array([1, 1, rng.uniform(0.85, 1)])
    im = Image.new("RGB", (S, S), tuple(int(v) for v in paper))
    d = ImageDraw.Draw(im)
    size = int(rng.uniform(14, 60))
    inkc = (int(rng.uniform(0, 60)), int(rng.uniform(0, 60)), int(rng.uniform(0, 90)))
    y = rng.uniform(-size, size)
    while y < S:
        line = " ".join(rng.choice(WORDS, 12))
        d.text((rng.uniform(-20, 20), y), line, fill=inkc, font=font(size))
        y += size * rng.uniform(1.2, 1.8)
    im = im.filter(ImageFilter.GaussianBlur(rng.uniform(0, 2)))
    a = wb(np.asarray(im).astype(np.float64), rng)
    return area_down(u8(a + rng.normal(0, 2, a.shape)))


PALETTE = [(33, 150, 243), (255, 255, 255), (245, 245, 245), (30, 30, 30), (76, 175, 80),
           (255, 193, 7), (244, 67, 54), (63, 81, 181), (0, 150, 136), (158, 158, 158)]


def syn_screen(rng):
    """A photo of a screen: flat UI blocks, text, a blue-ish cast, scan lines."""
    S = 512
    im = Image.new("RGB", (S, S), PALETTE[rng.integers(len(PALETTE))])
    d = ImageDraw.Draw(im)
    for _ in range(int(rng.integers(3, 12))):
        x0, y0 = rng.uniform(0, S, 2)
        w, h = rng.uniform(40, 300, 2)
        d.rectangle([x0, y0, x0 + w, y0 + h], fill=PALETTE[rng.integers(len(PALETTE))])
        d.text((x0 + 5, y0 + 5), " ".join(rng.choice(WORDS, 4)),
               fill=PALETTE[rng.integers(len(PALETTE))], font=font(int(rng.uniform(12, 30))))
    a = np.asarray(im).astype(np.float64)
    a[::4] *= rng.uniform(0.85, 1.0)                        # scan lines / moire
    a = wb(a * np.array([0.95, 1.0, rng.uniform(1.0, 1.15)]), rng)
    a = np.asarray(Image.fromarray(u8(a)).filter(ImageFilter.GaussianBlur(rng.uniform(0, 2))))
    return area_down(u8(a.astype(np.float64) + rng.normal(0, 2, a.shape)))


def syn_skin(rng):
    """Skin-like surfaces (a hand or face close up): R > G > B, smooth shading."""
    base = np.array([rng.uniform(120, 240), 0, 0])
    base[1] = base[0] * rng.uniform(0.6, 0.85)
    base[2] = base[1] * rng.uniform(0.7, 0.95)
    low = np.asarray(Image.fromarray(u8(rng.uniform(0, 255, (8, 8)))).resize((TILE, TILE), Image.BICUBIC))
    shade = 0.8 + 0.4 * low[..., None] / 255.0
    return u8(base * shade + rng.normal(0, 3, (TILE, TILE, 3)))


def syn_he_coloured(rng):
    """Honesty check: pink/purple blobs that are NOT tissue. The colour stage
    cannot reject these by design; reported so the README can say so."""
    S = 256
    im = Image.new("RGB", (S, S), (int(rng.uniform(220, 250)), int(rng.uniform(190, 220)), int(rng.uniform(220, 250))))
    d = ImageDraw.Draw(im)
    for _ in range(int(rng.integers(5, 40))):
        r = rng.uniform(5, 50)
        x, y = rng.uniform(0, S, 2)
        c = (int(rng.uniform(120, 230)), int(rng.uniform(40, 150)), int(rng.uniform(150, 230)))
        d.ellipse([x - r, y - r, x + r, y + r], fill=c)
    return area_down(np.asarray(im.filter(ImageFilter.GaussianBlur(rng.uniform(0, 3)))))


SYNTH = {"solid": syn_solid, "gradient": syn_gradient, "noise": syn_noise,
         "keyboard": syn_keyboard, "text": syn_text, "screen": syn_screen, "skin": syn_skin}
HONESTY = {"he_coloured_blobs": syn_he_coloured}


def make_negatives(split: str):
    rng = np.random.default_rng(1 if split == "fit" else 2)
    c = load_cifar("data_batch_1" if split == "fit" else "test_batch")
    neg = {"cifar10": c, "cifar10_gray": cifar_gray(c),
           "cifar10_colour_jitter": cifar_jitter(c[:2000], rng)}
    for k, f in {**SYNTH, **HONESTY}.items():
        neg[k] = np.stack([f(rng) for _ in range(N_SYN)])
    return neg


# ------------------------------------------------------------------ stats
def hue_deg(r, g, b, mx, mn):
    c = mx - mn
    cc = np.where(c > 0, c, 1.0)
    h = np.where(mx == r, np.mod((g - b) / cc, 6.0),
                 np.where(mx == g, (b - r) / cc + 2.0, (r - g) / cc + 4.0)) * 60.0
    return np.where(c > 0, h, 0.0)


def pixel_planes(x):
    t = x.astype(np.float64)
    r, g, b = t[..., 0], t[..., 1], t[..., 2]
    mx, mn = t.max(-1), t.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.where(mx > 0, mx, 1), 0.0)
    coloured = (mx >= CHROMA_MIN_MAX) & (sat >= CHROMA_SAT)
    y = 0.299 * r + 0.587 * g + 0.114 * b
    mag = np.minimum(x[..., 0].astype(np.int32), x[..., 2].astype(np.int32)) - x[..., 1].astype(np.int32)
    return {"hue": hue_deg(r, g, b, mx, mn), "coloured": coloured, "y": y, "mag": mag}


def in_band(h, lo, hi):
    return (h >= lo) & (h <= hi) if lo <= hi else (h >= lo) | (h <= hi)


def tile_stats(x, bands, deltas=(2, 4, 8), bs=2048):
    """Per-tile stage-1/2 statistics, chunked (off_hue_<i> for each candidate band)."""
    out = {f"stain_{d}": [] for d in deltas}
    out.update({f"off_hue_{i}": [] for i in range(len(bands))})
    out.update(dark=[], brightness=[], sharpness=[])
    for i in range(0, len(x), bs):
        p = pixel_planes(x[i:i + bs])
        n = p["y"][0].size
        for d in deltas:
            out[f"stain_{d}"].append((p["mag"] >= d).reshape(len(p["y"]), -1).sum(1) / n)
        for j, band in enumerate(bands):
            off = p["coloured"] & ~in_band(p["hue"], *band)
            out[f"off_hue_{j}"].append(off.reshape(len(off), -1).sum(1) / n)
        out["dark"].append((p["y"] < DARK_Y).reshape(len(off), -1).sum(1) / n)
        y = p["y"]
        out["brightness"].append(y.reshape(len(y), -1).mean(1))
        lap = (y[:, :-2, 1:-1] + y[:, 2:, 1:-1] + y[:, 1:-1, :-2] + y[:, 1:-1, 2:]
               - 4 * y[:, 1:-1, 1:-1])
        out["sharpness"].append(lap.reshape(len(y), -1).var(1))
    return {k: np.concatenate(v) for k, v in out.items()}


def hue_band(x, lo_q=0.05, hi_q=99.95):
    """Hue band of coloured val pixels (circular, centred on the H&E mode)."""
    hs = []
    for i in range(0, len(x), 2048):
        p = pixel_planes(x[i:i + 2048])
        hs.append(p["hue"][p["coloured"]])
    h = np.concatenate(hs)
    # rotate so the H&E mode (~300 deg) sits mid-range, then take percentiles
    centre = 300.0
    rel = np.mod(h - centre + 180.0, 360.0) - 180.0
    lo, hi = np.percentile(rel, [lo_q, hi_q])
    return (float(np.round(np.mod(centre + lo, 360.0), 2)), float(np.round(np.mod(centre + hi, 360.0), 2)))


# ------------------------------------------------------------------ model
def onnx_logits(variant: str, x: np.ndarray, bs=512) -> np.ndarray:
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 4
    s = ort.InferenceSession(str(MODEL_DIR / f"pathology_cnn_{variant}.onnx"), opts,
                             providers=["CPUExecutionProvider"])
    out = []
    for i in range(0, len(x), bs):
        t = x[i:i + bs].astype(np.float32) / np.float32(255.0) - np.float32(0.5)
        out.append(s.run(["logits"], {"tile": np.ascontiguousarray(t.transpose(0, 3, 1, 2))})[0])
    return np.concatenate(out).astype(np.float64)


def logsumexp(z):
    m = z.max(1, keepdims=True)
    return (m + np.log(np.exp(z - m).sum(1, keepdims=True)))[:, 0]


class Maha:
    """Class-conditional Gaussian on the 9 logits with one shared covariance
    (Lee et al. 2018, applied to the logit layer the app already has)."""

    def fit(self, z, y):
        self.mu = np.stack([z[y == k].mean(0) for k in range(z.shape[1])])
        r = z - self.mu[y]
        cov = r.T @ r / len(z) + 1e-6 * np.eye(z.shape[1])
        self.prec = np.linalg.inv(cov)
        return self

    def __call__(self, z):
        d = z[:, None, :] - self.mu[None]
        return np.einsum("nki,ij,nkj->nk", d, self.prec, d).min(1)


SCORES = {
    "energy": lambda z, m: -logsumexp(z),            # higher = more unusual
    "neg_max_logit": lambda z, m: -z.max(1),
    "neg_max_softmax_T0.85": lambda z, m: -np.exp(z / 0.85 - logsumexp(z / 0.85)[:, None]).max(1),
    "logit_mahalanobis": lambda z, m: m(z),
}


def auroc(pos, neg):
    """P(score(neg) > score(pos)) + 0.5 ties; neg = OOD (should score higher)."""
    s = np.concatenate([pos, neg])
    order = s.argsort(kind="mergesort")
    ranks = np.empty(len(s))
    ranks[order] = np.arange(1, len(s) + 1)
    # average ranks for ties
    _, inv, cnt = np.unique(s, return_inverse=True, return_counts=True)
    sums = np.bincount(inv, ranks)
    ranks = (sums / cnt)[inv]
    rn = ranks[len(pos):].sum()
    return float((rn - len(neg) * (len(neg) + 1) / 2) / (len(pos) * len(neg)))


# ------------------------------------------------------------------ rules
def stage1(S, th):
    stain = S[f"stain_{th['stain_delta']}"]
    return ((stain < th["min_stain_fraction"]) | (S[f"off_hue_{th['band']}"] > th["max_off_hue_fraction"])
            | (S["dark"] > th["max_dark_fraction"]))


def stage1_reasons(S, th):
    stain = S[f"stain_{th['stain_delta']}"]
    return {"too_little_pink_purple": stain < th["min_stain_fraction"],
            "other_colours": S[f"off_hue_{th['band']}"] > th["max_off_hue_fraction"],
            "mostly_very_dark": S["dark"] > th["max_dark_fraction"]}


def stage2(S, pred, th):
    blur = (S["sharpness"] < th["blur_sharpness"]) & (pred != BG)
    return {"too_dark": S["brightness"] < th["dark_brightness"],
            "too_bright": S["brightness"] > th["bright_brightness"],
            "blurred": blur}


def stage3(score, th):
    return {"warn": score > th["ood_warn"], "reject": score > th["ood_reject"]}


def decide(S, score, pred, th):
    """Final decision per tile: 2 = reject, 1 = warn, 0 = accept; plus stage."""
    s1 = stage1(S, th)
    s2 = np.any(list(stage2(S, pred, th).values()), 0)
    s3 = stage3(score, th)
    level = np.where(s1 | s3["reject"], 2, np.where(s2 | s3["warn"], 1, 0))
    stage = np.where(s1, 1, np.where(s3["reject"], 3, np.where(s2, 2, np.where(s3["warn"], 3, 0))))
    return level, stage


def choose_stage1(Sv, Sp, negs_fit):
    """Grid search: maximise mean rejection over the fit negative families,
    subject to the val and photo-like val budgets."""
    best = None
    fams = [k for k in negs_fit if k not in HONESTY]
    grid = itertools.product(
        range(len(BAND_QS)), (2, 4, 8),
        (0.0, 0.01, 0.02, 0.03, 0.05, 0.075, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5),
        (0.005, 0.01, 0.02, 0.03, 0.05, 0.075, 0.1, 0.15, 0.2, 0.3, 0.5),
        (0.05, 0.1, 0.15, 0.2, 0.3, 0.5, 0.75, 1.01))
    for band, delta, tp, to, td in grid:
        th = {"band": band, "stain_delta": delta, "min_stain_fraction": tp,
              "max_off_hue_fraction": to, "max_dark_fraction": td}
        rv, rp = stage1(Sv, th).mean(), stage1(Sp, th).mean()
        if rv > BUDGET_STAGE1_VAL or rp > BUDGET_STAGE1_PHOTO:
            continue
        det = float(np.mean([stage1(negs_fit[k], th).mean() for k in fams]))
        # ties: prefer the lower in-distribution rejection
        key = (round(det, 6), -rp, -rv)
        if best is None or key > best[0]:
            best = (key, th)
    if best is None:
        raise SystemExit("stage 1: no threshold meets the budgets")
    return best[1]


def pct(v):
    return round(100.0 * float(np.mean(v)), 3) if len(v) else None


# ------------------------------------------------------------------ main
def main():
    """--cache FILE keeps the slow part (rendering, stats, logits) between
    runs; the thresholds are then re-chosen from it in seconds."""
    cache = Path(sys.argv[sys.argv.index("--cache") + 1]) if "--cache" in sys.argv else None
    if cache is not None and cache.exists():
        with open(cache, "rb") as f:
            band, S, Z, Y, sets = pickle.load(f)  # our own cache file
    else:
        band, S, Z, Y, sets = compute()
        if cache is not None:
            small = {k: v[:8] for k, v in sets.items()}  # enough for the fixtures
            with open(cache, "wb") as f:
                pickle.dump((band, S, Z, Y, small), f)
    calibrate(band, S, Z, Y, sets)


def compute():
    X, Y = load_pathmnist()
    rng = np.random.default_rng(0)
    photo = {s: photo_like(X[s], rng) for s in ("val", "test")}
    print("negatives ...", flush=True)
    negs = {sp: make_negatives(sp) for sp in ("fit", "report")}

    # The hue band comes from the photo-like val tiles: clean PathMNIST is
    # stain-normalised, so its hues are narrower than a real slide's.
    band = [hue_band(photo["val"], lo, hi) for lo, hi in BAND_QS]
    print("hue bands", band, flush=True)

    # samples bundled with the app + demo mosaic tiles
    samples = sorted((APP / "assets/samples").glob("*.png"))
    xs = np.stack([np.asarray(Image.open(p).convert("RGB")) for p in samples])
    mosaic = np.asarray(Image.open(APP / "assets/demo/mosaic_6x6.png").convert("RGB"))
    g = mosaic.shape[0] // TILE
    xm = np.stack([mosaic[r * TILE:(r + 1) * TILE, c * TILE:(c + 1) * TILE]
                   for r in range(g) for c in range(g)])

    sets = {"id_val": X["val"], "id_test": X["test"], "photo_val": photo["val"],
            "photo_test": photo["test"], "app_samples": xs, "app_demo_mosaic": xm}
    for sp in ("fit", "report"):
        for k, v in negs[sp].items():
            sets[f"{sp}:{k}"] = v
    print("stats ...", flush=True)
    S = {k: tile_stats(v, band) for k, v in sets.items()}
    print("logits ...", flush=True)
    Z = {var: {k: onnx_logits(var, v) for k, v in sets.items()} for var in ("int8", "fp32")}
    return band, S, Z, Y, sets


def calibrate(band, S, Z, Y, sets):
    samples = sorted((APP / "assets/samples").glob("*.png"))
    # ---- stage 1 (colour)
    negs_fit = {k.split(":", 1)[1]: S[k] for k in S if k.startswith("fit:")}
    th = choose_stage1(S["id_val"], S["photo_val"], negs_fit)
    th["hue_lo"], th["hue_hi"] = band[th["band"]]
    th["hue_band_percentiles"] = list(BAND_QS[th["band"]])

    # ---- stage 2 (exposure / texture), percentiles of clean val
    zv = Z["int8"]["id_val"]
    pred_v = zv.argmax(1)
    th["dark_brightness"] = float(np.percentile(S["id_val"]["brightness"], Q_DARK))
    th["bright_brightness"] = float(np.percentile(S["id_val"]["brightness"], Q_BRIGHT))
    th["blur_sharpness"] = float(np.percentile(S["id_val"]["sharpness"][pred_v != BG], Q_BLUR))

    # ---- stage 3 (model OOD score): choose the score by AUROC on fit negatives
    # that stages 1-2 let through (that is what stage 3 is for).
    maha = {var: Maha().fit(Z[var]["id_val"], Y["val"]) for var in Z}
    auc = {}
    for name, f in SCORES.items():
        sv = f(zv, maha["int8"])
        per = {}
        for fam in negs_fit:
            if fam in HONESTY:
                continue
            k = f"fit:{fam}"
            z = Z["int8"][k]
            keep = ~stage1(S[k], th) & ~np.any(list(stage2(S[k], z.argmax(1), th).values()), 0)
            if keep.sum() >= 20:
                per[fam] = round(auroc(sv, f(z[keep], maha["int8"])), 4)
        auc[name] = {"per_family": per, "mean": round(float(np.mean(list(per.values()))), 4)}
    score_name = max(auc, key=lambda n: auc[n]["mean"])
    score_fn = SCORES[score_name]
    # thresholds: the more lenient of the two variants, so both stay in budget
    sv = {var: score_fn(Z[var]["id_val"], maha["int8"]) for var in Z}
    th["ood_score"] = score_name
    th["ood_warn"] = float(max(np.percentile(sv[v], Q_OOD_WARN) for v in sv))
    th["ood_reject"] = float(max(np.percentile(sv[v], Q_OOD_REJECT) for v in sv))

    # ---- evaluate everything
    evals = {}
    for var in ("int8", "fp32"):
        ev = {}
        for k in S:
            z = Z[var][k]
            pred = z.argmax(1)
            score = score_fn(z, maha["int8"])
            level, stage = decide(S[k], score, pred, th)
            r1 = stage1_reasons(S[k], th)
            r2 = stage2(S[k], pred, th)
            r3 = stage3(score, th)
            ev[k] = {
                "n": int(len(z)),
                "rejected_pct": pct(level == 2), "warned_pct": pct(level == 1),
                "gated_pct": pct(level >= 1),
                "by_stage_pct": {"1_colour_reject": pct(stage == 1),
                                 "2_exposure_warn": pct(stage == 2),
                                 "3_model_pct": pct(stage == 3),
                                 "3_model_reject": pct((stage == 3) & (level == 2)),
                                 "3_model_warn": pct((stage == 3) & (level == 1))},
                "stage_alone_pct": {**{f"1:{r}": pct(m) for r, m in r1.items()},
                                    **{f"2:{r}": pct(m) for r, m in r2.items()},
                                    "3:warn_or_reject": pct(r3["warn"]),
                                    "3:reject": pct(r3["reject"])},
            }
            if k in ("id_test", "id_val"):
                yy = Y[k.split("_")[1]]
                ev[k]["gated_per_class_pct"] = {str(c): pct(level[yy == c] >= 1) for c in range(9)}
            if k in ("app_samples", "app_demo_mosaic"):
                ev[k]["levels"] = level.tolist()
        evals[var] = ev

    # ---- generated Dart constants
    write_dart(th, maha["int8"])
    # ---- parity fixtures
    write_fixtures(sets, S, Z["int8"], maha["int8"], score_fn, th, samples)

    meta = json.loads((MODEL_DIR / "model_meta.json").read_text())
    out = {
        "what": "Input gate: refuse images that are not H&E tissue tiles before showing a class",
        "definitions": DEFINITIONS,
        "thresholds": th,
        "selection": {
            "stage1": f"grid search over stain_delta, min_stain_fraction, max_off_hue_fraction, "
                      f"max_dark_fraction; maximise mean rejection of the fit negative families "
                      f"(honesty families excluded) subject to <= {100 * BUDGET_STAGE1_VAL}% of clean val "
                      f"and <= {100 * BUDGET_STAGE1_PHOTO}% of photo-like val tiles rejected",
            "hue_band": "chosen in the stage-1 grid among the (lo, hi) percentiles BAND_QS of the hue of coloured pixels of the photo-like val tiles "
                        "(circular around 300 deg)",
            "stage2": f"dark / bright = {Q_DARK} / {Q_BRIGHT} percentile of clean val brightness; "
                      f"blur = {Q_BLUR} percentile of val sharpness among tiles not predicted background "
                      "(blur is not checked when the model says background)",
            "stage3": f"score with the best mean AUROC on fit negatives that pass stages 1-2; warn / reject "
                      f"above its {Q_OOD_WARN} / {Q_OOD_REJECT} percentile on clean val (the larger of the "
                      f"int8 and fp32 values)",
            "decision": "reject if stage 1 fails or stage-3 score > ood_reject; warn if a stage-2 check "
                        "fails or stage-3 score > ood_warn; otherwise accept",
        },
        "stage3_auroc_fit_negatives_int8": auc,
        "logit_gaussian": {"means": maha["int8"].mu.tolist(), "precision": maha["int8"].prec.tolist(),
                           "fit_on": "int8 logits of PathMNIST val, true labels"},
        "model": {"version": meta["version"],
                  "sha256": {v: meta["variants"][v]["sha256"] for v in ("fp32", "int8")}},
        "data": {"in_distribution": "PathMNIST 64x64 val (fit) / test (report)",
                 "photo_like": "same tiles, white balance gain 0.85-1.15 per channel, exposure 0.8-1.2, "
                               "gamma 0.8-1.25, 30% Gaussian blur sigma 0.5-1.2, noise sigma 0-4",
                 "negatives_fit": "CIFAR-10 data_batch_1 (10,000) + synthetic families, seed 1",
                 "negatives_report": "CIFAR-10 test_batch (10,000) + synthetic families, seed 2",
                 "cifar_resize": "32 -> 64 by pixel replication (= area-average on enlargement)",
                 "synthetic_resize": "rendered at 512 or 256 px, block-averaged to 64 (area averaging)",
                 "synthetic_families": {k: (f.__doc__ or "").strip() for k, f in {**SYNTH, **HONESTY}.items()},
                 "honesty_families": list(HONESTY)},
        "eval": evals,
    }
    OUT_JSON.parent.mkdir(exist_ok=True)
    OUT_JSON.write_text(json.dumps(out, indent=1), newline="\n")
    summary = {k: {"rejected": v["rejected_pct"], "warned": v["warned_pct"],
                   "gated": v["gated_pct"], "stages": v["by_stage_pct"]}
               for k, v in evals["int8"].items() if not k.startswith("fit:")}
    print(json.dumps({"thresholds": th, "auroc": {k: v["mean"] for k, v in auc.items()},
                      "int8": summary,
                      "fp32_gated": {k: v["gated_pct"] for k, v in evals["fp32"].items()
                                     if not k.startswith("fit:")}}, indent=1))


def write_dart(th, maha):
    def arr(v):
        return "[" + ", ".join(repr(float(x)) for x in v) + "]"
    meta = json.loads((MODEL_DIR / "model_meta.json").read_text())
    lines = [
        "// GENERATED by tools/calibrate_ood_gate.py. Do not edit by hand.",
        "// Thresholds chosen on PathMNIST val; rates in results/ood_gate_eval.json.",
        "",
        "abstract final class InputGateParams {",
        f"  static const modelVersion = '{meta['version']}';",
        f"  static const modelSha256 = <String>['{meta['variants']['fp32']['sha256']}', "
        f"'{meta['variants']['int8']['sha256']}'];",
        f"  static const stainDelta = {th['stain_delta']};",
        f"  static const minStainFraction = {th['min_stain_fraction']!r};",
        f"  static const maxOffHueFraction = {th['max_off_hue_fraction']!r};",
        f"  static const maxDarkFraction = {th['max_dark_fraction']!r};",
        f"  static const hueLo = {th['hue_lo']!r};",
        f"  static const hueHi = {th['hue_hi']!r};",
        f"  static const chromaSat = {CHROMA_SAT!r};",
        f"  static const chromaMinMax = {CHROMA_MIN_MAX};",
        f"  static const darkLuma = {DARK_Y!r};",
        f"  static const darkBrightness = {th['dark_brightness']!r};",
        f"  static const brightBrightness = {th['bright_brightness']!r};",
        f"  static const blurSharpness = {th['blur_sharpness']!r};",
        f"  static const oodScore = '{th['ood_score']}';",
        f"  static const oodWarn = {th['ood_warn']!r};",
        f"  static const oodReject = {th['ood_reject']!r};",
        "",
        "  /// Per-class mean of the logits on val (class-conditional Gaussian).",
        "  static const logitMeans = <List<double>>[",
        *[f"    {arr(m)}," for m in maha.mu],
        "  ];",
        "",
        "  /// Inverse of the shared covariance of the logits.",
        "  static const logitPrecision = <List<double>>[",
        *[f"    {arr(m)}," for m in maha.prec],
        "  ];",
        "}",
        "",
    ]
    OUT_DART.write_text("\n".join(lines), encoding="utf-8", newline="\n")


def write_fixtures(sets, S, Z, maha, score_fn, th, samples):
    """A few tiles of each kind, their stats, logits and the expected decision."""
    FIX_DIR.mkdir(parents=True, exist_ok=True)
    for old in FIX_DIR.glob("*.png"):
        old.unlink()
    picks = [("id_test", range(0, 6)), ("photo_test", range(0, 3)),
             ("report:cifar10", range(0, 5)), ("report:cifar10_gray", range(0, 2)),
             ("report:keyboard", range(0, 4)), ("report:text", range(0, 2)),
             ("report:screen", range(0, 2)), ("report:skin", range(0, 2)),
             ("report:solid", range(0, 2)), ("report:he_coloured_blobs", range(0, 2)),
             ("app_samples", range(0, 3))]
    cases = []
    for k, idx in picks:
        x, z = sets[k], Z[k]
        sc = score_fn(z, maha)
        level, stage = decide(S[k], sc, z.argmax(1), th)
        for i in idx:
            name = f"{k.replace(':', '_')}_{i}.png"
            Image.fromarray(x[i]).save(FIX_DIR / name)
            cases.append({
                "file": name,
                "logits": [float(v) for v in z[i]],
                "stats": {f: float(S[k][f][i]) for f in
                          (f"stain_{th['stain_delta']}", f"off_hue_{th['band']}", "dark", "brightness", "sharpness")},
                "score": float(sc[i]),
                "level": ["accept", "warn", "reject"][int(level[i])],
                "stage": int(stage[i]),
            })
    (FIX_DIR / "cases.json").write_text(json.dumps({"stain_key": f"stain_{th['stain_delta']}",
                                                    "off_hue_key": f"off_hue_{th['band']}",
                                                    "cases": cases}, indent=1), newline="\n")
    print("fixtures:", len(cases), {c["level"] for c in cases})


if __name__ == "__main__":
    main()
