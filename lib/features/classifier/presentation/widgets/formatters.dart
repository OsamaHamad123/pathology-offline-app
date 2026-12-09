import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

String formatPercent(BuildContext context, double v) =>
    NumberFormat.decimalPercentPattern(
      locale: Localizations.localeOf(context).toLanguageTag(),
      decimalDigits: 1,
    ).format(v);

String formatMs(BuildContext context, Duration d) => context.l10n.ms(
  NumberFormat(
    '0.0',
    Localizations.localeOf(context).toLanguageTag(),
  ).format(d.inMicroseconds / 1000),
);

/// Model class names come from model_meta.json in English; translate the
/// known ones and fall back to the raw name for anything new.
String className(BuildContext context, String name) =>
    classNameOf(context.l10n, name);

/// [className] without a [BuildContext] (used by the PDF report).
String classNameOf(AppLocalizations l, String name) {
  return switch (name) {
    'adipose' => l.classAdipose,
    'background' => l.classBackground,
    'debris' => l.classDebris,
    'lymphocytes' => l.classLymphocytes,
    'mucus' => l.classMucus,
    'smooth muscle' => l.classSmoothMuscle,
    'normal mucosa' => l.classNormalMucosa,
    'stroma' => l.classStroma,
    'tumour epithelium' => l.classTumour,
    _ => name,
  };
}

/// One-sentence plain-language description of a tissue class.
String classInfo(BuildContext context, String name) {
  final l = context.l10n;
  return switch (name) {
    'adipose' => l.infoAdipose,
    'background' => l.infoBackground,
    'debris' => l.infoDebris,
    'lymphocytes' => l.infoLymphocytes,
    'mucus' => l.infoMucus,
    'smooth muscle' => l.infoSmoothMuscle,
    'normal mucosa' => l.infoNormalMucosa,
    'stroma' => l.infoStroma,
    'tumour epithelium' => l.infoTumour,
    _ => '',
  };
}

String sourceName(BuildContext context, String source) {
  final l = context.l10n;
  if (source == 'camera') return l.sourceCamera;
  if (source == 'gallery') return l.sourceGallery;
  return l.sourceSample;
}

/// Wraps Latin/technical text (versions, file names, formulas) in a Unicode
/// left-to-right isolate, so it is not scrambled inside right-to-left text.
String ltr(String s) => '\u2066$s\u2069';
