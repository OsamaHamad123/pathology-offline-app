# Overnight plan — Pathology Tiles

Goal: by morning, a polished, portfolio-grade research demo. Everything runs without check-ins once this plan is approved; push to GitHub waits for the owner.

## Ground rules (every agent)
- No number anywhere unless it came from a run tonight or a file in `results/`.
- Always "research demo, not a diagnosis".
- Release build: no INTERNET permission.
- `stain-shift-pathology` is read-only.
- Work happens on separate branches (worktrees); the lead merges, runs everything and fixes conflicts.
- No APK builds by agents (disk space). The phone is not available overnight, so anything that needs the device is marked "not verified on device".

## Workstreams

| # | Workstream | Status | Output |
|---|---|---|---|
| 1 | Stain normalisation (Reinhard / Macenko) | running | Measured on the 7,180 test tiles; adopted only if it helps, otherwise README says "measured, not adopted" |
| 2 | Golden tests + UI bug fixes | running (scope reduced: bugs only, no restyle) | Golden tests for all screens (en/ar, light/dark, 200% text) |
| 3 | PDF report + "Benchmark this phone" page | running | Arabic PDF export; on-device latency page with live numbers |
| 4 | Live camera mode | running | Real-time classification with smoothing, reticle, freeze → result; not verified on device |
| 5 | How it works + Model card | running | Interactive pipeline walkthrough, threshold slider on a real risk–coverage curve, model card from `results/` |
| 6 | Input validation chain (non-tissue rejection) | running | Colour gate → exposure/blur → model OOD score, calibrated on PathMNIST vs CIFAR-10 + synthetic negatives; rejected inputs show no class |
| 7 | Visual identity analysis | after approval | Audit of current UI against the chosen direction: colour tokens, type scale, components, icon set, motion, empty states, app icon/splash |
| 8 | Redesign implementation | after 7, after 2–6 merged | New `ThemeExtension` design tokens (light + dark), component restyle across every screen, new splash/icon if needed, regenerate goldens |
| 9 | Integration | last | Merge all branches, resolve conflicts, `flutter analyze` clean, all tests pass, README + screenshots plan updated, handover note |

## Design direction (approved: C + D)
- C, slide viewer, for image screens (result, tissue map, live camera, saved map): the image fills the screen, controls float over it as pill chips, the result sits in a draggable bottom sheet, the signal colour is eosin pink, numbers are in mono.
- D, precision clinical, for everything else (home, history, atlas, about, model card, how it works, benchmark, onboarding): crisp white or ink cards, metric tiles, clear status colours (confident, uncertain, rejected), and one strong primary button per screen.
- Both have light and dark themes, built from one token set (ThemeExtension).

## Order of work
1. Workstreams 1–6 finish on their own branches.
2. Workstream 7 runs as soon as the direction is approved (it only reads code).
3. The lead merges 1–6 into an integration branch and runs all tests.
4. Workstream 8 restyles on top of the merged branch, so one restyle covers every new screen.
5. Workstream 9: final checks, README, handover. Nothing is pushed until the owner says so.

## Needs the owner in the morning
- On the phone: Live camera mode, the keyboard photo against the new gate, PDF sharing, new screenshots.
- Approve the push.

## Result (morning of 2026-12-09)
Everything is on the local branch `overnight-integration`. Nothing has been pushed.
- 1. Stain normalisation: measured, not adopted (clean accuracy 95.6% → 84.8–86.2%; `results/normalisation_eval.json`).
- 2. Golden tests: 85 goldens, plus UI bug fixes.
- 3. PDF report (Arabic and English) and "Benchmark this phone".
- 4. Live camera mode: not verified on a device.
- 5. How it works and Model card (`assets/model_card/risk_coverage.json`).
- 6. Input validation: refuses or holds back 0.88% of PathMNIST test tiles, 94.1% of CIFAR-10 photos and 92.6% of synthetic keyboards (`results/ood_gate_eval.json`).
- 7–8. C + D redesign, new icon and splash.
- 9. `flutter analyze` is clean; 255 host tests and 85 goldens pass. The release arm64 APK builds (51.4 MB), and its permissions are CAMERA only.

Still needed, on the phone: install, Live mode, the keyboard photo against the gate, PDF sharing, the benchmark, new screenshots, and real latency.

## Phone check (morning, 9 Dec 2026)

Release arm64 build on the Xiaomi 23117RA68G, Arabic, light theme, plugged in, screen on.

- **Live mode found a bug.** Aimed at the keyboard it showed "Confident, adipose 95.0%" with only a "Not H&E colours" chip: Live ran the old quality chips, not the input gate. Fixed in `Live: run the input gate on every frame` — every frame goes through the gate, the strictest verdict of the last five frames is shown, and a refused or held back view shows no class and no confidence. After the fix, a table top showed "Not tissue" (19.1 frames/s, 27.5 ms per frame), and capturing it opened the refusal screen with nothing saved.
- Result viewer, evidence map, report sheet: work. "Share as PDF" opened the Android share sheet without errors (the PDF itself was not opened).
- Speed test, 100 runs per model: int8 median 8.7 ms (p90 12.6, fastest 6.5), fp32 median 18.2 ms (p90 22.0, fastest 15.4), int8 2.09× faster.
- New screenshots in `docs/screenshots/`.
