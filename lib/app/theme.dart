import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design/layout.dart';
import 'design/tokens.dart';
import 'design/type.dart';

/// Material themes built from the design tokens (docs/design/
/// DESIGN_SYSTEM.md): warm neutral paper or near-black surfaces, ink for the
/// one primary action, eosin for chrome, no shadows, no tinted surfaces.
abstract final class AppTheme {
  static ThemeData light() => _build(AppTokens.light, Brightness.light);
  static ThemeData dark() => _build(AppTokens.dark, Brightness.dark);

  /// The image viewer: dark in both app themes, on a near-black canvas.
  static ThemeData viewer() => _build(
    AppTokens.viewer,
    Brightness.dark,
    canvas: ViewerColors.canvas,
    sheet: ViewerColors.sheet,
  );

  static const fontFamily = AppType.sans;

  static ThemeData _build(
    AppTokens t,
    Brightness b, {
    Color? canvas,
    Color? sheet,
  }) {
    final light = b == Brightness.light;
    final scheme = ColorScheme(
      brightness: b,
      primary: t.ink,
      onPrimary: t.onInk,
      primaryContainer: light ? t.surfaceSunken : t.surfaceRaised,
      onPrimaryContainer: t.textPrimary,
      secondary: t.hematoxylin,
      onSecondary: light ? Colors.white : const Color(0xFF14121A),
      secondaryContainer: light ? t.surfaceSunken : t.surfaceRaised,
      onSecondaryContainer: t.textPrimary,
      tertiary: t.signal,
      onTertiary: light ? Colors.white : ViewerColors.chipSelectedText,
      tertiaryContainer: light ? t.surfaceSunken : t.surfaceRaised,
      onTertiaryContainer: t.textPrimary,
      error: t.warning,
      onError: light ? Colors.white : const Color(0xFF14121A),
      errorContainer: t.warningContainer,
      onErrorContainer: t.textPrimary,
      surface: t.surface,
      onSurface: t.textPrimary,
      onSurfaceVariant: t.textSecondary,
      surfaceContainerLowest: light ? t.surface : t.surfaceSunken,
      surfaceContainerLow: t.surface,
      surfaceContainer: light ? t.surfaceSunken : t.surface,
      surfaceContainerHigh: light ? t.surfaceSunken : t.surfaceRaised,
      surfaceContainerHighest: light ? t.surfaceSunken : t.surfaceRaised,
      outline: t.hairlineStrong,
      outlineVariant: t.hairline,
      inverseSurface: t.ink,
      onInverseSurface: t.onInk,
      inversePrimary: t.signal,
      shadow: Colors.transparent,
      scrim: ViewerColors.scrim,
      surfaceTint: Colors.transparent,
    );
    final text = AppType.textTheme(t.textPrimary, t.textSecondary);
    const md = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
    );
    const buttonSize = Size(64, AppSize.buttonHeight);
    const buttonPad = EdgeInsets.symmetric(horizontal: AppSpace.x5);
    final bg = canvas ?? t.canvas;
    WidgetStateProperty<T> sel<T>(T on, T off) =>
        WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? on : off,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: text,
      extensions: [t],
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      dividerColor: t.hairline,
      shadowColor: Colors.transparent,
      splashFactory: InkSparkle.splashFactory,
      // Shared-axis style transitions on every platform.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: t.surface,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
          side: BorderSide(color: t.hairline),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: t.textPrimary,
        toolbarHeight: AppSize.appBar,
        titleSpacing: AppSpace.x4,
        titleTextStyle: text.titleLarge,
        systemOverlayStyle: light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.surface,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: AppSize.navBar,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium!.copyWith(
            color: s.contains(WidgetState.selected)
                ? t.textPrimary
                : t.textMuted,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(buttonSize),
          padding: const WidgetStatePropertyAll(buttonPad),
          shape: const WidgetStatePropertyAll(md),
          elevation: const WidgetStatePropertyAll(0),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          iconSize: const WidgetStatePropertyAll(20),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? t.surfaceSunken : t.ink,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? t.textMuted : t.onInk,
          ),
          overlayColor: WidgetStatePropertyAll(t.onInk.withValues(alpha: 0.12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(buttonSize),
          padding: const WidgetStatePropertyAll(buttonPad),
          shape: const WidgetStatePropertyAll(md),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          iconSize: const WidgetStatePropertyAll(20),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.disabled) ? t.textMuted : t.textPrimary,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(
              color: s.contains(WidgetState.disabled)
                  ? t.hairline
                  : t.hairlineStrong,
            ),
          ),
          overlayColor: WidgetStatePropertyAll(
            t.textPrimary.withValues(alpha: 0.06),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, AppSize.minTouch)),
          shape: const WidgetStatePropertyAll(md),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? t.textMuted : t.signal,
          ),
          overlayColor: WidgetStatePropertyAll(
            t.signal.withValues(alpha: 0.08),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? t.textMuted.withValues(alpha: 0.5)
                : t.textPrimary,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: StadiumBorder(side: BorderSide(color: t.hairlineStrong)),
        side: WidgetStateBorderSide.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.selected) ? t.ink : t.hairlineStrong,
          ),
        ),
        color: sel<Color?>(t.ink, Colors.transparent),
        labelStyle: text.labelLarge!.copyWith(
          color: WidgetStateColor.resolveWith(
            (s) => s.contains(WidgetState.selected) ? t.onInk : t.textPrimary,
          ),
        ),
        checkmarkColor: t.onInk,
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.x1),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          backgroundColor: sel<Color?>(t.ink, Colors.transparent),
          foregroundColor: sel<Color?>(t.onInk, t.textPrimary),
          iconColor: sel<Color?>(t.onInk, t.textPrimary),
          side: WidgetStatePropertyAll(BorderSide(color: t.hairlineStrong)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: t.signal,
        thumbColor: t.signal,
        inactiveTrackColor: t.hairline,
        overlayColor: t.signal.withValues(alpha: 0.12),
        valueIndicatorColor: t.ink,
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        trackColor: sel<Color?>(t.ink, t.surfaceSunken),
        thumbColor: sel<Color?>(t.onInk, t.hairlineStrong),
        trackOutlineColor: sel<Color?>(t.ink, t.hairlineStrong),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: sel<Color?>(t.ink, Colors.transparent),
        checkColor: WidgetStatePropertyAll(t.onInk),
        side: BorderSide(color: t.hairlineStrong, width: 1.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.xs)),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: sel<Color?>(t.ink, t.hairlineStrong),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.signal,
        linearTrackColor: t.hairline,
        circularTrackColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sheet ?? t.surfaceRaised,
        modalBackgroundColor: sheet ?? t.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: light ? t.hairlineStrong : ViewerColors.grabber,
        dragHandleSize: const Size(36, 4),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          side: BorderSide(color: light ? t.hairline : ViewerColors.hairline),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
          side: BorderSide(color: t.hairlineStrong),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: t.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        textStyle: text.bodyLarge,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
          side: BorderSide(color: t.hairlineStrong),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.ink,
        contentTextStyle: text.bodyMedium!.copyWith(color: t.onInk),
        actionTextColor: light ? const Color(0xFFFF8FB3) : t.signal,
        elevation: 0,
        shape: md,
      ),
      dividerTheme: DividerThemeData(
        color: t.hairline,
        thickness: AppSize.hairline,
        space: AppSize.hairline,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: t.textSecondary,
        textColor: t.textPrimary,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodyMedium,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.x4),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceSunken,
        hintStyle: text.bodyLarge!.copyWith(color: t.textMuted),
        prefixIconColor: t.textMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x4,
          vertical: AppSpace.x3,
        ),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.sm)),
          borderSide: BorderSide(color: t.signal, width: AppSize.focusRing),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: t.ink,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.sm)),
        ),
        textStyle: text.bodySmall!.copyWith(color: t.onInk),
      ),
    );
  }
}
