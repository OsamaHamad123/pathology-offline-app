import 'dart:convert';
import 'dart:io';

import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// One small JSON file in app-private storage, written atomically.
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._directory, {this.fileName = 'settings.json'});

  final Future<Directory> Function() _directory;
  final String fileName;

  Future<File> get _file async =>
      File('${(await _directory()).path}/$fileName');

  @override
  Future<AppSettings> load() async {
    try {
      final f = await _file;
      if (!await f.exists()) return const AppSettings();
      final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return AppSettings(
        languageCode: m['language'] as String?,
        themeMode: AppThemeMode.values.firstWhere(
          (t) => t.name == m['theme'],
          orElse: () => AppThemeMode.system,
        ),
        onboardingDone: m['onboarding_done'] == true,
      );
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings s) async {
    try {
      final f = await _file;
      await f.parent.create(recursive: true);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'language': s.languageCode,
          'theme': s.themeMode.name,
          'onboarding_done': s.onboardingDone,
        }),
        flush: true,
      );
      await tmp.rename(f.path);
    } catch (_) {
      // Not remembering a preference is not worth interrupting the user.
    }
  }
}
