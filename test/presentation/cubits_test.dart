import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/entities/crop_region.dart';
import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/history_usecases.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/image_usecases.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/load_model.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/classify_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/history_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/model_cubit.dart';

import '../helpers.dart';

class _LoadModel extends Mock implements LoadModel {}

class _Pick extends Mock implements PickImage {}

class _Extract extends Mock implements ExtractTile {}

class _Sample extends Mock implements LoadSampleTile {}

class _Classify extends Mock implements ClassifyTile {}

class _Save extends Mock implements SaveToHistory {}

class _Get extends Mock implements GetHistory {}

class _Delete extends Mock implements DeleteHistoryEntry {}

class _Clear extends Mock implements ClearHistory {}

final _image = SourceImage(bytes: Uint8List(1), width: 100, height: 50);

void main() {
  setUpAll(() {
    registerFallbackValue(solidTile(0, 0, 0));
    registerFallbackValue(modelInfo());
    registerFallbackValue(entry('f'));
    registerFallbackValue(_image);
    registerFallbackValue(ImageOrigin.gallery);
    registerFallbackValue(
      const CropRegion(left: 0, top: 0, width: 1, height: 1),
    );
  });

  group('ModelCubit', () {
    final load = _LoadModel();
    blocTest<ModelCubit, ModelState>(
      'loading then ready',
      setUp: () =>
          when(() => load(variant: any(named: 'variant')))
              .thenAnswer((_) async => Ok(modelInfo())),
      build: () => ModelCubit(load),
      act: (c) => c.load(),
      expect: () => [const ModelLoading(), ModelReady(modelInfo())],
    );
    blocTest<ModelCubit, ModelState>(
      'loading then failed',
      setUp: () => when(() => load(variant: any(named: 'variant')))
          .thenAnswer((_) async => const Err(Failure(FailureKind.modelLoad))),
      build: () => ModelCubit(load),
      act: (c) => c.load(variant: ModelVariant.int8),
      expect: () => [const ModelLoading(), isA<ModelFailed>()],
    );
  });

  group('ClassifyCubit', () {
    late _Pick pick;
    late _Extract extract;
    late _Sample sample;
    late _Classify classify;
    late _Save save;
    ClassifyCubit build() => ClassifyCubit(
      pickImage: pick,
      extractTile: extract,
      loadSample: sample,
      classifyTile: classify,
      saveToHistory: save,
      clock: () => DateTime(2026, 12, 9),
    );

    setUp(() {
      pick = _Pick();
      extract = _Extract();
      sample = _Sample();
      classify = _Classify();
      save = _Save();
      when(() => save(any())).thenAnswer((_) async => const Ok(null));
      when(() => classify(any(), any()))
          .thenAnswer((_) async => Ok(prediction(peaked(8, 0.9))));
    });

    blocTest<ClassifyCubit, ClassifyState>(
      'picked photo asks for a crop',
      setUp: () =>
          when(() => pick(ImageOrigin.gallery))
              .thenAnswer((_) async => Ok(_image)),
      build: build,
      act: (c) => c.pick(ImageOrigin.gallery),
      expect: () => [
        const ClassifyBusy(),
        ClassifyAwaitingCrop(_image, ImageOrigin.gallery),
      ],
    );

    blocTest<ClassifyCubit, ClassifyState>(
      'cancelled pick returns to idle',
      setUp: () =>
          when(() => pick(any())).thenAnswer((_) async => const Ok(null)),
      build: build,
      act: (c) => c.pick(ImageOrigin.camera),
      expect: () => [const ClassifyBusy(), const ClassifyIdle()],
    );

    blocTest<ClassifyCubit, ClassifyState>(
      'region -> tile -> prediction, saved to history',
      setUp: () =>
          when(() => extract(any(), any(), 64))
              .thenAnswer((_) async => Ok<RgbTile>(solidTile(1, 2, 3))),
      build: build,
      act: (c) => c.classifyRegion(
        _image,
        CropRegion.centreSquare(100, 50),
        ImageOrigin.camera,
        modelInfo(),
      ),
      expect: () => [
        const ClassifyBusy(),
        isA<ClassifyDone>()
            .having((s) => s.entry.sourceLabel, 'source', 'camera')
            .having((s) => s.entry.prediction.topIndex, 'top', 8),
      ],
      verify: (_) => verify(() => save(any())).called(1),
    );

    blocTest<ClassifyCubit, ClassifyState>(
      'sample tiles are labelled as samples',
      setUp: () =>
          when(() => sample(any(), 64))
              .thenAnswer((_) async => Ok<RgbTile>(solidTile(1, 2, 3))),
      build: build,
      act: (c) =>
          c.classifySample('assets/samples/mucus_0001.png', modelInfo()),
      expect: () => [
        const ClassifyBusy(),
        isA<ClassifyDone>().having(
          (s) => s.entry.sourceLabel,
          'source',
          'sample:mucus_0001.png',
        ),
      ],
    );

    blocTest<ClassifyCubit, ClassifyState>(
      'decode failure is reported and nothing is saved',
      setUp: () => when(() => sample(any(), any()))
          .thenAnswer((_) async => const Err(Failure(FailureKind.imageDecode))),
      build: build,
      act: (c) => c.classifySample('x', modelInfo()),
      expect: () => [const ClassifyBusy(), isA<ClassifyFailed>()],
      verify: (_) => verifyNever(() => save(any())),
    );
  });

  group('HistoryCubit', () {
    late _Get get;
    late _Save save;
    late _Delete del;
    late _Clear clear;
    final a = entry('a'), b = entry('b');
    HistoryCubit build() => HistoryCubit(
      getHistory: get,
      saveToHistory: save,
      deleteEntry: del,
      clearHistory: clear,
    );

    setUp(() {
      get = _Get();
      save = _Save();
      del = _Delete();
      clear = _Clear();
      when(() => get()).thenAnswer((_) async => Ok<List<HistoryEntry>>([a, b]));
      when(() => del(any())).thenAnswer((_) async => const Ok(null));
      when(() => clear()).thenAnswer((_) async => const Ok(null));
    });

    blocTest<HistoryCubit, HistoryState>(
      'load',
      build: build,
      act: (c) => c.load(),
      expect: () => [
        const HistoryState(loading: true),
        HistoryState(entries: [a, b]),
      ],
    );

    blocTest<HistoryCubit, HistoryState>(
      'delete removes optimistically',
      build: build,
      seed: () => HistoryState(entries: [a, b]),
      act: (c) => c.delete('a'),
      expect: () => [
        HistoryState(entries: [b]),
      ],
    );

    blocTest<HistoryCubit, HistoryState>(
      'clear empties the list',
      build: build,
      seed: () => HistoryState(entries: [a, b]),
      act: (c) => c.clear(),
      expect: () => [const HistoryState()],
    );
  });
}
