# Pathology Tiles: design system (direction C + D)

Status: spec for Workstream 8 (redesign implementation). Written read-only against `master` @ 9dcf887 plus the
uncommitted work in the six `.claude/worktrees/agent-*` branches (live camera, PDF report, how it works / model card,
input validation). Nothing under `lib/` or `test/` was changed to produce this document.

Two modes, one token set:

- **C, slide viewer**: image screens (result, input rejection, tissue map, map cell, saved map, live camera, region
  picker). The tissue is the hero on a near-black canvas in light *and* dark theme. Controls float as translucent pill
  chips. The answer lives in a draggable bottom sheet. Signal colour: eosin pink.
- **D, precision clinical**: everything else (onboarding, home, history, stats, atlas, about, how it works, model
  card, benchmark, PDF report). Crisp surfaces, hairlines instead of shadows, metric tiles, explicit status colours,
  exactly one ink primary button per screen.

Numbers shown in the wireframes below are placeholders (`00.0`); real values always come from the model, a run on the
device or a file in `results/` (OVERNIGHT_PLAN ground rule).

---

## 1. Audit of the current UI

Screenshots are in `docs/screenshots/`. Code references are to `master`.

### 1.1 Global problems

| # | Problem | Evidence |
|---|---|---|
| G1 | **Generic Material 3 look.** `ColorScheme.fromSeed(0xFF5B3F8C)` tints everything lavender: canvas `#F8F5FB`, verdict card, chips, icon tiles, nav indicator, filled buttons. Nothing reads as "clinical instrument"; everything reads as "default M3 app". | `home.png`, `result_confident.png`, `about_model.png`; `lib/app/theme.dart` |
| G2 | **Status colour is not semantic.** A confident verdict is lavender (`primaryContainer`), an abstention is brown-orange (`tertiaryContainer`), a severe quality issue is red (`errorContainer`), a mild one is lavender again (`secondaryContainer`). "Confident" and "mild warning" look identical. | `verdict_card.dart`, `quality_banner.dart` |
| G3 | **Verdict colour bleeds into data.** The top probability bar is filled with `primary`/`tertiary` while its legend dot uses the class colour (adipose: yellow dot, purple bar; stroma: amber dot, brown bar). One mark, two encodings. | `result_confident.png`, `uncertain_cell_ar.png`, `evidence_map_ar.png` |
| G4 | **Alarm fatigue.** The disclaimer is an `errorContainer` red banner with a red flask on Home, Result, Report and How it works. Red should mean "something is wrong with this input"; here it is permanent decoration, so real errors lose their signal. | `home.png`, `result_confident.png`, `report_ar.png` |
| G5 | **Ten radii.** 4, 5, 6, 8, 10, 12, 14, 16, 20, 28 are all in use (`grep circular(`). Cards are 20, buttons 14, chips 10, sheets 28, tiles 12/16. | `lib/features/**` |
| G6 | **No spacing scale.** About 40 distinct `EdgeInsets`, including 5, 7, 11, 14, 18 and `fromLTRB(20, 20, 16, 20)`. Vertical rhythm differs on every screen. | `lib/features/**` |
| G7 | **Hard-coded colours outside the theme.** Hero gradient `#4A2F7A → #7B3B8C → #B0487F` plus a coloured drop shadow (`model_status_card.dart`); the report card builds its own `ColorScheme.fromSeed(0xFF7B3F8C)` (`report_sheet.dart:110`); the PDF has a third palette (`pdf_report.dart`: `_primary 0xFF7B3F8C`, `_tertiary 0xFF8C5A00`). Three purples, none shared. | code |
| G8 | **Mixed numeral systems.** Dates render in Arabic-Indic digits (`٩ ديسمبر ٢٠٢٦ ٠٦:٣٨`) next to Latin-digit percentages and milliseconds (`474.7`) on the same screen. The percent sign moves too: `%99.0` in the atlas, `99.2%` in the report table. | `saved_map_ar.png`, `report_ar.png`, `atlas_ar.png` |
| G9 | **Proportional figures.** Numbers use the text face with proportional digits, so values jitter as they change. This becomes visible in live camera mode (≈10 updates/s) and the benchmark page. | all |
| G10 | **Latin full stop looks raised.** In English screenshots periods render like a middle dot (`diagnosis·`, `cnn_robust_s0·pt`). Verify on a 3x golden; if confirmed it is the Plex Sans Arabic Latin period, see §2.4 for the fix. | `home.png`, `about_model.png` |
| G11 | **Competing emphasis.** Several screens have no single primary action, or three control styles stacked (filled + outlined + segmented + choice chips). | `crop_map.png`, `home.png` |
| G12 | **Weak empty/loading states.** History empty = 56 px grey icon + one sentence, no action (`history_page.dart:68-80`); "no match" is a bare `Text`; the saved-maps strip and atlas silently collapse to `SizedBox.shrink()`; every loading state is a bare `CircularProgressIndicator`. | code |
| G13 | **Shadows and tints for depth.** Hero has a coloured shadow, cards use `outlineVariant` at 0.7/0.4 alpha, sheets are lavender-tinted. Depth is inconsistent between modes. | `home.png`, `uncertain_cell_ar.png` |
| G14 | **Fixed-size widgets fight text scaling.** The 104 px confidence gauge shrinks its own text to fit (`confidence_gauge.dart:47`); metric chips put label and value into one ellipsised string. | `result_confident.png` |

### 1.2 Per screen

**Home / Classify** (`home.png`, `classify_page.dart`, `model_status_card.dart`)
- The gradient hero with a drop shadow takes about 20 % of the first viewport to show three status facts (offline, model, int8 v1.0.0). Status is metadata; it should be a quiet strip, not the hero.
- No primary action. Camera and Gallery are equal-weight lavender icon tiles; the demo map card is a third, differently styled card with a pink "New" badge; samples are a fourth pattern.
- Section titles (`titleMedium` w700) and card titles (`titleSmall`) are nearly the same size; hierarchy comes from colour fills instead of type.
- Sample labels rely on 8 px dots; yellow adipose dot is invisible on white (contrast 1.32:1, see §2.6).

**Result** (`result_confident.png`, `evidence_map_ar.png`, `result_page.dart`)
- The tissue, the thing being judged, appears only as a 72 px thumbnail in the fourth card. The hero is the gauge.
- Confidence is stated twice in the verdict card (`99.8%` inside the gauge, `Confidence 99.8%` below).
- The evidence (CAM) image lives in a separate card with a toggle switch whose meaning is not labelled; you cannot compare tile and evidence at the same scale.
- Threshold is a 2 px grey tick per row and a caption "threshold 89.8%", but nothing says whether the top class crossed it.
- Metric chips (`Inference: 9.4 ms`) are grey pills with labels glued to values.
- The red long disclaimer closes the page as the last and loudest element.

**Uncertain map cell** (`uncertain_cell_ar.png`, `tissue_map_page.dart:342`)
- The modal sheet covers the map, so the selected cell cannot be seen while reading its result, and the barrier dims the image.
- The headline "غير متأكد — يُحال إلى أخصائي علم الأمراض" is drawn in tertiary brown, and the top bar is the same brown: status and class are conflated (G3).

**Tissue map** (`map_ar.png`, `map_compare_ar.png`, `map_truth.png`, `map_model.png`)
- Image occupies ~45 % of the screen; under it sit a segmented control, an opacity slider, 9 wrapped legend chips (4 rows), 3 metric chips and two paragraphs. Reading the agreement number means scrolling the map off screen.
- Compare mode: the split slider is a separate `Slider` under the map instead of a handle on the split line; the three-way segmented control wraps "التصنيف الصحيح" onto two lines.
- The legend appears twice in compare mode (area bar + chips) with different orderings.
- "ABC" icon for the codes switch is unexplained.

**Saved map** (`saved_map_ar.png`, `saved_map_page.dart`)
- Destructive delete sits alone as the only app-bar action with no label or confirmation affordance visible.
- Opacity slider has no label (only a drop icon); legend chips are bordered boxes in 5 rows.
- Arabic-Indic date above Latin-digit latency (G8).

**Region picker** (`crop_map.png`, `crop_page.dart`)
- Already dark and image-first, the right instinct, but it uses the theme's dark scheme, so in light mode it would switch to light. Controls: segmented (single/map) + choice chips (4×4/6×6/8×8) + outlined Reset + filled lavender "Map tissue": four styles in 200 px.
- The selection border is lavender (`primary`) at 2 px; on pink tissue it is hard to see.

**Report sheet** (`report_ar.png`, `report_sheet.dart`)
- Card inside a sheet inside a dimmed page: three nested containers. The report card has its own seed colour (G7).
- Warning triangle in red for the standard disclaimer (G4).
- Share button is a full-width lavender filled button; fine as the one primary, wrong colour.

**History** (`history_page.dart`)
- `ListTile`s with default density; the status (confident/uncertain) is text only. Swipe-to-delete shows a red background without an icon label in RTL check. Empty state per G12.

**History stats** (`history_stats_page.dart`)
- Three `Card` stats and `LinearProgressIndicator` per class: progress indicators are the wrong semantic (they announce as progress to TalkBack).

**Atlas** (`atlas_ar.png`, `atlas_page.dart`)
- Strong content. Weak data presentation: recall and test counts are buried in a muted sentence at the card foot ("النموذج على مربعات الاختبار: %99.0 صحيح من 1338"), the most important number is the least visible.
- 12 px class dot is the only colour cue; yellow on white fails 3:1.

**About** (`about_model.png`, `about_page.dart`)
- One long scroll mixing product description, model facts, runtime variant, language/theme settings and licences. Settings are hard to find; model facts are prose-weighted.
- Key–value table values are in the text face; `288,617`, `T = 0.85` deserve mono.

**Onboarding** (`onboarding_ar.png`, `onboarding_page.dart`)
- The "Start" button is a small disabled grey pill at the bottom-start corner; when disabled it reads as absent. The lower 40 % of the screen is empty.
- Icon badge uses a brown-tinted circle (`errorContainer` family) with a coral flask: alarm colour again.
- Page dots are 6 px; no "1 of 3" text for screen readers.

---

## 2. Tokens

All tokens live in one `ThemeExtension` (`AppTokens`) with three instances: `light`, `dark`, and `viewer`
(the viewer instance is the same in both themes). Material `ColorScheme` is derived *from* these tokens, never the
other way round.

### 2.1 Colour roles

#### Light (D)

| Role | Hex | Use |
|---|---|---|
| `canvas` | `#F4F3F1` | Scaffold background (warm neutral paper, no purple tint) |
| `surface` | `#FFFFFF` | SectionCard, ListRow groups, nav bar, app bar on scroll |
| `surfaceRaised` | `#FFFFFF` | Sheets, dialogs, menus (separated by `hairlineStrong`, not shadow) |
| `surfaceSunken` | `#F0EEEB` | MetricTile fill, search field, inset wells |
| `ink` | `#1A1622` | Primary button fill, selected nav indicator, focus of D screens |
| `onInk` | `#FFFFFF` | Text/icons on `ink` |
| `textPrimary` | `#1A1622` | Headlines, body, values |
| `textSecondary` | `#4A4453` | Supporting body, labels |
| `textMuted` | `#686272` | Captions, metadata, placeholders |
| `hairline` | `#E3E0E6` | Card borders, dividers (decorative) |
| `hairlineStrong` | `#8C8596` | Input outlines, unselected toggle borders (must meet 3:1) |
| `signal` (eosin) | `#B8285E` | Threshold markers, focus ring, links, selected state accents |
| `hematoxylin` | `#4B3A8C` | Secondary data accent (charts' reference series, step numbers) |
| `confident` / `confidentContainer` | `#1C7A4D` / `#E3F3EA` | Answered at or above threshold |
| `uncertain` / `uncertainContainer` | `#8A5300` / `#FDF1DC` | Abstained (below threshold) |
| `rejected` / `rejectedContainer` | `#4A5568` / `#EAEDF1` | Input rejected: not an H&E tissue tile, no class shown |
| `warning` / `warningContainer` | `#B3361B` / `#FCEAE5` | Quality problem (blur, dark, washed out), errors, destructive |

#### Dark (D)

| Role | Hex |
|---|---|
| `canvas` | `#0F0E12` |
| `surface` | `#17161B` |
| `surfaceRaised` | `#1F1D24` |
| `surfaceSunken` | `#0B0A0D` |
| `ink` | `#F2EFF6` (inverted: light button on dark) |
| `onInk` | `#14121A` |
| `textPrimary` | `#F2EFF6` |
| `textSecondary` | `#C7C1D0` |
| `textMuted` | `#9C95A8` |
| `hairline` | `#2E2B35` |
| `hairlineStrong` | `#6F6879` |
| `signal` (eosin) | `#FF5A8C` |
| `hematoxylin` | `#ADA1EE` |
| `confident` / container | `#5FD39B` / `#12291E` |
| `uncertain` / container | `#F0B54A` / `#2E2312` |
| `rejected` / container | `#A9B4C6` / `#1E2229` |
| `warning` / container | `#FF8D6B` / `#311A14` |

#### Viewer (C), identical in light and dark theme

| Role | Hex | Note |
|---|---|---|
| `viewerCanvas` | `#0A090C` | Full-bleed behind the image |
| `viewerChip` | `#26232C` at 78 % alpha + `BackdropFilter` blur σ=16 | Effective `#201D25` over the canvas |
| `viewerChipText` | `#F4F2F7` | Chip label and icon (never use a muted colour inside chips, see table) |
| `viewerChipSelected` | `#FF5A8C` (eosin) | Selected chip fill |
| `viewerChipSelectedText` | `#1B0711` | Label on selected chip |
| `viewerSheet` | `#16141A` | Result sheet surface |
| `viewerHairline` | `#2E2B35` | Sheet top edge, dividers in sheet |
| `viewerTextPrimary/Secondary/Muted` | `#F2EFF6` / `#C7C1D0` / `#9C95A8` | Same as dark D |
| `viewerSignal` | `#FF5A8C` | Threshold tick, reticle lock, selected cell outline |
| status colours | dark-theme values | The sheet is always dark |

Why eosin moved from the classic `#F27AA6` to `#FF5A8C` on dark: `#F27AA6` sits ΔE2000 = 7.7 from the smooth-muscle
class colour `#CC79A7`, close enough to be read as data. `#FF5A8C` is ΔE2000 = 12.1 away, still unmistakably eosin,
and keeps ≥5.6:1 on every dark surface. Light-mode eosin `#B8285E` is ΔE2000 = 21.5 from smooth muscle.

Rule: **signal is chrome, never data.** Eosin marks thresholds, selection, focus and the live-camera lock. It never
fills a probability segment, a map cell or a legend swatch.

#### Contrast: method

WCAG 2.x relative luminance: each sRGB channel `c = v/255`, linearised as `c/12.92` if `c ≤ 0.04045`, else
`((c+0.055)/1.055)^2.4`; `L = 0.2126 R + 0.7152 G + 0.0722 B`; ratio `(L_hi + 0.05)/(L_lo + 0.05)`. Translucent
chip colours were alpha-composited over the worst-case background before measuring. Colour distance between hues is
CIEDE2000 from CIELAB (D65). Computed with a 60-line Python script (no external libraries); targets: body text ≥4.5:1,
large text and non-text UI ≥3:1.

#### Contrast: light (text on surface)

| Text role | on `canvas` #F4F3F1 | on `surface` #FFFFFF | on `surfaceSunken` #F0EEEB |
|---|---|---|---|
| textPrimary `#1A1622` | 16.02 | 17.77 | 15.35 |
| textSecondary `#4A4453` | 8.44 | 9.36 | 8.09 |
| textMuted `#686272` | 5.29 | 5.87 | 5.07 |
| signal `#B8285E` | 5.41 | 5.99 | 5.18 |
| hematoxylin `#4B3A8C` | 8.29 | 9.20 | 7.94 |
| confident `#1C7A4D` | 4.81 | 5.33 | 4.60 |
| uncertain `#8A5300` | 5.71 | 6.33 | 5.47 |
| rejected `#4A5568` | 6.79 | 7.53 | 6.50 |
| warning `#B3361B` | 5.47 | 6.07 | 5.24 |
| onInk `#FFFFFF` on ink `#1A1622` | 17.77 | | |
| status text on own container | confident 4.64, uncertain 5.66, rejected 6.41, warning 5.21 | | |
| textPrimary on each container | 15.13 to 15.90 | | |
| hairlineStrong `#8C8596` (non-text) | | 3.55 | |
| `hairline` `#E3E0E6` | decorative only (1.31), never the sole boundary of an interactive control | | |

#### Contrast: dark (text on surface)

| Text role | on `canvas` #0F0E12 | on `surface` #17161B | on `surfaceRaised` #1F1D24 | on `surfaceSunken` #0B0A0D |
|---|---|---|---|---|
| textPrimary `#F2EFF6` | 16.90 | 15.81 | 14.65 | 17.35 |
| textSecondary `#C7C1D0` | 10.96 | 10.25 | 9.50 | 11.25 |
| textMuted `#9C95A8` | 6.67 | 6.24 | 5.78 | 6.84 |
| signal `#FF5A8C` | 6.50 | 6.08 | 5.63 | 6.67 |
| hematoxylin `#ADA1EE` | 8.34 | 7.81 | 7.23 | 8.57 |
| confident `#5FD39B` | 10.33 | 9.66 | 8.95 | 10.60 |
| uncertain `#F0B54A` | 10.45 | 9.78 | 9.06 | 10.73 |
| rejected `#A9B4C6` | 9.19 | 8.60 | 7.96 | 9.43 |
| warning `#FF8D6B` | 8.49 | 7.95 | 7.36 | 8.72 |
| onInk `#14121A` on ink `#F2EFF6` | 16.31 | | | |
| status text on own container | confident 8.28, uncertain 8.36, rejected 7.62, warning 7.20 | | | |
| hairlineStrong `#6F6879` (non-text) | | 3.37 | | |

#### Contrast: viewer

| Pair | Ratio |
|---|---|
| viewerChipText `#F4F2F7` on chip (composited over canvas, `#201D25`) | 14.95 |
| viewerChipText on chip composited over a **pure white** tissue area (`#56535A`, worst case) | 6.79 |
| `#B9B2C4` (muted) on chip over white | 3.68: fails, hence the "no muted text in chips" rule |
| viewerChipSelectedText `#1B0711` on eosin `#FF5A8C` | 6.54 |
| viewerSignal `#FF5A8C` on viewerCanvas | 6.67 |
| viewerTextPrimary on viewerSheet `#16141A` | 16.06 |
| viewerTextSecondary on viewerSheet | 10.41 |
| viewerTextMuted on viewerSheet | 6.33 |
| viewerSignal on viewerSheet | 6.17 |

### 2.2 Class colours (kept unchanged)

Okabe–Ito based, from `class_colors.dart`. Checked against the dark viewer surfaces:

| Class | Hex | on viewerCanvas | on viewerSheet | on light surface |
|---|---|---|---|---|
| adipose | `#F0E442` | 15.02 | 13.82 | 1.32 |
| background | `#B0B0B0` | 9.16 | 8.43 | 2.17 |
| debris | `#8D6E63` | 4.30 | 3.95 | 4.62 |
| lymphocytes | `#0072B2` | 3.83 | 3.52 | 5.19 |
| mucus | `#56B4E9` | 8.61 | 7.92 | 2.31 |
| smooth muscle | `#CC79A7` | 6.49 | 5.97 | 3.06 |
| normal mucosa | `#009E73` | 5.81 | 5.34 | 3.42 |
| stroma | `#E69F00` | 8.82 | 8.11 | 2.25 |
| tumour epithelium | `#D55E00` | 5.14 | 4.73 | 3.87 |

- **Dark viewer:** every class clears the 3:1 non-text threshold (minimum: lymphocytes 3.52 on the sheet). Minimum
  pairwise CIEDE2000 is 20.8 (background / mucus), then 21.1 (debris / tumour), 21.7 (adipose / stroma): all far
  above the ≈10 "clearly different" level. **No change needed; the palette stays exactly as is.**
- **Light D surfaces:** adipose, background, mucus and stroma fall below 3:1 on white. Fix without changing hues: every
  class swatch on a light surface gets a 1 px inner ring of `textPrimary` at 24 % alpha (`classSwatchRing`). Swatches
  are never the only carrier of meaning: the class name is always next to them.
- Uncertain cells keep the white diagonal hatch; it is ΔE 19.7 from the background grey and does not use a hue.
- Status colours are never drawn as fills in data marks (uncertain amber is only ΔE 6.3 from stroma). Status appears
  only in StatusPill, RejectionCard and Disclaimer/Note components, always with an icon and a word.

### 2.3 Dart-ready token code

File: `lib/app/design/tokens.dart`.

```dart
import 'package:flutter/material.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.ink,
    required this.onInk,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.hairline,
    required this.hairlineStrong,
    required this.signal,
    required this.hematoxylin,
    required this.confident,
    required this.confidentContainer,
    required this.uncertain,
    required this.uncertainContainer,
    required this.rejected,
    required this.rejectedContainer,
    required this.warning,
    required this.warningContainer,
    required this.classSwatchRing,
  });

  final Color canvas, surface, surfaceRaised, surfaceSunken;
  final Color ink, onInk;
  final Color textPrimary, textSecondary, textMuted;
  final Color hairline, hairlineStrong;
  final Color signal, hematoxylin;
  final Color confident, confidentContainer;
  final Color uncertain, uncertainContainer;
  final Color rejected, rejectedContainer;
  final Color warning, warningContainer;
  final Color classSwatchRing;

  static const light = AppTokens(
    canvas: Color(0xFFF4F3F1),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF0EEEB),
    ink: Color(0xFF1A1622),
    onInk: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1A1622),
    textSecondary: Color(0xFF4A4453),
    textMuted: Color(0xFF686272),
    hairline: Color(0xFFE3E0E6),
    hairlineStrong: Color(0xFF8C8596),
    signal: Color(0xFFB8285E),
    hematoxylin: Color(0xFF4B3A8C),
    confident: Color(0xFF1C7A4D),
    confidentContainer: Color(0xFFE3F3EA),
    uncertain: Color(0xFF8A5300),
    uncertainContainer: Color(0xFFFDF1DC),
    rejected: Color(0xFF4A5568),
    rejectedContainer: Color(0xFFEAEDF1),
    warning: Color(0xFFB3361B),
    warningContainer: Color(0xFFFCEAE5),
    classSwatchRing: Color(0x3D1A1622), // textPrimary @ 24 %
  );

  static const dark = AppTokens(
    canvas: Color(0xFF0F0E12),
    surface: Color(0xFF17161B),
    surfaceRaised: Color(0xFF1F1D24),
    surfaceSunken: Color(0xFF0B0A0D),
    ink: Color(0xFFF2EFF6),
    onInk: Color(0xFF14121A),
    textPrimary: Color(0xFFF2EFF6),
    textSecondary: Color(0xFFC7C1D0),
    textMuted: Color(0xFF9C95A8),
    hairline: Color(0xFF2E2B35),
    hairlineStrong: Color(0xFF6F6879),
    signal: Color(0xFFFF5A8C),
    hematoxylin: Color(0xFFADA1EE),
    confident: Color(0xFF5FD39B),
    confidentContainer: Color(0xFF12291E),
    uncertain: Color(0xFFF0B54A),
    uncertainContainer: Color(0xFF2E2312),
    rejected: Color(0xFFA9B4C6),
    rejectedContainer: Color(0xFF1E2229),
    warning: Color(0xFFFF8D6B),
    warningContainer: Color(0xFF311A14),
    classSwatchRing: Color(0x00000000), // not needed on dark (all ≥ 3:1)
  );

  /// Used by ViewerScaffold in BOTH themes: it wraps its subtree in
  /// Theme(data: AppTheme.viewer()) so every descendant reads dark tokens.
  static const viewer = dark;

  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>()!;

  @override
  AppTokens copyWith() => this; // tokens are constants; no per-screen overrides

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      canvas: c(canvas, other.canvas),
      surface: c(surface, other.surface),
      surfaceRaised: c(surfaceRaised, other.surfaceRaised),
      surfaceSunken: c(surfaceSunken, other.surfaceSunken),
      ink: c(ink, other.ink),
      onInk: c(onInk, other.onInk),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textMuted: c(textMuted, other.textMuted),
      hairline: c(hairline, other.hairline),
      hairlineStrong: c(hairlineStrong, other.hairlineStrong),
      signal: c(signal, other.signal),
      hematoxylin: c(hematoxylin, other.hematoxylin),
      confident: c(confident, other.confident),
      confidentContainer: c(confidentContainer, other.confidentContainer),
      uncertain: c(uncertain, other.uncertain),
      uncertainContainer: c(uncertainContainer, other.uncertainContainer),
      rejected: c(rejected, other.rejected),
      rejectedContainer: c(rejectedContainer, other.rejectedContainer),
      warning: c(warning, other.warning),
      warningContainer: c(warningContainer, other.warningContainer),
      classSwatchRing: c(classSwatchRing, other.classSwatchRing),
    );
  }
}

/// Viewer-only constants (same in light and dark theme).
abstract final class ViewerColors {
  static const canvas = Color(0xFF0A090C);
  static const chip = Color(0xC726232C); // #26232C @ 78 %
  static const chipBlurSigma = 16.0;
  static const chipText = Color(0xFFF4F2F7);
  static const chipSelected = Color(0xFFFF5A8C);
  static const chipSelectedText = Color(0xFF1B0711);
  static const sheet = Color(0xFF16141A);
  static const hairline = Color(0xFF2E2B35);
  static const grabber = Color(0xFF5A5563);
  static const scrim = Color(0x99000000); // behind modal content only
}

enum Verdict { confident, uncertain, rejected, warning }

extension VerdictColors on AppTokens {
  (Color fg, Color bg) verdict(Verdict v) => switch (v) {
    Verdict.confident => (confident, confidentContainer),
    Verdict.uncertain => (uncertain, uncertainContainer),
    Verdict.rejected => (rejected, rejectedContainer),
    Verdict.warning => (warning, warningContainer),
  };
}
```

Material `ColorScheme` mapping (so stock widgets inherit the tokens), built in `AppTheme._build`:

| ColorScheme | Light | Dark |
|---|---|---|
| `primary` / `onPrimary` | ink / onInk | ink / onInk |
| `secondary` / `onSecondary` | hematoxylin / white | hematoxylin / `#14121A` |
| `tertiary` | signal | signal |
| `error` / `errorContainer` / `onErrorContainer` | warning / warningContainer / textPrimary | same pattern |
| `surface` / `onSurface` | surface / textPrimary | surface / textPrimary |
| `onSurfaceVariant` | textSecondary | textSecondary |
| `surfaceContainerLowest…Highest` | surface, surface, surfaceSunken, surfaceSunken, surfaceSunken | surfaceSunken, surface, surface, surfaceRaised, surfaceRaised |
| `outline` / `outlineVariant` | hairlineStrong / hairline | hairlineStrong / hairline |
| `primaryContainer`, `secondaryContainer` | surfaceSunken / textPrimary (kills lavender) | surfaceRaised / textPrimary |
| `scaffoldBackgroundColor` | canvas | canvas |

### 2.4 Typography

Family: **IBM Plex Sans Arabic** (present: Regular, Medium 500, SemiBold 600, Bold 700, `assets/fonts/OFL.txt`).

Numerals: **IBM Plex Mono** is **not** in the repo (checked `assets/fonts/` and `pubspec.yaml`). Workstream 8 must
add it as an OFL asset from the official IBM Plex release: `IBMPlexMono-Medium.ttf` (500) and `IBMPlexMono-SemiBold.ttf`
(600), with the IBM Plex Mono `OFL.txt` copied to `assets/fonts/OFL-IBMPlexMono.txt` and listed in the licence
registry (`LicenseRegistry.addLicense`). No download was done for this spec. Until the asset lands, `mono*` styles fall
back to Plex Sans Arabic with `FontFeature.tabularFigures()` so layout does not shift; the visual is slightly less
precise but correct.

Numeral rule: **Western digits (0–9) everywhere, both locales.** The app already prints percentages and milliseconds
in Western digits in Arabic; dates are the exception (G8). Add `String latinDigits(String s)` to `formatters.dart`
(maps U+0660–0669 and U+06F0–06F9 to 0–9) and apply it to every `DateFormat` output. Wrap every mono value in `ltr()`
(the existing U+2066/U+2069 isolate) so `99.2%` never becomes `%99.2` in RTL.

Arabic rule: `letterSpacing` is 0 on every style (positive tracking breaks Arabic joining). Line heights are generous
because Arabic ascenders/descenders are tall.

Latin period (G10): if a 3x golden confirms the raised full stop, add IBM Plex Sans (Latin, OFL) Regular/Medium/
SemiBold and use it as `fontFamily` for the `en` locale with `fontFamilyFallback: ['IBM Plex Sans Arabic']`; Arabic
locale stays on Plex Sans Arabic. If not confirmed, do nothing.

File: `lib/app/design/type.dart`.

| Token | Material slot | Size / line height | Weight | Use |
|---|---|---|---|---|
| `display` | `displaySmall` | 34 / 44 | 700 | Onboarding title, empty-state title on large screens |
| `headline` | `headlineSmall` | 26 / 36 | 700 | Tab-root page title, class name in ResultSheet |
| `title` | `titleLarge` | 20 / 30 | 600 | App bar title, section heading |
| `subtitle` | `titleMedium` | 16 / 24 | 600 | Card title, ListRow title |
| `body` | `bodyLarge` | 16 / 26 | 400 | Paragraphs |
| `bodySmall` | `bodyMedium` | 14 / 22 | 400 | Secondary copy, ListRow subtitle |
| `label` | `labelLarge` | 14 / 20 | 600 | Buttons, chips, pills |
| `caption` | `bodySmall` and `labelSmall` | 12 / 18 | 500 | Metadata, MetricTile label, footnotes. Never smaller than 12. |
| `monoDisplay` | (extension) | 56 / 60 | Mono 500, tabular | ConfidenceReadout number |
| `monoTitle` | (extension) | 24 / 30 | Mono 500 | MetricTile value |
| `monoBody` | (extension) | 15 / 22 | Mono 500 | Probability percentages, latencies in rows |
| `monoCaption` | (extension) | 12 / 16 | Mono 500 | Chip readouts (fps, ms), coordinates, dates |

```dart
abstract final class AppType {
  static const sans = 'IBM Plex Sans Arabic';
  static const mono = 'IBM Plex Mono';
  static const _tab = [FontFeature.tabularFigures()];

  static TextStyle _s(double size, double lh, FontWeight w) => TextStyle(
    fontFamily: sans, fontSize: size, height: lh / size,
    fontWeight: w, letterSpacing: 0,
  );
  static TextStyle _m(double size, double lh, FontWeight w) => TextStyle(
    fontFamily: mono, fontFamilyFallback: const [sans],
    fontSize: size, height: lh / size, fontWeight: w,
    letterSpacing: 0, fontFeatures: _tab,
  );

  static TextTheme textTheme(Color primary, Color secondary) => TextTheme(
    displaySmall: _s(34, 44, FontWeight.w700).copyWith(color: primary),
    headlineSmall: _s(26, 36, FontWeight.w700).copyWith(color: primary),
    titleLarge: _s(20, 30, FontWeight.w600).copyWith(color: primary),
    titleMedium: _s(16, 24, FontWeight.w600).copyWith(color: primary),
    titleSmall: _s(14, 20, FontWeight.w600).copyWith(color: primary),
    bodyLarge: _s(16, 26, FontWeight.w400).copyWith(color: primary),
    bodyMedium: _s(14, 22, FontWeight.w400).copyWith(color: secondary),
    bodySmall: _s(12, 18, FontWeight.w500).copyWith(color: secondary),
    labelLarge: _s(14, 20, FontWeight.w600).copyWith(color: primary),
    labelMedium: _s(12, 18, FontWeight.w600).copyWith(color: primary),
    labelSmall: _s(12, 18, FontWeight.w500).copyWith(color: secondary),
  );

  static final monoDisplay = _m(56, 60, FontWeight.w500);
  static final monoTitle = _m(24, 30, FontWeight.w500);
  static final monoBody = _m(15, 22, FontWeight.w500);
  static final monoCaption = _m(12, 16, FontWeight.w500);
}
```

### 2.5 Spacing, radii, elevation, sizes

```dart
abstract final class AppSpace {
  static const x1 = 4.0, x2 = 8.0, x3 = 12.0, x4 = 16.0, x5 = 20.0,
      x6 = 24.0, x8 = 32.0, x10 = 40.0, x12 = 48.0;
  static const gutter = x5;        // D page side padding
  static const viewerGutter = x4;  // C chip bar / sheet padding
  static const sectionGap = x8;    // between sections on D screens
  static const cardPad = x4;       // inside SectionCard (x5 on ≥600dp width)
  static const stack = x3;         // between sibling cards
}

abstract final class AppRadius {
  static const xs = 4.0;    // bars, swatches, focus ring corner
  static const sm = 8.0;    // thumbnails, tiles in grids, inputs
  static const md = 12.0;   // buttons, MetricTile, StatusNote
  static const lg = 16.0;   // SectionCard, dialogs, report preview
  static const sheet = 24.0; // top corners of every bottom sheet
  static const pill = 999.0; // chips, pills, nav indicator
}

abstract final class AppSize {
  static const minTouch = 48.0;
  static const buttonHeight = 52.0;
  static const chipHeight = 36.0;      // ViewerChip visual; hit area 48
  static const pillHeight = 26.0;      // StatusPill
  static const appBar = 56.0;
  static const navBar = 64.0;
  static const hairline = 1.0;
  static const focusRing = 2.0;
}
```

Elevation: **no shadows anywhere.** `elevation: 0` on every Material theme; `scrolledUnderElevation: 0`;
`shadowColor: Colors.transparent`. Layering is expressed by:
1. Surface step (`canvas` → `surface` → `surfaceRaised`).
2. A 1 px `hairline` border on cards; `hairlineStrong` on anything interactive that has no fill.
3. On scroll, the app bar gains a bottom `hairline` (no tint).
4. Viewer chips: translucency + blur; viewer sheet: `ViewerColors.hairline` on its top edge.

Focus: 2 px `signal` ring with 2 px gap, radius = component radius + 2.

### 2.6 Motion

```dart
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 120);       // press, chip toggle
  static const base = Duration(milliseconds: 200);       // pill/state change, cross-fade
  static const slow = Duration(milliseconds: 300);       // sheet snap, page transition
  static const deliberate = Duration(milliseconds: 450); // bar fill, number count-up

  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;
  static const emphasized = Cubic(0.2, 0.0, 0.0, 1.0);   // sheet snaps, viewer mode switch

  /// Reduced-motion rule: when the OS asks for reduced motion every
  /// decorative duration becomes zero.
  static Duration d(BuildContext context, Duration value) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : value;
}
```

Reduced-motion rule (applies when `MediaQuery.disableAnimationsOf(context)` is true):
- All `AppMotion` durations resolve to zero: no count-up on the confidence number, no bar grow, no sheet spring
  (sheets jump to the snap point), page transitions become an instant cut, `AnimatedSwitcher`s swap instantly.
- Not affected: progress indicators (they convey state), and the live camera's *data* smoothing (it is maths, not
  animation). The live-camera reticle "lock" stops pulsing and shows the eosin colour statically.
- Golden tests run with `disableAnimations: true` so they are deterministic.

Page transitions: keep `FadeForwardsPageTransitionsBuilder` for D → D; D → viewer uses a 300 ms fade through
`ViewerColors.canvas` (the image appears on black, never on paper).

---

## 3. Components

All live in `lib/app/design/components/`. Each component reads `AppTokens.of(context)`; none takes colour
parameters except `classColor` data.

### 3.1 MetricTile
- **Anatomy:** `surfaceSunken` box, radius `md`, padding 12/16; value (`monoTitle`, textPrimary) on top; label
  (`caption`, textMuted) below; optional unit appended in `monoCaption` textSecondary; optional leading 16 px icon
  in textMuted before the label.
- **Sizes:** `regular` (min height 72, used in grids of 2 or 3), `compact` (value `monoBody`, min height 56, used in
  sheets).
- **States:** default; `placeholder` (value `—`, label unchanged, used before a run); `loading` (value replaced by a
  56×20 shimmer-free `surface` bar; no animation).
- **Layout:** in a `Wrap`/grid with `x2` gaps; tiles in one row share equal width.
- **RTL:** start-aligned text; value wrapped in `ltr()` isolate so `9.4 ms` keeps order.
- **Semantics:** one node, `label: "<label>: <value with unit>"`, value read once (merge, `excludeSemantics` on
  children).

### 3.2 StatusPill
- **Anatomy:** pill radius, height 26, horizontal padding 10, 14 px icon + `label` text; fill = status container,
  fg = status colour.
- **Variants & icons:** confident `check_circle_rounded` "Confident"; uncertain `help_rounded` "Uncertain";
  rejected `block_rounded` "Not tissue"; warning `warning_amber_rounded` "Check photo". Neutral variant (surfaceSunken
  / textSecondary) for metadata such as `int8 · v1.1.0`, `Offline`.
- **Viewer:** same, using dark status colours on their dark containers.
- **RTL:** icon at start.
- **Semantics:** `Semantics(label: statusWord)`; not focusable; never a button.

### 3.3 ViewerScaffold
- **Anatomy (bottom to top in the Stack):**
  1. `ViewerColors.canvas` fill, full bleed under the status and navigation bars (`SystemUiOverlayStyle.light`, both
     themes).
  2. **Image layer:** `InteractiveViewer` (min scale 1, max 8) centring the image in the region
     `[safeTop + 56, screenHeight − sheetPeek]`, `BoxFit.contain`, `FilterQuality.none` for tiles ≤ 64 px (crisp
     pixels, as the model sees them), `medium` otherwise. Optional overlay layers (CAM, map, reticle) share its
     transform.
  3. **Top bar:** floating, no background. Start: 44 px circular ViewerChip with back arrow (auto-mirrors). Centre:
     nothing (title is in the sheet). End: up to two icon ViewerChips (share, save/delete).
  4. **Chip bar:** horizontal, scrollable `ListView` of ViewerChips at `safeTop + 56 + 8`, start-aligned,
     `viewerGutter` padding, `x2` gaps. It fades to 0 opacity while the sheet is dragged above 0.6.
  5. **Bottom sheet:** `DraggableScrollableSheet` with `snap: true`, `snapSizes: [peek, 0.55]`, `maxChildSize: 0.92`;
     `peek` = height that shows the ResultSheet header (computed from content, clamped 0.22–0.34). Background
     `ViewerColors.sheet`, top radius `sheet`, 1 px `ViewerColors.hairline` top border, grabber 36×4 `grabber`
     colour, 8 px from top.
- **Theme:** wraps everything in `Theme(data: AppTheme.viewer())` so the viewer is dark in both app themes.
- **States:** `loading` (image area shows the source image dimmed to 60 %, sheet header shows a 2 px indeterminate
  `signal` bar under the grabber); `ready`; `error` (sheet shows EmptyState variant `error`).
- **RTL:** chip bar starts at the right; back chip at the right; sheet content mirrors; image never mirrors.
- **Semantics:** image layer is a single node with a descriptive label ("Input tile, 64 by 64 pixels" / map label);
  the sheet announces its snap state ("Result, expanded"); drag handle is a button "Expand result" / "Collapse
  result" toggling between peek and 0.55 for users who cannot drag.

### 3.4 ViewerChip
- **Anatomy:** height 36 (hit area 48), radius pill, padding 14 horizontal (12 with icon), optional 18 px icon,
  label `label` style. Fill `ViewerColors.chip` + blur σ 16; text `chipText`.
- **Variants:** `toggle` (part of a single-select group: Image / Evidence / Compare / Codes); `action` (Save, Share,
  Torch); `readout` (non-interactive, monoCaption, e.g. `12 fps · 38 ms`); `icon` (44×44 circle).
- **States:** default; selected (fill `chipSelected`, text `chipSelectedText`, no blur); pressed (fill +8 % white
  overlay, `fast`); disabled (text at 38 % alpha, not focusable); focus ring `signal`.
- **RTL:** icon at start; group order follows reading direction.
- **Semantics:** toggles expose `selected` and `inMutuallyExclusiveGroup`; readouts are `liveRegion` only on the live
  camera and throttled to one announcement per 2 s.

### 3.5 ResultSheet
Content of the viewer sheet for a single tile.
- **Peek (always visible):** row 1: StatusPill + spacer + ConfidenceReadout (compact, right-aligned in LTR); row 2:
  class name in `headline` (or "No answer" when uncertain / "Not a tissue tile" when rejected); row 3: ProbabilityBar.
- **Half (0.55):** reason line for uncertain ("Torn between Stroma 00.0% and Smooth muscle 00.0%", existing `whyTorn`/
  `whyWeak` strings, `bodySmall`); top-3 ProbabilityRows; actions row: PrimaryButton "Share report", SecondaryButton
  "Compare in atlas".
- **Full (0.92):** remaining classes (no "show all" toggle; dragging *is* the toggle); quality StatusNotes; MetricTile
  row (inference ms, total ms, model `int8 · v1.1.0`); input meta (`64×64 · Sample · date`, monoCaption); compact
  Disclaimer.
- **States:** confident, uncertain, rejected (renders RejectionCard content instead of rows; no bar), warning
  (confident/uncertain plus a warning StatusNote at the top of the half state).
- **Keys preserved:** `verdict-confident` / `verdict-uncertain` on the sheet root, `why-uncertain` on the reason line,
  `toggle-all-classes` moves to the drag handle button, `compare-atlas` on the secondary button, `open-report` on the
  share chip.

### 3.6 ProbabilityBar (segmented)
- **Anatomy:** one track, full width, height 8, radius `xs`. Segments in ranking order from the **start** edge, width
  = probability, fill = `classColor`, separated by 1 px gaps in the sheet colour. All classes below 1 % merge into one
  trailing segment in `ViewerColors.grabber` ("other"). Threshold tick: 2×16 px `signal`, positioned at
  `threshold × width` from the start, overlapping the track by 4 px above and below.
- **Reading:** if the first segment extends past the tick, the model answered; if not, it abstained. No extra
  colour needed.
- **States:** animated fill on first show (`deliberate`, `enter`; zero under reduced motion); live mode updates
  without animation (data, ≥5 Hz).
- **Companion:** `ProbabilityRow` (used below the bar in the sheet): 10 px swatch (with `classSwatchRing` on light),
  class name `bodyLarge`, value `monoBody` end-aligned; the top row's name is w600. No per-row bars.
- **RTL:** segments start at the right; tick measured from the right.
- **Semantics:** the bar is one node: "Stroma 00.0 percent, smooth muscle 00.0 percent, other 00.0 percent; threshold
  00.0 percent". Rows are individual nodes.

### 3.7 ConfidenceReadout
- **Anatomy:** number in `monoDisplay` (e.g. `00.0`) + `%` in `monoTitle` textSecondary, baseline aligned; label
  "confidence" `caption` textMuted below; second caption "threshold 00.0%" in textMuted with a 2×10 `signal` tick
  before it.
- **Sizes:** `display` (56) in the expanded sheet header and live camera; `compact` (`monoTitle` 24) in the peek row
  and history rows.
- **Colour:** number is always textPrimary. Status is the pill's job (removes G2/G3).
- **Motion:** counts up from 0 over `deliberate` on first show; disabled under reduced motion and in live mode.
- **RTL:** whole readout wrapped in `ltr()`; aligned to end.
- **Semantics:** "Confidence 00.0 percent, threshold 00.0 percent". Replaces `ConfidenceGauge` (deleted).

### 3.8 SectionCard
- **Anatomy:** `surface`, radius `lg`, 1 px `hairline`, padding `cardPad`. Optional header: title `subtitle` +
  optional trailing text button or caption; header-to-body gap `x3`. Optional footer divider + caption.
- **Variants:** `plain`; `list` (zero padding, children are ListRows separated by inset hairlines); `inset` (fill
  `surfaceSunken`, no border, for nested content such as formulas).
- **States:** tappable cards are forbidden; use ListRow instead (one interaction model).
- **Semantics:** header marked `header: true`.

### 3.9 PrimaryButton / SecondaryButton
- **Primary:** fill `ink`, text `onInk` `label`, height 52, radius `md`, full width by default in D, intrinsic in
  sheets; optional 20 px leading icon. Pressed: overlay onInk 12 %. Disabled: fill `surfaceSunken`, text textMuted,
  plus a caption under the button explaining why (e.g. onboarding "Tick the box to continue"). Loading: label
  replaced by a 20 px `onInk` progress ring; width is kept.
- **Secondary:** transparent, 1 px `hairlineStrong` border, text textPrimary; same sizes and states.
- **Tertiary (text button):** `signal` text, no border, min height 48. For "Show all", "Learn more".
- **Destructive:** SecondaryButton with `warning` text and border; only in dialogs.
- **Viewer:** primary inverts automatically via the viewer theme (light fill `#F2EFF6`, dark text).
- **Rule:** exactly one PrimaryButton visible per screen/sheet state.
- **Semantics:** standard button; disabled state reads the explanation caption via `Semantics(hint:)`.

### 3.10 ListRow
- **Anatomy:** min height 64 (56 when no subtitle); leading slot 40×40 (thumbnail radius `sm`, icon in a
  `surfaceSunken` circle, or class swatch); title `subtitle`; subtitle `bodyMedium`; trailing slot: StatusPill,
  `monoBody` value, or chevron (`chevron_right` mirrored by `Directionality`, use `Icons.adaptive.arrow_forward`
  equivalents or `Transform.flip` when `TextDirection.rtl`). Padding `x4` horizontal, `x3` vertical.
- **States:** pressed overlay textPrimary 6 %; selected (history multi-select later): leading becomes check.
- **Swipe-to-delete (history):** background `warningContainer`, trailing (end) aligned delete icon + "Delete" label
  in `warning`; Undo SnackBar.
- **Semantics:** merged; trailing values appended ("Stroma, Confident, 00.0 percent, 9 Dec").

### 3.11 EmptyState
- **Anatomy:** centred column, max width 320: 64 px line illustration slot (icon in a 96 px `surfaceSunken` circle;
  on viewer `ViewerColors.sheet`), title `title`, body `bodyMedium` textSecondary, one PrimaryButton (or
  SecondaryButton if the screen already has a primary), optional TertiaryButton.
- **Variants:** `empty` (history: "No results yet" + "Analyse a sample"; saved maps: hidden on Home but full
  EmptyState inside History > Maps filter), `noMatch` (search: "Nothing matches 'x'" + "Clear filters"), `error`
  (warning icon, retry), `permission` (live camera: "Camera access is off" + "Open settings"), `loading` (same
  layout, 2 px indeterminate bar instead of illustration, title "Loading model…"; replaces bare spinners).
- **Semantics:** title is a header; live region for `error`.

### 3.12 RejectionCard (non-tissue)
Used in the ResultSheet (viewer), the live camera sheet and the PDF.
- **Anatomy:** StatusPill `rejected`; title "This doesn't look like an H&E tissue tile" (`headline` in sheet,
  `title` elsewhere); one sentence on why rejection exists ("The model only knows 9 colorectal tissue types; it does not
  guess on other images."); **CheckList** of the validation chain, one row per gate: colour gate, exposure, blur,
  model out-of-distribution score. Each row: 16 px icon (`check` in textMuted when passed, `close` in `rejected` when
  failed), gate name, measured value vs limit in `monoCaption` (`0.00 / limit 0.00`). Actions: PrimaryButton "Try
  another photo", TertiaryButton "How the check works" (opens How it works at the validation step).
- **Rules:** no class name, no probabilities, no bar, no evidence chip; the chip bar hides "Evidence" and "Compare".
  Container: none in the sheet (the pill carries the colour); in D contexts a SectionCard with a 3 px start border in
  `rejected`.
- **Semantics:** announced once as a live region: "Not a tissue tile. Failed: blur check."

### 3.13 Disclaimer banner
- **Anatomy:** no red. `surface` fill, 1 px `hairline`, radius `md`, 20 px `science_outlined` icon in
  `hematoxylin`, text `bodyMedium` textSecondary ("Research demo, not a diagnosis."), optional tertiary "Read more"
  opening the long text in a sheet.
- **Variants:** `compact` (one line, Home and How it works), `long` (full disclaimer, Onboarding step 3, About,
  PDF footer), `inline` (viewer sheet bottom: plain caption textMuted with the icon, no box).
- **Semantics:** container with the long text as label (current behaviour kept).
- **Placement rule:** once per screen, never as the last loudest element; in the viewer it lives in the full state
  of the sheet and in the PDF footer.

### 3.14 StatusNote (supporting component, replaces QualityBanner)
- Status container fill, radius `md`, 3 px start border in the status colour, 20 px icon, title `label`, bullet list
  `bodyMedium`. `warning` for quality issues (blur/dark/washed out), `rejected` only via RejectionCard. Keys
  `quality-warning` / `quality-severe` preserved.

### 3.15 Bottom navigation
- **Anatomy:** height 64 + bottom inset, `surface`, 1 px top `hairline`; four destinations: Analyse
  (`biotech`), History (`history`), Atlas (`menu_book`), About (`info`). Labels always visible (`labelMedium`).
- **Selected:** icon filled variant in `ink`, label textPrimary w600, and a 24×3 `ink` bar (radius pill) at the top
  edge of the item. Unselected: outlined icon + label in textMuted. No lavender pill indicator.
- **Hidden** on every viewer screen and on onboarding.
- **RTL:** order mirrors automatically (Analyse at the right in Arabic, matches `atlas_ar.png`).
- **Semantics:** tab role, "1 of 4".

### 3.16 App bar
- **D pushed pages:** height 56, `canvas` background, back button (auto-mirrors), title `title` start-aligned, up to
  two icon actions with tooltips; destructive actions never live here (move to overflow menu with labelled item).
  On scroll: 1 px bottom `hairline`, no tint, no elevation.
- **D tab roots:** large title: `headline` at the top of the scroll content with `x2` bottom gap; the 56 px bar is
  empty until the large title scrolls under it, then the title fades in at `title` size (`base` duration).
- **Viewer:** no app bar; floating chips per ViewerScaffold.

---

## 4. Screen blueprints

Legend: `[P]` PrimaryButton, `[S]` SecondaryButton, `(chip)` ViewerChip, `{Pill}` StatusPill, `▮` MetricTile,
`▭` SectionCard, `≡` ListRow. Wireframes are LTR; RTL mirrors except images.

### D1. Onboarding (3 steps)
```
┌──────────────────────────────┐ canvas
│                        1 / 3 │ monoCaption textMuted (end)
│                              │
│   [ 120px line illustration ]│ step 1: tile grid; 2: phone + no-cloud; 3: flask
│                              │
│ Research demo,               │ display
│ not a diagnosis              │
│ Body copy …                  │ body textSecondary, max 4 lines
│                              │
│ ☐ I understand this app must │ step 3 only: CheckboxListTile, hairlineStrong box
│   not be used for diagnosis. │
│──────────────────────────────│
│ ▬▬▬▬▬ ▬▬▬▬▬ ▬▬▬▬▬            │ 3 segment progress, ink / hairline
│ [P  Continue               ] │ full width; step 3: "Start", disabled until ticked
│ Tick the box to continue     │ caption, only when disabled
└──────────────────────────────┘
```
Tokens: canvas, display, body, ink. Keys `onboarding-next`, `onboarding-accept` kept. Follows the app theme (not
forced dark).

### D2. Home / Analyse (tab root)
```
┌──────────────────────────────┐
│ Pathology Tiles              │ headline (large title)
│ {Offline} {int8 · v1.1.0} {●Model ready} │ neutral pills; model pill uses confident when ready,
│                              │ uncertain "Loading…" otherwise; untrained → warning (key untrained-warning)
│ ⚗ Research demo, not a diagnosis.      │ Disclaimer compact
│                              │
│ [P 📷  Take a photo         ] │ key pick-camera
│ [S 🖼  Choose from gallery  ] │ key pick-gallery
│                              │
│ ▭ ─────────────────────────  │ SectionCard list variant
│ ≡ ◉ Live camera      Beta  › │ new; "Beta" neutral pill; caption "Not verified on all phones"
│ ≡ ▦ Tissue map demo        › │ key open-demo-map; thumbnail = mosaic
│ ──────────────────────────── │
│ Sample tiles          See all│ title + tertiary
│ ┌──┐┌──┐┌──┐┌──┐→            │ 96px tiles radius sm, caption: swatch + class name
│ └──┘└──┘└──┘└──┘             │ key sample-$assetKey
│ Saved maps                   │ (only if any; strip, key saved-maps-strip)
└──────────────────────────────┘
│ Analyse  History  Atlas  About│ bottom nav
```
ModelStatusCard and its gradient are deleted. Busy overlay: ViewerScaffold-style dim + 2 px signal progress line
under the app bar, not a centered card.

### D3. History (tab root)
```
│ History                 ⋯    │ headline; overflow: Statistics (key history-stats), Clear all
│ [🔍 Search class or date   ] │ surfaceSunken, radius sm (key history-search)
│ (All) (Confident) (Uncertain) (Rejected) (Maps) │ D filter chips: pill, hairlineStrong, selected = ink fill
│ Today                        │ caption textMuted, sticky
│ ≡ [tile] Stroma          {Confident} 00.0 │ trailing: pill + monoBody
│ ≡ [tile] No answer       {Uncertain} 00.0 │
│ ≡ [tile] Not a tissue tile {Not tissue}   │ no number
```
Empty: EmptyState "No results yet" + [P Analyse a sample] (switches tab and scrolls to samples). No match:
EmptyState `noMatch` + tertiary "Clear filters". Clear all: dialog with destructive secondary button.

### D4. History statistics
```
│ ← Statistics                 │
│ ▮ 00   ▮ 00.0%   ▮ 00.0%     │ Total / Answered / Mean confidence (MetricTiles, key stats-list on list)
│ ▭ By class                   │
│ ≡ ■ Stroma    ▬▬▬▬▬▬░░  00   │ swatch, name, 6px class-colour bar (not LinearProgressIndicator), mono count
│ ≡ …                          │
│ ▭ StatusNote: 00 uncertain results excluded │
│ caption: statsNote           │
```

### D5. Atlas (tab root) and Atlas compare
```
│ Tissue atlas                 │ headline
│ intro (bodyMedium)           │
│ ▭ ■ Adipose                  │ key atlas-adipose; swatch 14px with ring
│   One-sentence description   │ body
│   ┌──┐┌──┐┌──┐┌──┐           │ 4 examples, radius sm, tap → viewer (single image)
│   ▮ 00.0%      ▮ 0000        │ "Recall on test tiles" / "Test tiles"
│   Most confused with Mucus (00.0%) │ caption
```
Compare mode (from ResultSheet "Compare in atlas"): app bar "Compare", two cards side-by-side on ≥600 dp, stacked
otherwise, with the input tile pinned at the top as a 96 px thumbnail labelled "Your tile".

### D6. About (tab root, now a hub)
```
│ About                        │ headline
│ ▭ What this is (3-line body) │
│ ▭ list                       │
│ ≡ ⓘ How it works          › │ D7
│ ≡ ▤ Model card             › │ D8
│ ≡ ⏱ Benchmark this phone   › │ D9
│ ▭ Settings                   │
│   Model     (fp32)(int8)     │ D segmented: pill group, selected ink
│   Language  (System)(العربية)(English) │
│   Theme     (System)(Light)(Dark)   key theme-toggle
│   Stain normalisation  [switch]  │ only if adopted (see V8)
│ ▭ Disclaimer long            │
│ ≡ Licences                 › │
│ caption: author, version     │
```
The model key–value table moves to the Model card.

### D7. How it works
```
│ ← How it works               │
│ Disclaimer compact           │
│ Pick a tile: ┌┐┌┐┌┐┌┐┌┐┌┐    │ mosaic picker, selected tile ring = signal 2px
│ ▭ 01  Photo → tile           │ step number monoTitle hematoxylin; visual; caption
│ ▭ 02  Resize to 64×64        │ before/after tiles, pixel grid visible
│ ▭ 03  Normalise  x = rgb/255 − 0.5 │ formula in inset card, mono, ltr()
│ ▭ 04  Check it is tissue     │ validation chain rows (same CheckList as RejectionCard)
│ ▭ 05  CNN                    │ CnnSchematic, hairline boxes, hematoxylin strokes
│ ▭ 06  Logits → probabilities │ LogitBars (diverging, class colours) + TemperatureComparison
│ ▭ 07  Threshold              │ ProbabilityBar with tick; verdict pill
│ ▭ Trade-off                  │ RiskCoverage chart + threshold slider (signal thumb),
│   ▮ coverage 00.0%  ▮ risk 00.0%  │ readout MetricTiles update live
```
Key `how-list` on the list. Chart: hairline axes, hematoxylin curve, signal threshold marker, textMuted labels,
monoCaption ticks.

### D8. Model card
```
│ ← Model card                 │
│ ▭ Overview                   │
│   ▮ 00.0% accuracy fp32  ▮ 00.0% accuracy int8 │ results/export_report.json
│   ▮ 00.00% int8 agreement ▮ 0000 test tiles    │
│ ▭ Selective prediction       │
│   ▮ 00.0% coverage  ▮ 00.0% risk  ▮ 00.0% threshold │
│   RiskCoverage chart (read-only, threshold marked) │
│ ▭ Calibration  ▮ ECE T=1  ▮ ECE shipped        │
│ ▭ Robustness under shift     │ table rows: shift name · accuracy · coverage (mono, end-aligned)
│ ▭ Architecture & runtime     │ key–value rows (from current About table), values mono
│ ▭ Data  dataset · source · licence · splits    │
│ ▭ Intended use / Out of scope / Limitations    │ bullet lists
│ caption: "Numbers from results/… on <date>"    │
```
No primary button (read-only screen; the rule is "at most one").

### D9. Benchmark this phone
```
│ ← Benchmark                  │
│ Measured on this phone now; nothing is uploaded. │ bodyMedium
│ ▮ 00.0 ms median  ▮ 00.0 ms p95  ▮ 00 runs/s   │ placeholders "—" until run
│ ▭ Distribution               │ strip/histogram: hematoxylin bars, signal median line
│ ▭ fp32 vs int8               │ two rows, monoBody, size in KB from export_report
│ ▭ This device                │ manufacturer, SoC, ABI, Android (rows)
│                              │
│ [P Run benchmark (200 runs)] │ while running: loading state + "000 / 200" monoCaption
│ Keep the screen on…          │ caption
```

### D10. PDF report (A4) and report share sheet
Share sheet (D, `surfaceRaised`, top radius `sheet`): preview of page 1 scaled to width (radius `lg`, hairline),
format line caption, [P Share PDF] (key `report-share`), caption "Created on this phone; it leaves only if you send
it." Key `report-card` on the preview.

PDF page (A4 portrait, 18 mm margins, 12-column grid, colours = light tokens, black-on-white printable):
```
┌────────────────────────────────────────────┐
│ ▣ Pathology Tiles · Tile report   2026-12-09 14:30 │ mono date, Western digits
│────────────────────────────────────────────│ 0.5pt hairline #E3E0E6
│ [ input tile 60mm ]  [ evidence 60mm ]     │ radius 2mm, captions under
│                                            │
│ {Confident}  Stroma               00.0 %   │ pill outline-only (prints in greyscale), mono 28pt
│ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬|▬▬▬ segmented bar          │ class colours, signal tick
│ Class            Probability               │ table: swatch 8pt square, name, mono value end
│ …9 rows…                                   │
│ Threshold 00.0% · Model int8 v1.1.0 · Inference 00.0 ms │ caption row
│ Quality notes / RejectionCard (if any)     │
│────────────────────────────────────────────│
│ ⚗ Research demonstration. Not a medical device … (long) │ hairline box, no red
│ Research demo — not a diagnosis        1 / 1 │ footer every page
└────────────────────────────────────────────┘
```
`pdf_report.dart` replaces its own palette with constants generated from `AppTokens.light` (ink `#1A1622`, muted
`#686272`, line `#E3E0E6`, signal `#B8285E`, status colours) and the same font files (Plex Mono for numerals once
added). RTL: `pw.TextDirection.rtl` mirrors the grid; images keep orientation.

### V1. Region picker (crop)
```
████████████████████████████████ viewerCanvas
(←)                              
(Single tile)(Tissue map)  (4×4)(6×6)(8×8)  ← chip bar; grid chips only when "Tissue map" selected
        ┌──────────────┐         
        │  photo with  │  selection: 2px white + 1px black outer stroke (visible on any tissue),
        │  square sel. │  grid lines white 35 %, corner handles 20px signal
        └──────────────┘         
╭──────── sheet (fixed, not draggable) ──────╮
│ caption: "Each square is resized to 64×64 …"│ keys crop-viewer, crop-mode, grid-$g
│ [S Reset]           [P Analyse tile / Map tissue] │ key crop-analyse
╰─────────────────────────────────────────────╯
```

### V2. Result viewer (single tile)
```
████████████████████████████████
(←)                      (⤴ share)   key open-report
(Image)(Evidence)(Compare)(Normalised*)   * only if stain normalisation adopted
                                  
      ┌──────────────────┐        
      │   64×64 tile     │  pixel-crisp, fills width minus 32px
      │  (Evidence: CAM  │  Evidence: viridis CAM at 70 % over tile + heat legend chip
      │   overlay)       │  Compare: tile | CAM split with draggable vertical handle (signal, 2px)
      └──────────────────┘        
╭──────────────── ResultSheet ───────────────╮
│            ───                              │ grabber
│ {Confident}                    00.0 %       │ ConfidenceReadout compact
│ Stroma                                      │ headline
│ ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬|▬▬                         │ ProbabilityBar
│ ─ half ─                                    │
│ ■ Stroma            00.0                    │
│ ■ Smooth muscle     00.0                    │
│ ■ Mucus             00.0                    │
│ [P Share report]  [S Compare in atlas]      │
│ ─ full ─ remaining rows, StatusNotes, ▮▮▮ metrics, input meta, disclaimer inline │
╰─────────────────────────────────────────────╯
```
Uncertain: pill `{Uncertain}`, headline "No answer", reason line under it in the peek, secondary button becomes
"Compare top two in atlas". The image is unchanged; the evidence chip stays available.

### V3. Input rejection
Same ViewerScaffold; chip bar shows only (Image); the image gets a 1 px `rejected` frame. Sheet opens at 0.55 with
RejectionCard; primary "Try another photo" (returns to Home and re-opens the picker from the same origin). Saved to
history as a `rejected` entry (no class). Also reachable inline from the live camera.

### V4. Tissue map
```
████████████████████████████████
(←)                         (🔖 save)   key map-save
(Model)(Truth*)(Compare*)(Codes)(◐ Opacity)   * demo only (ground truth); keys map-view-toggle, map-codes, map-opacity
   ┌──────────────────────────┐ 
   │ 6×6 map over photo        │ fills width; cells radius 0, 1px gap; uncertain = white hatch;
   │ selected cell: 2px signal │ Compare: vertical split line with a 28px round handle on the line
   │ outline + 1px black       │ (key map-compare-split), labels "Model" / "Truth" as readout chips at top corners
   └──────────────────────────┘ key map-canvas, map-zoom (pinch)
╭──────────────── MapSheet ──────────────────╮
│ {6×6} {00.0% agreement*}   00.0 ms total   │ peek: neutral pills + readout (key map-agreement)
│ ▬▬▬▬▬▬▬▬▬▬▬▬ area bar (class colours)       │ key map-area-bar
│ ─ half ─ legend rows: ■ Stroma  00 cells  00% │ tap row = highlight class on map (key legend-$c)
│          ▨ Uncertain 00 cells              │
│ ─ full ─ ▮ 00 tiles ▮ 00.0 ms/tile ▮ 00.0 ms total; mosaic note; tap hint │
╰─────────────────────────────────────────────╯
```
Opacity chip opens a floating ViewerChip-styled slider bar above the sheet (not a full-width Material Slider row).
Codes toggle shows two-letter class codes on cells (white text, black 45 % plate) and the legend shows the codes.

### V5. Map cell detail
Tapping a cell does **not** open a modal. The MapSheet swaps to a ResultSheet for that cell (with a back affordance
"← All cells" in the sheet header and title "Row 3, column 2"), snaps to 0.55, and the map pans so the selected cell
sits centred in the visible area above the sheet with the `signal` outline. Truth label (demo) shows as a neutral
pill "Truth: Stroma". Evidence: a 96 px CAM thumbnail row inside the sheet plus the (Evidence) chip, which overlays
CAM for that cell only.

### V6. Saved map
As V4 without Truth/Compare chips. Top-end action is an overflow (⋯) with "Delete map" (key `saved-map-delete`)
leading to a confirmation dialog. Sheet peek shows the date (mono, Western digits) and model version pill. Keys
`saved-legend-$c` on legend rows.

### V7. Live camera (new, from Workstream 4; not verified on device)
```
████████████████████████████████ camera preview, full bleed
(←)                    (⚡ Torch)
(12 fps · 38 ms)                    readout chip, monoCaption, measured values only
         ┌ ─ ─ ─ ─ ┐                 reticle = the region that becomes the tile; corner brackets 24px, 2px
         │         │                 white; turns signal when the smoothed top class is stable and above
         └ ─ ─ ─ ─ ┘                 threshold; dashed rejected-grey when the frame fails validation
                                     
              ( ◯ )                 72px freeze button: white ring 4px + 56px white disc; frozen = signal disc
╭──────── LiveSheet (peek only, max 0.4) ────╮
│ {Confident}                 00.0 %          │ updates ≥5 Hz, no animation, tabular mono
│ Stroma                                      │
│ ▬▬▬▬▬▬▬▬▬▬▬|▬▬                               │
│ StatusNote warning "Too blurry" when issues │
╰─────────────────────────────────────────────╯
```
States (`LiveStatus`): `starting` → sheet shows loading EmptyState "Starting camera…"; `running`; `frozen` → freeze
button turns into [P Analyse this frame] + [S Resume], then navigates to V2 with the frozen tile; `suspended` →
preview replaced by viewerCanvas + caption "Paused"; `permissionDenied` → EmptyState permission with
[P Open settings]; `noCamera` / `failed` → EmptyState error with [P Back]. Rejected frames: class hidden, pill
`{Not tissue}`, reticle dashed `rejected`. Accessibility: the class name is a live region throttled to changes of top
class only (not every frame); freeze button 72 px with label "Freeze frame".

### V8. Stain-normalisation toggle (Workstream 1)
Ships only if Workstream 1 adopts normalisation. Then:
- Viewer chip `(Normalised)` on V2 and V4 (toggle). Off = the original pixels; on = the normalised tile the model was
  given, and the classification shown is the one computed on it. The sheet adds a neutral pill `{Reinhard}` /
  `{Macenko}` and, if the top class differs from the un-normalised run, a caption "Without normalisation: Mucus
  00.0%".
- About > Settings row with a switch sets the default.
- Model card gets a "Stain normalisation" row with the measured effect.
If not adopted: no chip, no setting; Model card shows "Stain normalisation: measured, not adopted" with the measured
numbers from `results/`.

---

## 5. App icon, splash and implementation order

### 5.1 App icon
Keep the current concept from `docs/icon.png` (a tissue disc seen through a tile reticle), but flatten it into the new
system:
- **Background layer:** solid `#14121A` (ink of the dark theme), no gradient.
- **Foreground layer (adaptive, 108 dp canvas, art inside the 66 dp safe zone):** a rounded square tile
  (radius 18 % of its side) filled with flat eosin `#F27AA6`, carrying 5 hematoxylin nuclei (`#3B2A7A` ellipses of
  varying size, no stroke). Around the centre nucleus, four white corner brackets (the live-camera reticle) at
  stroke weight 6 % of the tile side. No grid lines, no soft radial highlight, no text.
- **Monochrome layer (Android 13 themed icons):** the bracket reticle plus nuclei as one silhouette.
- **Play store 512 px:** same art on the ink background.
- Rationale: on the home screen it reads as "tissue under a viewfinder", matches the viewer's reticle and the eosin
  signal, and survives small sizes because it has three flat colours instead of gradients.
- `assets/brand/mark.png` is regenerated from the same art (foreground only, transparent) for in-app and PDF use.

### 5.2 Splash
Android 12+ SplashScreen API via `android/app/src/main/res/values-v31/styles.xml` and `values-night-v31/styles.xml`
(already present): `windowSplashScreenBackground` = `#F4F3F1` (light) / `#0F0E12` (night);
`windowSplashScreenAnimatedIcon` = the adaptive foreground; `windowSplashScreenIconBackgroundColor` = `#14121A` so the
icon keeps its ink plate on the light splash. Pre-31 `launch_background.xml`: same background colour with the
centred mark bitmap. No branding image, no animation. The first Flutter frame uses the same canvas colour so there is
no flash.

### 5.3 Implementation order

1. **Tokens & theme (one PR-sized step).**
   - `lib/app/design/tokens.dart` (AppTokens, ViewerColors, Verdict), `type.dart` (AppType), `layout.dart`
     (AppSpace, AppRadius, AppSize), `motion.dart` (AppMotion).
   - Rewrite `lib/app/theme.dart`: build `ColorScheme` from tokens (§2.3 mapping), register `extensions: [AppTokens.x]`,
     all component themes (Card, AppBar, NavigationBar, FilledButton → Primary, OutlinedButton → Secondary,
     TextButton → Tertiary, Chip, SegmentedButton, Slider, Switch, Checkbox, BottomSheet, Dialog, SnackBar, Divider,
     InputDecoration) with radii/spacing tokens and zero elevation; add `AppTheme.viewer()`.
   - Add IBM Plex Mono assets + licence registration; add `latinDigits()` to `formatters.dart`.
   - Delete the `report_sheet.dart` local `ColorScheme.fromSeed` and point the PDF palette at the light tokens.
2. **Components** in `lib/app/design/components/`, each with a widget test and an en/ar × light/dark golden:
   MetricTile, StatusPill, StatusNote, Disclaimer, PrimaryButton/SecondaryButton/TertiaryButton, SectionCard,
   ListRow, EmptyState, ProbabilityBar + ProbabilityRow, ConfidenceReadout, RejectionCard, ViewerChip,
   ViewerScaffold, ResultSheet, MapSheet, bottom nav and app bar wrappers.
3. **Screens**, in this order (most visible first, then the new ones): Result viewer (V2) + Input rejection (V3) →
   Tissue map (V4/V5) → Saved map (V6) → Region picker (V1) → Home (D2) → History (D3/D4) → Atlas (D5) → About hub
   (D6) → Onboarding (D1) → How it works (D7) → Model card (D8) → Benchmark (D9) → Report sheet + PDF (D10) → Live
   camera (V7) → Stain toggle (V8, conditional).
4. **Icon & splash** (§5.1–5.2) last, so screenshots are taken once.

### 5.4 Migration checklist

- [ ] `AppTokens` registered; `AppTokens.of(context)` used; `grep -rn "Color(0x" lib/features` returns only
      `class_colors.dart` and `cam_overlay.dart` (viridis data colours).
- [ ] `grep -rn "Colors\." lib/features` returns nothing outside painters that use white/black for map hatching.
- [ ] `grep -rnE "circular\((5|6|10|14|20|28)\)" lib` is empty; all radii come from `AppRadius`.
- [ ] Every `EdgeInsets` value is an `AppSpace` constant (allowing `EdgeInsetsDirectional` combinations).
- [ ] No `elevation` > 0 and no `BoxShadow` anywhere.
- [ ] `primaryContainer`/`tertiaryContainer`/`secondaryContainer` no longer referenced in `lib/features`.
- [ ] Deleted: `ModelStatusCard` gradient hero, `ConfidenceGauge`, `MetricChip`, `QualityBanner` (→ StatusNote),
      per-row probability bars in `ProbabilityBars` (→ ProbabilityBar + ProbabilityRow), map legend `FilterChip`s,
      map/result `SegmentedButton`s (→ ViewerChips).
- [ ] Viewer screens wrapped in `AppTheme.viewer()`; system bars light icons on viewer, theme-dependent on D.
- [ ] One PrimaryButton per screen state (manual review of every golden).
- [ ] All dates through `latinDigits()`; all numeric values through `ltr()` and a mono style.
- [ ] Class swatches on light surfaces have `classSwatchRing`.
- [ ] Status colours never used as data fills; signal never used as data fill.
- [ ] Reduced motion: every `Duration` literal in `lib/features` replaced by `AppMotion.d(context, …)`.
- [ ] Every test `Key` listed in this spec still exists (`atlas-*`, `compare-atlas`, `crop-*`, `explain-*`,
      `grid-*`, `history-*`, `legend-*`, `map-*`, `onboarding-*`, `open-demo-map`, `open-report`, `pick-camera`,
      `pick-gallery`, `report-card`, `report-share`, `sample-*`, `saved-*`, `stats-list`, `theme-toggle`,
      `threshold-note`, `toggle-all-classes`, `untrained-warning`, `why-uncertain`, `verdict-*`, `quality-*`,
      `how-list`); moved keys are re-pointed as noted in §3.5 and §4.
- [ ] Semantics: ProbabilityBar, ConfidenceReadout, MetricTile announce single merged labels; live camera announces
      only top-class changes; sheet handle has a button for non-drag users.
- [ ] Text scale 200 %: no clipped text in MetricTile, StatusPill, ViewerChip (chips scroll; tiles wrap to 1 column).
- [ ] Goldens regenerated for every screen: en/ar × light/dark × 100 %/200 % text (Workstream 2 matrix).
- [ ] `flutter analyze` clean, all tests pass; screenshots in `docs/screenshots/` retaken (needs the phone).
- [ ] Icon/splash replaced; `assets/brand/mark.png` regenerated; Plex Mono OFL file added and shown in Licences.

## Lead decision (overnight)
IBM Plex Mono is not on this machine, and downloading fonts needs the owner's OK. So the "mono numerals" style is implemented as IBM Plex Sans Arabic with `FontFeature.tabularFigures()`. That gives fixed-width digits and the same visual rhythm with no new asset. If the owner later wants true mono, swapping the font family in the numeral styles is a one-line change.
