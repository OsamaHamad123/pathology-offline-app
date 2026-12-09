import 'package:flutter/material.dart';

/// The colour roles of the design system (docs/design/DESIGN_SYSTEM.md §2.1).
///
/// One instance per theme ([light], [dark]); the image viewer always uses
/// [viewer] (dark) in both themes. Material's ColorScheme is derived from
/// these tokens in theme.dart, never the other way round.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.ink,
    required this.onInk,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.hairline,
    required this.hairlineStrong,
    required this.signal,
    required this.hematoxylin,
    required this.confident,
    required this.confidentContainer,
    required this.uncertain,
    required this.uncertainContainer,
    required this.rejected,
    required this.rejectedContainer,
    required this.warning,
    required this.warningContainer,
    required this.classSwatchRing,
  });

  final Color canvas, surface, surfaceRaised, surfaceSunken;
  final Color ink, onInk;
  final Color textPrimary, textSecondary, textMuted;
  final Color hairline, hairlineStrong;

  /// Eosin. Chrome only (thresholds, selection, focus), never data.
  final Color signal;

  /// Secondary accent for charts and step numbers.
  final Color hematoxylin;
  final Color confident, confidentContainer;
  final Color uncertain, uncertainContainer;
  final Color rejected, rejectedContainer;
  final Color warning, warningContainer;

  /// 1 px ring around class swatches on light surfaces, so pale classes
  /// (adipose, background, mucus, stroma) keep a visible edge.
  final Color classSwatchRing;

  static const light = AppTokens(
    canvas: Color(0xFFF4F3F1),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF0EEEB),
    ink: Color(0xFF1A1622),
    onInk: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1A1622),
    textSecondary: Color(0xFF4A4453),
    textMuted: Color(0xFF686272),
    hairline: Color(0xFFE3E0E6),
    hairlineStrong: Color(0xFF8C8596),
    signal: Color(0xFFB8285E),
    hematoxylin: Color(0xFF4B3A8C),
    confident: Color(0xFF1C7A4D),
    confidentContainer: Color(0xFFE3F3EA),
    uncertain: Color(0xFF8A5300),
    uncertainContainer: Color(0xFFFDF1DC),
    rejected: Color(0xFF4A5568),
    rejectedContainer: Color(0xFFEAEDF1),
    warning: Color(0xFFB3361B),
    warningContainer: Color(0xFFFCEAE5),
    classSwatchRing: Color(0x3D1A1622), // textPrimary @ 24 %
  );

  static const dark = AppTokens(
    canvas: Color(0xFF0F0E12),
    surface: Color(0xFF17161B),
    surfaceRaised: Color(0xFF1F1D24),
    surfaceSunken: Color(0xFF0B0A0D),
    ink: Color(0xFFF2EFF6),
    onInk: Color(0xFF14121A),
    textPrimary: Color(0xFFF2EFF6),
    textSecondary: Color(0xFFC7C1D0),
    textMuted: Color(0xFF9C95A8),
    hairline: Color(0xFF2E2B35),
    hairlineStrong: Color(0xFF6F6879),
    signal: Color(0xFFFF5A8C),
    hematoxylin: Color(0xFFADA1EE),
    confident: Color(0xFF5FD39B),
    confidentContainer: Color(0xFF12291E),
    uncertain: Color(0xFFF0B54A),
    uncertainContainer: Color(0xFF2E2312),
    rejected: Color(0xFFA9B4C6),
    rejectedContainer: Color(0xFF1E2229),
    warning: Color(0xFFFF8D6B),
    warningContainer: Color(0xFF311A14),
    classSwatchRing: Color(0x00000000), // not needed on dark (all ≥ 3:1)
  );

  /// Used by ViewerScaffold in BOTH themes.
  static const viewer = dark;

  /// The tokens of the current theme. Widgets shown under a plain
  /// MaterialApp (tests) get the tokens matching its brightness.
  static AppTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppTokens copyWith() => this; // tokens are constants

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      canvas: c(canvas, other.canvas),
      surface: c(surface, other.surface),
      surfaceRaised: c(surfaceRaised, other.surfaceRaised),
      surfaceSunken: c(surfaceSunken, other.surfaceSunken),
      ink: c(ink, other.ink),
      onInk: c(onInk, other.onInk),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textMuted: c(textMuted, other.textMuted),
      hairline: c(hairline, other.hairline),
      hairlineStrong: c(hairlineStrong, other.hairlineStrong),
      signal: c(signal, other.signal),
      hematoxylin: c(hematoxylin, other.hematoxylin),
      confident: c(confident, other.confident),
      confidentContainer: c(confidentContainer, other.confidentContainer),
      uncertain: c(uncertain, other.uncertain),
      uncertainContainer: c(uncertainContainer, other.uncertainContainer),
      rejected: c(rejected, other.rejected),
      rejectedContainer: c(rejectedContainer, other.rejectedContainer),
      warning: c(warning, other.warning),
      warningContainer: c(warningContainer, other.warningContainer),
      classSwatchRing: c(classSwatchRing, other.classSwatchRing),
    );
  }
}

/// Viewer-only constants (same in light and dark theme).
abstract final class ViewerColors {
  static const canvas = Color(0xFF0A090C);
  static const chip = Color(0xC726232C); // #26232C @ 78 %
  static const chipBlurSigma = 16.0;
  static const chipText = Color(0xFFF4F2F7);
  static const chipSelected = Color(0xFFFF5A8C);
  static const chipSelectedText = Color(0xFF1B0711);
  static const sheet = Color(0xFF16141A);
  static const hairline = Color(0xFF2E2B35);
  static const grabber = Color(0xFF5A5563);
  static const scrim = Color(0x99000000); // behind modal content only
}

/// The four result states that have a colour of their own.
enum Verdict { confident, uncertain, rejected, warning }

extension VerdictColors on AppTokens {
  (Color fg, Color bg) verdict(Verdict v) => switch (v) {
    Verdict.confident => (confident, confidentContainer),
    Verdict.uncertain => (uncertain, uncertainContainer),
    Verdict.rejected => (rejected, rejectedContainer),
    Verdict.warning => (warning, warningContainer),
  };
}
