# Pathology Tiles — offline

**A compact pathology CNN running fully offline on an Android phone, and abstaining when it is not sure**

[![ci](https://github.com/OsamaHamad123/pathology-offline-app/actions/workflows/ci.yml/badge.svg)](https://github.com/OsamaHamad123/pathology-offline-app/actions/workflows/ci.yml)
![flutter](https://img.shields.io/badge/Flutter-3.47-02569B)
![runtime](https://img.shields.io/badge/ONNX%20Runtime-1.28%20(on%20device)-informational)
![offline](https://img.shields.io/badge/network-not%20required-success)
![licence](https://img.shields.io/badge/licence-MIT-lightgrey)

> **Research demo, not for diagnosis.** This app is not a medical device, has not been clinically validated, and must not be used to make any decision about a patient. The model was trained on PathMNIST tiles only; on anything else it can be wrong, including when it sounds confident.

This is the third part of my study of reliable image classification under stain shift. [`stain-shift-pathology`](https://github.com/OsamaHamad123/stain-shift-pathology) trains a small CNN (0.29 M parameters) on 64×64 colorectal H&E tiles (PathMNIST) and measures what stain and scanner changes do to it. This app answers a practical question that follows from it: **can that model run on an ordinary phone, offline, with the same numbers as in PyTorch, and refuse to answer when its confidence is low?**

<p align="center"><img src="docs/icon.png" width="96" alt="App icon: a round H&E tissue tile under a 3×3 grid"></p>

| | | |
|---|---|---|
| ![Home](docs/screenshots/home.png) | ![Tissue map, model](docs/screenshots/map_model.png) | ![Tissue map, true labels](docs/screenshots/map_truth.png) |
| **Home**: model status, offline badge, disclaimer, camera/gallery, the tissue-map demo and 12 test tiles with their true labels | **Tissue map, model**: a 6×6 mosaic of real test tiles. 23 tiles are classified; the 13 hatched ones are *uncertain*, mostly smooth muscle and stroma, which the model confuses | **Same map, true labels**: on the 23 confident tiles the model agrees with the truth 95.7% of the time (22 of 23) |
| ![Confident result](docs/screenshots/result_confident.png) | ![Uncertain tile](docs/screenshots/map_cell.png) | ![Choose a region](docs/screenshots/crop_map.png) |
| **A confident answer**: the gauge is past the threshold tick (89.8%), top three classes below | **An abstention**: smooth muscle 64.6% against stroma 33.3%, below the threshold, so *"Uncertain — refer to a pathologist"* | **Choose a region**: one tile, or a 4×4 / 6×6 / 8×8 map of the framed square |
| ![Introduction, Arabic](docs/screenshots/onboarding_ar.png) | ![Tissue map, Arabic](docs/screenshots/map_ar.png) | ![About: model and threshold](docs/screenshots/about_model.png) |
| **Introduction** (shown once): it cannot be finished without acknowledging that the app is not for diagnosis | **Arabic**, full right-to-left layout | **About**: temperature, threshold, the measured test-set numbers and what they do not promise |

| ![Evidence map](docs/screenshots/evidence_map_ar.png) | ![Uncertain map tile with its evidence](docs/screenshots/uncertain_cell_ar.png) | ![Model and truth side by side](docs/screenshots/map_compare_ar.png) |
| **Where the evidence came from**: yellow and green areas pushed the model toward the class; clear areas did little | **A map tile it would not call**: stroma 88.9% against the 89.8% threshold (true label: stroma), with the map of its evidence | **Compare**: model on the left of the line, true labels on the right, class codes on every tile |
| ![Tissue atlas](docs/screenshots/atlas_ar.png) | ![Shareable report](docs/screenshots/report_ar.png) | ![Saved map](docs/screenshots/saved_map_ar.png) |
| **Atlas**: four validation tiles per class, and how the model does on that class in the test set | **Report**: one page, made on the phone, shared as a PNG only if the user sends it | **Saved map** from the history, drawn over the tiles the model saw |

*These screenshots show the previous design; the current look is in the golden images under [`test/goldens/images`](test/goldens/images). Screenshots: Xiaomi 23117RA68G (MediaTek MT6789, Android 16), trained model `cnn_robust_s0` (int8). The first three rows are from earlier builds (profile); the last two rows are from the release build with model v1.1.0.*

---

## Highlights

All numbers come from runs, saved in [`results/export_report.json`](results/export_report.json) (desktop) and [`results/device_report.json`](results/device_report.json) (phone).

- **The model.** `cnn_robust_s0.pt` from the companion study [stain-shift-pathology](../stain-shift-pathology) (commit `f874abe`): the same SmallCNN, trained with stain-colour, blur and JPEG augmentation, which was the best arm in 12 of 13 test conditions there. In this export it gets **95.6%** of the 7,180 PathMNIST test tiles right, in fp32 and in int8.
- **Same numbers as PyTorch, on the phone.** On the device, the fp32 ONNX model reproduces the PyTorch logits of the 12 bundled test tiles to within **5.4e-6** (tolerance 1e-4) and takes the same answer-or-abstain decision on all 12. On the desktop, over all **7,180** test tiles, the gap is **9.5e-6**.
- **The app's preprocessing equals the training code's.** The Dart decode + preprocessing produces the exact float32 tensor of PyTorch's `to_input` (max difference ≤ 1e-6, checked on real test tiles in a unit test).
- **int8 is 3.7× smaller and 1.05–2.2× faster on the phone**, and almost always predicts the same class:

  | | fp32 | int8 (static QDQ) |
  |---|---|---|
  | Model file | 1,161,744 B (1.1 MB) | 315,975 B (0.3 MB) |
  | Test accuracy, 7,180 tiles (desktop) | 95.6% | 95.6% |
  | Max \|logit − PyTorch\|, 7,180 test tiles (desktop) | 9.5e-6 | 5.7 (worst tile) |
  | Top-1 agreement with fp32, 7,180 test tiles | — | 99.86% (10 tiles differ) |
  | Phone latency, median per tile (5 app launches × 100 runs) | **18.2–19.3 ms** | **8.4–18.4 ms** |
  | Phone, 12 tiles: top-1 / abstain decision same as PyTorch | 12/12 / 12/12 | 12/12 / 12/12 (max logit gap 0.23) |

  Phone latency is the time of the full native call (tensor creation, ONNX Runtime CPU on 1 thread, reading the output through the platform channel), after one warm-up run. Since v1.1.0 each run also reads the evidence-map output; before it, the same phone measured 16.8–17.6 ms (fp32) and 7.2–15.8 ms (int8). The spread between launches comes from CPU frequency scaling; the phone was on USB power, screen on.
- **Tissue map.** Frame a square and the app splits it into 4×4, 6×6 or 8×8 tiles, classifies each one with exactly the single-tile pipeline, and paints the result over the photo as it goes. On the phone (release build, int8), a 6×6 map took **410.5–495.8 ms** in five runs (**11.4–13.8 ms per tile**, including decoding, cropping and the platform channel). The bundled demo is a mosaic of 36 real test tiles with known labels, so the map can be compared with the truth; the app says it is a mosaic, not a slide.
- **Selective prediction is built in, not bolted on.** The app shows p = softmax(logits / T) with **T = 0.85**, and answers only when the top p is at least **0.898**; otherwise it says *"Uncertain — refer to a pathologist"*. Both numbers were chosen on validation tiles in part 3 of the study (target: 0.5% error on validation) and live in `model_meta.json`, not in code. Honest numbers, because validation is not the real world:

  | Where | Answered | Wrong among answered |
  |---|---|---|
  | PathMNIST test set, this export (int8) | 90.0% | 1.3% |
  | Mild/medium stain, blur, JPEG or noise shift (study, seed 0) | 74–89% | 1.0–2.7% |
  | Severe shift (study, seed 0) | 54–75% | 4.4–14.1% |

  The About screen shows the test-set line and says the error is higher on new sources and never zero.
- **A real bug found on the phone: stale model copies.** `flutter_onnxruntime`'s `createSessionFromAsset` copies the model to the cache folder and reuses any file with the same name. After the switch to the trained model, the phone kept running an old int8 file of the same name: 1 of 12 tiles agreed with PyTorch. The desktop never showed it. The app now copies each model to a file named after its sha256 from `model_meta.json`, so an updated model is always the one that runs (unit-tested; the 12/12 above is after the fix).
- **Where the evidence came from.** The exported model has a second output: the class activation map of every class (8×8; its mean is exactly the class logit, checked at export). For this network (global average pooling, then one linear layer) that is the same map Grad-CAM gives. The result screen draws it over the tile, for the top two classes when the model abstains. It shows where the model looked, not where a lesion is, and the app says so.
- **Warnings before trust.** Before the result, the app checks the tile itself: not H&E colours, greyscale, blurry, too dark, washed out. Thresholds were chosen on validation tiles ([`tools/calibrate_quality.py`](tools/calibrate_quality.py)); measured on the 7,180 test tiles ([`results/quality_calibration.json`](results/quality_calibration.json)):

  | Warning | Clean test tiles flagged | Shifted test tiles flagged |
  |---|---|---|
  | Not H&E colours | 0.00% | channel-swapped 99.2–100%, inverted 100% |
  | Greyscale | 0.00% | greyscale 98.9% |
  | Blurry (not reported when the model says background) | 0.65% | Gaussian blur σ=1: 87.5%, σ=2: 74.0%, σ=3: 24.8% |
  | Too dark / washed out | 0.21% / 0.43% | darkened: 99.6% / brightened: 26.2% |

  These warnings stay on results the input gate accepts (see [Input validation](#input-validation)); on their own they never hide a result. They are weak where it matters most: strong blur makes the model call tiles background, which silences the blur warning, and the washed-out check catches only the milder brightened tiles.
- **Why it is unsure, and what the classes look like.** When the model abstains, it says between which two classes it was torn, with both probabilities, and links to a side-by-side of real examples. An atlas tab shows the nine classes with four validation tiles each and, per class, the test-set recall and the class it is most often mistaken for (stroma: 71.5% recall, taken for smooth muscle 18.5% of the time; built by [`tools/make_atlas.py`](tools/make_atlas.py)).
- **Map tools.** Pinch to zoom, a slider that compares the model with the true labels on the demo mosaic, the share of the area per class, tap a class to highlight its tiles, optional class codes (ADI, TUM, …) so the map does not depend on colour, and every cell labelled for screen readers. Maps can be saved to the history.
- **Share and history.** A one-page report (tile, evidence map, verdict, top 3, threshold, model version, disclaimer) is shared as a PNG through the system share sheet; it is made on the phone and leaves it only if the user sends it. The history can be searched by class, filtered to answered or uncertain results, and summarised (counts only: user photos have no true labels).
- **Live mode (not yet verified on a device).** Point the phone at a microscope eyepiece or a slide on a screen and the app classifies the centre square of the camera image continuously: CameraX YUV420 frames → the centre square in RGB (pure Dart, unit-tested against hand-computed BT.601 values) → the same area-average resize to 64×64 as a framed photo (a test checks the two give identical bytes) → the same model. One frame is processed at a time and frames arriving meanwhile are dropped; the label is an exponential moving average over about five frames so it does not flicker, and the usual threshold, *uncertain* state and quality warnings apply. The screen shows the frames per second and per-frame time measured on the phone itself. A capture freezes the frame and opens the normal result page for it. Written and tested on the desktop with a fake camera only: its speed on a phone has not been measured.
- **Offline by construction.** The release build removes the `INTERNET` permission; `aapt2 dump permissions` on the release APK lists none, and the release workflow fails if one appears. With Live mode, `aapt2 dump permissions` on the release arm64 APK lists `CAMERA` and nothing else that touches data or the network. The microphone and storage permissions that the camera and photo plugins would add are removed in the manifest.
- **Measured, then not adopted.** Averaging 8 flipped/rotated views (test-time augmentation) raised test accuracy by 0.2 points (95.6% → 95.8%) and changed it by −0.02 to +1.6 points under the 12 shifts, for 8× the compute; at the app's threshold, at most one answered tile per condition had fewer than 8 of 8 views agree, so it added little beyond the threshold ([`results/tta_report.json`](results/tta_report.json)). Batching tiles for the map: on the desktop CPU (1 thread), a batch of 8 took 9.4× one tile, so no gain; not measured on the phone. Stain normalisation (Reinhard or Macenko) before the model cut clean accuracy from 95.6% to 84.8–86.2% and helped only under the most severe stain shift ([details](#stain-normalisation-measured-not-adopted)).
- **Clean architecture, tested.** 255 host tests (domain, data, Bloc, widgets, two end-to-end widget flows) and 85 golden screenshot tests plus an on-device integration test. `flutter analyze` is clean, and CI runs format, analyze and test on every push.

---

## Input validation

A phone photo of a computer keyboard was once classified as *adipose 48%*. The model always answers with one of its nine classes, so the app now checks that the picture is an H&E tissue image **before** it shows any class ([`input_gate.dart`](lib/features/classifier/domain/services/input_gate.dart)). Three stages, cheapest first:

1. **Colour** (whole selected region, before the model runs): H&E pixels, bare glass included, have green below both red and blue. The region is refused if too few pixels are pink/purple, too many have other hues (greens, yellows, blues), or too much of it is nearly black.
2. **Exposure and texture**: far darker, brighter or blurrier than any training tile.
3. **The model's own view**: the smallest Mahalanobis distance of the 9 logits to the class means of the validation tiles (class-conditional Gaussian, one shared covariance). No change to the shipped model. On the fit negatives it separated better (mean AUROC 0.849) than the energy score (0.833), the max logit (0.835) or the max softmax (0.812).

A **reject** (stage 1, or a very high stage-3 score) shows no class, no probability, and saves nothing to the history: *"This doesn't look like an H&E tissue image"*, the reason, and tips. A **warning** (stage 2, or a high stage-3 score) holds the class back too, but offers *"Classify anyway (research)"*. In a tissue map, refused tiles are drawn as **not tissue** (slate, crossed out; counted apart from *uncertain*), and the whole map is refused if the region fails stage 1 or more than half of its tiles are not tissue.

Every threshold was chosen on data by [`tools/calibrate_ood_gate.py`](tools/calibrate_ood_gate.py): PathMNIST validation tiles for fitting, test tiles for reporting; CIFAR-10 `data_batch_1` and synthetic images (seed 1) as fit negatives, CIFAR-10 `test_batch` and new synthetic images (seed 2) for reporting. Stage 1 may refuse at most 0.2% of clean and 3% of *photo-like* validation tiles (the same tiles with random white balance, exposure, gamma, mild blur and noise, a stand-in for a photographed slide). Measured with the default int8 model ([`results/ood_gate_eval.json`](results/ood_gate_eval.json)):

| Input (report split) | Refused | Held back (warning) | Total not shown |
|---|---|---|---|
| PathMNIST test, 7,180 tiles | 0.32% | 0.56% | **0.88%** (fp32: 0.57%) |
| Photo-like PathMNIST test | 3.04% | 13.93% | 16.96% |
| 12 bundled samples / 36 demo-map tiles | 0 / 0 | 0 / 0 | 0 / 0 |
| CIFAR-10 test (natural photos, 10,000) | 93.1% | 1.0% | 94.1% |
| CIFAR-10 in greyscale | 100% | 0% | 100% |
| CIFAR-10, random hue and saturation | 75.0% | 4.2% | 79.2% |
| Keyboard photos (synthetic) | 87.1% | 5.5% | 92.6% |
| Printed text / screens (synthetic) | 77.0% / 89.9% | 7.1% / 0.7% | 84.1% / 90.6% |
| Skin close-ups (synthetic) | 100% | 0% | 100% |
| Solid colours / gradients / noise | 68.2% / 68.7% / 85.2% | 19.4% / 6.6% / 4.5% | 87.6% / 75.3% / 89.7% |
| Pink/purple blobs that are not tissue (synthetic) | **0%** | 43.9% | 43.9% |

What it does **not** catch, honestly:

- **Anything H&E-coloured.** Pink and purple shapes that are not tissue pass the colour stage by design (0% refused); only the model stage holds back some of them. Other stains were not tested: one that is also pink or purple would likely pass.
- **Real phone photos of slides were not available.** The photo-like set is a simulation. On it, 3.0% of tiles are refused on colour and 13.9% are held back, mostly as blurred (9.4% on the blur check alone), so expect "Classify anyway" on soft photos.
- **Not evenly spread over classes.** On the test set, normal mucosa tiles are held back most often (4.6%); the test split comes from a different source (CRC-VAL-HE-7K) than the validation split.
- **The synthetic negatives are drawings**, not photos: about 7% of the synthetic keyboards still pass. Passing the gate does not mean the picture is tissue, and the result is still a research demo, not a diagnosis.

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
flutter test --exclude-tags golden      # 255 host tests (what CI runs)
flutter test integration_test/parity_test.dart -d <device>   # on-device parity + latency
flutter test --tags golden               # screenshot goldens (test/goldens/images); --update-goldens to refresh
```

The on-device test prints a `PARITY_REPORT {json}` line. When `flutter test` cannot install the APK, build it with `flutter build apk --profile -t integration_test/parity_test.dart`, install it, and read the line from `adb logcat -s flutter`. That is how [`results/device_report.json`](results/device_report.json) was produced.

### Re-export or swap the model

```bash
python -m venv .venv && .venv/Scripts/pip install -r tools/requirements.txt
python tools/export_model.py \
    --checkpoint ../stain-shift-pathology/checkpoints/cnn_robust_s0.pt \
    --temperature 0.85 --threshold 0.8978574003766989 --calibrated --version 1.0.0
```

One command re-exports both variants, `model_meta.json`, the sample tiles, the preprocessing fixtures, the on-device parity fixtures and the export report. The app reads everything else from `model_meta.json`, so no Dart code changes. The script fails if ONNX and PyTorch disagree by more than the tolerance, and it reports how often the model answers on the test set, and how often it is wrong when it does, with that temperature and threshold.

---

### Stain normalisation: measured, not adopted

The preprocessing has a seam for a stain normaliser (see *Design choices*), so I measured whether to use it. [`tools/eval_normalisation.py`](tools/eval_normalisation.py) runs the shipped ONNX models on the 7,180 test tiles, clean and under the 12 shifts of the study's `shifts.py`. Each tile is normalised before the model, the way the app would do it on the phone: Reinhard colour transfer or Macenko stain normalisation, both to fixed targets fitted on 2,000 training tiles (the study's `fit_targets`). Results are in [`results/normalisation_eval.json`](results/normalisation_eval.json). The int8 model is shown; fp32 is within 0.7 points of it in every cell.

| int8, 7,180 test tiles | none (shipped) | Reinhard | Macenko |
|---|---|---|---|
| Clean accuracy | **95.6%** | 84.8% | 86.2% |
| Clean: answered / accuracy when answered | **90.0% / 98.7%** | 73.2% / 94.8% | 81.8% / 93.0% |
| Mean accuracy, 12 shifts | **88.5%** | 71.8% | 77.2% |
| Mean accuracy, 3 stain shifts | 84.5% | 75.2% | **85.9%** |
| Severe stain shift (stain 3) | 67.9% | 69.8% | **85.6%** |
| Accuracy change, the other 11 shifts | — | −10.8 to −31.0 pts | −4.3 to −21.8 pts |

Normalisation costs 9–11 points on clean tiles, against a limit of 0.2, and it helps only under the most severe stain shift: Macenko +17.8 points there (fp32 +18.1), worse everywhere else. The shipped model was trained with stain-colour augmentation on raw tiles, so a normalised tile is new to it; and a 64×64 tile is a small sample for estimating stain statistics, so the transform itself varies from tile to tile (Macenko could not estimate stains for 76 of the clean tiles and left them unchanged). The study's models trained *on* normalised tiles do not change the conclusion: fed their own normalisation, `cnn_reinhard_s0` gets 92.4% and `cnn_macenko_s0` 91.5% on clean tiles, both below the shipped model. So the app does not normalise, and the seam stays empty.

## Honest limits

- **One trained model, one seed.** The checkpoint, temperature and threshold come from seed 0 of the study. Test-set numbers come from the same source as the training data (PathMNIST); they are not evidence about other hospitals, scanners or phone photos.
- **A phone photo is not a PathMNIST tile.** The network saw 64×64 tiles from whole-slide scans at one magnification. A photo of a glass slide through a microscope eyepiece, or of a screen, differs in colour, blur and scale. Expect the model to be wrong, or confidently wrong, on such inputs.
- **Confidence is not correctness.** Max-softmax is the simplest abstention score, and under strong shift it stays high while accuracy drops: in the study, severe stain change raised the error among answered tiles to 14%.
- **Phone numbers come from one device.** They cover one mid-range phone (MediaTek MT6789) and 12 tiles for the on-device parity check. The 7,180-tile agreement figures were measured on the desktop with the same ONNX files.
- **The tissue map is not a slide reading.** Each tile is classified alone, with no context from its neighbours, and the grid scale is whatever the photo gives: the network expects tiles at one magnification (about 112 µm across). Map timings are five runs on one phone; tiles are run one at a time (batching gave no speed-up on the desktop CPU).
- **APK size.** ONNX Runtime and Flutter ship native code per CPU type. One APK for all of them is 139.6 MB; split per CPU type, the arm64 APK (almost every phone) is 51.4 MB (53,903,339 bytes, built with Live mode, PDF export and the redesign); armeabi-v7a was 39.7 MB and x86_64 56.8 MB before those were added. Tag a version (`v*`) and [`.github/workflows/release.yml`](.github/workflows/release.yml) builds the split APKs and attaches them to a GitHub Release. They are signed with the Flutter debug key: there is no release key yet.
- **Android only.** The code has no Android-specific logic outside the plugin, but iOS has not been built or tested.

## Project layout

```
lib/
  app/            composition root (di.dart), theme, MaterialApp
  core/           Result<T> / Failure
  features/classifier/{domain,data,presentation}/
  features/settings/    language, theme, introduction (persisted)
  l10n/           English + Arabic ARB files
assets/model/     pathology_cnn_{fp32,int8}.onnx, model_meta.json
assets/samples/   12 PathMNIST test tiles (CC BY 4.0)
assets/demo/      6x6 mosaic of 36 test tiles + their labels (tissue-map demo)
assets/brand/     the app's mark (drawn by tools/make_icons.py)
tools/            export_model.py (PyTorch -> ONNX, int8, metadata, reports),
                  make_demo_mosaic.py, make_icons.py, measure_tta.py,
                  eval_normalisation.py (stain normalisation, not adopted),
                  calibrate_quality.py, calibrate_ood_gate.py (input gate)
test/             unit + widget tests, preprocessing fixtures from PyTorch
integration_test/ on-device parity and latency
results/          export_report.json, device_report.json, tta_report.json,
                  normalisation_eval.json, quality_calibration.json
```

## Data and credits

PathMNIST from MedMNIST v2 (Yang et al., *Scientific Data* 2023), CC BY 4.0, derived from NCT-CRC-HE-100K and CRC-VAL-HE-7K (Kather et al., *PLOS Medicine* 2019). Twelve test tiles are bundled as samples. The atlas tiles come from the validation split.

Font: IBM Plex Sans Arabic © IBM Corp., SIL Open Font License 1.1 ([`assets/fonts/OFL.txt`](assets/fonts/OFL.txt)); it also appears under About → Licences.

## Licence

MIT © 2026 Osama Shurrab
