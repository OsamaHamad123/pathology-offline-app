// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pathology Tiles';

  @override
  String get navClassify => 'Classify';

  @override
  String get navHistory => 'History';

  @override
  String get navAbout => 'About';

  @override
  String get disclaimerShort => 'Research demo — not for diagnosis.';

  @override
  String get disclaimerLong =>
      'This app is a research demonstration of an offline image classifier. It is not a medical device, has not been clinically validated, and must not be used to diagnose, treat or make any decision about a patient.';

  @override
  String get offline => 'Offline';

  @override
  String get modelLoading => 'Loading model…';

  @override
  String get modelError => 'The model could not be loaded.';

  @override
  String get retry => 'Retry';

  @override
  String get untrainedWarning =>
      'Untrained model (random weights): outputs are meaningless. This build only tests the pipeline.';

  @override
  String modelVersion(String version) {
    return 'Version $version';
  }

  @override
  String get fromCamera => 'Camera';

  @override
  String get fromGallery => 'Gallery';

  @override
  String get pickHint =>
      'Take or choose a photo of an H&E-stained slide, then frame a region of tissue.';

  @override
  String get samplesTitle => 'Sample tiles';

  @override
  String get samplesSubtitle =>
      '64×64 tiles from the PathMNIST test set, true label shown';

  @override
  String get working => 'Running on this device…';

  @override
  String get cropTitle => 'Choose a region';

  @override
  String cropHint(int size) {
    return 'Pinch and drag so the square is filled with tissue. It will be resized to $size×$size pixels.';
  }

  @override
  String get cropReset => 'Reset';

  @override
  String get cropAnalyse => 'Analyse';

  @override
  String get resultTitle => 'Result';

  @override
  String get verdictConfident => 'Most likely';

  @override
  String get verdictUncertain => 'Uncertain — refer to a pathologist';

  @override
  String verdictUncertainBody(String confidence, String threshold) {
    return 'The model\'s confidence ($confidence) is below the threshold ($threshold), so it abstains instead of guessing.';
  }

  @override
  String bestGuess(String label, String confidence) {
    return 'Best guess if forced: $label ($confidence)';
  }

  @override
  String confidenceLabel(String value) {
    return 'Confidence $value';
  }

  @override
  String get probabilities => 'Class probabilities';

  @override
  String get thresholdMarker => 'threshold';

  @override
  String get inputTile => 'Model input';

  @override
  String get latencyInference => 'Inference';

  @override
  String get latencyTotal => 'Total';

  @override
  String get variantLabel => 'Model';

  @override
  String ms(String value) {
    return '$value ms';
  }

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmpty =>
      'No results yet. Classified tiles are saved here, on this device only.';

  @override
  String get historyClear => 'Clear history';

  @override
  String get historyClearConfirm =>
      'Delete all saved results from this device?';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get deleted => 'Deleted';

  @override
  String get undo => 'Undo';

  @override
  String get uncertainShort => 'Uncertain';

  @override
  String get sourceCamera => 'Camera';

  @override
  String get sourceGallery => 'Gallery';

  @override
  String get sourceSample => 'Sample';

  @override
  String get errorImage => 'That image could not be read.';

  @override
  String get errorInference => 'Inference failed.';

  @override
  String get errorStorage => 'Could not access saved results.';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutWhatTitle => 'What this is';

  @override
  String get aboutWhatBody =>
      'A small convolutional network classifies a 64×64 colour tile of colorectal tissue (H&E stain) into one of nine tissue types. Everything runs on this phone with ONNX Runtime: no image ever leaves the device. When the network is not confident enough, it abstains and says so (selective prediction).';

  @override
  String get aboutModelTitle => 'Model';

  @override
  String get aboutArchitecture => 'Architecture';

  @override
  String get aboutArchitectureValue =>
      '3 conv blocks (32→64→128), global pooling, linear';

  @override
  String get aboutParameters => 'Parameters';

  @override
  String get aboutInput => 'Input';

  @override
  String aboutInputValue(int size) {
    return '$size×$size RGB, NCHW';
  }

  @override
  String get aboutPreprocessing => 'Preprocessing';

  @override
  String get aboutThreshold => 'Abstain threshold';

  @override
  String aboutThresholdPlaceholder(String value) {
    return '$value (placeholder, not yet calibrated)';
  }

  @override
  String get aboutSource => 'Weights';

  @override
  String get aboutVariantTitle => 'Runtime variant';

  @override
  String get aboutVariantBody =>
      'int8 is the same network with quantised weights and activations: smaller and usually faster, with a tiny numeric difference.';

  @override
  String get aboutDataTitle => 'Training data';

  @override
  String get aboutDataBody =>
      'PathMNIST (MedMNIST v2, CC BY 4.0), derived from the NCT-CRC-HE-100K and CRC-VAL-HE-7K datasets of Kather et al. (2019): colorectal cancer histology tiles from a small number of centres.';

  @override
  String get aboutLimitsTitle => 'Limits';

  @override
  String get aboutLimit1 =>
      'Trained on 64×64 tiles at one magnification; a phone photo of a slide or a screen is a different kind of image.';

  @override
  String get aboutLimit2 =>
      'Stain and scanner differences between hospitals can change predictions; the companion study measures how much.';

  @override
  String get aboutLimit3 =>
      'Confidence is not correctness: a confident answer can still be wrong, and the threshold is only as good as the data it was chosen on.';

  @override
  String get aboutLimit4 =>
      'Nine tissue classes only; anything else (other organs, artefacts, text) still gets one of the nine labels or an abstention.';

  @override
  String get aboutLanguage => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get aboutLicences => 'Open-source licences';

  @override
  String get aboutAuthor => 'Osama Shurrab · MIT licence';

  @override
  String get classAdipose => 'Adipose';

  @override
  String get classBackground => 'Background';

  @override
  String get classDebris => 'Debris';

  @override
  String get classLymphocytes => 'Lymphocytes';

  @override
  String get classMucus => 'Mucus';

  @override
  String get classSmoothMuscle => 'Smooth muscle';

  @override
  String get classNormalMucosa => 'Normal mucosa';

  @override
  String get classStroma => 'Cancer-associated stroma';

  @override
  String get classTumour => 'Tumour epithelium';

  @override
  String get homeTagline => 'On-device tissue classifier';

  @override
  String get analyseTitle => 'Analyse a photo';

  @override
  String get cameraCaption => 'Photograph a slide';

  @override
  String get galleryCaption => 'Use a saved photo';

  @override
  String get demoMapTitle => 'Tissue map demo';

  @override
  String get demoMapBody =>
      'Map a 6×6 mosaic of real test tiles and compare it with the true labels.';

  @override
  String get newBadge => 'New';

  @override
  String get cropModeSingle => 'Single tile';

  @override
  String get cropModeMap => 'Tissue map';

  @override
  String get cropMap => 'Map tissue';

  @override
  String cropMapHint(int grid, int size) {
    return 'The square is split into $grid×$grid tiles; each is resized to $size×$size pixels and classified on its own.';
  }

  @override
  String get mapTitle => 'Tissue map';

  @override
  String mapRunning(int done, int total) {
    return 'Classifying tile $done of $total…';
  }

  @override
  String get mapViewModel => 'Model';

  @override
  String get mapViewTruth => 'True labels';

  @override
  String get mapOpacity => 'Overlay';

  @override
  String get mapTiles => 'Tiles';

  @override
  String get mapPerTile => 'Per tile';

  @override
  String mapAgreement(String value) {
    return 'Agreement with the true labels on confident tiles: $value';
  }

  @override
  String get mapAgreementNone =>
      'No confident tiles to compare with the true labels.';

  @override
  String get mapMosaicNote =>
      'A mosaic of separate test tiles, not a real slide.';

  @override
  String get mapTapHint => 'Tap a tile to see its probabilities.';

  @override
  String mapCellTitle(int row, int col) {
    return 'Row $row, column $col';
  }

  @override
  String mapTrueLabel(String label) {
    return 'True label: $label';
  }

  @override
  String showAllClasses(int count) {
    return 'Show all $count classes';
  }

  @override
  String showFewerClasses(int count) {
    return 'Show top $count';
  }

  @override
  String get gaugeLabel => 'confidence';

  @override
  String get onboarding1Title => 'Tissue classification, on your phone';

  @override
  String get onboarding1Body =>
      'A small neural network sorts a tile of colorectal tissue (H&E stain) into one of nine types. It runs entirely on this device: no image is uploaded.';

  @override
  String get onboarding2Title => 'It says when it is not sure';

  @override
  String get onboarding2Body =>
      'When the model\'s confidence is below a threshold, it does not guess. It shows “Uncertain — refer to a pathologist” instead.';

  @override
  String get onboarding3Title => 'A research demo, not a diagnosis';

  @override
  String get onboardingAccept =>
      'I understand this app must not be used for diagnosis or patient care.';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get aboutAppearance => 'Appearance';

  @override
  String get aboutTheme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get verdictAbstains => 'The model abstains';

  @override
  String get aboutTemperature => 'Temperature';

  @override
  String get aboutTestSelective => 'On the test set';

  @override
  String aboutTestSelectiveValue(String coverage, String risk) {
    return 'answers $coverage of tiles; $risk of those answers are wrong';
  }

  @override
  String get aboutThresholdNote =>
      'The temperature and threshold were chosen on validation tiles. On tiles from other sources, or under blur, JPEG or stain changes, the error rate among answers is higher; it is never zero.';

  @override
  String get explainTitle => 'Where the evidence came from';

  @override
  String explainBody(String name) {
    return 'Yellow and green areas pushed the model toward “$name”; clear areas did little. This is a class activation map: it shows where the model looked, not where a lesion is.';
  }

  @override
  String explainSemantics(String name) {
    return 'Tile with the map of evidence for $name';
  }

  @override
  String get explainUnavailable =>
      'Results from before this version have no saved map.';

  @override
  String get heatWeak => 'weak';

  @override
  String get heatStrong => 'strong';

  @override
  String whyTorn(String a, String pa, String b, String pb) {
    return 'Torn between $a ($pa) and $b ($pb).';
  }

  @override
  String whyWeak(String a, String pa) {
    return 'No class is convincing; the highest is $a ($pa).';
  }

  @override
  String get compareInAtlas => 'Compare with examples';

  @override
  String openAtlas(String name) {
    return 'What is $name?';
  }

  @override
  String get navAtlas => 'Atlas';

  @override
  String get atlasTitle => 'Tissue atlas';

  @override
  String get atlasCompareTitle => 'Compare classes';

  @override
  String get atlasIntro =>
      'The nine tissue types the model knows, with real 64×64 tiles from the validation set. The numbers are measured on the 7,180 test tiles.';

  @override
  String get atlasCompareIntro =>
      'The classes the model hesitated between, with real examples of each.';

  @override
  String atlasExample(String name, int n) {
    return '$name, example $n';
  }

  @override
  String atlasRecall(String recall, int n) {
    return 'Model on test tiles: $recall correct of $n';
  }

  @override
  String atlasConfused(String name, String rate) {
    return 'Most often mistaken for $name ($rate)';
  }

  @override
  String get infoAdipose =>
      'Fat tissue. The fat dissolves during slide preparation, so cells look like large empty bubbles with thin pink walls.';

  @override
  String get infoBackground =>
      'No usable tissue: slide background and empty areas. In this dataset these tiles are often a flat purple or grey, not white.';

  @override
  String get infoDebris =>
      'Dead cells and fragments (necrosis), often mixed with remnants of inflammation.';

  @override
  String get infoLymphocytes =>
      'Immune cells: dense sheets of small, round, dark-purple nuclei.';

  @override
  String get infoMucus =>
      'Mucus: pale, wispy, bluish or pink material with few cells.';

  @override
  String get infoSmoothMuscle =>
      'Bundles of long pink cells with cigar-shaped nuclei, from the wall of the bowel.';

  @override
  String get infoNormalMucosa =>
      'Healthy lining of the colon: regular glands (crypts) with mucus-filled goblet cells.';

  @override
  String get infoStroma =>
      'Connective tissue around a tumour: pink fibres with scattered spindle-shaped cells.';

  @override
  String get infoTumour =>
      'Colorectal cancer cells: crowded, irregular glands with large, dark nuclei.';

  @override
  String get mapViewCompare => 'Compare';

  @override
  String get mapCompareSplit => 'Model | True labels';

  @override
  String get mapShowCodes => 'Show class codes on the map';

  @override
  String mapCellSemantics(int row, int col, String what) {
    return 'Row $row, column $col: $what';
  }

  @override
  String get mapLegendHint => 'Tap a class below to highlight its tiles.';

  @override
  String get reportShare => 'Share report';

  @override
  String get reportShareText =>
      'Research demo result from Pathology Tiles (offline). Not a diagnosis.';

  @override
  String get reportPrivacy =>
      'The report is made on this phone. It leaves the phone only if you send it.';

  @override
  String reportRule(String threshold, String model) {
    return 'Answers only when confidence ≥ $threshold. Model $model.';
  }

  @override
  String get historySearch => 'Search by class';

  @override
  String get historyNoMatch => 'No results match.';

  @override
  String get filterAll => 'All';

  @override
  String get filterConfident => 'Answered';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsTotal => 'results';

  @override
  String get statsAnswered => 'answered';

  @override
  String get statsMeanConfidence => 'mean confidence';

  @override
  String get statsByClass => 'Answers by class';

  @override
  String statsUncertain(int n) {
    return 'Not sure: $n';
  }

  @override
  String get statsNote =>
      'These are counts of what you classified, not a measure of accuracy: your photos have no true labels.';

  @override
  String get qualitySevereTitle => 'This does not look like an H&E tissue tile';

  @override
  String get qualityTitle => 'Image quality may affect this result';

  @override
  String get qualityNotHe =>
      'The colours are outside the pink and purple of an H&E stain. The model was trained only on H&E, so ignore this result.';

  @override
  String get qualityGrayscale =>
      'The image has no colour. The model needs a colour H&E image.';

  @override
  String get qualityBlurry =>
      'The tile is very blurry (out of focus or upscaled).';

  @override
  String get qualityDark => 'The tile is very dark.';

  @override
  String get qualityWashedOut => 'The tile is very pale (overexposed).';

  @override
  String get mapSave => 'Save map to history';

  @override
  String get mapSaved => 'Map saved to history';

  @override
  String get savedMapsTitle => 'Saved maps';

  @override
  String savedMapSemantics(int rows, int cols) {
    return 'Saved $rows×$cols tissue map';
  }

  @override
  String get liveTitle => 'Live';

  @override
  String get liveCaption => 'Classify what the camera sees, as it sees it';

  @override
  String get liveHint =>
      'Hold the phone over the microscope eyepiece or a slide on a screen, and keep tissue inside the square.';

  @override
  String get liveStarting => 'Starting the camera…';

  @override
  String get livePermissionTitle => 'Camera access is off';

  @override
  String get livePermissionBody =>
      'Live mode needs the camera. Allow camera access for this app in the system settings, then try again.';

  @override
  String get liveNoCameraTitle => 'No camera found';

  @override
  String get liveNoCameraBody => 'This device has no camera the app can use.';

  @override
  String get liveFailedTitle => 'The camera stopped';

  @override
  String get liveFailedBody =>
      'The camera could not be opened, or it stopped sending frames. Another app may be using it.';

  @override
  String get livePaused => 'Paused while the app is in the background';

  @override
  String get liveAim => 'Aim at the tissue…';

  @override
  String get liveCapture => 'Freeze this frame and open the full result';

  @override
  String get liveCaptureShort => 'Capture';

  @override
  String get liveResume => 'Back to live';

  @override
  String get liveTorchOn => 'Turn the light on';

  @override
  String get liveTorchOff => 'Turn the light off';

  @override
  String get liveNoTorch => 'This camera has no light.';

  @override
  String liveStats(String fps, String latency) {
    return '$fps frames/s · $latency';
  }

  @override
  String get liveSmoothingNote =>
      'The label is averaged over the last few frames. Capture a frame to see the full result.';

  @override
  String get liveIssueNotHe => 'Not H&E colours';

  @override
  String get liveIssueGrayscale => 'No colour';

  @override
  String get liveIssueBlurry => 'Blurry';

  @override
  String get liveIssueDark => 'Too dark';

  @override
  String get liveIssueWashedOut => 'Too pale';

  @override
  String get liveReticle => 'Square the model classifies';

  @override
  String get sourceLive => 'Live camera';

  @override
  String get reportSharePdf => 'Share PDF report';

  @override
  String get reportShareImage => 'Share as image';

  @override
  String get reportPdfTileTitle => 'Tile classification report';

  @override
  String get reportPdfMapTitle => 'Tissue map report';

  @override
  String reportPdfDate(String date) {
    return 'Date: $date';
  }

  @override
  String get reportPdfTile => 'Tile';

  @override
  String get reportPdfEvidence => 'Evidence map';

  @override
  String get reportPdfTopThree => 'Top three classes';

  @override
  String get reportPdfAllClasses => 'Probability of every class';

  @override
  String get reportPdfQualityNone => 'No image-quality problems were detected.';

  @override
  String get reportPdfDetailsTitle => 'How to read this report';

  @override
  String reportPdfPage(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get reportPdfClass => 'Class';

  @override
  String get reportPdfTiles => 'Tiles';

  @override
  String get reportPdfShare => 'Share';

  @override
  String get reportPdfMapNote =>
      'Each tile was classified on its own. Hatched grey tiles are uncertain: the model abstained there.';

  @override
  String get reportPdfLimitsTitle => 'Limits';

  @override
  String get reportShareMap => 'Share map';

  @override
  String get reportMapImage => 'Share map image';

  @override
  String get reportBusy => 'Preparing…';

  @override
  String get aboutBenchmark => 'Benchmark this phone';

  @override
  String get aboutBenchmarkSubtitle =>
      'Time the model on the bundled sample tiles';

  @override
  String get benchmarkTitle => 'Benchmark this phone';

  @override
  String benchmarkIntro(int count) {
    return 'Runs the $count bundled sample tiles through the real on-device pipeline (preprocessing, inference and softmax) for each model variant, after a warm-up. Nothing leaves the phone.';
  }

  @override
  String get benchmarkRuns => 'Runs per variant';

  @override
  String get benchmarkStart => 'Start benchmark';

  @override
  String get benchmarkCancel => 'Cancel';

  @override
  String get benchmarkAgain => 'Run again';

  @override
  String benchmarkWarmup(String variant) {
    return 'Warming up $variant…';
  }

  @override
  String benchmarkProgress(String variant, int done, int total) {
    return '$variant: run $done of $total';
  }

  @override
  String get benchmarkMeasured => 'Measured just now on this phone';

  @override
  String get benchmarkMedian => 'Median';

  @override
  String get benchmarkP90 => '90th percentile';

  @override
  String get benchmarkMin => 'Fastest';

  @override
  String benchmarkRunsDone(int count) {
    return '$count runs';
  }

  @override
  String benchmarkSpeedup(String value) {
    return 'int8 vs fp32 (median): $value× as fast';
  }

  @override
  String benchmarkDevice(String os, int cores) {
    return '$os · $cores CPU cores';
  }

  @override
  String get benchmarkChartTitle => 'Distribution of run times';

  @override
  String benchmarkChartSemantics(String variants) {
    return 'Histogram of run times for $variants';
  }

  @override
  String get benchmarkCancelled => 'Benchmark cancelled.';

  @override
  String get benchmarkFailed => 'The benchmark could not run on this phone.';

  @override
  String get benchmarkNote =>
      'Times vary with temperature, battery saver and other apps. Each value is one tile, not a whole map.';

  @override
  String get reportPdfLegend => 'Classes on the map';

  @override
  String get howTitle => 'How it works';

  @override
  String get howSubtitle =>
      'Follow one real tile through the model, step by step';

  @override
  String get howLink => 'How does this work?';

  @override
  String get howIntro =>
      'One real tile from the demo mosaic, followed through every step the app takes. The pictures and numbers below are computed now, on this phone. Tap another tile in the photo to follow it instead.';

  @override
  String get howModelLoading => 'Loading the model…';

  @override
  String get howFailed => 'Could not run the walkthrough.';

  @override
  String get howStepPhoto => 'The photo';

  @override
  String howStepPhotoBody(int count, int grid, int width, int height) {
    return 'The demo mosaic: $count real PathMNIST test tiles on a $grid×$grid grid, $width×$height pixels. It is a mosaic, not a slide. The framed tile is the one followed below.';
  }

  @override
  String howCellSemantics(int n, int total, String label) {
    return 'Tile $n of $total, true label $label';
  }

  @override
  String get howStepCrop => 'Crop';

  @override
  String howStepCropBody(int px) {
    return 'The framed square is cut out of the photo: $px×$px pixels here. With your own photo you frame the square yourself.';
  }

  @override
  String howTrueLabel(String name) {
    return 'True label: $name';
  }

  @override
  String howStepResize(int size) {
    return 'Resize to $size×$size';
  }

  @override
  String howStepResizeBody(int size) {
    return 'The square is reduced to $size×$size pixels by averaging each block of pixels. This tile already has that size, so nothing changes; a camera photo loses most of its detail here. This is exactly what the network sees.';
  }

  @override
  String get howStepNormalise => 'Normalise';

  @override
  String get howStepNormaliseBody =>
      'Each colour channel becomes numbers: x = rgb / 255 − 0.5, so every value lies between −0.5 and 0.5. There is no stain normalisation and no per-channel mean or standard deviation.';

  @override
  String howNormaliseRange(String min, String max) {
    return 'This tile: from $min to $max';
  }

  @override
  String get howChannelRed => 'Red';

  @override
  String get howChannelGreen => 'Green';

  @override
  String get howChannelBlue => 'Blue';

  @override
  String howChannelSemantics(String channel) {
    return '$channel channel of the tile, as the network receives it';
  }

  @override
  String get howStepCnn => 'The network (SmallCNN)';

  @override
  String howStepCnnBody(String params) {
    return 'Three blocks halve the size while adding channels. Global average pooling and one linear layer then give one score per class. $params parameters in all.';
  }

  @override
  String get howLayerInput => 'Input tile';

  @override
  String howLayerBlock(int n) {
    return 'Block $n: 2 × (conv 3×3, batch norm, ReLU), then max pool 2×2';
  }

  @override
  String get howLayerPool => 'Global average pooling';

  @override
  String get howLayerLinear => 'Linear layer (dropout only in training)';

  @override
  String get howLayerCam =>
      'Same linear layer at each position: the evidence map';

  @override
  String get howStepLogits => 'Logits';

  @override
  String get howStepLogitsBody =>
      'The network\'s raw output: one score per class, in any range. Higher means more in favour; only the differences between scores matter.';

  @override
  String get howStepTemperature => 'Temperature scaling';

  @override
  String howStepTemperatureBody(String t) {
    return 'The scores are divided by T = $t before the next step. T was fitted on validation tiles. Below 1 it makes the probabilities a little more decisive; it never changes which class is on top.';
  }

  @override
  String get howStepSoftmax => 'Softmax';

  @override
  String get howStepSoftmaxBody =>
      'Softmax turns the scores into probabilities that add up to 100%. Top three classes, without and with the temperature:';

  @override
  String get howWithoutT => 'Without temperature (T = 1)';

  @override
  String howWithT(String t) {
    return 'With T = $t';
  }

  @override
  String get howStepThreshold => 'Threshold';

  @override
  String howStepThresholdBody(String threshold) {
    return 'The app names a class only if the top probability is at least $threshold. Otherwise it abstains. The line on each bar is the threshold.';
  }

  @override
  String howAnswer(String name, String p) {
    return 'Answers: $name ($p)';
  }

  @override
  String howAbstain(String p) {
    return 'Abstains: uncertain, refer to a pathologist ($p is below the threshold)';
  }

  @override
  String get howStepEvidence => 'Evidence map';

  @override
  String howStepEvidenceBody(int n) {
    return 'The same final layer, applied at each of the $n×$n positions before pooling, shows where the evidence for a class came from. For this network it equals Grad-CAM. It shows where the model looked, not where a lesion is.';
  }

  @override
  String get howTradeoffTitle => 'Move the threshold';

  @override
  String howTradeoffBody(String n, String variant) {
    return 'Measured on all $n PathMNIST test tiles with the shipped $variant model. A higher threshold answers fewer tiles and is right more often on those it answers.';
  }

  @override
  String get howThresholdLabel => 'Threshold';

  @override
  String get howCoverage => 'Answered';

  @override
  String howCoverageValue(String share, String count, String total) {
    return '$share ($count of $total)';
  }

  @override
  String get howSelectiveAccuracy => 'Correct among answered';

  @override
  String get howShipped => 'Shipped threshold';

  @override
  String get howResetShipped => 'Back to the shipped threshold';

  @override
  String get howAxisCoverage => 'Share answered';

  @override
  String get howAxisAccuracy => 'Correct among answered';

  @override
  String howChartSemantics(String t, String coverage, String accuracy) {
    return 'Chart of correct answers against share answered. At threshold $t: $coverage answered, $accuracy correct.';
  }

  @override
  String get howTradeoffNote =>
      'These tiles resemble the training data. On other labs, stains or scanners, fewer tiles are answered and more answers are wrong.';

  @override
  String get cardTitle => 'Model card';

  @override
  String get cardSubtitle =>
      'Intended use, data, measured performance and limitations';

  @override
  String get cardFailed => 'Could not load the model card data.';

  @override
  String get cardIntendedTitle => 'Intended use';

  @override
  String get cardIntendedBody =>
      'A research and teaching demo: it shows how a small network classifies 64×64 H&E tiles of colorectal tissue offline, and when it declines to answer.';

  @override
  String get cardNotIntendedTitle => 'Not intended for';

  @override
  String get cardNotIntended1 =>
      'Diagnosis, screening, or any decision about a patient.';

  @override
  String get cardNotIntended2 =>
      'Whole slides, other organs, other stains, or frozen sections.';

  @override
  String get cardNotIntended3 =>
      'Images unlike PathMNIST tiles: the model has never seen them and can be confidently wrong.';

  @override
  String get cardDataTitle => 'Training data';

  @override
  String cardDataBody(String dataset, String source, String licence) {
    return '$dataset, from $source. Licence: $licence.';
  }

  @override
  String cardSplits(String train, String val, String test) {
    return '$train training, $val validation and $test test tiles. The test tiles come from different patients than the training tiles.';
  }

  @override
  String get cardMetricsTitle => 'Measured performance';

  @override
  String get cardAccuracy => 'Test accuracy';

  @override
  String cardAccuracyValue(String fp32, String int8, String n) {
    return '$fp32 (fp32), $int8 (int8) on $n tiles';
  }

  @override
  String get cardAgreement => 'int8 agrees with fp32';

  @override
  String get cardSelective => 'At the shipped threshold';

  @override
  String get cardEce => 'Calibration error (ECE, 15 bins)';

  @override
  String cardEceValue(String plain, String scaled, String t) {
    return '$plain at T = 1, $scaled at T = $t';
  }

  @override
  String get cardEceNote =>
      'Measured on the test tiles. The temperature was fitted on validation tiles to set the abstention; on this test set it does not lower the calibration error.';

  @override
  String get cardRecallTitle => 'Recall per class (test set)';

  @override
  String get cardRecallNote =>
      'Share of each class\'s test tiles the model labels correctly, before abstention.';

  @override
  String cardRecallSemantics(String name, String recall) {
    return '$name: recall $recall';
  }

  @override
  String get cardConfusionsTitle => 'Known confusions';

  @override
  String get cardConfusionsBody =>
      'Smooth muscle and stroma look alike at 64×64 pixels: both are bands of pink, spindle-shaped cells. The largest mix-ups on the test set:';

  @override
  String cardConfusionRow(String source, String target, String rate) {
    return '$source taken for $target: $rate of its tiles';
  }

  @override
  String get cardShiftTitle => 'Under stain and scanner shift';

  @override
  String get cardShiftBody =>
      'Simulated shifts of the test tiles (levels 1 to 3), same model in PyTorch, shipped threshold.';

  @override
  String get cardShiftCondition => 'Condition';

  @override
  String get cardShiftAccuracy => 'Accuracy';

  @override
  String get cardShiftAnswered => 'Answered';

  @override
  String get cardShiftWrong => 'Wrong among answered';

  @override
  String get shiftClean => 'Clean';

  @override
  String shiftStain(int level) {
    return 'Stain $level';
  }

  @override
  String shiftBlur(int level) {
    return 'Blur $level';
  }

  @override
  String shiftJpeg(int level) {
    return 'JPEG $level';
  }

  @override
  String shiftNoise(int level) {
    return 'Noise $level';
  }

  @override
  String get cardLimitsTitle => 'Limitations';

  @override
  String get cardLimit1 =>
      'Trained and tested on one public dataset; never validated clinically.';

  @override
  String get cardLimit2 =>
      'It sees 64×64 pixels only: no context from the surrounding tissue.';

  @override
  String get cardLimit3 =>
      'The threshold was set on validation tiles. On new sources fewer tiles are answered and more answers are wrong (see the shift table).';

  @override
  String get cardLimit4 =>
      'The evidence map shows where the model looked, not why, and not where a lesion is.';

  @override
  String get cardEthicsTitle => 'Ethical notes';

  @override
  String get cardEthics1 =>
      'Not a medical device. Abstaining is intended: the app should say “uncertain” rather than guess.';

  @override
  String get cardEthics2 =>
      'Everything runs on the phone; no image leaves it unless you share it.';

  @override
  String get cardEthics3 =>
      'The tiles come from a public, de-identified dataset; credit goes to its authors (Kather et al. 2019; Yang et al., MedMNIST v2).';

  @override
  String get cardVersionTitle => 'Version';

  @override
  String get cardSourcesNote =>
      'Every number on this page is read from files shipped with the app: results/export_report.json, results/tta_report.json, assets/atlas/atlas.json and assets/model_card/risk_coverage.json.';

  @override
  String get pillConfident => 'Confident';

  @override
  String get pillRejected => 'Not tissue';

  @override
  String get pillCheckPhoto => 'Check photo';

  @override
  String get modelReady => 'Model ready';

  @override
  String get betaBadge => 'Beta';

  @override
  String get liveNotVerified => 'Not verified on all phones';

  @override
  String get sheetExpand => 'Expand result';

  @override
  String get sheetCollapse => 'Collapse result';

  @override
  String get gatePassed => 'passed';

  @override
  String get gateFailed => 'failed';

  @override
  String gateLimit(String value) {
    return 'limit $value';
  }

  @override
  String get rejectAnnounce => 'Not a tissue tile.';

  @override
  String rejectFailed(String gates) {
    return 'Failed: $gates.';
  }

  @override
  String get rejectWhy =>
      'The model only knows 9 colorectal tissue types; it does not guess on other images.';

  @override
  String get rejectTryAnother => 'Try another photo';

  @override
  String get rejectHowCheck => 'How the check works';

  @override
  String get gateColour => 'Colour check';

  @override
  String get gateExposure => 'Exposure';

  @override
  String get gateBlur => 'Sharpness';

  @override
  String get gateOod => 'Model familiarity';

  @override
  String get viewerImage => 'Image';

  @override
  String get viewerEvidence => 'Evidence';

  @override
  String inputTileSemantics(int size) {
    return 'Input tile, $size by $size pixels';
  }

  @override
  String get mapCodesShort => 'Codes';

  @override
  String mapCellsCount(int n) {
    return '$n tiles';
  }

  @override
  String get mapAllCells => 'All tiles';

  @override
  String mapAgreementPill(String value) {
    return '$value agreement';
  }

  @override
  String get savedMapDelete => 'Delete map';

  @override
  String get savedMapDeleteConfirm => 'Delete this saved map from this device?';

  @override
  String get historyEmptyTitle => 'No results yet';

  @override
  String get historyEmptyBody =>
      'Classified tiles are saved here, on this device only.';

  @override
  String get historyAnalyseSample => 'Analyse a sample';

  @override
  String get historyClearFilters => 'Clear filters';

  @override
  String get onboardingTick => 'Tick the box to continue';

  @override
  String onboardingStepOf(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String get aboutSettings => 'Settings';

  @override
  String get atlasRecallLabel => 'Recall on test tiles';

  @override
  String get atlasTestTiles => 'Test tiles';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String seeAllSamples(int n) {
    return '$n tiles';
  }

  @override
  String statsExcluded(int n) {
    return '$n uncertain results are not counted by class.';
  }

  @override
  String get benchmarkDeviceTitle => 'This device';

  @override
  String resultMeta(int size, String source, String date) {
    return '$size×$size · $source · $date';
  }

  @override
  String get gateRejectTitle => 'This doesn\'t look like an H&E tissue image';

  @override
  String get gateWarnTitle => 'This may not be an H&E tissue image';

  @override
  String get gateReasonColours =>
      'Its colours are not the pink and purple of an H&E stain.';

  @override
  String get gateTooDarkTitle =>
      'This image is darker than the training images, so the model can\'t judge it';

  @override
  String get pillTooDark => 'Too dark';

  @override
  String get gateReasonMostlyDark => 'Many of its pixels are nearly black.';

  @override
  String get gateReasonTooDark => 'The image is too dark.';

  @override
  String get gateReasonTooBright => 'The image is washed out (too bright).';

  @override
  String get gateReasonBlurred =>
      'The image is blurred or has too little detail.';

  @override
  String get gateReasonUnfamiliar =>
      'The model finds it unlike the tiles it was trained on.';

  @override
  String get gateMostlyNotTissue =>
      'Most of the selected area does not look like tissue.';

  @override
  String get gateNoResult =>
      'No class is shown, and nothing is saved to the history.';

  @override
  String get gateTipsTitle => 'For a usable picture';

  @override
  String get gateTipStain =>
      'Photograph a glass slide stained with H&E (pink and purple), not other objects or a screen.';

  @override
  String get gateTipFill =>
      'Fill the frame with tissue; leave out the slide\'s edges and the background.';

  @override
  String get gateTipFocus =>
      'Hold the phone steady, tap to focus and use even light.';

  @override
  String get gateClassifyAnyway => 'Classify anyway (research)';

  @override
  String get gateClassifyAnywayNote =>
      'The result may mean nothing: the model was trained only on H&E tiles.';

  @override
  String get gateChooseAnother => 'Choose another image';

  @override
  String get mapNotTissue => 'No class';

  @override
  String get mapTooDarkCell =>
      'This tile is darker than the training images, so the model can\'t judge it and it has no class.';

  @override
  String get mapNotTissueCell =>
      'This tile does not look like H&E tissue, so it has no class.';

  @override
  String get mapRefusedNote =>
      'The map was not made. Frame an area that is mostly stained tissue.';

  @override
  String get gateSkipped => 'not checked';
}
