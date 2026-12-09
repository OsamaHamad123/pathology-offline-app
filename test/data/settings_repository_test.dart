import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/settings/data/settings_repository_impl.dart';
import 'package:pathology_offline/features/settings/domain/app_settings.dart';

void main() {
  late Directory dir;
  late SettingsRepositoryImpl repo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('settings_test');
    repo = SettingsRepositoryImpl(() async => dir);
  });
  tearDown(() => dir.delete(recursive: true));

  test('defaults when nothing was saved', () async {
    expect(await repo.load(), const AppSettings());
  });

  test('round trip', () async {
    const s = AppSettings(
      languageCode: 'ar',
      themeMode: AppThemeMode.dark,
      onboardingDone: true,
    );
    await repo.save(s);
    expect(await repo.load(), s);
  });

  test('a corrupt file gives the defaults instead of failing', () async {
    await File('${dir.path}/settings.json').writeAsString('{not json');
    expect(await repo.load(), const AppSettings());
  });
}
