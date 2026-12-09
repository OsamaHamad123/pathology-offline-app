import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/image/tile_codec.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/entities/saved_map.dart';
import 'package:pathology_offline/features/classifier/domain/entities/tissue_map.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate_params.g.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/map_tissue.dart';

import '../../integration_test/parity_fixtures.g.dart';
import '../helpers.dart';

class _Images extends Mock implements ImageRepository {}

class _Classify extends Mock implements ClassifyTile {}

final _image = SourceImage(bytes: Uint8List(1), width: 10, height: 10);
const _all = CropRegion(left: 0, top: 0, width: 1, height: 1);

Prediction _pred(List<double> logits) => Prediction(
  probabilities: peaked(
    logits.indexOf(logits.reduce((a, b) => a > b ? a : b)),
    0.95,
  ),
  threshold: 0.7,
  inferenceTime: Duration.zero,
  totalTime: Duration.zero,
  variant: ModelVariant.int8,
  modelVersion: 't',
  logits: logits,
);

void main() {
  late _Images images;
  late _Classify classify;
  final real = <RgbTile, List<double>>{
    for (final c in parityCases.take(3))
      TileCodec.decodeTile(File(c.asset).readAsBytesSync(), 64): c.logits,
  };
  final pink = solidTile(200, 120, 180); // H&E colour, no texture
  final grey = solidTile(110, 110, 112);

  setUpAll(() {
    registerFallbackValue(_image);
    registerFallbackValue(_all);
    registerFallbackValue(solidTile(0, 0, 0));
    registerFallbackValue(modelInfo());
  });

  setUp(() {
    images = _Images();
    classify = _Classify();
    when(() => classify(any(), any())).thenAnswer((i) async {
      final t = i.positionalArguments[0] as RgbTile;
      return Ok(_pred(real[t] ?? InputGateParams.logitMeans[8]));
    });
  });

  void grid(List<RgbTile> tiles) =>
      when(() => images.extractGrid(any(), any(), any(), any()))
          .thenAnswer((_) async => Ok(tiles));

  Future<Result<TissueMap>> run() => MapTissue(images, classify)(
    image: _image,
    region: _all,
    grid: 2,
    model: modelInfo(),
  );

  test(
    'a grey region (keyboard, desk) is refused before any tile runs',
    () async {
      grid([grey, grey, grey, grey]);
      final r = await run();
      expect(r, isA<Err>());
      final f = (r as Err).failure;
      expect(f.kind, FailureKind.notTissue);
      expect((f.detail! as GateDecision).reasons, [GateReason.notHeColours]);
      verifyNever(() => classify(any(), any()));
    },
  );

  test('a map whose tiles are mostly not tissue is refused', () async {
    grid([pink, pink, pink, real.keys.first]);
    final r = await run();
    final f = (r as Err).failure;
    expect(f.kind, FailureKind.notTissue);
    expect((f.detail! as GateDecision).reasons, [GateReason.blurred]);
  });

  test('a not-tissue tile is marked, never counted as a class', () async {
    grid([...real.keys, grey]);
    final r = await run();
    final map = (r as Ok<TissueMap>).value;
    expect(map.notTissue(3), isTrue);
    expect(map.notTissueCount, 1);
    expect(
      map.confidentCounts.values.fold<int>(0, (a, b) => a + b) + map.abstained,
      3,
    );
    // Saved maps keep the state.
    final saved = SavedMap.of(map, id: 'x');
    expect(saved.isNotTissue(3), isTrue);
    expect(saved.notTissueCount, 1);
    expect(saved.abstained(3), isFalse);
  });
}
