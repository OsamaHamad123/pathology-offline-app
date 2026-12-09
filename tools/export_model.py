"""Export the PathMNIST SmallCNN to ONNX (fp32 + int8) for the Flutter app.

    python tools/export_model.py                                   # random weights (pipeline test)
    python tools/export_model.py --checkpoint ../stain-shift-pathology/checkpoints/cnn_robust_s0.pt \
        --temperature 0.85 --threshold 0.8978574 --calibrated --version 1.0.0

Writes, in one go:
  assets/model/pathology_cnn_fp32.onnx   float32 graph (BatchNorm folded into Conv)
  assets/model/pathology_cnn_int8.onnx   static int8 QDQ, calibrated on validation tiles
  assets/model/model_meta.json           everything the app needs to know about the model
  assets/samples/*.png                   test tiles the app offers as "samples"
  integration_test/parity_fixtures.g.dart  PyTorch logits the on-device parity test checks
  test/fixtures/preprocess_*.bin         float32 input tensors the Dart preprocessing must equal
  results/export_report.json             sizes, desktop latency, fp32/int8 agreement (measured)

The architecture is imported from the training repository (single source of
truth); nothing is copied. Swapping the model = re-running this script.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import platform
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import onnx
import onnxruntime as ort
import torch
from onnxruntime.quantization import (CalibrationDataReader, QuantFormat, QuantType,
                                      quantize_static)
from onnxruntime.quantization.shape_inference import quant_pre_process
from PIL import Image

APP = Path(__file__).resolve().parents[1]
INPUT_NAME, OUTPUT_NAME, CAM_NAME = "tile", "logits", "cam"
TILE = 64
N_SAMPLES = 12          # tiles bundled with the app (also the parity fixtures)
N_PREPROC_FIXTURES = 3  # full input tensors written for the Dart preprocessing test


def import_training_repo(path: Path):
    src = (path / "src").resolve()
    if not (src / "model.py").exists():
        sys.exit(f"Cannot find {src / 'model.py'}; pass --source-repo")
    sys.dont_write_bytecode = True  # never write __pycache__ into the training repo
    sys.path.insert(0, str(src))
    import model as m  # noqa: E402  (training repository's model.py)
    return m


def preprocess(tiles_uint8: np.ndarray) -> np.ndarray:
    """(N, 64, 64, 3) uint8 -> (N, 3, 64, 64) float32 in [-0.5, 0.5].
    Same arithmetic as model.to_input; the Dart Preprocessor must match it."""
    x = tiles_uint8.astype(np.float32) / np.float32(255.0) - np.float32(0.5)
    return np.ascontiguousarray(x.transpose(0, 3, 1, 2))


def softmax(z: np.ndarray, t: float = 1.0) -> np.ndarray:
    z = z / t
    z = z - z.max(axis=1, keepdims=True)
    e = np.exp(z)
    return e / e.sum(axis=1, keepdims=True)


class WithCam(torch.nn.Module):
    """SmallCNN plus its class activation maps (Zhou et al., 2016).

    The head is global average pooling then one linear layer, so applying
    that linear layer at every 8x8 position gives, per class, a map whose
    mean is exactly the logit. For this architecture it equals Grad-CAM.
    """

    def __init__(self, net):
        super().__init__()
        self.net = net
        lin = net.head[-1]
        self.cam = torch.nn.Conv2d(lin.in_features, lin.out_features, 1)
        with torch.no_grad():
            self.cam.weight.copy_(lin.weight[:, :, None, None])
            self.cam.bias.copy_(lin.bias)

    def forward(self, x):
        f = self.net.features(x)
        return self.net.head(f), self.cam(f)


class TileReader(CalibrationDataReader):
    def __init__(self, tiles: np.ndarray, batch: int = 32):
        self.batches = iter([preprocess(tiles[i:i + batch]) for i in range(0, len(tiles), batch)])

    def get_next(self):
        b = next(self.batches, None)
        return None if b is None else {INPUT_NAME: b}


def session(path: Path) -> ort.InferenceSession:
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 1   # phone-like: one core, stable timings
    return ort.InferenceSession(str(path), opts, providers=["CPUExecutionProvider"])


def run(sess: ort.InferenceSession, x: np.ndarray, batch: int = 256) -> np.ndarray:
    return np.concatenate([sess.run([OUTPUT_NAME], {INPUT_NAME: x[i:i + batch]})[0]
                           for i in range(0, len(x), batch)])


def latency_ms(sess: ort.InferenceSession, x1: np.ndarray, warmup: int = 20, reps: int = 300):
    for _ in range(warmup):
        sess.run([OUTPUT_NAME], {INPUT_NAME: x1})
    t = []
    for _ in range(reps):
        t0 = time.perf_counter()
        sess.run([OUTPUT_NAME], {INPUT_NAME: x1})
        t.append((time.perf_counter() - t0) * 1e3)
    return {"median": round(float(np.median(t)), 3), "p90": round(float(np.percentile(t, 90)), 3)}


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def write_dart_fixtures(names, logits, path: Path, tol: float):
    rows = ",\n".join(
        f"  ParityCase('{n}', [{', '.join(f'{v:.7g}' for v in row)}])"
        for n, row in zip(names, logits))
    path.write_text(
        "// GENERATED by tools/export_model.py. Do not edit by hand.\n"
        "// PyTorch fp32 logits for the bundled sample tiles.\n\n"
        "class ParityCase {\n  const ParityCase(this.asset, this.logits);\n"
        "  final String asset;\n  final List<double> logits;\n}\n\n"
        f"const double parityTolerance = {tol};\n\n"
        f"const List<ParityCase> parityCases = [\n{rows},\n];\n", encoding="utf-8")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source-repo", type=Path, default=APP.parent / "stain-shift-pathology")
    ap.add_argument("--checkpoint", type=Path, help="state_dict .pt; omit for random weights")
    ap.add_argument("--threshold", type=float, default=0.70,
                    help="abstain if max softmax < threshold (placeholder until calibrated)")
    ap.add_argument("--temperature", type=float, default=1.0,
                    help="p = softmax(logits / T) for display and abstention (fitted on validation)")
    ap.add_argument("--calibrated", action="store_true",
                    help="threshold and temperature were chosen on validation data")
    ap.add_argument("--version", default="0.1.0-random")
    ap.add_argument("--default-variant", choices=["fp32", "int8"], default="int8",
                    help="int8 measured 1.6-2.3x faster on a phone with identical top-1 (results/device_report.json)")
    ap.add_argument("--seed", type=int, default=0, help="seed for random weights")
    ap.add_argument("--n-calib", type=int, default=512, help="validation tiles for int8 calibration")
    ap.add_argument("--tolerance", type=float, default=1e-4, help="max |logit diff| ONNX fp32 vs PyTorch")
    args = ap.parse_args()

    m = import_training_repo(args.source_repo)
    torch.manual_seed(args.seed)
    net = m.SmallCNN(n_classes=len(m.CLASSES))
    if args.checkpoint:
        net.load_state_dict(torch.load(args.checkpoint, map_location="cpu", weights_only=True))
        source = args.checkpoint.name
    else:
        source = f"random-init(seed={args.seed})"
    net.eval()
    n_params = sum(p.numel() for p in net.parameters())

    out_dir = APP / "assets" / "model"
    out_dir.mkdir(parents=True, exist_ok=True)
    fp32 = out_dir / "pathology_cnn_fp32.onnx"
    int8 = out_dir / "pathology_cnn_int8.onnx"

    # 1) fp32 ONNX. Fixed batch of 1 keeps the graph simple for mobile; the
    #    desktop checks below use a dynamic-batch copy in memory.
    dummy = torch.zeros(1, 3, TILE, TILE)
    wrapped = WithCam(net).eval()
    with torch.no_grad():
        lg, cm = wrapped(torch.randn(4, 3, TILE, TILE) * 0.2)
    assert torch.allclose(cm.mean((2, 3)), lg, atol=1e-4), "CAM mean must equal the logits"
    cam_hw = int(cm.shape[-1])
    torch.onnx.export(wrapped, dummy, fp32, input_names=[INPUT_NAME],
                      output_names=[OUTPUT_NAME, CAM_NAME],
                      opset_version=17, do_constant_folding=True, dynamo=False,
                      dynamic_axes={INPUT_NAME: {0: "n"}, OUTPUT_NAME: {0: "n"},
                                    CAM_NAME: {0: "n"}})
    onnx.checker.check_model(onnx.load(fp32))

    # 2) int8: static QDQ (weights per-channel, activations per-tensor), calibrated
    #    on validation tiles (never the test split).
    val_x, _ = m.load_split("val")
    rng = np.random.default_rng(0)
    calib = val_x[rng.choice(len(val_x), args.n_calib, replace=False)]
    pre = out_dir / "_pre.onnx"
    quant_pre_process(str(fp32), str(pre))
    quantize_static(str(pre), str(int8), TileReader(calib), quant_format=QuantFormat.QDQ,
                    activation_type=QuantType.QUInt8, weight_type=QuantType.QInt8,
                    per_channel=True)
    pre.unlink()

    # 3) Parity and agreement on the full test split.
    test_x, test_y = m.load_split("test")
    x = preprocess(test_x)
    with torch.no_grad():
        ref = np.concatenate([net(torch.from_numpy(x[i:i + 512])).numpy()
                              for i in range(0, len(x), 512)])
    # Sanity: our numpy preprocessing equals the training code's to_input.
    to_in = m.to_input(torch.from_numpy(test_x[:64])).numpy()
    assert np.array_equal(to_in, x[:64]), "preprocess() drifted from model.to_input"

    s32, s8 = session(fp32), session(int8)
    out32, out8 = run(s32, x), run(s8, x)
    diff32 = float(np.abs(out32 - ref).max())
    assert diff32 <= args.tolerance, f"ONNX fp32 differs from PyTorch by {diff32}"
    p32, p8, pt = softmax(out32), softmax(out8), softmax(ref)
    top32, top8 = p32.argmax(1), p8.argmax(1)
    # Selective prediction on the test split, decided exactly as the app does.
    selective = {}
    for key, out in (("fp32", out32), ("int8", out8)):
        pp = softmax(out, args.temperature)
        answered = pp.max(1) >= args.threshold
        wrong = (pp.argmax(1) != test_y) & answered
        selective[key] = {"coverage": float(answered.mean()),
                          "risk": float(wrong.sum() / max(answered.sum(), 1))}

    # 4) Sample tiles for the app (one or two per class) + parity fixtures.
    samples_dir = APP / "assets" / "samples"
    samples_dir.mkdir(parents=True, exist_ok=True)
    for old in samples_dir.glob("*.png"):
        old.unlink()
    picks = []
    for c in range(len(m.CLASSES)):
        idx = np.flatnonzero(test_y == c)
        picks += list(rng.choice(idx, 2 if c < N_SAMPLES - len(m.CLASSES) else 1, replace=False))
    picks = picks[:N_SAMPLES]
    names = []
    for i in picks:
        name = f"{m.CLASSES[test_y[i]].replace(' ', '_')}_{i:04d}.png"
        Image.fromarray(test_x[i]).save(samples_dir / name)
        names.append(f"assets/samples/{name}")
    write_dart_fixtures(names, ref[picks], APP / "integration_test" / "parity_fixtures.g.dart",
                        args.tolerance)
    fx = APP / "test" / "fixtures"
    fx.mkdir(parents=True, exist_ok=True)
    for old in fx.glob("preprocess_*"):
        old.unlink()
    for k, i in enumerate(picks[:N_PREPROC_FIXTURES]):
        Image.fromarray(test_x[i]).save(fx / f"preprocess_{k}.png")
        x[i].astype("<f4").tofile(fx / f"preprocess_{k}.bin")

    # 5) Metadata the app reads at start-up.
    variants = {}
    for key, path in (("fp32", fp32), ("int8", int8)):
        variants[key] = {"file": f"assets/model/{path.name}", "bytes": path.stat().st_size,
                         "sha256": sha256(path)}
    meta = {
        "schema": 1,
        "name": "PathMNIST SmallCNN",
        "version": args.version,
        "source_checkpoint": source,
        "trained": bool(args.checkpoint),
        "parameters": n_params,
        "default_variant": args.default_variant,
        "variants": variants,
        "input": {"name": INPUT_NAME, "layout": "NCHW", "shape": [1, 3, TILE, TILE],
                  "dtype": "float32", "channel_order": "RGB"},
        "output": {"name": OUTPUT_NAME, "kind": "logits", "shape": [1, len(m.CLASSES)]},
        "cam_output": {"name": CAM_NAME, "kind": "class_activation_map",
                       "shape": [1, len(m.CLASSES), cam_hw, cam_hw],
                       "note": "mean over the map equals the logit"},
        "preprocessing": {"scale": 1 / 255, "offset": -0.5, "formula": "x = rgb / 255 - 0.5",
                          "stain_normalisation": "none"},
        "classes": m.CLASSES,
        "abstain": {"score": "max_softmax", "temperature": args.temperature,
                    "threshold": args.threshold, "calibrated": args.calibrated,
                    "test_coverage": selective[args.default_variant]["coverage"],
                    "test_risk": selective[args.default_variant]["risk"],
                    "note": ("temperature and threshold chosen on validation data "
                             "(stain-shift-pathology part 3); test_* measured by this export"
                             if args.calibrated else "placeholder, not calibrated")},
        "training_data": {"dataset": "PathMNIST (MedMNIST v2), 64x64", "licence": "CC BY 4.0",
                          "source": "NCT-CRC-HE-100K / CRC-VAL-HE-7K (Kather et al. 2019)"},
        "exported_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }
    (out_dir / "model_meta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")

    # 6) Report: every number here is measured in this run.
    x1 = x[:1]
    report = {
        "source_checkpoint": source,
        "test_tiles": int(len(x)),
        "parameters": n_params,
        "size_bytes": {"fp32": fp32.stat().st_size, "int8": int8.stat().st_size},
        "max_abs_logit_diff_vs_pytorch": {"onnx_fp32": diff32,
                                          "onnx_int8": float(np.abs(out8 - ref).max())},
        "max_abs_prob_diff_vs_pytorch": {"onnx_fp32": float(np.abs(p32 - pt).max()),
                                         "onnx_int8": float(np.abs(p8 - pt).max())},
        "top1_agreement_int8_vs_fp32": float((top32 == top8).mean()),
        "accuracy_vs_labels": {"fp32": float((top32 == test_y).mean()),
                               "int8": float((top8 == test_y).mean())},
        "selective_on_test": {"temperature": args.temperature, "threshold": args.threshold,
                              **selective},
        "desktop_latency_ms_batch1_1thread": {"fp32": latency_ms(s32, x1), "int8": latency_ms(s8, x1)},
        "machine": {"cpu": platform.processor(), "python": platform.python_version(),
                    "torch": torch.__version__, "onnxruntime": ort.__version__},
        "tolerance": args.tolerance,
    }
    res = APP / "results"
    res.mkdir(exist_ok=True)
    (res / "export_report.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
