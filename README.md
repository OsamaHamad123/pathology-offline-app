# Pathology Tiles — offline

**A compact pathology CNN running fully offline on an Android phone, and abstaining when it is not sure**

[![ci](https://github.com/OsamaHamad123/pathology-offline-app/actions/workflows/ci.yml/badge.svg)](https://github.com/OsamaHamad123/pathology-offline-app/actions/workflows/ci.yml)
![flutter](https://img.shields.io/badge/Flutter-3.47-02569B)
![runtime](https://img.shields.io/badge/ONNX%20Runtime-1.28%20(on%20device)-informational)
![offline](https://img.shields.io/badge/network-not%20required-success)
![licence](https://img.shields.io/badge/licence-MIT-lightgrey)

> **Research demo, not for diagnosis.** This app is not a medical device, has not been clinically validated, and must not be used to make any decision about a patient. The build in this repository ships **random weights**: it tests the pipeline, and its predictions are meaningless (the app says so on screen).

This is the third part of my study of reliable image classification under stain shift. [`stain-shift-pathology`](https://github.com/OsamaHamad123/stain-shift-pathology) trains a small CNN (0.29 M parameters) on 64×64 colorectal H&E tiles (PathMNIST) and measures what stain and scanner changes do to it. This app answers a practical question that follows from it: **can that model run on an ordinary phone, offline, with the same numbers as in PyTorch, and refuse to answer when its confidence is low?**

| | |
|---|---|
| ![Home](docs/screenshots/home.png) | ![Uncertain result](docs/screenshots/result_uncertain.png) |
| **Home**: model status, offline badge, disclaimer, camera/gallery and 12 sample tiles from the PathMNIST test set | **Selective prediction**: max softmax below the threshold, so the app abstains: *"Uncertain — refer to a pathologist"* |
| ![Choose a region](docs/screenshots/crop.png) | ![History](docs/screenshots/history.png) |
| **Choose a region**: pinch and drag; the default is the largest centred square, resized to 64×64 | **History**: stored on the device only, swipe to delete with undo |
| ![About](docs/screenshots/about.png) | ![Arabic, right to left](docs/screenshots/result_ar.png) |
| **About**: model card, placeholder threshold flagged as uncalibrated, fp32/int8 switch, data and limits | **Arabic** localisation, full right-to-left layout |

*Screenshots: Xiaomi 23117RA68G (MediaTek MT6789, Android 16), profile build, random-weight model. Every tile is "Uncertain" because an untrained network gives roughly 1/9 to each class.*

---

## Highlights

All numbers come from runs, saved in [`results/export_report.json`](results/export_report.json) (desktop) and [`results/device_report.json`](results/device_report.json) (phone).

- **Same numbers as PyTorch, on the phone.** On the device, the fp32 ONNX model reproduces the PyTorch logits of the 12 bundled test tiles to within **6.6e-9** (tolerance 1e-4). On the desktop, over all **7,180** PathMNIST test tiles, the gap is **7.5e-9**.
- **The app's preprocessing equals the training code's.** The Dart decode + preprocessing produces the exact float32 tensor of PyTorch's `to_input` (max difference ≤ 1e-6, checked on real test tiles in a unit test).
- **int8 is 3.7× smaller and 1.6–2.3× faster on the phone**, with no change in the predicted class:

  | | fp32 | int8 (static QDQ) |
  |---|---|---|
  | Model file | 1,156,062 B (1.1 MB) | 313,542 B (0.3 MB) |
  | Max \|logit − PyTorch\|, 7,180 test tiles (desktop) | 7.5e-9 | 2.9e-4 |
  | Top-1 agreement with fp32, 7,180 test tiles | — | 100% |
  | Phone latency, median per tile (5 app launches × 100 runs) | **16.6–17.5 ms** | **7.5–10.5 ms** |
  | Phone top-1 agreement with PyTorch, 12 tiles | 12/12 | 12/12 |

  Phone latency is the time of the full native call (tensor creation, ONNX Runtime CPU on 1 thread, reading the output through the platform channel), after one warm-up run. The spread between launches comes from CPU frequency scaling; the phone was on USB power. *Caveat:* these agreement figures are for **random weights**. They must be measured again with the trained checkpoint, and the export script does this automatically.
- **Selective prediction is built in, not bolted on.** The abstain threshold comes from `model_meta.json`, not from code. It is shown on the result, drawn as a line on every probability bar, and marked in the About screen as *placeholder, not yet calibrated* until it is chosen on validation data in part 3 of the study.
- **Clean architecture, tested.** 56 host tests (domain, data, Bloc, widgets, an end-to-end widget flow) plus an on-device integration test. `flutter analyze` is clean, and CI runs format, analyze and test on every push.

---

## How it works

```mermaid
flowchart LR
  subgraph Python["tools/export_model.py (desktop, once)"]
    PT["SmallCNN<br/>PyTorch .pt"] --> FP["ONNX fp32<br/>(BatchNorm folded)"]
    FP --> Q["int8 static QDQ<br/>calibrated on 512 val tiles"]
    FP & Q --> META["model_meta.json<br/>classes, input, preprocessing,<br/>threshold, sha256"]
    FP & Q --> CHK["parity + agreement<br/>on 7,180 test tiles"]
  end
  subgraph App["Flutter app (phone, offline)"]
    direction TB
    UI["presentation<br/>Cubits + pages"] --> UC["domain<br/>use cases, entities,<br/>repository interfaces"]
    DATA["data<br/>ONNX Runtime engine, meta loader,<br/>image codec, history store"] -.implements.-> UC
  end
  META & FP & Q -->|assets| DATA
```

**One classification:** photo → user frames a square → area-average resize to 64×64 RGB → `x = rgb/255 − 0.5`, NCHW → ONNX Runtime → 9 logits → softmax → `max p ≥ threshold` ? *class* : *"Uncertain — refer to a pathologist"* → saved to local history.

### Layers

| Layer | What lives there | Depends on |
|---|---|---|
| `domain/` | `RgbTile`, `Prediction`, `ModelInfo`, `CropRegion`; `ClassifierRepository`, `HistoryRepository`, `ImageRepository`; `Preprocessor` / `TileTransform`; use cases (`ClassifyTile`, `LoadModel`, …); softmax and the abstain rule | nothing (pure Dart) |
| `data/` | `OrtInferenceEngine` (flutter_onnxruntime), `ModelMeta` parser, `TileCodec` (crop, EXIF, resize), `ScaleShiftPreprocessor`, JSON history store with atomic writes | domain |
| `presentation/` | `ModelCubit`, `ClassifyCubit`, `HistoryCubit`, `LocaleCubit` (sealed, immutable states); pages and widgets | domain |
| `app/di.dart` | the composition root (get_it): the only file that names concrete classes; tests pass fakes here | all |

### Design choices

- **ONNX, not TFLite.** PyTorch exports ONNX directly. Getting to TFLite needs `ai-edge-torch` or `onnx2tf` plus TensorFlow, and neither supports Windows with Python 3.14, the setup this project runs on. The same `.onnx` file is verified in Python (onnxruntime) and run on the phone (onnxruntime-android 1.28 via `flutter_onnxruntime`).
- **Static int8, not dynamic.** Dynamic quantisation only quantises weights at load time, but in a CNN the convolutions on activations do most of the work. Static QDQ quantises both and is calibrated on validation tiles, never the test split.
- **Bloc (Cubit).** The flow is a small state machine (idle → picking → cropping → running → done/failed). Sealed state classes make every state explicit, and `bloc_test` tests transitions without a device.
- **Preprocessing has a seam for stain normalisation.** `Preprocessor` turns a tile into a tensor, and an ordered list of `TileTransform`s runs first. Adding Macenko or Reinhard normalisation means writing one `TileTransform` and adding it in `di.dart`. No per-channel mean/std is used, because that would itself be a colour normalisation, which is exactly what the companion study varies.
- **Privacy by construction.** The app's main manifest requests no network permission (the debug/profile manifests add `INTERNET` only for Flutter's tooling), history is a file in app-private storage, and nothing is uploaded.

---

## Run it

```bash
flutter pub get
flutter run --profile                    # Android device or emulator
flutter test                             # 56 host tests
flutter test integration_test/parity_test.dart -d <device>   # on-device parity + latency
```

The on-device test prints a `PARITY_REPORT {json}` line. When `flutter test` cannot install the APK, build it with `flutter build apk --profile -t integration_test/parity_test.dart`, install it, and read the line from `adb logcat -s flutter`. That is how [`results/device_report.json`](results/device_report.json) was produced.

### Swap in the trained model

```bash
python -m venv .venv && .venv/Scripts/pip install -r tools/requirements.txt
python tools/export_model.py \
    --checkpoint ../stain-shift-pathology/checkpoints/cnn_<arm>_s<seed>.pt \
    --threshold <chosen on validation> --version 1.0.0
```

One command re-exports both variants, `model_meta.json`, the sample tiles, the preprocessing fixtures, the on-device parity fixtures and the export report. The app reads everything else from `model_meta.json`, so no Dart code changes. The script fails if ONNX and PyTorch disagree by more than the tolerance.

---

## Honest limits

- **Untrained weights in this build.** Accuracy on the test set is 10.3%, which is chance for 9 classes, and every tile abstains at the 0.70 threshold. The pipeline is what is being demonstrated, not the model.
- **A phone photo is not a PathMNIST tile.** The network saw 64×64 tiles from whole-slide scans at one magnification. A photo of a glass slide through a microscope eyepiece, or of a screen, differs in colour, blur and scale. Expect the model to be wrong, or confidently wrong, on such inputs.
- **Confidence is not correctness.** Max-softmax is the simplest abstention score, and under stain shift it can stay high while accuracy drops. Measuring that is the point of part 3 of the companion study.
- **Phone numbers come from one device.** They cover one mid-range phone (MediaTek MT6789) and 12 tiles for the on-device parity check. The 7,180-tile agreement figures were measured on the desktop with the same ONNX files.
- **Android only.** The code has no Android-specific logic outside the plugin, but iOS has not been built or tested.

## Project layout

```
lib/
  app/            composition root (di.dart), theme, MaterialApp
  core/           Result<T> / Failure
  features/classifier/{domain,data,presentation}/
  l10n/           English + Arabic ARB files
assets/model/     pathology_cnn_{fp32,int8}.onnx, model_meta.json
assets/samples/   12 PathMNIST test tiles (CC BY 4.0)
tools/            export_model.py (PyTorch -> ONNX, int8, metadata, reports)
test/             unit + widget tests, preprocessing fixtures from PyTorch
integration_test/ on-device parity and latency
results/          export_report.json, device_report.json
```

## Data and credits

PathMNIST from MedMNIST v2 (Yang et al., *Scientific Data* 2023), CC BY 4.0, derived from NCT-CRC-HE-100K and CRC-VAL-HE-7K (Kather et al., *PLOS Medicine* 2019). Twelve test tiles are bundled as samples.

## Licence

MIT © 2026 Osama Shurrab
