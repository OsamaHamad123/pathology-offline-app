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

  @override
  String get explainTitle => 'من أين جاء الدليل';

  @override
  String explainBody(String name) {
    return 'المناطق الصفراء والخضراء دفعت النموذج نحو «$name»، والمناطق الشفافة أثّرت قليلًا. هذه خريطة تنشيط للصنف: تُظهر أين نظر النموذج، وليست تحديدًا لآفة.';
  }

  @override
  String explainSemantics(String name) {
    return 'المربع مع خريطة الدليل لصنف $name';
  }

  @override
  String get explainUnavailable =>
      'النتائج المحفوظة قبل هذا الإصدار ليس لها خريطة.';

  @override
  String get heatWeak => 'ضعيف';

  @override
  String get heatStrong => 'قوي';

  @override
  String whyTorn(String a, String pa, String b, String pb) {
    return 'متردد بين $a ($pa) و$b ($pb).';
  }

  @override
  String whyWeak(String a, String pa) {
    return 'لا يوجد صنف مقنع؛ الأعلى هو $a ($pa).';
  }

  @override
  String get compareInAtlas => 'قارن مع أمثلة';

  @override
  String openAtlas(String name) {
    return 'ما هو $name؟';
  }

  @override
  String get navAtlas => 'الأطلس';

  @override
  String get atlasTitle => 'أطلس الأنسجة';

  @override
  String get atlasCompareTitle => 'قارن الأصناف';

  @override
  String get atlasIntro =>
      'أنواع الأنسجة التسعة التي يعرفها النموذج، مع مربعات حقيقية بحجم 64×64 من مجموعة التحقق. الأرقام مقاسة على 7,180 مربع اختبار.';

  @override
  String get atlasCompareIntro =>
      'الأصناف التي تردد النموذج بينها، مع أمثلة حقيقية لكل منها.';

  @override
  String atlasExample(String name, int n) {
    return '$name، مثال $n';
  }

  @override
  String atlasRecall(String recall, int n) {
    return 'النموذج على مربعات الاختبار: $recall صحيح من $n';
  }

  @override
  String atlasConfused(String name, String rate) {
    return 'أكثر ما يُخلط مع $name ($rate)';
  }

  @override
  String get infoAdipose =>
      'نسيج دهني. يذوب الدهن أثناء تحضير الشريحة، فتبدو الخلايا كفقاعات كبيرة فارغة بجدران وردية رقيقة.';

  @override
  String get infoBackground =>
      'لا نسيج صالح: خلفية الشريحة والمناطق الفارغة. في هذه البيانات تبدو هذه المربعات غالبًا بنفسجية أو رمادية متجانسة، وليست بيضاء.';

  @override
  String get infoDebris =>
      'خلايا ميتة وبقايا (نخر)، وغالبًا ممزوجة ببقايا التهاب.';

  @override
  String get infoLymphocytes =>
      'خلايا مناعية: صفائح كثيفة من أنوية صغيرة مستديرة بنفسجية داكنة.';

  @override
  String get infoMucus =>
      'مخاط: مادة باهتة رقيقة مائلة للأزرق أو الوردي، فيها خلايا قليلة.';

  @override
  String get infoSmoothMuscle =>
      'حزم من خلايا وردية طويلة بأنوية على شكل سيجار، من جدار الأمعاء.';

  @override
  String get infoNormalMucosa =>
      'البطانة السليمة للقولون: غدد منتظمة (خبايا) مع خلايا كأسية مليئة بالمخاط.';

  @override
  String get infoStroma =>
      'نسيج ضام حول الورم: ألياف وردية مع خلايا مغزلية متفرقة.';

  @override
  String get infoTumour =>
      'خلايا سرطان القولون والمستقيم: غدد مزدحمة وغير منتظمة بأنوية كبيرة داكنة.';

  @override
  String get mapViewCompare => 'مقارنة';

  @override
  String get mapCompareSplit => 'النموذج | التسميات الصحيحة';

  @override
  String get mapShowCodes => 'أظهر رموز الأصناف على الخريطة';

  @override
  String mapCellSemantics(int row, int col, String what) {
    return 'الصف $row، العمود $col: $what';
  }

  @override
  String get mapLegendHint => 'اضغط على صنف بالأسفل لإبراز مربعاته.';

  @override
  String get reportShare => 'شارك التقرير';

  @override
  String get reportShareText =>
      'نتيجة عرض بحثي من تطبيق شرائح الأنسجة (دون اتصال). ليست تشخيصًا.';

  @override
  String get reportPrivacy =>
      'يُنشأ التقرير على هذا الهاتف، ولا يغادره إلا إذا أرسلته أنت.';

  @override
  String reportRule(String threshold, String model) {
    return 'يجيب فقط عندما تكون الثقة ≥ $threshold. النموذج $model.';
  }

  @override
  String get historySearch => 'ابحث حسب الصنف';

  @override
  String get historyNoMatch => 'لا توجد نتائج مطابقة.';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterConfident => 'أجاب';

  @override
  String get statsTitle => 'إحصاءات';

  @override
  String get statsTotal => 'نتيجة';

  @override
  String get statsAnswered => 'أجاب';

  @override
  String get statsMeanConfidence => 'متوسط الثقة';

  @override
  String get statsByClass => 'الإجابات حسب الصنف';

  @override
  String statsUncertain(int n) {
    return 'غير متأكد: $n';
  }

  @override
  String get statsNote =>
      'هذه أعداد لما صنّفته، وليست مقياسًا للدقة: صورك ليس لها تسميات صحيحة.';

  @override
  String get qualitySevereTitle => 'هذا لا يبدو كمربع نسيج بصبغة H&E';

  @override
  String get qualityTitle => 'قد تؤثر جودة الصورة على هذه النتيجة';

  @override
  String get qualityNotHe =>
      'الألوان خارج نطاق الوردي والبنفسجي لصبغة H&E. دُرّب النموذج على H&E فقط، فتجاهل هذه النتيجة.';

  @override
  String get qualityGrayscale =>
      'الصورة بلا ألوان. يحتاج النموذج صورة H&E ملونة.';

  @override
  String get qualityBlurry => 'المربع ضبابي جدًا (خارج التركيز أو مكبَّر).';

  @override
  String get qualityDark => 'المربع داكن جدًا.';

  @override
  String get qualityWashedOut => 'المربع باهت جدًا (إضاءة زائدة).';

  @override
  String get mapSave => 'احفظ الخريطة في السجل';

  @override
  String get mapSaved => 'حُفظت الخريطة في السجل';

  @override
  String get savedMapsTitle => 'الخرائط المحفوظة';

  @override
  String savedMapSemantics(int rows, int cols) {
    return 'خريطة أنسجة محفوظة $rows×$cols';
  }

  @override
  String get liveTitle => 'مباشر';

  @override
  String get liveCaption => 'صنّف ما تراه الكاميرا لحظة بلحظة';

  @override
  String get liveHint =>
      'ضع الهاتف فوق عدسة المجهر أو أمام شريحة معروضة على شاشة، وأبقِ النسيج داخل المربع.';

  @override
  String get liveStarting => 'جارٍ تشغيل الكاميرا…';

  @override
  String get livePermissionTitle => 'الوصول إلى الكاميرا غير مسموح';

  @override
  String get livePermissionBody =>
      'يحتاج الوضع المباشر إلى الكاميرا. اسمح لهذا التطبيق باستخدام الكاميرا من إعدادات النظام، ثم أعد المحاولة.';

  @override
  String get liveNoCameraTitle => 'لم يُعثر على كاميرا';

  @override
  String get liveNoCameraBody =>
      'لا توجد في هذا الجهاز كاميرا يستطيع التطبيق استخدامها.';

  @override
  String get liveFailedTitle => 'توقفت الكاميرا';

  @override
  String get liveFailedBody =>
      'تعذّر فتح الكاميرا، أو توقفت عن إرسال الصور. ربما يستخدمها تطبيق آخر.';

  @override
  String get livePaused => 'متوقف مؤقتًا ما دام التطبيق في الخلفية';

  @override
  String get liveAim => 'وجّه الكاميرا نحو النسيج…';

  @override
  String get liveCapture => 'ثبّت هذه اللقطة وافتح النتيجة الكاملة';

  @override
  String get liveCaptureShort => 'التقاط';

  @override
  String get liveResume => 'العودة إلى البث المباشر';

  @override
  String get liveTorchOn => 'تشغيل الضوء';

  @override
  String get liveTorchOff => 'إطفاء الضوء';

  @override
  String get liveNoTorch => 'لا يوجد ضوء في هذه الكاميرا.';

  @override
  String liveStats(String fps, String latency) {
    return '$fps لقطة/ث · $latency';
  }

  @override
  String get liveSmoothingNote =>
      'التصنيف متوسط آخر بضع لقطات. التقط لقطة لترى النتيجة الكاملة.';

  @override
  String get liveIssueNotHe => 'ألوان ليست ألوان H&E';

  @override
  String get liveIssueGrayscale => 'بلا ألوان';

  @override
  String get liveIssueBlurry => 'ضبابية';

  @override
  String get liveIssueDark => 'معتمة جدًا';

  @override
  String get liveIssueWashedOut => 'باهتة جدًا';

  @override
  String get liveReticle => 'المربع الذي يصنّفه النموذج';

  @override
  String get sourceLive => 'الكاميرا المباشرة';

  @override
  String get reportSharePdf => 'مشاركة التقرير بصيغة PDF';

  @override
  String get reportShareImage => 'مشاركة كصورة';

  @override
  String get reportPdfTileTitle => 'تقرير تصنيف رقعة نسيجية';

  @override
  String get reportPdfMapTitle => 'تقرير خريطة النسيج';

  @override
  String reportPdfDate(String date) {
    return 'التاريخ: $date';
  }

  @override
  String get reportPdfTile => 'الرقعة';

  @override
  String get reportPdfEvidence => 'خريطة الدلائل';

  @override
  String get reportPdfTopThree => 'أعلى ثلاث فئات';

  @override
  String get reportPdfAllClasses => 'احتمال كل فئة';

  @override
  String get reportPdfQualityNone => 'لم تُرصد مشكلات في جودة الصورة.';

  @override
  String get reportPdfDetailsTitle => 'كيف تقرأ هذا التقرير';

  @override
  String reportPdfPage(int page, int total) {
    return 'صفحة $page من $total';
  }

  @override
  String get reportPdfClass => 'الفئة';

  @override
  String get reportPdfTiles => 'الرقع';

  @override
  String get reportPdfShare => 'النسبة';

  @override
  String get reportPdfMapNote =>
      'صُنّفت كل رقعة على حدة. الرقع الرمادية المخطّطة غير مؤكدة: امتنع النموذج عن الحكم فيها.';

  @override
  String get reportPdfLimitsTitle => 'الحدود';

  @override
  String get reportShareMap => 'مشاركة الخريطة';

  @override
  String get reportMapImage => 'مشاركة صورة الخريطة';

  @override
  String get reportBusy => 'جارٍ التحضير…';

  @override
  String get aboutBenchmark => 'اختبر سرعة هذا الهاتف';

  @override
  String get aboutBenchmarkSubtitle =>
      'قِس زمن النموذج على رقع العيّنات المرفقة';

  @override
  String get benchmarkTitle => 'اختبار سرعة هذا الهاتف';

  @override
  String benchmarkIntro(int count) {
    return 'يمرّر رقع العيّنات المرفقة ($count) عبر مسار المعالجة الفعلي على الجهاز (المعالجة المسبقة والاستدلال وsoftmax) لكل نسخة من النموذج، بعد جولة إحماء. لا يغادر شيء الهاتف.';
  }

  @override
  String get benchmarkRuns => 'عدد التشغيلات لكل نسخة';

  @override
  String get benchmarkStart => 'ابدأ الاختبار';

  @override
  String get benchmarkCancel => 'إلغاء';

  @override
  String get benchmarkAgain => 'أعد الاختبار';

  @override
  String benchmarkWarmup(String variant) {
    return 'إحماء $variant…';
  }

  @override
  String benchmarkProgress(String variant, int done, int total) {
    return '$variant: التشغيل $done من $total';
  }

  @override
  String get benchmarkMeasured => 'قيست الآن على هذا الهاتف';

  @override
  String get benchmarkMedian => 'الوسيط';

  @override
  String get benchmarkP90 => 'المئين التسعون';

  @override
  String get benchmarkMin => 'الأسرع';

  @override
  String benchmarkRunsDone(int count) {
    return '$count تشغيل';
  }

  @override
  String benchmarkSpeedup(String value) {
    return 'int8 مقارنةً بـ fp32 (الوسيط): أسرع بمقدار $value×';
  }

  @override
  String benchmarkDevice(String os, int cores) {
    return '$os · $cores أنوية معالج';
  }

  @override
  String get benchmarkChartTitle => 'توزيع أزمنة التشغيل';

  @override
  String benchmarkChartSemantics(String variants) {
    return 'مدرّج تكراري لأزمنة التشغيل لـ $variants';
  }

  @override
  String get benchmarkCancelled => 'أُلغي الاختبار.';

  @override
  String get benchmarkFailed => 'تعذّر تشغيل الاختبار على هذا الهاتف.';

  @override
  String get benchmarkNote =>
      'تتغير الأزمنة بحسب حرارة الجهاز ووضع توفير البطارية والتطبيقات الأخرى. كل قيمة لرقعة واحدة لا لخريطة كاملة.';

  @override
  String get reportPdfLegend => 'الفئات على الخريطة';
}
