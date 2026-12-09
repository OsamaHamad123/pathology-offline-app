import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/map_tissue.dart';

import '../helpers.dart';

class _Images extends Mock implements ImageRepository {}

class _Classify extends Mock implements ClassifyTile {}

final _image = SourceImage(bytes: Uint8List(1), width: 10, height: 10);
const _all = CropRegion(left: 0, top: 0, width: 1, height: 1);

void main() {
  late _Images images;
  late _Classify classify;
  late MapTissue mapTissue;

  setUpAll(() {
    registerFallbackValue(_image);
    registerFallbackValue(_all);
    registerFallbackValue(solidTile(0, 0, 0));
    registerFallbackValue(modelInfo());
  });

  setUp(() {
    images = _Images();
    classify = _Classify();
    mapTissue = MapTissue(images, classify, gate: const InputGate.disabled());
    // Tile k is solid grey level k, so the fake classifier can tell them apart.
    when(() => images.extractGrid(any(), any(), any(), any())).thenAnswer((i) {
      final g = i.positionalArguments[2] as int;
      return Future.value(
        Ok([for (var k = 0; k < g * g; k++) solidTile(k, k, k)]),
      );
    });
  });

  test('classifies every cell in order and summarises the map', () async {
    // grid 2 -> the fake returns 4 tiles. Cells 0, 1: confident class 3;
    // cell 2: confident class 8; cell 3: uncertain.
    when(() => classify(any(), any())).thenAnswer((i) async {
      final k = (i.positionalArguments[0] as RgbTile).rgb[0];
      return Ok(
        prediction(switch (k) {
          0 || 1 => peaked(3, 0.9),
          2 => peaked(8, 0.8),
          _ => peaked(5, 0.3),
        }),
      );
    });
    final seen = <int>[];
    final r = await mapTissue(
      image: _image,
      region: _all,
      grid: 2,
      model: modelInfo(),
      groundTruth: const [3, 4, 8, 5],
      onCell: (_, done, total) {
        seen.add(done);
        expect(total, 4);
      },
    );
    final map = (r as Ok).value;
    expect(seen, [1, 2, 3, 4]);
    expect(map.cells, hasLength(4));
    expect(map.tiles, hasLength(4));
    expect(map.cell(1, 0).topIndex, 8);
    expect(map.abstained, 1);
    expect(map.confidentCounts, {3: 2, 8: 1});
    // Confident cells 0, 1, 2 against truth 3, 4, 8: two of three right.
    expect(map.confidentAccuracy, closeTo(2 / 3, 1e-9));
  });

  test('stops when cancelled', () async {
    when(() => classify(any(), any()))
        .thenAnswer((_) async => Ok(prediction(peaked(0, 0.9))));
    var calls = 0;
    final r = await mapTissue(
      image: _image,
      region: _all,
      grid: 2,
      model: modelInfo(),
      onCell: (_, _, _) => calls++,
      isCancelled: () => calls >= 2,
    );
    expect(r, isA<Err>());
    expect((r as Err).failure.kind, FailureKind.cancelled);
    expect(calls, 2);
  });

  test('passes image and inference failures through', () async {
    when(() => images.extractGrid(any(), any(), any(), any()))
        .thenAnswer((_) async => const Err(Failure(FailureKind.imageDecode)));
    final r1 = await mapTissue(
      image: _image,
      region: _all,
      grid: 2,
      model: modelInfo(),
    );
    expect((r1 as Err).failure.kind, FailureKind.imageDecode);

    when(() => images.extractGrid(any(), any(), any(), any()))
        .thenAnswer((_) async => Ok([solidTile(1, 1, 1)]));
    when(() => classify(any(), any()))
        .thenAnswer((_) async => const Err(Failure(FailureKind.inference)));
    final r2 = await mapTissue(
      image: _image,
      region: _all,
      grid: 1,
      model: modelInfo(),
    );
    expect((r2 as Err).failure.kind, FailureKind.inference);
  });
}
