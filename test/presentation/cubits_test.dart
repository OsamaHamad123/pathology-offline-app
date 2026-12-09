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
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate_params.g.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/history_usecases.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/image_usecases.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/load_model.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/classify_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/history_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/model_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/tissue_map_cubit.dart';
import 'package:pathology_offline/features/classifier/domain/entities/tissue_map.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/map_tissue.dart';
import 'package:pathology_offline/features/settings/domain/app_settings.dart';
import 'package:pathology_offline/features/settings/domain/settings_repository.dart';
import 'package:pathology_offline/features/settings/presentation/settings_cubit.dart';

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

class _Map extends Mock implements MapTissue {}

class _Settings implements SettingsRepository {
  final saved = <AppSettings>[];
  @override
  Future<AppSettings> load() async => const AppSettings();
  @override
  Future<void> save(AppSettings s) async => saved.add(s);
}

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
      gate: const InputGate.disabled(),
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

  group('ClassifyCubit with the input gate', () {
    late _Extract extract;
    late _Classify classify;
    late _Save save;
    ClassifyCubit build() => ClassifyCubit(
      pickImage: _Pick(),
      extractTile: extract,
      loadSample: _Sample(),
      classifyTile: classify,
      saveToHistory: save,
      clock: () => DateTime(2026, 12, 9),
    );
    Future<void> region(ClassifyCubit c) => c.classifyRegion(
      _image,
      CropRegion.centreSquare(100, 50),
      ImageOrigin.camera,
      modelInfo(),
    );

    setUp(() {
      extract = _Extract();
      classify = _Classify();
      save = _Save();
      when(() => save(any())).thenAnswer((_) async => const Ok(null));
    });

    blocTest<ClassifyCubit, ClassifyState>(
      'a grey photo (keyboard, desk) is refused before the model runs',
      setUp: () =>
          when(() => extract(any(), any(), 64))
              .thenAnswer((_) async => Ok<RgbTile>(solidTile(90, 90, 92))),
      build: build,
      act: region,
      expect: () => [
        const ClassifyBusy(),
        isA<ClassifyRefused>()
            .having((s) => s.decision.level, 'level', GateLevel.reject)
            .having((s) => s.decision.stage, 'stage', 1)
            .having((s) => s.pending, 'pending', isNull),
      ],
      verify: (_) {
        verifyNever(() => classify(any(), any()));
        verifyNever(() => save(any()));
      },
    );

    blocTest<ClassifyCubit, ClassifyState>(
      'a reject cannot be classified anyway',
      setUp: () =>
          when(() => extract(any(), any(), 64))
              .thenAnswer((_) async => Ok<RgbTile>(solidTile(90, 90, 92))),
      build: build,
      act: (c) async {
        await region(c);
        await c.classifyAnyway();
      },
      skip: 1,
      expect: () => [isA<ClassifyRefused>()],
      verify: (_) => verifyNever(() => save(any())),
    );

    blocTest<ClassifyCubit, ClassifyState>(
      'a warning holds the result back until the user asks for it',
      setUp: () {
        // H&E colours but no texture: a blur warning.
        when(() => extract(any(), any(), 64))
            .thenAnswer((_) async => Ok<RgbTile>(solidTile(200, 120, 180)));
        when(() => classify(any(), any())).thenAnswer(
          (_) async => Ok(
            Prediction(
              probabilities: peaked(8, 0.95),
              threshold: 0.7,
              inferenceTime: Duration.zero,
              totalTime: Duration.zero,
              variant: ModelVariant.int8,
              modelVersion: 't',
              logits: InputGateParams.logitMeans[8],
            ),
          ),
        );
      },
      build: build,
      act: (c) async {
        await region(c);
        verifyNever(() => save(any()));
        await c.classifyAnyway();
      },
      expect: () => [
        const ClassifyBusy(),
        isA<ClassifyRefused>()
            .having((s) => s.decision.level, 'level', GateLevel.warn)
            .having((s) => s.decision.reasons, 'reasons', [GateReason.blurred])
            .having((s) => s.pending, 'pending', isNotNull),
        isA<ClassifyDone>().having(
          (s) => s.entry.prediction.topIndex,
          'top',
          8,
        ),
      ],
      verify: (_) => verify(() => save(any())).called(1),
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

  group('TissueMapCubit', () {
    final mapTissue = _Map();
    const all = CropRegion(left: 0, top: 0, width: 1, height: 1);
    final cells = [for (var i = 0; i < 4; i++) prediction(peaked(i, 0.9))];
    blocTest<TissueMapCubit, TissueMapState>(
      'fills in cell by cell, then done',
      setUp: () =>
          when(
            () => mapTissue(
              image: any(named: 'image'),
              region: any(named: 'region'),
              grid: any(named: 'grid'),
              model: any(named: 'model'),
              groundTruth: any(named: 'groundTruth'),
              onCell: any(named: 'onCell'),
              onGate: any(named: 'onGate'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((i) async {
            final onCell = i.namedArguments[#onCell] as Function;
            for (var k = 0; k < 4; k++) {
              onCell(cells[k], k + 1, 4);
            }
            return Ok(
              TissueMap(
                grid: 2,
                region: all,
                cells: cells,
                tiles: [for (var k = 0; k < 4; k++) solidTile(k, k, k)],
                elapsed: const Duration(milliseconds: 40),
              ),
            );
          }),
      build: () => TissueMapCubit(mapTissue),
      act: (c) =>
          c.run(image: _image, region: all, grid: 2, model: modelInfo()),
      expect: () => [
        isA<TissueMapRunning>().having((s) => s.cells.length, 'cells', 0),
        for (var k = 1; k <= 4; k++)
          isA<TissueMapRunning>().having((s) => s.cells.length, 'cells', k),
        isA<TissueMapDone>().having((s) => s.map.grid, 'grid', 2),
      ],
    );
  });

  group('TissueMapCubit refusal', () {
    final mapTissue = _Map();
    const all = CropRegion(left: 0, top: 0, width: 1, height: 1);
    const refusal = GateDecision(GateLevel.reject, [GateReason.notHeColours]);
    blocTest<TissueMapCubit, TissueMapState>(
      'a region that is not tissue is refused, with the reason',
      setUp: () =>
          when(
            () => mapTissue(
              image: any(named: 'image'),
              region: any(named: 'region'),
              grid: any(named: 'grid'),
              model: any(named: 'model'),
              groundTruth: any(named: 'groundTruth'),
              onCell: any(named: 'onCell'),
              onGate: any(named: 'onGate'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer(
            (_) async => const Err(Failure(FailureKind.notTissue, refusal)),
          ),
      build: () => TissueMapCubit(mapTissue),
      act: (c) =>
          c.run(image: _image, region: all, grid: 2, model: modelInfo()),
      expect: () => [isA<TissueMapRunning>(), const TissueMapRefused(refusal)],
    );
  });

  group('SettingsCubit', () {
    test('saves each change and maps to Flutter types', () async {
      final repo = _Settings();
      final c = SettingsCubit(repo, const AppSettings());
      expect(c.locale, isNull);
      await c.setLanguage('ar');
      await c.setTheme(AppThemeMode.dark);
      await c.completeOnboarding();
      await c.completeOnboarding(); // no change, no extra write
      expect(c.locale?.languageCode, 'ar');
      expect(c.themeMode.name, 'dark');
      expect(repo.saved, hasLength(3));
      expect(repo.saved.last.onboardingDone, isTrue);
      await c.setLanguage(null);
      expect(c.locale, isNull);
      await c.close();
    });
  });
}
