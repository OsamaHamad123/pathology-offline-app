import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_info.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/entities/rgb_tile.dart';
import 'package:pathology_offline/features/classifier/domain/services/latency_stats.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/image_usecases.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/load_model.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/benchmark_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/model_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/benchmark_page.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/latency_histogram.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

import '../helpers.dart';

Duration _us(int v) => Duration(microseconds: v);

/// Records which variants were loaded.
class _FakeLoad implements LoadModel {
  _FakeLoad({this.fail});
  final ModelVariant? fail;
  final loaded = <ModelVariant?>[];

  @override
  Future<Result<ModelInfo>> call({ModelVariant? variant}) async {
    loaded.add(variant);
    if (variant == fail) {
      return const Err(Failure(FailureKind.modelLoad));
    }
    return Ok(modelInfo());
  }
}

/// A classifier whose run time is a fixed function of the call number and
/// the variant currently loaded, so the statistics are known exactly.
class _FakeClassify implements ClassifyTile {
  _FakeClassify(this.load, {this.onCall});
  final _FakeLoad load;
  final void Function(int call)? onCall;
  int calls = 0;

  @override
  Future<Result<Prediction>> call(RgbTile tile, ModelInfo model) async {
    calls++;
    onCall?.call(calls);
    final v = load.loaded.last ?? ModelVariant.fp32;
    // fp32 runs take 4000 us, int8 runs 2000 us (+ a small spread).
    final base = v == ModelVariant.fp32 ? 4000 : 2000;
    return Ok(
      Prediction(
        probabilities: peaked(0, 0.9),
        threshold: 0.7,
        inferenceTime: _us(base),
        totalTime: _us(base + (calls % 3) * 100),
        variant: v,
        modelVersion: 't',
      ),
    );
  }
}

class _FakeSamples implements LoadSampleTile {
  _FakeSamples([this.count = 12]);
  final int count;
  @override
  Future<Result<RgbTile>> call(String assetKey, int size) async =>
      Ok(solidTile(200, 100, 180, size: size));
  @override
  Future<List<String>> keys() async => [
    for (var i = 0; i < count; i++) 'assets/samples/s$i.png',
  ];
}

void main() {
  group('LatencyStats', () {
    test('median, nearest-rank p90, min and max', () {
      final s = LatencyStats.of([for (var i = 10; i >= 1; i--) _us(i)]);
      expect(s.count, 10);
      expect(s.min, _us(1));
      expect(s.max, _us(10));
      expect(s.median, _us(5)); // (5 + 6) ~/ 2
      expect(s.p90, _us(9));
    });

    test('odd count and a single sample', () {
      expect(LatencyStats.of([_us(3), _us(1), _us(2)]).median, _us(2));
      final one = LatencyStats.of([_us(7)]);
      expect([one.min, one.median, one.p90, one.max], everyElement(_us(7)));
      expect(() => LatencyStats.of([]), throwsArgumentError);
    });
  });

  group('BenchmarkCubit', () {
    test('warms up, times N runs per variant, then restores', () async {
      final load = _FakeLoad();
      final classify = _FakeClassify(load);
      final cubit = BenchmarkCubit(load, classify, _FakeSamples())..setRuns(50);
      final phases = <BenchmarkPhase>[];
      final sub = cubit.stream.listen((s) => phases.add(s.phase));

      await cubit.run(
        variants: const [ModelVariant.fp32, ModelVariant.int8],
        restore: ModelVariant.int8,
      );
      await Future<void>.delayed(Duration.zero); // deliver the last states
      await sub.cancel();

      final s = cubit.state;
      expect(s.phase, BenchmarkPhase.done);
      expect(s.tiles, 12);
      expect(s.samples[ModelVariant.fp32], hasLength(50));
      expect(s.samples[ModelVariant.int8], hasLength(50));
      // 12 untimed warm-up calls + 50 timed calls, per variant.
      expect(classify.calls, 2 * (12 + 50));
      expect(load.loaded, [
        ModelVariant.fp32,
        ModelVariant.int8,
        ModelVariant.int8, // restored
      ]);
      expect(phases.first, BenchmarkPhase.warmup);
      expect(phases, contains(BenchmarkPhase.running));
      expect(phases.last, BenchmarkPhase.done);
      final fp = s.stats[ModelVariant.fp32]!, q = s.stats[ModelVariant.int8]!;
      expect(fp.min, _us(4000));
      expect(q.min, _us(2000));
      expect(
        s.speedup,
        closeTo(fp.median.inMicroseconds / q.median.inMicroseconds, 1e-9),
      );
      expect(s.speedup, greaterThan(1.8));
      await cubit.close();
    });

    test('cancel stops early and still restores the variant', () async {
      final load = _FakeLoad();
      late BenchmarkCubit cubit;
      final classify = _FakeClassify(
        load,
        onCall: (n) {
          if (n == 30) cubit.cancel();
        },
      );
      cubit = BenchmarkCubit(load, classify, _FakeSamples())..setRuns(200);
      await cubit.run(
        variants: const [ModelVariant.fp32, ModelVariant.int8],
        restore: ModelVariant.fp32,
      );
      expect(cubit.state.phase, BenchmarkPhase.cancelled);
      expect(classify.calls, 30);
      expect(cubit.state.stats, isEmpty); // nothing finished
      expect(load.loaded.last, ModelVariant.fp32);
      await cubit.close();
    });

    test('a variant that fails to load fails the run and restores', () async {
      final load = _FakeLoad(fail: ModelVariant.int8);
      final cubit = BenchmarkCubit(load, _FakeClassify(load), _FakeSamples())
        ..setRuns(50);
      await cubit.run(
        variants: const [ModelVariant.fp32, ModelVariant.int8],
        restore: ModelVariant.fp32,
      );
      expect(cubit.state.phase, BenchmarkPhase.failed);
      expect(cubit.state.stats.keys, [ModelVariant.fp32]);
      expect(cubit.state.speedup, isNull);
      expect(load.loaded.last, ModelVariant.fp32);
      await cubit.close();
    });

    test('runs cannot change while busy', () async {
      final load = _FakeLoad();
      final classify = _FakeClassify(load);
      final cubit = BenchmarkCubit(load, classify, _FakeSamples(1));
      final done = cubit.run(
        variants: const [ModelVariant.fp32],
        restore: ModelVariant.fp32,
      );
      cubit.setRuns(200);
      expect(cubit.state.runs, 100);
      await done;
      expect(cubit.state.samples[ModelVariant.fp32], hasLength(100));
      await cubit.close();
    });
  });

  test('histogram bins include both ends', () {
    expect(HistogramPainter.histogram([1, 2, 3, 4], 1, 4, 3), [1, 1, 2]);
    expect(HistogramPainter.histogram([5, 5], 5, 5, 4), [2, 0, 0, 0]);
  });

  for (final (lang, scale) in [('ar', 1.0), ('en', 2.0), ('ar', 2.0)]) {
    testWidgets('benchmark page ($lang, text x$scale): run and results', (
      tester,
    ) async {
      final load = _FakeLoad();
      final cubit = BenchmarkCubit(load, _FakeClassify(load), _FakeSamples());
      final model = ModelCubit(load);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: BlocProvider.value(
            value: model,
            child: BenchmarkPage(model: modelInfo(), cubit: cubit),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('benchmark-measured')), findsNothing);
      await tester.tap(find.text('50'));
      await tester.pump();
      expect(cubit.state.runs, 50);
      await tester.tap(find.byKey(const Key('benchmark-start')));
      await tester.pumpAndSettle();
      expect(cubit.state.phase, BenchmarkPhase.done);
      expect(find.byKey(const Key('benchmark-measured')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('benchmark-histogram')),
        200,
      );
      expect(find.byKey(const Key('benchmark-speedup')), findsOneWidget);
      expect(find.byKey(const Key('benchmark-int8')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await cubit.close();
      await model.close();
    });
  }
}
