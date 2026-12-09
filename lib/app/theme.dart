import 'package:flutter/material.dart';

/// Colours taken from H&E staining: haematoxylin purple as the seed, so the
/// app feels at home next to the tissue it shows.
abstract final class AppTheme {
  static const _seed = Color(0xFF5B3F8C);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: b,
      tertiary: b == Brightness.light
          ? const Color(0xFF9A4A00)
          : const Color(0xFFFFB77A),
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false),
    );
  }
}
