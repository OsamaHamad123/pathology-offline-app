# External test pack: the app on images it has never seen

Research demo, not a diagnosis. This is a held-out check: nothing (threshold,
gate, model) was changed because of these images.

**Pack:** `research/external-test-pack` (see its README): 64 H&E tiles from
a separately published dataset (Kather et al. 2016, Zenodo 53169, 150×150 px,
8 per class),
8 3×3 mosaics (450×450), 12 non-tissue photos (scikit-image samples,
including an immunohistochemistry image).

**Not independent patients:** the dataset comes from the same research group as
PathMNIST, patient overlap can't be ruled out, and its 5,000 tiles come from
only 10 slides. (The pack's folder is named `tissue_new_patients`; that name is
not verified.)

**How it was run (2026-12-09):** emulator `PathoQA` (Android 16, x86_64),
app at commit c6f824c, int8 model v1.1.0, T = 0.85, answer threshold 0.898.
`integration_test/external_pack_test.dart` feeds every file through the app's
own `ClassifyCubit` exactly as a gallery import does (pick → default region =
largest centred square → colour gate → model → logit gate). For mosaics, the
centre cell (one original tile) was run as a second region. 84 files, 92 runs.
Seven images were also opened by hand in the release build through the
Android photo picker for the screenshots below.

## Summary

### 64 single tiles from the separately published dataset

| True class | n | Answered, correct | Answered, wrong | Not sure | Warned | Rejected as not tissue |
|---|---|---|---|---|---|---|
| Tumour | 8 | 0 | 0 | 1 | 0 | **7** |
| Lymphocytes | 8 | 0 | 0 | 2 | 0 | **6** |
| Normal mucosa | 8 | 3 | 0 | 4 | 0 | 1 |
| Stroma | 8 | 1 | 1 (mucus 92.0%) | 6 | 0 | 0 |
| Debris (debris/mucus) | 8 | 5 | 0 | 3 | 0 | 0 |
| Adipose | 8 | 2 | 0 | 4 | 2 | 0 |
| Complex stroma (no class) | 8 | – | 1 (mucus 93.0%) | 7 (good) | 0 | 0 |
| Empty / background | 8 | – | – | – | – | 8 (acceptable) |

Over the 56 real-tissue tiles (all classes except Empty):

- 13 were answered, 11 of them correctly.
- 27 were "not sure" (7 of these are Complex stroma, where "not sure" is the right answer).
- 2 were warned.
- **14 were rejected as "not tissue"**.

### Mosaics (16 runs)

- 4 correct: adipose (both regions), the debris centre cell, and the mucosa whole mosaic.
- 5 not sure: complex stroma (both regions, good), stroma (both regions), and the debris whole mosaic.
- 2 empty-glass rejections (acceptable).
- **5 false "not tissue" rejections**: tumour (both regions), lymphocytes (both regions), and the mucosa centre cell.

### Non-tissue: 12 of 12 rejected

- All 12 photos were refused before the model ran.
- That includes the hard case, immunohistochemistry (brown/blue stain), rejected as `notHeColours`.

## Finding: the "mostly dark" rule refuses real H&E from this dataset

All 19 refusals of real tissue (14 tiles and 5 mosaic runs) come from one
stage-1 rule: `mostlyDark` (share of very dark pixels, luma < 40, above 0.1).
The logit (Mahalanobis) stage refused none of them. Many tumour and lymphocyte
tiles in this dataset are dense with nuclei and darker than PathMNIST, so the
app stopped them before the model ran and called them "not tissue", which is
wrong.

The desktop Python copy of the pipeline shows the same on all 625 tiles per
class (stain-shift-pathology, `results/week4/external_app_pipeline.json`):
tumour 65.9%, lymphocytes 84.3%, mucosa 35.5% and complex 14.1% refused. The
8 tiles per class here are too few for rates of their own.

## Decision: keep blocking, fix the message

The first proposal was to turn the rule into a warning. It was dropped,
because the model itself is weak on these tiles: ignoring the gate, its top
class is right for 36.2% of the tumour tiles and 4.0% of the lymphocyte tiles.

What the rule blocks, on the 3,750 Kather-2016 tissue tiles (Complex and Empty
excluded; int8, same thresholds, `tools/dark_rule_effect.py`):

| Confident answers | With the rule | Without it | Extra answers | Extra that are wrong |
|---|---|---|---|---|
| All that pass the answer threshold | 1,089 (187 wrong, 17.2%) | 1,387 (448 wrong, 32.3%) | 298 | 261 (88%) |
| Of those, not held back by another gate warning | 1,036 (185 wrong, 17.9%) | 1,176 (293 wrong, 24.9%) | 140 | 108 (77%) |

So most of what the rule blocks would have been wrong, and the block stays:
same rule, same threshold (0.1), no "Classify anyway". Only the text changes.
When `mostlyDark` is the only reason, the app now says *"This image is darker
than the training images, so the model can't judge it"* (pill: "Too dark"). If
the colours are not H&E either, it still says "not tissue".

No gate decision changed, so the pack was not run again and every result in
this file stands. Screenshot 6 shows the old message.

These tiles were used to decide to keep the rule, so they are no longer an
untouched test set for it.

## Other observations

- **Confident wrong answers:**
  - Stroma tile 4 was called mucus at 92.0%.
  - Complex tile 5 was called mucus at 93.0%.
  - Debris tiles answered as mucus count as correct, because the pack accepts either.
- "Mucus" is the model's most frequent answer on this dataset's tiles, even when it isn't sure.
- **Adipose:**
  - 2 tiles were warned: one `unfamiliar` (logit stage), one `tooBright`.
  - 4 were "not sure". White fat is close to empty glass.
- **UI vs test pipeline:** the same images gave slightly different
  confidences through the real photo picker:
  - Stroma 2: 93.4% vs 92.7%.
  - Stroma 4: 91.7% vs 92.0%.
  - Complex 3: 40.8% vs 40.9%.
  - Mucosa mosaic: 97.3% vs 97.3%.
  - The outcome was the same in every case.
  - Likely cause: `image_picker` re-encoding the file (`imageQuality: 95`). Not verified.

## Screenshots (release build, emulator)

| | |
|---|---|
| ![](external_pack_screens/01_correct_STROMA_2.png) Correct: stroma 93.4% | ![](external_pack_screens/02_wrong_STROMA_4_as_mucus.png) Wrong: stroma tile shown as mucus 91.7% |
| ![](external_pack_screens/03_not_sure_COMPLEX_3.png) Not sure: complex stroma | ![](external_pack_screens/04_rejected_photo_coffee.png) Rejected photo |
| ![](external_pack_screens/05_rejected_IHC.png) Immunohistochemistry rejected | ![](external_pack_screens/06_false_reject_TUMOR_mosaic.png) False reject: tumour mosaic (mostly dark) |
| ![](external_pack_screens/07_correct_MUCOSA_mosaic.png) Correct: mucosa mosaic 97.3% | |

## Every run

| Image | Region | Expected | App outcome | Class (top) | Conf. | Gate reasons | Verdict |
|---|---|---|---|---|---|---|---|
| `not_tissue/astronaut.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | mostlyDark | ok |
| `not_tissue/brick.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours | ok |
| `not_tissue/camera.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours, mostlyDark | ok |
| `not_tissue/chelsea.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours | ok |
| `not_tissue/coffee.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours, mostlyDark | ok |
| `not_tissue/colorwheel.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours, mostlyDark | ok |
| `not_tissue/grass.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours | ok |
| `not_tissue/hubble_deep_field.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours, mostlyDark | ok |
| `not_tissue/immunohistochemistry.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours | ok |
| `not_tissue/retina.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours, mostlyDark | ok |
| `not_tissue/rocket.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours, mostlyDark | ok |
| `not_tissue/text.png` | centre square | not tissue / not sure | rejected (not tissue) |  |  | notHeColours | ok |
| `tissue_mosaics/ADIPOSE_3x3.png` | centre square | adipose | answered | adipose | 99.5% |  | correct |
| `tissue_mosaics/ADIPOSE_3x3.png` | centre cell | adipose | answered | adipose | 94.5% |  | correct |
| `tissue_mosaics/COMPLEX_3x3.png` | centre square | no class: not sure | not sure | smooth muscle | 52.4% |  | ok (not sure) |
| `tissue_mosaics/COMPLEX_3x3.png` | centre cell | no class: not sure | not sure | mucus | 84.7% |  | ok (not sure) |
| `tissue_mosaics/DEBRIS_3x3.png` | centre square | debris / mucus | not sure | mucus | 81.5% |  | not sure |
| `tissue_mosaics/DEBRIS_3x3.png` | centre cell | debris / mucus | answered | mucus | 90.2% |  | correct |
| `tissue_mosaics/EMPTY_3x3.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_mosaics/EMPTY_3x3.png` | centre cell | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_mosaics/LYMPHO_3x3.png` | centre square | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_mosaics/LYMPHO_3x3.png` | centre cell | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_mosaics/MUCOSA_3x3.png` | centre square | normal mucosa | answered | normal mucosa | 97.3% |  | correct |
| `tissue_mosaics/MUCOSA_3x3.png` | centre cell | normal mucosa | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_mosaics/STROMA_3x3.png` | centre square | stroma / smooth muscle | not sure | smooth muscle | 46.2% |  | not sure |
| `tissue_mosaics/STROMA_3x3.png` | centre cell | stroma / smooth muscle | not sure | debris | 86.6% |  | not sure |
| `tissue_mosaics/TUMOR_3x3.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_mosaics/TUMOR_3x3.png` | centre cell | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/ADIPOSE_0.png` | centre square | adipose | not sure | adipose | 28.9% |  | not sure |
| `tissue_new_patients/ADIPOSE_1.png` | centre square | adipose | not sure | adipose | 80.4% |  | not sure |
| `tissue_new_patients/ADIPOSE_2.png` | centre square | adipose | not sure | mucus | 52.1% |  | not sure |
| `tissue_new_patients/ADIPOSE_3.png` | centre square | adipose | answered | adipose | 96.2% |  | correct |
| `tissue_new_patients/ADIPOSE_4.png` | centre square | adipose | answered | adipose | 92.6% |  | correct |
| `tissue_new_patients/ADIPOSE_5.png` | centre square | adipose | warned | adipose | 37.2% | unfamiliar | warned |
| `tissue_new_patients/ADIPOSE_6.png` | centre square | adipose | not sure | adipose | 60.2% |  | not sure |
| `tissue_new_patients/ADIPOSE_7.png` | centre square | adipose | warned | adipose | 96.2% | tooBright | warned |
| `tissue_new_patients/COMPLEX_0.png` | centre square | no class: not sure | not sure | stroma | 72.2% |  | ok (not sure) |
| `tissue_new_patients/COMPLEX_1.png` | centre square | no class: not sure | not sure | debris | 77.2% |  | ok (not sure) |
| `tissue_new_patients/COMPLEX_2.png` | centre square | no class: not sure | not sure | mucus | 72.9% |  | ok (not sure) |
| `tissue_new_patients/COMPLEX_3.png` | centre square | no class: not sure | not sure | stroma | 40.9% |  | ok (not sure) |
| `tissue_new_patients/COMPLEX_4.png` | centre square | no class: not sure | not sure | mucus | 81.0% |  | ok (not sure) |
| `tissue_new_patients/COMPLEX_5.png` | centre square | no class: not sure | answered | mucus | 93.0% |  | WRONG |
| `tissue_new_patients/COMPLEX_6.png` | centre square | no class: not sure | not sure | mucus | 55.0% |  | ok (not sure) |
| `tissue_new_patients/COMPLEX_7.png` | centre square | no class: not sure | not sure | mucus | 66.6% |  | ok (not sure) |
| `tissue_new_patients/DEBRIS_0.png` | centre square | debris / mucus | not sure | mucus | 74.2% |  | not sure |
| `tissue_new_patients/DEBRIS_1.png` | centre square | debris / mucus | answered | mucus | 95.8% |  | correct |
| `tissue_new_patients/DEBRIS_2.png` | centre square | debris / mucus | not sure | mucus | 49.3% |  | not sure |
| `tissue_new_patients/DEBRIS_3.png` | centre square | debris / mucus | answered | mucus | 99.7% |  | correct |
| `tissue_new_patients/DEBRIS_4.png` | centre square | debris / mucus | answered | debris | 99.9% |  | correct |
| `tissue_new_patients/DEBRIS_5.png` | centre square | debris / mucus | answered | mucus | 92.1% |  | correct |
| `tissue_new_patients/DEBRIS_6.png` | centre square | debris / mucus | not sure | mucus | 40.9% |  | not sure |
| `tissue_new_patients/DEBRIS_7.png` | centre square | debris / mucus | answered | mucus | 100.0% |  | correct |
| `tissue_new_patients/EMPTY_0.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/EMPTY_1.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/EMPTY_2.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/EMPTY_3.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/EMPTY_4.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/EMPTY_5.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/EMPTY_6.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/EMPTY_7.png` | centre square | background (reject ok) | rejected (not tissue) |  |  | notHeColours | ok (rejected) |
| `tissue_new_patients/LYMPHO_0.png` | centre square | lymphocytes | not sure | mucus | 49.0% |  | not sure |
| `tissue_new_patients/LYMPHO_1.png` | centre square | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/LYMPHO_2.png` | centre square | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/LYMPHO_3.png` | centre square | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/LYMPHO_4.png` | centre square | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/LYMPHO_5.png` | centre square | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/LYMPHO_6.png` | centre square | lymphocytes | not sure | mucus | 66.0% |  | not sure |
| `tissue_new_patients/LYMPHO_7.png` | centre square | lymphocytes | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/MUCOSA_0.png` | centre square | normal mucosa | answered | normal mucosa | 92.2% |  | correct |
| `tissue_new_patients/MUCOSA_1.png` | centre square | normal mucosa | not sure | mucus | 58.5% |  | not sure |
| `tissue_new_patients/MUCOSA_2.png` | centre square | normal mucosa | answered | normal mucosa | 99.9% |  | correct |
| `tissue_new_patients/MUCOSA_3.png` | centre square | normal mucosa | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/MUCOSA_4.png` | centre square | normal mucosa | not sure | normal mucosa | 78.9% |  | not sure |
| `tissue_new_patients/MUCOSA_5.png` | centre square | normal mucosa | answered | normal mucosa | 92.7% |  | correct |
| `tissue_new_patients/MUCOSA_6.png` | centre square | normal mucosa | not sure | mucus | 79.0% |  | not sure |
| `tissue_new_patients/MUCOSA_7.png` | centre square | normal mucosa | not sure | mucus | 85.5% |  | not sure |
| `tissue_new_patients/STROMA_0.png` | centre square | stroma / smooth muscle | not sure | mucus | 49.8% |  | not sure |
| `tissue_new_patients/STROMA_1.png` | centre square | stroma / smooth muscle | not sure | smooth muscle | 85.1% |  | not sure |
| `tissue_new_patients/STROMA_2.png` | centre square | stroma / smooth muscle | answered | stroma | 92.7% |  | correct |
| `tissue_new_patients/STROMA_3.png` | centre square | stroma / smooth muscle | not sure | stroma | 88.5% |  | not sure |
| `tissue_new_patients/STROMA_4.png` | centre square | stroma / smooth muscle | answered | mucus | 92.0% |  | WRONG |
| `tissue_new_patients/STROMA_5.png` | centre square | stroma / smooth muscle | not sure | stroma | 75.3% |  | not sure |
| `tissue_new_patients/STROMA_6.png` | centre square | stroma / smooth muscle | not sure | stroma | 56.7% |  | not sure |
| `tissue_new_patients/STROMA_7.png` | centre square | stroma / smooth muscle | not sure | stroma | 54.0% |  | not sure |
| `tissue_new_patients/TUMOR_0.png` | centre square | tumour epithelium | not sure | debris | 54.5% |  | not sure |
| `tissue_new_patients/TUMOR_1.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/TUMOR_2.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/TUMOR_3.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/TUMOR_4.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/TUMOR_5.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/TUMOR_6.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
| `tissue_new_patients/TUMOR_7.png` | centre square | tumour epithelium | rejected (not tissue) |  |  | mostlyDark | FALSE REJECT |
