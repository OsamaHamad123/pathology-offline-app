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
  String get samplesTitle => 'أو جرّب عيّنة جاهزة';

  @override
  String get samplesSubtitle => 'مربعات 64×64 من مجموعة اختبار PathMNIST';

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
}
