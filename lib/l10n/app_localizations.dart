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
  /// **'Or try a sample tile'**
  String get samplesTitle;

  /// No description provided for @samplesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'64×64 tiles from the PathMNIST test set'**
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
