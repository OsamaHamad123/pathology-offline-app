import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/classifier_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/preprocessor.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';

import '../helpers.dart';

class _Repo extends Mock implements ClassifierRepository {}

class _Pre implements Preprocessor {
  RgbTile? seen;
  @override
  Float32List call(RgbTile tile) {
    seen = tile;
    return Float32List(3 * 64 * 64);
  }
}

void main() {
  setUpAll(() => registerFallbackValue(Float32List(0)));

  test(
    'preprocesses, infers, applies softmax and the model threshold',
    () async {
      final repo = _Repo();
      final pre = _Pre();
      when(() => repo.infer(any())).thenAnswer(
        (_) async => Ok(
          InferenceOutput([
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            5,
          ], const Duration(milliseconds: 3)),
        ),
      );
      final tile = solidTile(1, 2, 3);
      final r = await ClassifyTile(repo, (_) => pre)(
        tile,
        modelInfo(threshold: 0.9),
      );

      final p = (r as Ok<Prediction>).value;
      expect(pre.seen, tile);
      expect(p.topIndex, 8);
      expect(p.threshold, 0.9);
      expect(p.inferenceTime, const Duration(milliseconds: 3));
      expect(p.totalTime, greaterThanOrEqualTo(Duration.zero));
      expect(p.probabilities.reduce((a, b) => a + b), closeTo(1, 1e-9));
    },
  );

  test('passes inference failures through', () async {
    final repo = _Repo();
    when(() => repo.infer(any()))
        .thenAnswer((_) async => const Err(Failure(FailureKind.inference)));
    final r = await ClassifyTile(repo, (_) => _Pre())(
      solidTile(0, 0, 0),
      modelInfo(),
    );
    expect(r, isA<Err>());
  });
}
