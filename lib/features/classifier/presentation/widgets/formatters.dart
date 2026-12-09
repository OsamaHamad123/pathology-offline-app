import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../l10n/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Segmented buttons lay their segments out in a row; at large text sizes
/// the labels no longer fit and get clipped or broken mid-word, so stack
/// the segments instead.
Axis segmentAxis(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13
    ? Axis.vertical
    : Axis.horizontal;

/// Goes with [segmentAxis]: a stadium outline around stacked segments turns
/// into an oval that cuts off the ends of the labels.
ButtonStyle? segmentStyle(BuildContext context) =>
    segmentAxis(context) == Axis.vertical
    ? SegmentedButton.styleFrom(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      )
    : null;

/// "99.2%" with Western digits in both languages; in right-to-left text
/// the value is isolated so the sign stays after the number.
String formatPercent(BuildContext context, double v) {
  final s = NumberFormat.decimalPercentPattern(
    locale: 'en',
    decimalDigits: 1,
  ).format(v);
  return Directionality.maybeOf(context) == TextDirection.rtl ? ltr(s) : s;
}

/// "1,338": grouped, with Western digits in both languages.
String formatCount(int n) => NumberFormat.decimalPattern('en').format(n);

String formatMs(BuildContext context, Duration d) =>
    context.l10n.ms(NumberFormat('0.0', 'en').format(d.inMicroseconds / 1000));

/// Maps Arabic-Indic and Extended Arabic-Indic digits to 0-9, so dates
/// use the same digits as every other number in the app.
String latinDigits(String s) {
  final out = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      out.writeCharCode(0x30 + r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      out.writeCharCode(0x30 + r - 0x06F0);
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

/// "9 Dec 2026 10:42" in the current language, Western digits.
String formatDateTime(BuildContext context, DateTime d, {bool year = true}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final f = year ? DateFormat.yMMMd(locale) : DateFormat.MMMd(locale);
  return latinDigits(f.add_Hm().format(d));
}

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
  if (source == 'live') return l.sourceLive;
  return l.sourceSample;
}

/// Wraps Latin/technical text (versions, file names, formulas) in a Unicode
/// left-to-right isolate, so it is not scrambled inside right-to-left text.
String ltr(String s) => '\u2066$s\u2069';
