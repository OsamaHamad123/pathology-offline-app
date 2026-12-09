import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Pathology Tiles'**
  String get appTitle;

  /// No description provided for @navClassify.
  ///
  /// In en, this message translates to:
  /// **'Classify'**
  String get navClassify;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get navAbout;

  /// No description provided for @disclaimerShort.
  ///
  /// In en, this message translates to:
  /// **'Research demo — not for diagnosis.'**
  String get disclaimerShort;

  /// No description provided for @disclaimerLong.
  ///
  /// In en, this message translates to:
  /// **'This app is a research demonstration of an offline image classifier. It is not a medical device, has not been clinically validated, and must not be used to diagnose, treat or make any decision about a patient.'**
  String get disclaimerLong;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @modelLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading model…'**
  String get modelLoading;

  /// No description provided for @modelError.
  ///
  /// In en, this message translates to:
  /// **'The model could not be loaded.'**
  String get modelError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @untrainedWarning.
  ///
  /// In en, this message translates to:
  /// **'Untrained model (random weights): outputs are meaningless. This build only tests the pipeline.'**
  String get untrainedWarning;

  /// No description provided for @modelVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String modelVersion(String version);

  /// No description provided for @fromCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get fromCamera;

  /// No description provided for @fromGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get fromGallery;

  /// No description provided for @pickHint.
  ///
  /// In en, this message translates to:
  /// **'Take or choose a photo of an H&E-stained slide, then frame a region of tissue.'**
  String get pickHint;

  /// No description provided for @samplesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample tiles'**
  String get samplesTitle;

  /// No description provided for @samplesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'64×64 tiles from the PathMNIST test set, true label shown'**
  String get samplesSubtitle;

  /// No description provided for @working.
  ///
  /// In en, this message translates to:
  /// **'Running on this device…'**
  String get working;

  /// No description provided for @cropTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a region'**
  String get cropTitle;

  /// No description provided for @cropHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch and drag so the square is filled with tissue. It will be resized to {size}×{size} pixels.'**
  String cropHint(int size);

  /// No description provided for @cropReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get cropReset;

  /// No description provided for @cropAnalyse.
  ///
  /// In en, this message translates to:
  /// **'Analyse'**
  String get cropAnalyse;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get resultTitle;

  /// No description provided for @verdictConfident.
  ///
  /// In en, this message translates to:
  /// **'Most likely'**
  String get verdictConfident;

  /// No description provided for @verdictUncertain.
  ///
  /// In en, this message translates to:
  /// **'Uncertain — refer to a pathologist'**
  String get verdictUncertain;

  /// No description provided for @verdictUncertainBody.
  ///
  /// In en, this message translates to:
  /// **'The model\'s confidence ({confidence}) is below the threshold ({threshold}), so it abstains instead of guessing.'**
  String verdictUncertainBody(String confidence, String threshold);

  /// No description provided for @bestGuess.
  ///
  /// In en, this message translates to:
  /// **'Best guess if forced: {label} ({confidence})'**
  String bestGuess(String label, String confidence);

  /// No description provided for @confidenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Confidence {value}'**
  String confidenceLabel(String value);

  /// No description provided for @probabilities.
  ///
  /// In en, this message translates to:
  /// **'Class probabilities'**
  String get probabilities;

  /// No description provided for @thresholdMarker.
  ///
  /// In en, this message translates to:
  /// **'threshold'**
  String get thresholdMarker;

  /// No description provided for @inputTile.
  ///
  /// In en, this message translates to:
  /// **'Model input'**
  String get inputTile;

  /// No description provided for @latencyInference.
  ///
  /// In en, this message translates to:
  /// **'Inference'**
  String get latencyInference;

  /// No description provided for @latencyTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get latencyTotal;

  /// No description provided for @variantLabel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get variantLabel;

  /// No description provided for @ms.
  ///
  /// In en, this message translates to:
  /// **'{value} ms'**
  String ms(String value);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No results yet. Classified tiles are saved here, on this device only.'**
  String get historyEmpty;

  /// No description provided for @historyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get historyClear;

  /// No description provided for @historyClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all saved results from this device?'**
  String get historyClearConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @uncertainShort.
  ///
  /// In en, this message translates to:
  /// **'Uncertain'**
  String get uncertainShort;

  /// No description provided for @sourceCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get sourceCamera;

  /// No description provided for @sourceGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get sourceGallery;

  /// No description provided for @sourceSample.
  ///
  /// In en, this message translates to:
  /// **'Sample'**
  String get sourceSample;

  /// No description provided for @errorImage.
  ///
  /// In en, this message translates to:
  /// **'That image could not be read.'**
  String get errorImage;

  /// No description provided for @errorInference.
  ///
  /// In en, this message translates to:
  /// **'Inference failed.'**
  String get errorInference;

  /// No description provided for @errorStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not access saved results.'**
  String get errorStorage;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'What this is'**
  String get aboutWhatTitle;

  /// No description provided for @aboutWhatBody.
  ///
  /// In en, this message translates to:
  /// **'A small convolutional network classifies a 64×64 colour tile of colorectal tissue (H&E stain) into one of nine tissue types. Everything runs on this phone with ONNX Runtime: no image ever leaves the device. When the network is not confident enough, it abstains and says so (selective prediction).'**
  String get aboutWhatBody;

  /// No description provided for @aboutModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get aboutModelTitle;

  /// No description provided for @aboutArchitecture.
  ///
  /// In en, this message translates to:
  /// **'Architecture'**
  String get aboutArchitecture;

  /// No description provided for @aboutArchitectureValue.
  ///
  /// In en, this message translates to:
  /// **'3 conv blocks (32→64→128), global pooling, linear'**
  String get aboutArchitectureValue;

  /// No description provided for @aboutParameters.
  ///
  /// In en, this message translates to:
  /// **'Parameters'**
  String get aboutParameters;

  /// No description provided for @aboutInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get aboutInput;

  /// No description provided for @aboutInputValue.
  ///
  /// In en, this message translates to:
  /// **'{size}×{size} RGB, NCHW'**
  String aboutInputValue(int size);

  /// No description provided for @aboutPreprocessing.
  ///
  /// In en, this message translates to:
  /// **'Preprocessing'**
  String get aboutPreprocessing;

  /// No description provided for @aboutThreshold.
  ///
  /// In en, this message translates to:
  /// **'Abstain threshold'**
  String get aboutThreshold;

  /// No description provided for @aboutThresholdPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'{value} (placeholder, not yet calibrated)'**
  String aboutThresholdPlaceholder(String value);

  /// No description provided for @aboutSource.
  ///
  /// In en, this message translates to:
  /// **'Weights'**
  String get aboutSource;

  /// No description provided for @aboutVariantTitle.
  ///
  /// In en, this message translates to:
  /// **'Runtime variant'**
  String get aboutVariantTitle;

  /// No description provided for @aboutVariantBody.
  ///
  /// In en, this message translates to:
  /// **'int8 is the same network with quantised weights and activations: smaller and usually faster, with a tiny numeric difference.'**
  String get aboutVariantBody;

  /// No description provided for @aboutDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Training data'**
  String get aboutDataTitle;

  /// No description provided for @aboutDataBody.
  ///
  /// In en, this message translates to:
  /// **'PathMNIST (MedMNIST v2, CC BY 4.0), derived from the NCT-CRC-HE-100K and CRC-VAL-HE-7K datasets of Kather et al. (2019): colorectal cancer histology tiles from a small number of centres.'**
  String get aboutDataBody;

  /// No description provided for @aboutLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get aboutLimitsTitle;

  /// No description provided for @aboutLimit1.
  ///
  /// In en, this message translates to:
  /// **'Trained on 64×64 tiles at one magnification; a phone photo of a slide or a screen is a different kind of image.'**
  String get aboutLimit1;

  /// No description provided for @aboutLimit2.
  ///
  /// In en, this message translates to:
  /// **'Stain and scanner differences between hospitals can change predictions; the companion study measures how much.'**
  String get aboutLimit2;

  /// No description provided for @aboutLimit3.
  ///
  /// In en, this message translates to:
  /// **'Confidence is not correctness: a confident answer can still be wrong, and the threshold is only as good as the data it was chosen on.'**
  String get aboutLimit3;

  /// No description provided for @aboutLimit4.
  ///
  /// In en, this message translates to:
  /// **'Nine tissue classes only; anything else (other organs, artefacts, text) still gets one of the nine labels or an abstention.'**
  String get aboutLimit4;

  /// No description provided for @aboutLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get aboutLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @aboutLicences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get aboutLicences;

  /// No description provided for @aboutAuthor.
  ///
  /// In en, this message translates to:
  /// **'Osama Shurrab · MIT licence'**
  String get aboutAuthor;

  /// No description provided for @classAdipose.
  ///
  /// In en, this message translates to:
  /// **'Adipose'**
  String get classAdipose;

  /// No description provided for @classBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get classBackground;

  /// No description provided for @classDebris.
  ///
  /// In en, this message translates to:
  /// **'Debris'**
  String get classDebris;

  /// No description provided for @classLymphocytes.
  ///
  /// In en, this message translates to:
  /// **'Lymphocytes'**
  String get classLymphocytes;

  /// No description provided for @classMucus.
  ///
  /// In en, this message translates to:
  /// **'Mucus'**
  String get classMucus;

  /// No description provided for @classSmoothMuscle.
  ///
  /// In en, this message translates to:
  /// **'Smooth muscle'**
  String get classSmoothMuscle;

  /// No description provided for @classNormalMucosa.
  ///
  /// In en, this message translates to:
  /// **'Normal mucosa'**
  String get classNormalMucosa;

  /// No description provided for @classStroma.
  ///
  /// In en, this message translates to:
  /// **'Cancer-associated stroma'**
  String get classStroma;

  /// No description provided for @classTumour.
  ///
  /// In en, this message translates to:
  /// **'Tumour epithelium'**
  String get classTumour;

  /// No description provided for @homeTagline.
  ///
  /// In en, this message translates to:
  /// **'On-device tissue classifier'**
  String get homeTagline;

  /// No description provided for @analyseTitle.
  ///
  /// In en, this message translates to:
  /// **'Analyse a photo'**
  String get analyseTitle;

  /// No description provided for @cameraCaption.
  ///
  /// In en, this message translates to:
  /// **'Photograph a slide'**
  String get cameraCaption;

  /// No description provided for @galleryCaption.
  ///
  /// In en, this message translates to:
  /// **'Use a saved photo'**
  String get galleryCaption;

  /// No description provided for @demoMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Tissue map demo'**
  String get demoMapTitle;

  /// No description provided for @demoMapBody.
  ///
  /// In en, this message translates to:
  /// **'Map a 6×6 mosaic of real test tiles and compare it with the true labels.'**
  String get demoMapBody;

  /// No description provided for @newBadge.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newBadge;

  /// No description provided for @cropModeSingle.
  ///
  /// In en, this message translates to:
  /// **'Single tile'**
  String get cropModeSingle;

  /// No description provided for @cropModeMap.
  ///
  /// In en, this message translates to:
  /// **'Tissue map'**
  String get cropModeMap;

  /// No description provided for @cropMap.
  ///
  /// In en, this message translates to:
  /// **'Map tissue'**
  String get cropMap;

  /// No description provided for @cropMapHint.
  ///
  /// In en, this message translates to:
  /// **'The square is split into {grid}×{grid} tiles; each is resized to {size}×{size} pixels and classified on its own.'**
  String cropMapHint(int grid, int size);

  /// No description provided for @mapTitle.
  ///
  /// In en, this message translates to:
  /// **'Tissue map'**
  String get mapTitle;

  /// No description provided for @mapRunning.
  ///
  /// In en, this message translates to:
  /// **'Classifying tile {done} of {total}…'**
  String mapRunning(int done, int total);

  /// No description provided for @mapViewModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get mapViewModel;

  /// No description provided for @mapViewTruth.
  ///
  /// In en, this message translates to:
  /// **'True labels'**
  String get mapViewTruth;

  /// No description provided for @mapOpacity.
  ///
  /// In en, this message translates to:
  /// **'Overlay'**
  String get mapOpacity;

  /// No description provided for @mapTiles.
  ///
  /// In en, this message translates to:
  /// **'Tiles'**
  String get mapTiles;

  /// No description provided for @mapPerTile.
  ///
  /// In en, this message translates to:
  /// **'Per tile'**
  String get mapPerTile;

  /// No description provided for @mapAgreement.
  ///
  /// In en, this message translates to:
  /// **'Agreement with the true labels on confident tiles: {value}'**
  String mapAgreement(String value);

  /// No description provided for @mapAgreementNone.
  ///
  /// In en, this message translates to:
  /// **'No confident tiles to compare with the true labels.'**
  String get mapAgreementNone;

  /// No description provided for @mapMosaicNote.
  ///
  /// In en, this message translates to:
  /// **'A mosaic of separate test tiles, not a real slide.'**
  String get mapMosaicNote;

  /// No description provided for @mapTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a tile to see its probabilities.'**
  String get mapTapHint;

  /// No description provided for @mapCellTitle.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {col}'**
  String mapCellTitle(int row, int col);

  /// No description provided for @mapTrueLabel.
  ///
  /// In en, this message translates to:
  /// **'True label: {label}'**
  String mapTrueLabel(String label);

  /// No description provided for @showAllClasses.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} classes'**
  String showAllClasses(int count);

  /// No description provided for @showFewerClasses.
  ///
  /// In en, this message translates to:
  /// **'Show top {count}'**
  String showFewerClasses(int count);

  /// No description provided for @gaugeLabel.
  ///
  /// In en, this message translates to:
  /// **'confidence'**
  String get gaugeLabel;

  /// No description provided for @onboarding1Title.
  ///
  /// In en, this message translates to:
  /// **'Tissue classification, on your phone'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Body.
  ///
  /// In en, this message translates to:
  /// **'A small neural network sorts a tile of colorectal tissue (H&E stain) into one of nine types. It runs entirely on this device: no image is uploaded.'**
  String get onboarding1Body;

  /// No description provided for @onboarding2Title.
  ///
  /// In en, this message translates to:
  /// **'It says when it is not sure'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Body.
  ///
  /// In en, this message translates to:
  /// **'When the model\'s confidence is below a threshold, it does not guess. It shows “Uncertain — refer to a pathologist” instead.'**
  String get onboarding2Body;

  /// No description provided for @onboarding3Title.
  ///
  /// In en, this message translates to:
  /// **'A research demo, not a diagnosis'**
  String get onboarding3Title;

  /// No description provided for @onboardingAccept.
  ///
  /// In en, this message translates to:
  /// **'I understand this app must not be used for diagnosis or patient care.'**
  String get onboardingAccept;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingStart;

  /// No description provided for @aboutAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get aboutAppearance;

  /// No description provided for @aboutTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get aboutTheme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @verdictAbstains.
  ///
  /// In en, this message translates to:
  /// **'The model abstains'**
  String get verdictAbstains;

  /// No description provided for @aboutTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get aboutTemperature;

  /// No description provided for @aboutTestSelective.
  ///
  /// In en, this message translates to:
  /// **'On the test set'**
  String get aboutTestSelective;

  /// No description provided for @aboutTestSelectiveValue.
  ///
  /// In en, this message translates to:
  /// **'answers {coverage} of tiles; {risk} of those answers are wrong'**
  String aboutTestSelectiveValue(String coverage, String risk);

  /// No description provided for @aboutThresholdNote.
  ///
  /// In en, this message translates to:
  /// **'The temperature and threshold were chosen on validation tiles. On tiles from other sources, or under blur, JPEG or stain changes, the error rate among answers is higher; it is never zero.'**
  String get aboutThresholdNote;

  /// No description provided for @explainTitle.
  ///
  /// In en, this message translates to:
  /// **'Where the evidence came from'**
  String get explainTitle;

  /// No description provided for @explainBody.
  ///
  /// In en, this message translates to:
  /// **'Yellow and green areas pushed the model toward “{name}”; clear areas did little. This is a class activation map: it shows where the model looked, not where a lesion is.'**
  String explainBody(String name);

  /// No description provided for @explainSemantics.
  ///
  /// In en, this message translates to:
  /// **'Tile with the map of evidence for {name}'**
  String explainSemantics(String name);

  /// No description provided for @explainUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Results from before this version have no saved map.'**
  String get explainUnavailable;

  /// No description provided for @heatWeak.
  ///
  /// In en, this message translates to:
  /// **'weak'**
  String get heatWeak;

  /// No description provided for @heatStrong.
  ///
  /// In en, this message translates to:
  /// **'strong'**
  String get heatStrong;

  /// No description provided for @whyTorn.
  ///
  /// In en, this message translates to:
  /// **'Torn between {a} ({pa}) and {b} ({pb}).'**
  String whyTorn(String a, String pa, String b, String pb);

  /// No description provided for @whyWeak.
  ///
  /// In en, this message translates to:
  /// **'No class is convincing; the highest is {a} ({pa}).'**
  String whyWeak(String a, String pa);

  /// No description provided for @compareInAtlas.
  ///
  /// In en, this message translates to:
  /// **'Compare with examples'**
  String get compareInAtlas;

  /// No description provided for @openAtlas.
  ///
  /// In en, this message translates to:
  /// **'What is {name}?'**
  String openAtlas(String name);

  /// No description provided for @navAtlas.
  ///
  /// In en, this message translates to:
  /// **'Atlas'**
  String get navAtlas;

  /// No description provided for @atlasTitle.
  ///
  /// In en, this message translates to:
  /// **'Tissue atlas'**
  String get atlasTitle;

  /// No description provided for @atlasCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare classes'**
  String get atlasCompareTitle;

  /// No description provided for @atlasIntro.
  ///
  /// In en, this message translates to:
  /// **'The nine tissue types the model knows, with real 64×64 tiles from the validation set. The numbers are measured on the 7,180 test tiles.'**
  String get atlasIntro;

  /// No description provided for @atlasCompareIntro.
  ///
  /// In en, this message translates to:
  /// **'The classes the model hesitated between, with real examples of each.'**
  String get atlasCompareIntro;

  /// No description provided for @atlasExample.
  ///
  /// In en, this message translates to:
  /// **'{name}, example {n}'**
  String atlasExample(String name, int n);

  /// No description provided for @atlasRecall.
  ///
  /// In en, this message translates to:
  /// **'Model on test tiles: {recall} correct of {n}'**
  String atlasRecall(String recall, int n);

  /// No description provided for @atlasConfused.
  ///
  /// In en, this message translates to:
  /// **'Most often mistaken for {name} ({rate})'**
  String atlasConfused(String name, String rate);

  /// No description provided for @infoAdipose.
  ///
  /// In en, this message translates to:
  /// **'Fat tissue. The fat dissolves during slide preparation, so cells look like large empty bubbles with thin pink walls.'**
  String get infoAdipose;

  /// No description provided for @infoBackground.
  ///
  /// In en, this message translates to:
  /// **'No usable tissue: slide background and empty areas. In this dataset these tiles are often a flat purple or grey, not white.'**
  String get infoBackground;

  /// No description provided for @infoDebris.
  ///
  /// In en, this message translates to:
  /// **'Dead cells and fragments (necrosis), often mixed with remnants of inflammation.'**
  String get infoDebris;

  /// No description provided for @infoLymphocytes.
  ///
  /// In en, this message translates to:
  /// **'Immune cells: dense sheets of small, round, dark-purple nuclei.'**
  String get infoLymphocytes;

  /// No description provided for @infoMucus.
  ///
  /// In en, this message translates to:
  /// **'Mucus: pale, wispy, bluish or pink material with few cells.'**
  String get infoMucus;

  /// No description provided for @infoSmoothMuscle.
  ///
  /// In en, this message translates to:
  /// **'Bundles of long pink cells with cigar-shaped nuclei, from the wall of the bowel.'**
  String get infoSmoothMuscle;

  /// No description provided for @infoNormalMucosa.
  ///
  /// In en, this message translates to:
  /// **'Healthy lining of the colon: regular glands (crypts) with mucus-filled goblet cells.'**
  String get infoNormalMucosa;

  /// No description provided for @infoStroma.
  ///
  /// In en, this message translates to:
  /// **'Connective tissue around a tumour: pink fibres with scattered spindle-shaped cells.'**
  String get infoStroma;

  /// No description provided for @infoTumour.
  ///
  /// In en, this message translates to:
  /// **'Colorectal cancer cells: crowded, irregular glands with large, dark nuclei.'**
  String get infoTumour;

  /// No description provided for @mapViewCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get mapViewCompare;

  /// No description provided for @mapCompareSplit.
  ///
  /// In en, this message translates to:
  /// **'Model | True labels'**
  String get mapCompareSplit;

  /// No description provided for @mapShowCodes.
  ///
  /// In en, this message translates to:
  /// **'Show class codes on the map'**
  String get mapShowCodes;

  /// No description provided for @mapCellSemantics.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, column {col}: {what}'**
  String mapCellSemantics(int row, int col, String what);

  /// No description provided for @mapLegendHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a class below to highlight its tiles.'**
  String get mapLegendHint;

  /// No description provided for @reportShare.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get reportShare;

  /// No description provided for @reportShareText.
  ///
  /// In en, this message translates to:
  /// **'Research demo result from Pathology Tiles (offline). Not a diagnosis.'**
  String get reportShareText;

  /// No description provided for @reportPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The report is made on this phone. It leaves the phone only if you send it.'**
  String get reportPrivacy;

  /// No description provided for @reportRule.
  ///
  /// In en, this message translates to:
  /// **'Answers only when confidence ≥ {threshold}. Model {model}.'**
  String reportRule(String threshold, String model);

  /// No description provided for @historySearch.
  ///
  /// In en, this message translates to:
  /// **'Search by class'**
  String get historySearch;

  /// No description provided for @historyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No results match.'**
  String get historyNoMatch;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterConfident.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get filterConfident;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// No description provided for @statsTotal.
  ///
  /// In en, this message translates to:
  /// **'results'**
  String get statsTotal;

  /// No description provided for @statsAnswered.
  ///
  /// In en, this message translates to:
  /// **'answered'**
  String get statsAnswered;

  /// No description provided for @statsMeanConfidence.
  ///
  /// In en, this message translates to:
  /// **'mean confidence'**
  String get statsMeanConfidence;

  /// No description provided for @statsByClass.
  ///
  /// In en, this message translates to:
  /// **'Answers by class'**
  String get statsByClass;

  /// No description provided for @statsUncertain.
  ///
  /// In en, this message translates to:
  /// **'Not sure: {n}'**
  String statsUncertain(int n);

  /// No description provided for @statsNote.
  ///
  /// In en, this message translates to:
  /// **'These are counts of what you classified, not a measure of accuracy: your photos have no true labels.'**
  String get statsNote;

  /// No description provided for @qualitySevereTitle.
  ///
  /// In en, this message translates to:
  /// **'This does not look like an H&E tissue tile'**
  String get qualitySevereTitle;

  /// No description provided for @qualityTitle.
  ///
  /// In en, this message translates to:
  /// **'Image quality may affect this result'**
  String get qualityTitle;

  /// No description provided for @qualityNotHe.
  ///
  /// In en, this message translates to:
  /// **'The colours are outside the pink and purple of an H&E stain. The model was trained only on H&E, so ignore this result.'**
  String get qualityNotHe;

  /// No description provided for @qualityGrayscale.
  ///
  /// In en, this message translates to:
  /// **'The image has no colour. The model needs a colour H&E image.'**
  String get qualityGrayscale;

  /// No description provided for @qualityBlurry.
  ///
  /// In en, this message translates to:
  /// **'The tile is very blurry (out of focus or upscaled).'**
  String get qualityBlurry;

  /// No description provided for @qualityDark.
  ///
  /// In en, this message translates to:
  /// **'The tile is very dark.'**
  String get qualityDark;

  /// No description provided for @qualityWashedOut.
  ///
  /// In en, this message translates to:
  /// **'The tile is very pale (overexposed).'**
  String get qualityWashedOut;

  /// No description provided for @mapSave.
  ///
  /// In en, this message translates to:
  /// **'Save map to history'**
  String get mapSave;

  /// No description provided for @mapSaved.
  ///
  /// In en, this message translates to:
  /// **'Map saved to history'**
  String get mapSaved;

  /// No description provided for @savedMapsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved maps'**
  String get savedMapsTitle;

  /// No description provided for @savedMapSemantics.
  ///
  /// In en, this message translates to:
  /// **'Saved {rows}×{cols} tissue map'**
  String savedMapSemantics(int rows, int cols);

  /// No description provided for @liveTitle.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get liveTitle;

  /// No description provided for @liveCaption.
  ///
  /// In en, this message translates to:
  /// **'Classify what the camera sees, as it sees it'**
  String get liveCaption;

  /// No description provided for @liveHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone over the microscope eyepiece or a slide on a screen, and keep tissue inside the square.'**
  String get liveHint;

  /// No description provided for @liveStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting the camera…'**
  String get liveStarting;

  /// No description provided for @livePermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off'**
  String get livePermissionTitle;

  /// No description provided for @livePermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Live mode needs the camera. Allow camera access for this app in the system settings, then try again.'**
  String get livePermissionBody;

  /// No description provided for @liveNoCameraTitle.
  ///
  /// In en, this message translates to:
  /// **'No camera found'**
  String get liveNoCameraTitle;

  /// No description provided for @liveNoCameraBody.
  ///
  /// In en, this message translates to:
  /// **'This device has no camera the app can use.'**
  String get liveNoCameraBody;

  /// No description provided for @liveFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The camera stopped'**
  String get liveFailedTitle;

  /// No description provided for @liveFailedBody.
  ///
  /// In en, this message translates to:
  /// **'The camera could not be opened, or it stopped sending frames. Another app may be using it.'**
  String get liveFailedBody;

  /// No description provided for @livePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused while the app is in the background'**
  String get livePaused;

  /// No description provided for @liveAim.
  ///
  /// In en, this message translates to:
  /// **'Aim at the tissue…'**
  String get liveAim;

  /// No description provided for @liveCapture.
  ///
  /// In en, this message translates to:
  /// **'Freeze this frame and open the full result'**
  String get liveCapture;

  /// No description provided for @liveCaptureShort.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get liveCaptureShort;

  /// No description provided for @liveResume.
  ///
  /// In en, this message translates to:
  /// **'Back to live'**
  String get liveResume;

  /// No description provided for @liveTorchOn.
  ///
  /// In en, this message translates to:
  /// **'Turn the light on'**
  String get liveTorchOn;

  /// No description provided for @liveTorchOff.
  ///
  /// In en, this message translates to:
  /// **'Turn the light off'**
  String get liveTorchOff;

  /// No description provided for @liveNoTorch.
  ///
  /// In en, this message translates to:
  /// **'This camera has no light.'**
  String get liveNoTorch;

  /// No description provided for @liveStats.
  ///
  /// In en, this message translates to:
  /// **'{fps} frames/s · {latency}'**
  String liveStats(String fps, String latency);

  /// No description provided for @liveSmoothingNote.
  ///
  /// In en, this message translates to:
  /// **'The label is averaged over the last few frames. Capture a frame to see the full result.'**
  String get liveSmoothingNote;

  /// No description provided for @liveIssueNotHe.
  ///
  /// In en, this message translates to:
  /// **'Not H&E colours'**
  String get liveIssueNotHe;

  /// No description provided for @liveIssueGrayscale.
  ///
  /// In en, this message translates to:
  /// **'No colour'**
  String get liveIssueGrayscale;

  /// No description provided for @liveIssueBlurry.
  ///
  /// In en, this message translates to:
  /// **'Blurry'**
  String get liveIssueBlurry;

  /// No description provided for @liveIssueDark.
  ///
  /// In en, this message translates to:
  /// **'Too dark'**
  String get liveIssueDark;

  /// No description provided for @liveIssueWashedOut.
  ///
  /// In en, this message translates to:
  /// **'Too pale'**
  String get liveIssueWashedOut;

  /// No description provided for @liveReticle.
  ///
  /// In en, this message translates to:
  /// **'Square the model classifies'**
  String get liveReticle;

  /// No description provided for @sourceLive.
  ///
  /// In en, this message translates to:
  /// **'Live camera'**
  String get sourceLive;

  /// No description provided for @reportSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF report'**
  String get reportSharePdf;

  /// No description provided for @reportShareImage.
  ///
  /// In en, this message translates to:
  /// **'Share as image'**
  String get reportShareImage;

  /// No description provided for @reportPdfTileTitle.
  ///
  /// In en, this message translates to:
  /// **'Tile classification report'**
  String get reportPdfTileTitle;

  /// No description provided for @reportPdfMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Tissue map report'**
  String get reportPdfMapTitle;

  /// No description provided for @reportPdfDate.
  ///
  /// In en, this message translates to:
  /// **'Date: {date}'**
  String reportPdfDate(String date);

  /// No description provided for @reportPdfTile.
  ///
  /// In en, this message translates to:
  /// **'Tile'**
  String get reportPdfTile;

  /// No description provided for @reportPdfEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence map'**
  String get reportPdfEvidence;

  /// No description provided for @reportPdfTopThree.
  ///
  /// In en, this message translates to:
  /// **'Top three classes'**
  String get reportPdfTopThree;

  /// No description provided for @reportPdfAllClasses.
  ///
  /// In en, this message translates to:
  /// **'Probability of every class'**
  String get reportPdfAllClasses;

  /// No description provided for @reportPdfQualityNone.
  ///
  /// In en, this message translates to:
  /// **'No image-quality problems were detected.'**
  String get reportPdfQualityNone;

  /// No description provided for @reportPdfDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'How to read this report'**
  String get reportPdfDetailsTitle;

  /// No description provided for @reportPdfPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String reportPdfPage(int page, int total);

  /// No description provided for @reportPdfClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get reportPdfClass;

  /// No description provided for @reportPdfTiles.
  ///
  /// In en, this message translates to:
  /// **'Tiles'**
  String get reportPdfTiles;

  /// No description provided for @reportPdfShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get reportPdfShare;

  /// No description provided for @reportPdfMapNote.
  ///
  /// In en, this message translates to:
  /// **'Each tile was classified on its own. Hatched grey tiles are uncertain: the model abstained there.'**
  String get reportPdfMapNote;

  /// No description provided for @reportPdfLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get reportPdfLimitsTitle;

  /// No description provided for @reportShareMap.
  ///
  /// In en, this message translates to:
  /// **'Share map'**
  String get reportShareMap;

  /// No description provided for @reportMapImage.
  ///
  /// In en, this message translates to:
  /// **'Share map image'**
  String get reportMapImage;

  /// No description provided for @reportBusy.
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get reportBusy;

  /// No description provided for @aboutBenchmark.
  ///
  /// In en, this message translates to:
  /// **'Benchmark this phone'**
  String get aboutBenchmark;

  /// No description provided for @aboutBenchmarkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Time the model on the bundled sample tiles'**
  String get aboutBenchmarkSubtitle;

  /// No description provided for @benchmarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Benchmark this phone'**
  String get benchmarkTitle;

  /// No description provided for @benchmarkIntro.
  ///
  /// In en, this message translates to:
  /// **'Runs the {count} bundled sample tiles through the real on-device pipeline (preprocessing, inference and softmax) for each model variant, after a warm-up. Nothing leaves the phone.'**
  String benchmarkIntro(int count);

  /// No description provided for @benchmarkRuns.
  ///
  /// In en, this message translates to:
  /// **'Runs per variant'**
  String get benchmarkRuns;

  /// No description provided for @benchmarkStart.
  ///
  /// In en, this message translates to:
  /// **'Start benchmark'**
  String get benchmarkStart;

  /// No description provided for @benchmarkCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get benchmarkCancel;

  /// No description provided for @benchmarkAgain.
  ///
  /// In en, this message translates to:
  /// **'Run again'**
  String get benchmarkAgain;

  /// No description provided for @benchmarkWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warming up {variant}…'**
  String benchmarkWarmup(String variant);

  /// No description provided for @benchmarkProgress.
  ///
  /// In en, this message translates to:
  /// **'{variant}: run {done} of {total}'**
  String benchmarkProgress(String variant, int done, int total);

  /// No description provided for @benchmarkMeasured.
  ///
  /// In en, this message translates to:
  /// **'Measured just now on this phone'**
  String get benchmarkMeasured;

  /// No description provided for @benchmarkMedian.
  ///
  /// In en, this message translates to:
  /// **'Median'**
  String get benchmarkMedian;

  /// No description provided for @benchmarkP90.
  ///
  /// In en, this message translates to:
  /// **'90th percentile'**
  String get benchmarkP90;

  /// No description provided for @benchmarkMin.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get benchmarkMin;

  /// No description provided for @benchmarkRunsDone.
  ///
  /// In en, this message translates to:
  /// **'{count} runs'**
  String benchmarkRunsDone(int count);

  /// No description provided for @benchmarkSpeedup.
  ///
  /// In en, this message translates to:
  /// **'int8 vs fp32 (median): {value}× as fast'**
  String benchmarkSpeedup(String value);

  /// No description provided for @benchmarkDevice.
  ///
  /// In en, this message translates to:
  /// **'{os} · {cores} CPU cores'**
  String benchmarkDevice(String os, int cores);

  /// No description provided for @benchmarkChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Distribution of run times'**
  String get benchmarkChartTitle;

  /// No description provided for @benchmarkChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Histogram of run times for {variants}'**
  String benchmarkChartSemantics(String variants);

  /// No description provided for @benchmarkCancelled.
  ///
  /// In en, this message translates to:
  /// **'Benchmark cancelled.'**
  String get benchmarkCancelled;

  /// No description provided for @benchmarkFailed.
  ///
  /// In en, this message translates to:
  /// **'The benchmark could not run on this phone.'**
  String get benchmarkFailed;

  /// No description provided for @benchmarkNote.
  ///
  /// In en, this message translates to:
  /// **'Times vary with temperature, battery saver and other apps. Each value is one tile, not a whole map.'**
  String get benchmarkNote;

  /// No description provided for @reportPdfLegend.
  ///
  /// In en, this message translates to:
  /// **'Classes on the map'**
  String get reportPdfLegend;

  /// No description provided for @howTitle.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get howTitle;

  /// No description provided for @howSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow one real tile through the model, step by step'**
  String get howSubtitle;

  /// No description provided for @howLink.
  ///
  /// In en, this message translates to:
  /// **'How does this work?'**
  String get howLink;

  /// No description provided for @howIntro.
  ///
  /// In en, this message translates to:
  /// **'One real tile from the demo mosaic, followed through every step the app takes. The pictures and numbers below are computed now, on this phone. Tap another tile in the photo to follow it instead.'**
  String get howIntro;

  /// No description provided for @howModelLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the model…'**
  String get howModelLoading;

  /// No description provided for @howFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not run the walkthrough.'**
  String get howFailed;

  /// No description provided for @howStepPhoto.
  ///
  /// In en, this message translates to:
  /// **'The photo'**
  String get howStepPhoto;

  /// No description provided for @howStepPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'The demo mosaic: {count} real PathMNIST test tiles on a {grid}×{grid} grid, {width}×{height} pixels. It is a mosaic, not a slide. The framed tile is the one followed below.'**
  String howStepPhotoBody(int count, int grid, int width, int height);

  /// No description provided for @howCellSemantics.
  ///
  /// In en, this message translates to:
  /// **'Tile {n} of {total}, true label {label}'**
  String howCellSemantics(int n, int total, String label);

  /// No description provided for @howStepCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get howStepCrop;

  /// No description provided for @howStepCropBody.
  ///
  /// In en, this message translates to:
  /// **'The framed square is cut out of the photo: {px}×{px} pixels here. With your own photo you frame the square yourself.'**
  String howStepCropBody(int px);

  /// No description provided for @howTrueLabel.
  ///
  /// In en, this message translates to:
  /// **'True label: {name}'**
  String howTrueLabel(String name);

  /// No description provided for @howStepResize.
  ///
  /// In en, this message translates to:
  /// **'Resize to {size}×{size}'**
  String howStepResize(int size);

  /// No description provided for @howStepResizeBody.
  ///
  /// In en, this message translates to:
  /// **'The square is reduced to {size}×{size} pixels by averaging each block of pixels. This tile already has that size, so nothing changes; a camera photo loses most of its detail here. This is exactly what the network sees.'**
  String howStepResizeBody(int size);

  /// No description provided for @howStepNormalise.
  ///
  /// In en, this message translates to:
  /// **'Normalise'**
  String get howStepNormalise;

  /// No description provided for @howStepNormaliseBody.
  ///
  /// In en, this message translates to:
  /// **'Each colour channel becomes numbers: x = rgb / 255 − 0.5, so every value lies between −0.5 and 0.5. There is no stain normalisation and no per-channel mean or standard deviation.'**
  String get howStepNormaliseBody;

  /// No description provided for @howNormaliseRange.
  ///
  /// In en, this message translates to:
  /// **'This tile: from {min} to {max}'**
  String howNormaliseRange(String min, String max);

  /// No description provided for @howChannelRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get howChannelRed;

  /// No description provided for @howChannelGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get howChannelGreen;

  /// No description provided for @howChannelBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get howChannelBlue;

  /// No description provided for @howChannelSemantics.
  ///
  /// In en, this message translates to:
  /// **'{channel} channel of the tile, as the network receives it'**
  String howChannelSemantics(String channel);

  /// No description provided for @howStepCnn.
  ///
  /// In en, this message translates to:
  /// **'The network (SmallCNN)'**
  String get howStepCnn;

  /// No description provided for @howStepCnnBody.
  ///
  /// In en, this message translates to:
  /// **'Three blocks halve the size while adding channels. Global average pooling and one linear layer then give one score per class. {params} parameters in all.'**
  String howStepCnnBody(String params);

  /// No description provided for @howLayerInput.
  ///
  /// In en, this message translates to:
  /// **'Input tile'**
  String get howLayerInput;

  /// No description provided for @howLayerBlock.
  ///
  /// In en, this message translates to:
  /// **'Block {n}: 2 × (conv 3×3, batch norm, ReLU), then max pool 2×2'**
  String howLayerBlock(int n);

  /// No description provided for @howLayerPool.
  ///
  /// In en, this message translates to:
  /// **'Global average pooling'**
  String get howLayerPool;

  /// No description provided for @howLayerLinear.
  ///
  /// In en, this message translates to:
  /// **'Linear layer (dropout only in training)'**
  String get howLayerLinear;

  /// No description provided for @howLayerCam.
  ///
  /// In en, this message translates to:
  /// **'Same linear layer at each position: the evidence map'**
  String get howLayerCam;

  /// No description provided for @howStepLogits.
  ///
  /// In en, this message translates to:
  /// **'Logits'**
  String get howStepLogits;

  /// No description provided for @howStepLogitsBody.
  ///
  /// In en, this message translates to:
  /// **'The network\'s raw output: one score per class, in any range. Higher means more in favour; only the differences between scores matter.'**
  String get howStepLogitsBody;

  /// No description provided for @howStepTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature scaling'**
  String get howStepTemperature;

  /// No description provided for @howStepTemperatureBody.
  ///
  /// In en, this message translates to:
  /// **'The scores are divided by T = {t} before the next step. T was fitted on validation tiles. Below 1 it makes the probabilities a little more decisive; it never changes which class is on top.'**
  String howStepTemperatureBody(String t);

  /// No description provided for @howStepSoftmax.
  ///
  /// In en, this message translates to:
  /// **'Softmax'**
  String get howStepSoftmax;

  /// No description provided for @howStepSoftmaxBody.
  ///
  /// In en, this message translates to:
  /// **'Softmax turns the scores into probabilities that add up to 100%. Top three classes, without and with the temperature:'**
  String get howStepSoftmaxBody;

  /// No description provided for @howWithoutT.
  ///
  /// In en, this message translates to:
  /// **'Without temperature (T = 1)'**
  String get howWithoutT;

  /// No description provided for @howWithT.
  ///
  /// In en, this message translates to:
  /// **'With T = {t}'**
  String howWithT(String t);

  /// No description provided for @howStepThreshold.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get howStepThreshold;

  /// No description provided for @howStepThresholdBody.
  ///
  /// In en, this message translates to:
  /// **'The app names a class only if the top probability is at least {threshold}. Otherwise it abstains. The line on each bar is the threshold.'**
  String howStepThresholdBody(String threshold);

  /// No description provided for @howAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answers: {name} ({p})'**
  String howAnswer(String name, String p);

  /// No description provided for @howAbstain.
  ///
  /// In en, this message translates to:
  /// **'Abstains: uncertain, refer to a pathologist ({p} is below the threshold)'**
  String howAbstain(String p);

  /// No description provided for @howStepEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence map'**
  String get howStepEvidence;

  /// No description provided for @howStepEvidenceBody.
  ///
  /// In en, this message translates to:
  /// **'The same final layer, applied at each of the {n}×{n} positions before pooling, shows where the evidence for a class came from. For this network it equals Grad-CAM. It shows where the model looked, not where a lesion is.'**
  String howStepEvidenceBody(int n);

  /// No description provided for @howTradeoffTitle.
  ///
  /// In en, this message translates to:
  /// **'Move the threshold'**
  String get howTradeoffTitle;

  /// No description provided for @howTradeoffBody.
  ///
  /// In en, this message translates to:
  /// **'Measured on all {n} PathMNIST test tiles with the shipped {variant} model. A higher threshold answers fewer tiles and is right more often on those it answers.'**
  String howTradeoffBody(String n, String variant);

  /// No description provided for @howThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get howThresholdLabel;

  /// No description provided for @howCoverage.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get howCoverage;

  /// No description provided for @howCoverageValue.
  ///
  /// In en, this message translates to:
  /// **'{share} ({count} of {total})'**
  String howCoverageValue(String share, String count, String total);

  /// No description provided for @howSelectiveAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Correct among answered'**
  String get howSelectiveAccuracy;

  /// No description provided for @howShipped.
  ///
  /// In en, this message translates to:
  /// **'Shipped threshold'**
  String get howShipped;

  /// No description provided for @howResetShipped.
  ///
  /// In en, this message translates to:
  /// **'Back to the shipped threshold'**
  String get howResetShipped;

  /// No description provided for @howAxisCoverage.
  ///
  /// In en, this message translates to:
  /// **'Share answered'**
  String get howAxisCoverage;

  /// No description provided for @howAxisAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Correct among answered'**
  String get howAxisAccuracy;

  /// No description provided for @howChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Chart of correct answers against share answered. At threshold {t}: {coverage} answered, {accuracy} correct.'**
  String howChartSemantics(String t, String coverage, String accuracy);

  /// No description provided for @howTradeoffNote.
  ///
  /// In en, this message translates to:
  /// **'These tiles resemble the training data. On other labs, stains or scanners, fewer tiles are answered and more answers are wrong.'**
  String get howTradeoffNote;

  /// No description provided for @cardTitle.
  ///
  /// In en, this message translates to:
  /// **'Model card'**
  String get cardTitle;

  /// No description provided for @cardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Intended use, data, measured performance and limitations'**
  String get cardSubtitle;

  /// No description provided for @cardFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the model card data.'**
  String get cardFailed;

  /// No description provided for @cardIntendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Intended use'**
  String get cardIntendedTitle;

  /// No description provided for @cardIntendedBody.
  ///
  /// In en, this message translates to:
  /// **'A research and teaching demo: it shows how a small network classifies 64×64 H&E tiles of colorectal tissue offline, and when it declines to answer.'**
  String get cardIntendedBody;

  /// No description provided for @cardNotIntendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not intended for'**
  String get cardNotIntendedTitle;

  /// No description provided for @cardNotIntended1.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis, screening, or any decision about a patient.'**
  String get cardNotIntended1;

  /// No description provided for @cardNotIntended2.
  ///
  /// In en, this message translates to:
  /// **'Whole slides, other organs, other stains, or frozen sections.'**
  String get cardNotIntended2;

  /// No description provided for @cardNotIntended3.
  ///
  /// In en, this message translates to:
  /// **'Images unlike PathMNIST tiles: the model has never seen them and can be confidently wrong.'**
  String get cardNotIntended3;

  /// No description provided for @cardDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Training data'**
  String get cardDataTitle;

  /// No description provided for @cardDataBody.
  ///
  /// In en, this message translates to:
  /// **'{dataset}, from {source}. Licence: {licence}.'**
  String cardDataBody(String dataset, String source, String licence);

  /// No description provided for @cardSplits.
  ///
  /// In en, this message translates to:
  /// **'{train} training, {val} validation and {test} test tiles. The test tiles come from different patients than the training tiles.'**
  String cardSplits(String train, String val, String test);

  /// No description provided for @cardMetricsTitle.
  ///
  /// In en, this message translates to:
  /// **'Measured performance'**
  String get cardMetricsTitle;

  /// No description provided for @cardAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Test accuracy'**
  String get cardAccuracy;

  /// No description provided for @cardAccuracyValue.
  ///
  /// In en, this message translates to:
  /// **'{fp32} (fp32), {int8} (int8) on {n} tiles'**
  String cardAccuracyValue(String fp32, String int8, String n);

  /// No description provided for @cardAgreement.
  ///
  /// In en, this message translates to:
  /// **'int8 agrees with fp32'**
  String get cardAgreement;

  /// No description provided for @cardSelective.
  ///
  /// In en, this message translates to:
  /// **'At the shipped threshold'**
  String get cardSelective;

  /// No description provided for @cardEce.
  ///
  /// In en, this message translates to:
  /// **'Calibration error (ECE, 15 bins)'**
  String get cardEce;

  /// No description provided for @cardEceValue.
  ///
  /// In en, this message translates to:
  /// **'{plain} at T = 1, {scaled} at T = {t}'**
  String cardEceValue(String plain, String scaled, String t);

  /// No description provided for @cardEceNote.
  ///
  /// In en, this message translates to:
  /// **'Measured on the test tiles. The temperature was fitted on validation tiles to set the abstention; on this test set it does not lower the calibration error.'**
  String get cardEceNote;

  /// No description provided for @cardRecallTitle.
  ///
  /// In en, this message translates to:
  /// **'Recall per class (test set)'**
  String get cardRecallTitle;

  /// No description provided for @cardRecallNote.
  ///
  /// In en, this message translates to:
  /// **'Share of each class\'s test tiles the model labels correctly, before abstention.'**
  String get cardRecallNote;

  /// No description provided for @cardRecallSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}: recall {recall}'**
  String cardRecallSemantics(String name, String recall);

  /// No description provided for @cardConfusionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Known confusions'**
  String get cardConfusionsTitle;

  /// No description provided for @cardConfusionsBody.
  ///
  /// In en, this message translates to:
  /// **'Smooth muscle and stroma look alike at 64×64 pixels: both are bands of pink, spindle-shaped cells. The largest mix-ups on the test set:'**
  String get cardConfusionsBody;

  /// No description provided for @cardConfusionRow.
  ///
  /// In en, this message translates to:
  /// **'{source} taken for {target}: {rate} of its tiles'**
  String cardConfusionRow(String source, String target, String rate);

  /// No description provided for @cardShiftTitle.
  ///
  /// In en, this message translates to:
  /// **'Under stain and scanner shift'**
  String get cardShiftTitle;

  /// No description provided for @cardShiftBody.
  ///
  /// In en, this message translates to:
  /// **'Simulated shifts of the test tiles (levels 1 to 3), same model in PyTorch, shipped threshold.'**
  String get cardShiftBody;

  /// No description provided for @cardShiftCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get cardShiftCondition;

  /// No description provided for @cardShiftAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get cardShiftAccuracy;

  /// No description provided for @cardShiftAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get cardShiftAnswered;

  /// No description provided for @cardShiftWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong among answered'**
  String get cardShiftWrong;

  /// No description provided for @shiftClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get shiftClean;

  /// No description provided for @shiftStain.
  ///
  /// In en, this message translates to:
  /// **'Stain {level}'**
  String shiftStain(int level);

  /// No description provided for @shiftBlur.
  ///
  /// In en, this message translates to:
  /// **'Blur {level}'**
  String shiftBlur(int level);

  /// No description provided for @shiftJpeg.
  ///
  /// In en, this message translates to:
  /// **'JPEG {level}'**
  String shiftJpeg(int level);

  /// No description provided for @shiftNoise.
  ///
  /// In en, this message translates to:
  /// **'Noise {level}'**
  String shiftNoise(int level);

  /// No description provided for @cardLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Limitations'**
  String get cardLimitsTitle;

  /// No description provided for @cardLimit1.
  ///
  /// In en, this message translates to:
  /// **'Trained and tested on one public dataset; never validated clinically.'**
  String get cardLimit1;

  /// No description provided for @cardLimit2.
  ///
  /// In en, this message translates to:
  /// **'It sees 64×64 pixels only: no context from the surrounding tissue.'**
  String get cardLimit2;

  /// No description provided for @cardLimit3.
  ///
  /// In en, this message translates to:
  /// **'The threshold was set on validation tiles. On new sources fewer tiles are answered and more answers are wrong (see the shift table).'**
  String get cardLimit3;

  /// No description provided for @cardLimit4.
  ///
  /// In en, this message translates to:
  /// **'The evidence map shows where the model looked, not why, and not where a lesion is.'**
  String get cardLimit4;

  /// No description provided for @cardEthicsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ethical notes'**
  String get cardEthicsTitle;

  /// No description provided for @cardEthics1.
  ///
  /// In en, this message translates to:
  /// **'Not a medical device. Abstaining is intended: the app should say “uncertain” rather than guess.'**
  String get cardEthics1;

  /// No description provided for @cardEthics2.
  ///
  /// In en, this message translates to:
  /// **'Everything runs on the phone; no image leaves it unless you share it.'**
  String get cardEthics2;

  /// No description provided for @cardEthics3.
  ///
  /// In en, this message translates to:
  /// **'The tiles come from a public, de-identified dataset; credit goes to its authors (Kather et al. 2019; Yang et al., MedMNIST v2).'**
  String get cardEthics3;

  /// No description provided for @cardVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get cardVersionTitle;

  /// No description provided for @cardSourcesNote.
  ///
  /// In en, this message translates to:
  /// **'Every number on this page is read from files shipped with the app: results/export_report.json, results/tta_report.json, assets/atlas/atlas.json and assets/model_card/risk_coverage.json.'**
  String get cardSourcesNote;

  /// No description provided for @pillConfident.
  ///
  /// In en, this message translates to:
  /// **'Confident'**
  String get pillConfident;

  /// No description provided for @pillRejected.
  ///
  /// In en, this message translates to:
  /// **'Not tissue'**
  String get pillRejected;

  /// No description provided for @pillCheckPhoto.
  ///
  /// In en, this message translates to:
  /// **'Check photo'**
  String get pillCheckPhoto;

  /// No description provided for @modelReady.
  ///
  /// In en, this message translates to:
  /// **'Model ready'**
  String get modelReady;

  /// No description provided for @betaBadge.
  ///
  /// In en, this message translates to:
  /// **'Beta'**
  String get betaBadge;

  /// No description provided for @liveNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified on all phones'**
  String get liveNotVerified;

  /// No description provided for @sheetExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand result'**
  String get sheetExpand;

  /// No description provided for @sheetCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse result'**
  String get sheetCollapse;

  /// No description provided for @gatePassed.
  ///
  /// In en, this message translates to:
  /// **'passed'**
  String get gatePassed;

  /// No description provided for @gateFailed.
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get gateFailed;

  /// No description provided for @gateLimit.
  ///
  /// In en, this message translates to:
  /// **'limit {value}'**
  String gateLimit(String value);

  /// No description provided for @rejectAnnounce.
  ///
  /// In en, this message translates to:
  /// **'Not a tissue tile.'**
  String get rejectAnnounce;

  /// No description provided for @rejectFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed: {gates}.'**
  String rejectFailed(String gates);

  /// No description provided for @rejectWhy.
  ///
  /// In en, this message translates to:
  /// **'The model only knows 9 colorectal tissue types; it does not guess on other images.'**
  String get rejectWhy;

  /// No description provided for @rejectTryAnother.
  ///
  /// In en, this message translates to:
  /// **'Try another photo'**
  String get rejectTryAnother;

  /// No description provided for @rejectHowCheck.
  ///
  /// In en, this message translates to:
  /// **'How the check works'**
  String get rejectHowCheck;

  /// No description provided for @gateColour.
  ///
  /// In en, this message translates to:
  /// **'Colour check'**
  String get gateColour;

  /// No description provided for @gateExposure.
  ///
  /// In en, this message translates to:
  /// **'Exposure'**
  String get gateExposure;

  /// No description provided for @gateBlur.
  ///
  /// In en, this message translates to:
  /// **'Sharpness'**
  String get gateBlur;

  /// No description provided for @gateOod.
  ///
  /// In en, this message translates to:
  /// **'Model familiarity'**
  String get gateOod;

  /// No description provided for @viewerImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get viewerImage;

  /// No description provided for @viewerEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get viewerEvidence;

  /// No description provided for @inputTileSemantics.
  ///
  /// In en, this message translates to:
  /// **'Input tile, {size} by {size} pixels'**
  String inputTileSemantics(int size);

  /// No description provided for @mapCodesShort.
  ///
  /// In en, this message translates to:
  /// **'Codes'**
  String get mapCodesShort;

  /// No description provided for @mapCellsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} tiles'**
  String mapCellsCount(int n);

  /// No description provided for @mapAllCells.
  ///
  /// In en, this message translates to:
  /// **'All tiles'**
  String get mapAllCells;

  /// No description provided for @mapAgreementPill.
  ///
  /// In en, this message translates to:
  /// **'{value} agreement'**
  String mapAgreementPill(String value);

  /// No description provided for @savedMapDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete map'**
  String get savedMapDelete;

  /// No description provided for @savedMapDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this saved map from this device?'**
  String get savedMapDeleteConfirm;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No results yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Classified tiles are saved here, on this device only.'**
  String get historyEmptyBody;

  /// No description provided for @historyAnalyseSample.
  ///
  /// In en, this message translates to:
  /// **'Analyse a sample'**
  String get historyAnalyseSample;

  /// No description provided for @historyClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get historyClearFilters;

  /// No description provided for @onboardingTick.
  ///
  /// In en, this message translates to:
  /// **'Tick the box to continue'**
  String get onboardingTick;

  /// No description provided for @onboardingStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}'**
  String onboardingStepOf(int n, int total);

  /// No description provided for @aboutSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get aboutSettings;

  /// No description provided for @atlasRecallLabel.
  ///
  /// In en, this message translates to:
  /// **'Recall on test tiles'**
  String get atlasRecallLabel;

  /// No description provided for @atlasTestTiles.
  ///
  /// In en, this message translates to:
  /// **'Test tiles'**
  String get atlasTestTiles;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @seeAllSamples.
  ///
  /// In en, this message translates to:
  /// **'{n} tiles'**
  String seeAllSamples(int n);

  /// No description provided for @statsExcluded.
  ///
  /// In en, this message translates to:
  /// **'{n} uncertain results are not counted by class.'**
  String statsExcluded(int n);

  /// No description provided for @benchmarkDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get benchmarkDeviceTitle;

  /// No description provided for @resultMeta.
  ///
  /// In en, this message translates to:
  /// **'{size}×{size} · {source} · {date}'**
  String resultMeta(int size, String source, String date);

  /// No description provided for @gateRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like an H&E tissue image'**
  String get gateRejectTitle;

  /// No description provided for @gateWarnTitle.
  ///
  /// In en, this message translates to:
  /// **'This may not be an H&E tissue image'**
  String get gateWarnTitle;

  /// No description provided for @gateReasonColours.
  ///
  /// In en, this message translates to:
  /// **'Its colours are not the pink and purple of an H&E stain.'**
  String get gateReasonColours;

  /// No description provided for @gateTooDarkTitle.
  ///
  /// In en, this message translates to:
  /// **'This image is darker than the training images, so the model can\'t judge it'**
  String get gateTooDarkTitle;

  /// No description provided for @pillTooDark.
  ///
  /// In en, this message translates to:
  /// **'Too dark'**
  String get pillTooDark;

  /// No description provided for @gateReasonMostlyDark.
  ///
  /// In en, this message translates to:
  /// **'Many of its pixels are nearly black.'**
  String get gateReasonMostlyDark;

  /// No description provided for @gateReasonTooDark.
  ///
  /// In en, this message translates to:
  /// **'The image is too dark.'**
  String get gateReasonTooDark;

  /// No description provided for @gateReasonTooBright.
  ///
  /// In en, this message translates to:
  /// **'The image is washed out (too bright).'**
  String get gateReasonTooBright;

  /// No description provided for @gateReasonBlurred.
  ///
  /// In en, this message translates to:
  /// **'The image is blurred or has too little detail.'**
  String get gateReasonBlurred;

  /// No description provided for @gateReasonUnfamiliar.
  ///
  /// In en, this message translates to:
  /// **'The model finds it unlike the tiles it was trained on.'**
  String get gateReasonUnfamiliar;

  /// No description provided for @gateMostlyNotTissue.
  ///
  /// In en, this message translates to:
  /// **'Most of the selected area does not look like tissue.'**
  String get gateMostlyNotTissue;

  /// No description provided for @gateNoResult.
  ///
  /// In en, this message translates to:
  /// **'No class is shown, and nothing is saved to the history.'**
  String get gateNoResult;

  /// No description provided for @gateTipsTitle.
  ///
  /// In en, this message translates to:
  /// **'For a usable picture'**
  String get gateTipsTitle;

  /// No description provided for @gateTipStain.
  ///
  /// In en, this message translates to:
  /// **'Photograph a glass slide stained with H&E (pink and purple), not other objects or a screen.'**
  String get gateTipStain;

  /// No description provided for @gateTipFill.
  ///
  /// In en, this message translates to:
  /// **'Fill the frame with tissue; leave out the slide\'s edges and the background.'**
  String get gateTipFill;

  /// No description provided for @gateTipFocus.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone steady, tap to focus and use even light.'**
  String get gateTipFocus;

  /// No description provided for @gateClassifyAnyway.
  ///
  /// In en, this message translates to:
  /// **'Classify anyway (research)'**
  String get gateClassifyAnyway;

  /// No description provided for @gateClassifyAnywayNote.
  ///
  /// In en, this message translates to:
  /// **'The result may mean nothing: the model was trained only on H&E tiles.'**
  String get gateClassifyAnywayNote;

  /// No description provided for @gateChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another image'**
  String get gateChooseAnother;

  /// No description provided for @mapNotTissue.
  ///
  /// In en, this message translates to:
  /// **'No class'**
  String get mapNotTissue;

  /// No description provided for @mapTooDarkCell.
  ///
  /// In en, this message translates to:
  /// **'This tile is darker than the training images, so the model can\'t judge it and it has no class.'**
  String get mapTooDarkCell;

  /// No description provided for @mapNotTissueCell.
  ///
  /// In en, this message translates to:
  /// **'This tile does not look like H&E tissue, so it has no class.'**
  String get mapNotTissueCell;

  /// No description provided for @mapRefusedNote.
  ///
  /// In en, this message translates to:
  /// **'The map was not made. Frame an area that is mostly stained tissue.'**
  String get mapRefusedNote;

  /// No description provided for @gateSkipped.
  ///
  /// In en, this message translates to:
  /// **'not checked'**
  String get gateSkipped;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
