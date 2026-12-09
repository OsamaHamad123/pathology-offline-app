// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'شرائح الأنسجة';

  @override
  String get navClassify => 'تصنيف';

  @override
  String get navHistory => 'السجل';

  @override
  String get navAbout => 'حول';

  @override
  String get disclaimerShort => 'عرض بحثي — ليس للتشخيص.';

  @override
  String get disclaimerLong =>
      'هذا التطبيق عرض بحثي لمصنّف صور يعمل دون اتصال. ليس جهازًا طبيًا ولم يُتحقق منه سريريًا، ولا يجوز استخدامه لتشخيص مريض أو علاجه أو اتخاذ أي قرار بشأنه.';

  @override
  String get offline => 'دون اتصال';

  @override
  String get modelLoading => 'جارٍ تحميل النموذج…';

  @override
  String get modelError => 'تعذّر تحميل النموذج.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get untrainedWarning =>
      'نموذج غير مدرَّب (أوزان عشوائية): النتائج بلا معنى. هذه النسخة لاختبار المسار فقط.';

  @override
  String modelVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get fromCamera => 'الكاميرا';

  @override
  String get fromGallery => 'المعرض';

  @override
  String get pickHint =>
      'التقط أو اختر صورة لشريحة مصبوغة بـ H&E، ثم حدّد منطقة من النسيج.';

  @override
  String get samplesTitle => 'عيّنات جاهزة';

  @override
  String get samplesSubtitle =>
      'مربعات 64×64 من مجموعة اختبار PathMNIST، مع التصنيف الصحيح';

  @override
  String get working => 'يعمل على هذا الجهاز…';

  @override
  String get cropTitle => 'اختر منطقة';

  @override
  String cropHint(int size) {
    return 'قرّب واسحب حتى يمتلئ المربع بالنسيج. سيُصغَّر إلى $size×$size بكسل.';
  }

  @override
  String get cropReset => 'إعادة ضبط';

  @override
  String get cropAnalyse => 'تحليل';

  @override
  String get resultTitle => 'النتيجة';

  @override
  String get verdictConfident => 'الأرجح';

  @override
  String get verdictUncertain => 'غير متأكد — يُحال إلى أخصائي علم الأمراض';

  @override
  String verdictUncertainBody(String confidence, String threshold) {
    return 'ثقة النموذج ($confidence) أقل من العتبة ($threshold)، لذلك يمتنع عن الإجابة بدل التخمين.';
  }

  @override
  String bestGuess(String label, String confidence) {
    return 'أفضل تخمين لو أُجبر: $label ($confidence)';
  }

  @override
  String confidenceLabel(String value) {
    return 'الثقة $value';
  }

  @override
  String get probabilities => 'احتمالات الأصناف';

  @override
  String get thresholdMarker => 'العتبة';

  @override
  String get inputTile => 'مدخل النموذج';

  @override
  String get latencyInference => 'الاستدلال';

  @override
  String get latencyTotal => 'الإجمالي';

  @override
  String get variantLabel => 'النموذج';

  @override
  String ms(String value) {
    return '$value م.ث';
  }

  @override
  String get historyTitle => 'السجل';

  @override
  String get historyEmpty =>
      'لا نتائج بعد. تُحفظ المربعات المصنّفة هنا، على هذا الجهاز فقط.';

  @override
  String get historyClear => 'مسح السجل';

  @override
  String get historyClearConfirm => 'حذف كل النتائج المحفوظة من هذا الجهاز؟';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get deleted => 'حُذف';

  @override
  String get undo => 'تراجع';

  @override
  String get uncertainShort => 'غير متأكد';

  @override
  String get sourceCamera => 'الكاميرا';

  @override
  String get sourceGallery => 'المعرض';

  @override
  String get sourceSample => 'عيّنة';

  @override
  String get errorImage => 'تعذّرت قراءة هذه الصورة.';

  @override
  String get errorInference => 'فشل الاستدلال.';

  @override
  String get errorStorage => 'تعذّر الوصول إلى النتائج المحفوظة.';

  @override
  String get aboutTitle => 'حول التطبيق';

  @override
  String get aboutWhatTitle => 'ما هذا';

  @override
  String get aboutWhatBody =>
      'شبكة التفافية صغيرة تصنّف مربعًا ملوّنًا بحجم 64×64 من نسيج القولون والمستقيم (صبغة H&E) إلى واحد من تسعة أنواع نسيج. كل شيء يعمل على هذا الهاتف عبر ONNX Runtime، ولا تغادر أي صورة الجهاز. عندما لا تكون الشبكة واثقة بما يكفي تمتنع وتقول ذلك (التنبؤ الانتقائي).';

  @override
  String get aboutModelTitle => 'النموذج';

  @override
  String get aboutArchitecture => 'البنية';

  @override
  String get aboutArchitectureValue =>
      '3 كتل التفافية (32←64←128)، تجميع شامل، طبقة خطية';

  @override
  String get aboutParameters => 'عدد المعاملات';

  @override
  String get aboutInput => 'المدخل';

  @override
  String aboutInputValue(int size) {
    return '$size×$size RGB، بترتيب NCHW';
  }

  @override
  String get aboutPreprocessing => 'المعالجة المسبقة';

  @override
  String get aboutThreshold => 'عتبة الامتناع';

  @override
  String aboutThresholdPlaceholder(String value) {
    return '$value (قيمة مؤقتة، لم تُعايَر بعد)';
  }

  @override
  String get aboutSource => 'الأوزان';

  @override
  String get aboutVariantTitle => 'نسخة التشغيل';

  @override
  String get aboutVariantBody =>
      'int8 هي الشبكة نفسها بأوزان وتنشيطات مكمّمة: أصغر وأسرع عادةً، مع فرق رقمي ضئيل.';

  @override
  String get aboutDataTitle => 'بيانات التدريب';

  @override
  String get aboutDataBody =>
      'PathMNIST (MedMNIST v2، رخصة CC BY 4.0)، مشتقة من مجموعتي البيانات NCT-CRC-HE-100K و CRC-VAL-HE-7K (Kather وزملاؤه، 2019): مربعات نسيجية لسرطان القولون والمستقيم من عدد قليل من المراكز.';

  @override
  String get aboutLimitsTitle => 'الحدود';

  @override
  String get aboutLimit1 =>
      'دُرّب على مربعات 64×64 بتكبير واحد؛ صورة هاتف لشريحة أو لشاشة نوع مختلف من الصور.';

  @override
  String get aboutLimit2 =>
      'اختلاف الصبغة والماسح بين المستشفيات قد يغيّر التنبؤات؛ الدراسة المرافقة تقيس مقدار ذلك.';

  @override
  String get aboutLimit3 =>
      'الثقة ليست صحة: قد تكون الإجابة الواثقة خاطئة، والعتبة جيدة بقدر البيانات التي اختيرت عليها فقط.';

  @override
  String get aboutLimit4 =>
      'تسعة أصناف نسيج فقط؛ أي شيء آخر (أعضاء أخرى، شوائب، نص) سيأخذ أحد التسعة أو امتناعًا.';

  @override
  String get aboutLanguage => 'اللغة';

  @override
  String get languageSystem => 'لغة النظام';

  @override
  String get aboutLicences => 'تراخيص المصادر المفتوحة';

  @override
  String get aboutAuthor => 'أسامة شرّاب · رخصة MIT';

  @override
  String get classAdipose => 'نسيج دهني';

  @override
  String get classBackground => 'خلفية';

  @override
  String get classDebris => 'حطام خلوي';

  @override
  String get classLymphocytes => 'خلايا لمفاوية';

  @override
  String get classMucus => 'مخاط';

  @override
  String get classSmoothMuscle => 'عضلات ملساء';

  @override
  String get classNormalMucosa => 'غشاء مخاطي طبيعي';

  @override
  String get classStroma => 'سدى مرتبطة بالسرطان';

  @override
  String get classTumour => 'ظهارة ورمية';

  @override
  String get homeTagline => 'مصنّف أنسجة يعمل على جهازك';

  @override
  String get analyseTitle => 'حلّل صورة';

  @override
  String get cameraCaption => 'صوّر شريحة';

  @override
  String get galleryCaption => 'استخدم صورة محفوظة';

  @override
  String get demoMapTitle => 'تجربة خريطة النسيج';

  @override
  String get demoMapBody =>
      'ارسم خريطة لفسيفساء 6×6 من مربعات اختبار حقيقية وقارنها بالتصنيفات الصحيحة.';

  @override
  String get newBadge => 'جديد';

  @override
  String get cropModeSingle => 'مربع واحد';

  @override
  String get cropModeMap => 'خريطة نسيج';

  @override
  String get cropMap => 'ارسم الخريطة';

  @override
  String cropMapHint(int grid, int size) {
    return 'يُقسَّم المربع إلى $grid×$grid مربعات، ويُصغَّر كل منها إلى $size×$size بكسل ويُصنَّف وحده.';
  }

  @override
  String get mapTitle => 'خريطة النسيج';

  @override
  String mapRunning(int done, int total) {
    return 'تصنيف المربع $done من $total…';
  }

  @override
  String get mapViewModel => 'النموذج';

  @override
  String get mapViewTruth => 'التصنيف الصحيح';

  @override
  String get mapOpacity => 'الشفافية';

  @override
  String get mapTiles => 'المربعات';

  @override
  String get mapPerTile => 'لكل مربع';

  @override
  String mapAgreement(String value) {
    return 'التطابق مع التصنيف الصحيح في المربعات الواثقة: $value';
  }

  @override
  String get mapAgreementNone =>
      'لا توجد مربعات واثقة للمقارنة مع التصنيف الصحيح.';

  @override
  String get mapMosaicNote =>
      'فسيفساء من مربعات اختبار منفصلة، وليست شريحة حقيقية.';

  @override
  String get mapTapHint => 'اضغط على مربع لترى احتمالاته.';

  @override
  String mapCellTitle(int row, int col) {
    return 'الصف $row، العمود $col';
  }

  @override
  String mapTrueLabel(String label) {
    return 'التصنيف الصحيح: $label';
  }

  @override
  String showAllClasses(int count) {
    return 'اعرض الأصناف الـ $count كلها';
  }

  @override
  String showFewerClasses(int count) {
    return 'اعرض أعلى $count فقط';
  }

  @override
  String get gaugeLabel => 'الثقة';

  @override
  String get onboarding1Title => 'تصنيف الأنسجة على هاتفك';

  @override
  String get onboarding1Body =>
      'شبكة عصبية صغيرة تصنّف مربعًا من نسيج القولون والمستقيم (صبغة H&E) إلى واحد من تسعة أنواع. كل شيء يعمل على هذا الجهاز ولا تُرفع أي صورة.';

  @override
  String get onboarding2Title => 'يخبرك حين لا يكون متأكدًا';

  @override
  String get onboarding2Body =>
      'إذا كانت ثقة النموذج أقل من حدّ معيّن فإنه لا يخمّن، بل يعرض «غير متأكد — يُحال إلى أخصائي علم الأمراض».';

  @override
  String get onboarding3Title => 'عرض بحثي، وليس تشخيصًا';

  @override
  String get onboardingAccept =>
      'أفهم أن هذا التطبيق لا يجوز استخدامه للتشخيص أو لرعاية المرضى.';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingStart => 'ابدأ';

  @override
  String get aboutAppearance => 'المظهر';

  @override
  String get aboutTheme => 'السمة';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get verdictAbstains => 'النموذج يمتنع عن الإجابة';

  @override
  String get aboutTemperature => 'درجة الحرارة';

  @override
  String get aboutTestSelective => 'على مجموعة الاختبار';

  @override
  String aboutTestSelectiveValue(String coverage, String risk) {
    return 'يجيب عن $coverage من المربعات، و$risk من هذه الإجابات خاطئة';
  }

  @override
  String get aboutThresholdNote =>
      'اختيرت درجة الحرارة والعتبة على مربعات التحقق. على مربعات من مصادر أخرى، أو مع التمويه أو ضغط JPEG أو تغيّر الصبغة، تكون نسبة الخطأ بين الإجابات أعلى، ولا تصل إلى الصفر أبدًا.';
}
