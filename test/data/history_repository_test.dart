import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/datasources/history_local_source.dart';
import 'package:pathology_offline/features/classifier/data/repositories/history_repository_impl.dart';

import '../helpers.dart';

void main() {
  late Directory dir;
  late HistoryRepositoryImpl repo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('history_test');
    repo = HistoryRepositoryImpl(
      HistoryLocalSource(() async => dir),
      maxEntries: 3,
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  List<dynamic> all(Result r) => (r as Ok).value as List;

  test('empty when nothing was saved', () async {
    expect(all(await repo.getAll()), isEmpty);
  });

  test('round trip keeps tile pixels and prediction', () async {
    final e = entry('a', probs: peaked(2, 0.55));
    await repo.add(e);
    final got = all(await repo.getAll()).single;
    expect(got.id, 'a');
    expect(got.tile, e.tile);
    expect(got.prediction.probabilities, e.prediction.probabilities);
    expect(got.prediction.abstained, isTrue);
    expect(got.createdAt, e.createdAt);
  });

  test('newest first, capped at maxEntries', () async {
    for (var i = 0; i < 5; i++) {
      await repo.add(entry('e$i', at: DateTime(2026, 1, 1, i)));
    }
    expect(all(await repo.getAll()).map((e) => e.id), ['e4', 'e3', 'e2']);
  });

  test('delete and clear', () async {
    await repo.add(entry('x'));
    await repo.add(entry('y', at: DateTime(2027)));
    await repo.delete('x');
    expect(all(await repo.getAll()).map((e) => e.id), ['y']);
    await repo.clear();
    expect(all(await repo.getAll()), isEmpty);
  });

  test('a corrupt entry is skipped, the rest survive', () async {
    await repo.add(entry('good'));
    final f = File('${dir.path}/history.json');
    f.writeAsStringSync(
      f.readAsStringSync().replaceFirst('[', '[{"id":"bad"},'),
    );
    expect(all(await repo.getAll()).map((e) => e.id), ['good']);
  });

  test('an unreadable file becomes a storage failure', () async {
    File('${dir.path}/history.json').writeAsStringSync('not json');
    expect(((await repo.getAll()) as Err).failure.kind, FailureKind.storage);
  });
}
