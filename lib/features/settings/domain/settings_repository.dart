import 'app_settings.dart';

abstract interface class SettingsRepository {
  /// Never fails: missing or unreadable settings give the defaults.
  Future<AppSettings> load();

  /// Best effort: a failed write only means the choice is not remembered.
  Future<void> save(AppSettings settings);
}
