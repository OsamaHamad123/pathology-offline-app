import 'package:flutter/widgets.dart';

/// Durations and curves (DESIGN_SYSTEM.md §2.6).
abstract final class AppMotion {
  /// Press, chip toggle.
  static const fast = Duration(milliseconds: 120);

  /// Pill/state change, cross-fade.
  static const base = Duration(milliseconds: 200);

  /// Sheet snap, page transition.
  static const slow = Duration(milliseconds: 300);

  /// Bar fill, number count-up.
  static const deliberate = Duration(milliseconds: 450);

  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;

  /// Sheet snaps, viewer mode switch.
  static const emphasized = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Reduced-motion rule: when the OS asks for reduced motion every
  /// decorative duration becomes zero.
  static Duration d(BuildContext context, Duration value) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : value;
}
