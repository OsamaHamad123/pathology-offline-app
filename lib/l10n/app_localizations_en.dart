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
  String get samplesTitle => 'Or try a sample tile';

  @override
  String get samplesSubtitle => '64×64 tiles from the PathMNIST test set';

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
}
