import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// Holds the preferences and saves every change.
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repo, AppSettings initial) : super(initial);

  final SettingsRepository _repo;

  Locale? get locale {
    final code = state.languageCode;
    return code == null ? null : Locale(code);
  }

  ThemeMode get themeMode => switch (state.themeMode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  Future<void> setLanguage(String? code) =>
      _update(state.copyWith(languageCode: () => code));

  Future<void> setTheme(AppThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  Future<void> completeOnboarding() =>
      _update(state.copyWith(onboardingDone: true));

  Future<void> _update(AppSettings next) async {
    if (next == state) return;
    emit(next);
    await _repo.save(next);
  }
}
