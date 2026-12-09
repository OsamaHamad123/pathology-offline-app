import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/app/di.dart';
import 'package:pathology_offline/features/classifier/data/datasources/inference_engine.dart';
import 'package:pathology_offline/features/classifier/data/repositories/image_repository_impl.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/atlas_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/model_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/how_it_works_page.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/model_card_page.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/about_page.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/result_page.dart';
import 'package:pathology_offline/features/settings/domain/app_settings.dart';
import 'package:pathology_offline/features/settings/domain/settings_repository.dart';
import 'package:pathology_offline/features/settings/presentation/settings_cubit.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

import '../helpers.dart';

class _Settings implements SettingsRepository {
  @override
  Future<AppSettings> load() async => const AppSettings();
  @override
  Future<void> save(AppSettings s) async {}
}

/// Confident (tumour epithelium) by default; with [torn], split between
/// smooth muscle and stroma, so the app abstains.
class _Engine implements InferenceEngine {
  bool torn = false;

  @override
  Future<void> open(String assetKey, {required String sha256}) async {}
  @override
  Future<Map<String, List<double>>> run(
    Float32List input,
    List<int> shape, {
    required String inputName,
    required List<String> outputNames,
  }) async {
    return {
      for (final n in outputNames)
        n: n == 'cam'
            ? [for (var i = 0; i < 9 * 64; i++) (i % 7) / 7]
            : !torn
            ? [0, 0, 0, 0, 0, 0, 0, 0, 9]
            : [0, 0, 0, 0, 0, 2, 0, 1.8, 0],
    };
  }

  @override
  Future<void> close() async {}
}

class _Picker implements PhotoPicker {
  @override
  Future<Uint8List?> pick(ImageOrigin origin) async => null;
}

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  late ModelCubit model;
  late AtlasCubit atlas;
  late _Engine engine;

  setUp(() async {
    await sl.reset();
    engine = _Engine();
    configureDependencies(
      bundle: _DiskBundle(),
      engine: engine,
      picker: _Picker(),
    );
    model = ModelCubit(sl());
    atlas = AtlasCubit(sl());
    await model.load();
    await atlas.load();
  });

  tearDown(() async {
    await model.close();
    await atlas.close();
  });

  Future<void> pumpPage(
    WidgetTester t,
    Widget page, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await t.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: model),
            BlocProvider.value(value: atlas),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: page,
          ),
        ),
      );
    });
    // Decode the mosaic and read the JSON files outside fake async, until
    // no spinner is left (the first test in a run is the slowest).
    for (var i = 0; i < 50; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump();
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    await t.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester t, Finder f, Finder list) async {
    await t.scrollUntilVisible(
      f,
      300,
      scrollable: find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first,
    );
    await t.pumpAndSettle();
  }

  testWidgets('How it works follows a real mosaic tile through every step', (
    t,
  ) async {
    await pumpPage(t, const HowItWorksPage());
    final list = find.byKey(const Key('how-list'));
    expect(find.byKey(const Key('how-step-photo')), findsOneWidget);
    // The default cell's true label comes from assets/demo/mosaic_6x6.json.
    final labels = (_json('assets/demo/mosaic_6x6.json')['labels'] as List)
        .cast<int>();
    expect(labels[14], 8);
    await scrollTo(t, find.byKey(const Key('how-true-label')), list);
    expect(find.text('True label: Tumour epithelium'), findsOneWidget);

    await scrollTo(t, find.byKey(const Key('how-input-range')), list);
    // Shapes from model.py: 3x64x64 -> 32x32x32 -> 64x16x16 -> 128x8x8.
    await scrollTo(t, find.textContaining('128 × 8 × 8'), list);
    await scrollTo(t, find.byKey(const Key('logit-bars')), list);
    await scrollTo(t, find.byKey(const Key('temperature-comparison')), list);
    await scrollTo(t, find.byKey(const Key('how-step-threshold')), list);
    await scrollTo(t, find.byKey(const Key('how-answer')), list);
    expect(find.textContaining('Answers: Tumour epithelium'), findsOneWidget);
  });

  testWidgets('tapping another tile re-runs the pipeline on it', (t) async {
    await pumpPage(t, const HowItWorksPage());
    final labels = (_json('assets/demo/mosaic_6x6.json')['labels'] as List)
        .cast<int>();
    engine.torn = true;
    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('how-cell-2')));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    final list = find.byKey(const Key('how-list'));
    // The crop step now shows cell 2 and its true label.
    expect(labels[2], 5);
    await scrollTo(t, find.text('True label: Smooth muscle'), list);
    await scrollTo(t, find.byKey(const Key('how-abstain')), list);
    expect(find.textContaining('Abstains'), findsOneWidget);
  });

  testWidgets('threshold slider moves along the measured curve', (t) async {
    await pumpPage(t, const HowItWorksPage());
    final list = find.byKey(const Key('how-list'));
    await scrollTo(t, find.byKey(const Key('threshold-slider')), list);
    final rc = _json('assets/model_card/risk_coverage.json');
    final shipped = rc['shipped'] as Map<String, dynamic>;
    String coverage() =>
        t.widget<Text>(find.byKey(const Key('readout-coverage'))).data!;

    // Starts at the shipped threshold, with its measured coverage.
    expect(find.textContaining('Shipped threshold'), findsWidgets);
    expect(coverage(), contains('${_count(shipped['answered'] as int)} of'));
    expect(find.byKey(const Key('reset-threshold')), findsNothing);

    // Dragging to the lowest threshold answers more tiles.
    await t.drag(
      find.byKey(const Key('threshold-slider')),
      const Offset(-2000, 0),
    );
    await t.pumpAndSettle();
    final first = (rc['points'] as List).first as Map<String, dynamic>;
    expect(coverage(), contains('${_count(first['answered'] as int)} of'));
    await scrollTo(t, find.byKey(const Key('reset-threshold')), list);
    await t.tap(find.byKey(const Key('reset-threshold')));
    await t.pumpAndSettle();
    expect(coverage(), contains('${_count(shipped['answered'] as int)} of'));
  });

  testWidgets('model card shows the measured numbers from results/', (t) async {
    await pumpPage(t, const ModelCardPage());
    final list = find.byKey(const Key('model-card-list'));
    final export = _json('results/export_report.json');
    await scrollTo(t, find.byKey(const Key('card-splits')), list);
    expect(find.textContaining('CC BY 4.0'), findsOneWidget);
    await scrollTo(t, find.byKey(const Key('card-accuracy')), list);
    final acc = (export['accuracy_vs_labels']['int8'] as num) * 100;
    expect(
      t.widget<Text>(find.byKey(const Key('card-accuracy'))).data,
      contains('${acc.toStringAsFixed(1)}%'),
    );
    await scrollTo(t, find.byKey(const Key('card-ece')), list);
    await scrollTo(t, find.byKey(const Key('recall-chart')), list);
    // Known confusion from assets/atlas/atlas.json: stroma -> smooth muscle.
    await scrollTo(
      t,
      find.textContaining('stroma taken for Smooth muscle'),
      list,
    );
    await scrollTo(t, find.byKey(const Key('shift-table')), list);
    expect(find.text('Stain 3'), findsOneWidget);
    await scrollTo(t, find.byKey(const Key('card-version')), list);
    expect(find.textContaining('cnn_robust_s0.pt'), findsOneWidget);
  });

  testWidgets('result page links to How it works; About links to both', (
    t,
  ) async {
    await pumpPage(t, ResultPage(entry: entry('r1'), classes: classes));
    final link = find.byKey(const Key('open-how-it-works'));
    // The link is at the end of the result sheet (the last scrollable).
    await t.dragUntilVisible(
      link,
      find.byType(Scrollable).last,
      const Offset(0, -300),
    );
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await t.tap(link);
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pumpAndSettle();
    expect(find.byType(HowItWorksPage), findsOneWidget);
  });

  testWidgets('About opens the model card', (t) async {
    await pumpPage(
      t,
      BlocProvider(
        create: (_) => SettingsCubit(_Settings(), const AppSettings()),
        child: const AboutPage(),
      ),
    );
    expect(find.byKey(const Key('open-how-it-works')), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('open-model-card')));
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(find.byType(ModelCardView), findsOneWidget);
  });

  for (final page in [
    ('how', const HowItWorksPage()),
    ('card', const ModelCardPage()),
  ]) {
    testWidgets('${page.$1} page: Arabic, right to left, 200% text', (t) async {
      await pumpPage(t, page.$2, locale: const Locale('ar'), textScale: 2);
      expect(t.takeException(), isNull);
      final ctx = t.element(find.byType(Scaffold).first);
      expect(Directionality.of(ctx), TextDirection.rtl);
      // Scroll through the whole page: no overflow anywhere.
      final list = find.byType(ListView).first;
      for (var i = 0; i < 40; i++) {
        await t.drag(list, const Offset(0, -600));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}

String _count(int n) => n.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]},',
);
