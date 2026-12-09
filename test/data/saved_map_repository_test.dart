import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/datasources/history_local_source.dart';
import 'package:pathology_offline/features/classifier/data/repositories/saved_map_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/entities/saved_map.dart';
import 'package:pathology_offline/features/classifier/domain/entities/tissue_map.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';

import '../helpers.dart';

TissueMap _map() {
  // 2x2 grid; each tile a solid colour so the mosaic layout can be checked.
  final tiles = [
    solidTile(255, 0, 0),
    solidTile(0, 255, 0),
    solidTile(0, 0, 255),
    solidTile(9, 9, 9),
  ];
  return TissueMap(
    grid: 2,
    region: CropRegion.centreSquare(128, 128),
    cells: [
      prediction(peaked(0, 0.9)),
      prediction(peaked(8, 0.95)),
      prediction(peaked(3, 0.4)),
      prediction(peaked(6, 0.8)),
    ],
    tiles: tiles,
    elapsed: const Duration(milliseconds: 50),
    groundTruth: const [0, 8, 3, 6],
  );
}

List<int> _px(RgbTile t, int x, int y) {
  final i = (y * t.size + x) * 3;
  return t.rgb.sublist(i, i + 3);
}

void main() {
  test('the mosaic puts each tile in its grid cell', () {
    final m = SavedMap.of(_map(), id: 'a');
    expect(m.mosaic.size, 128);
    expect(_px(m.mosaic, 10, 10), [255, 0, 0]);
    expect(_px(m.mosaic, 100, 10), [0, 255, 0]);
    expect(_px(m.mosaic, 10, 100), [0, 0, 255]);
    expect(_px(m.mosaic, 127, 127), [9, 9, 9]);
    expect(m.abstained(2), isTrue);
    expect(m.confidentCounts, {0: 1, 8: 1, 6: 1});
  });

  test('round trip through the maps file', () async {
    final dir = Directory.systemTemp.createTempSync('maps_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final repo = SavedMapRepositoryImpl(
      HistoryLocalSource(() async => dir, fileName: 'maps.json'),
    );
    final m = SavedMap.of(_map(), id: 'a', at: DateTime(2026, 12, 9));
    await repo.add(m);
    final got = ((await repo.getAll()) as Ok<List<SavedMap>>).value.single;
    expect(got.mosaic.rgb, Uint8List.fromList(m.mosaic.rgb));
    expect(got.groundTruth, [0, 8, 3, 6]);
    expect([for (var i = 0; i < 4; i++) got.top(i)], [0, 8, 3, 6]);
    await repo.delete('a');
    expect(((await repo.getAll()) as Ok<List<SavedMap>>).value, isEmpty);
  });

  test(
    'not-tissue cells survive the maps file and are never counted',
    () async {
      final dir = Directory.systemTemp.createTempSync('maps_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final repo = SavedMapRepositoryImpl(
        HistoryLocalSource(() async => dir, fileName: 'maps.json'),
      );
      final base = _map();
      final map = TissueMap(
        grid: 2,
        region: base.region,
        cells: base.cells,
        tiles: base.tiles,
        elapsed: base.elapsed,
        gates: const [
          GateDecision.accepted,
          GateDecision(GateLevel.reject, [GateReason.notHeColours]),
          GateDecision.accepted,
          GateDecision.accepted,
        ],
      );
      await repo.add(SavedMap.of(map, id: 'b', at: DateTime(2026, 12, 9)));
      final got = ((await repo.getAll()) as Ok<List<SavedMap>>).value.single;
      expect(
        [for (var i = 0; i < 4; i++) got.isNotTissue(i)],
        [false, true, false, false],
      );
      expect(got.notTissueCount, 1);
      expect(got.confidentCounts, {0: 1, 6: 1});
      expect(got.uncertainCount, 1);
    },
  );
}
