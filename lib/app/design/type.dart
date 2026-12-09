import 'package:flutter/material.dart';

/// Type scale (DESIGN_SYSTEM.md §2.4).
///
/// One family, IBM Plex Sans Arabic, for Arabic and Latin. Numbers use the
/// same family with tabular figures, so values do not jitter as they change
/// (IBM Plex Mono is not bundled; swapping [mono] is a one-line change).
/// Letter spacing is always 0: positive tracking breaks Arabic joining.
abstract final class AppType {
  static const sans = 'IBM Plex Sans Arabic';
  static const mono = sans;
  static const _tab = [FontFeature.tabularFigures()];

  static TextStyle _s(double size, double lh, FontWeight w) => TextStyle(
    fontFamily: sans,
    fontSize: size,
    height: lh / size,
    fontWeight: w,
    letterSpacing: 0,
  );

  static TextStyle _m(double size, double lh, FontWeight w) => TextStyle(
    fontFamily: mono,
    fontFamilyFallback: const [sans],
    fontSize: size,
    height: lh / size,
    fontWeight: w,
    letterSpacing: 0,
    fontFeatures: _tab,
  );

  static TextTheme textTheme(Color primary, Color secondary) => TextTheme(
    displaySmall: _s(34, 44, FontWeight.w700).copyWith(color: primary),
    headlineSmall: _s(26, 36, FontWeight.w700).copyWith(color: primary),
    titleLarge: _s(20, 30, FontWeight.w600).copyWith(color: primary),
    titleMedium: _s(16, 24, FontWeight.w600).copyWith(color: primary),
    titleSmall: _s(14, 20, FontWeight.w600).copyWith(color: primary),
    bodyLarge: _s(16, 26, FontWeight.w400).copyWith(color: primary),
    bodyMedium: _s(14, 22, FontWeight.w400).copyWith(color: secondary),
    bodySmall: _s(12, 18, FontWeight.w500).copyWith(color: secondary),
    labelLarge: _s(14, 20, FontWeight.w600).copyWith(color: primary),
    labelMedium: _s(12, 18, FontWeight.w600).copyWith(color: primary),
    labelSmall: _s(12, 18, FontWeight.w500).copyWith(color: secondary),
  );

  /// The confidence number.
  static final monoDisplay = _m(56, 60, FontWeight.w500);

  /// MetricTile value, compact confidence.
  static final monoTitle = _m(24, 30, FontWeight.w500);

  /// Probabilities and latencies in rows.
  static final monoBody = _m(15, 22, FontWeight.w500);

  /// Chip readouts, coordinates, dates.
  static final monoCaption = _m(12, 16, FontWeight.w500);
}
