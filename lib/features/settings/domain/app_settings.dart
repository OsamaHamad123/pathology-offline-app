import 'package:equatable/equatable.dart';

enum AppThemeMode { system, light, dark }

/// User preferences that survive a restart.
class AppSettings extends Equatable {
  const AppSettings({
    this.languageCode,
    this.themeMode = AppThemeMode.system,
    this.onboardingDone = false,
  });

  /// null = follow the system language.
  final String? languageCode;
  final AppThemeMode themeMode;

  /// True once the user has read the introduction and the disclaimer.
  final bool onboardingDone;

  AppSettings copyWith({
    String? Function()? languageCode,
    AppThemeMode? themeMode,
    bool? onboardingDone,
  }) => AppSettings(
    languageCode: languageCode == null ? this.languageCode : languageCode(),
    themeMode: themeMode ?? this.themeMode,
    onboardingDone: onboardingDone ?? this.onboardingDone,
  );

  @override
  List<Object?> get props => [languageCode, themeMode, onboardingDone];
}
