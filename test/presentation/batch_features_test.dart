import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/data/models/history_entry_dto.dart';
import 'package:pathology_offline/features/classifier/domain/entities/atlas_entry.dart';
import 'package:pathology_offline/features/classifier/domain/entities/class_activation_map.dart';
import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/entities/model_variant.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/atlas_repository.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/atlas_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/atlas_page.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/result_page.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/evidence_image.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/map_canvas.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/report_sheet.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/result_sheet.dart';

import '../helpers.dart';
import 'widgets_test.dart' show wrap;

ClassActivationMap cam({double v = 0.5}) => ClassActivationMap(
  classes: 9,
  size: 8,
  values: [for (var i = 0; i < 9 * 64; i++) i.isEven ? v : -v],
);

Prediction withCam(List<double> probs, {double threshold = 0.7}) => Prediction(
  probabilities: probs,
  threshold: threshold,
  inferenceTime: const Duration(microseconds: 4200),
  totalTime: const Duration(microseconds: 6100),
  variant: ModelVariant.fp32,
  modelVersion: '0.1.0-test',
  cam: cam(),
);

HistoryEntry camEntry(String id, Prediction p) => HistoryEntry(
  id: id,
  createdAt: DateTime(2026, 12, 9, 10, 30),
  tile: solidTile(200, 120, 180),
  prediction: p,
  sourceLabel: 'gallery',
);

class _Atlas implements AtlasRepository {
  @override
  Future<Result<List<AtlasEntry>>> load() async => Ok([
    for (final c in classes)
      AtlasEntry(
        name: c,
        examples: const [],
        testTiles: 100,
        testRecall: 0.9,
        confusedWith: 'stroma',
        confusedRate: 0.05,
      ),
  ]);
}

void main() {
  test('class activation maps survive the history file', () {
    final e = camEntry('x', withCam(peaked(8, 0.9)));
    final back = HistoryEntryDto.fromJson(HistoryEntryDto.toJson(e));
    expect(back.prediction.cam, isNotNull);
    expect(back.prediction.cam!.values, e.prediction.cam!.values);
  });

  test('an entry without a map (older version) still loads', () {
    final e = camEntry('y', prediction(peaked(8, 0.9)));
    final back = HistoryEntryDto.fromJson(HistoryEntryDto.toJson(e));
    expect(back.prediction.cam, isNull);
    expect(back.prediction.probabilities, e.prediction.probabilities);
  });

  testWidgets('the evidence chip shows the map and offers both classes '
      'when abstaining', (t) async {
    final probs = [0.0, 0.0, 0.0, 0.0, 0.0, 0.40, 0.0, 0.35, 0.25];
    await t.pumpWidget(
      wrap(
        SizedBox(
          height: 900,
          child: ResultPage(
            entry: camEntry('e', withCam(probs)),
            classes: classes,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('explain-class-5')), findsNothing);
    await t.tap(find.byKey(const Key('viewer-evidence')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('heat-legend')), findsOneWidget);
    expect(find.byKey(const Key('explain-class-5')), findsOneWidget);
    expect(find.byKey(const Key('explain-class-7')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('explain-class-7')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('explain-class-7')));
    await t.pumpAndSettle();
    final image = t.widget<EvidenceImage>(find.byType(EvidenceImage));
    expect(image.classIndex, 7);
    expect(image.mode, EvidenceMode.evidence);
  });

  testWidgets('a close call explains which two classes it was torn between', (
    t,
  ) async {
    final probs = [0.0, 0.0, 0.0, 0.0, 0.0, 0.45, 0.0, 0.40, 0.15];
    List<String>? opened;
    await t.pumpWidget(
      wrap(
        ResultSheetBody(
          prediction: prediction(probs),
          classes: classes,
          onCompare: (c) => opened = c,
        ),
      ),
    );
    expect(
      find.text(
        'Torn between Smooth muscle (45.0%) and Cancer-associated stroma (40.0%).',
      ),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('compare-atlas')));
    expect(opened, ['smooth muscle', 'stroma']);
  });

  testWidgets('atlas shows all nine classes, or only the compared ones', (
    t,
  ) async {
    final cubit = AtlasCubit(LoadAtlas(_Atlas()));
    await cubit.load();
    Future<void> show(Widget page) => t.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: wrap(SizedBox(height: 4000, child: page)),
      ),
    );
    await show(const AtlasPage());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('atlas-adipose')), findsOneWidget);
    expect(find.byKey(const Key('atlas-tumour epithelium')), findsOneWidget);
    await show(const AtlasPage(focus: ['stroma', 'smooth muscle']));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('atlas-adipose')), findsNothing);
    expect(find.byKey(const Key('atlas-stroma')), findsOneWidget);
    await cubit.close();
  });

  testWidgets('report card carries the verdict and the disclaimer', (t) async {
    await t.pumpWidget(
      wrap(
        ReportCard(
          entry: camEntry('r', withCam(peaked(8, 0.95))),
          classes: classes,
        ),
      ),
    );
    expect(find.byKey(const Key('report-card')), findsOneWidget);
    expect(find.text('Tumour epithelium'), findsWidgets);
    expect(find.textContaining('not a medical device'), findsOneWidget);
  });

  testWidgets('area bar segments have height', (t) async {
    await t.pumpWidget(
      wrap(
        const SizedBox(
          width: 300,
          child: AreaBar(
            classes: classes,
            counts: {0: 3, 8: 1},
            uncertain: 2,
            total: 6,
          ),
        ),
      ),
    );
    final boxes = t.widgetList<ColoredBox>(
      find.descendant(
        of: find.byKey(const Key('map-area-bar')),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(boxes, hasLength(3));
    for (final b
        in find
            .descendant(
              of: find.byKey(const Key('map-area-bar')),
              matching: find.byType(ColoredBox),
            )
            .evaluate()) {
      expect(t.getSize(find.byWidget(b.widget)).height, 14);
    }
  });

  testWidgets('map cells have screen-reader labels', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      wrap(
        SizedBox(
          width: 300,
          child: MapCanvas(
            background: const ColoredBox(color: Colors.white),
            grid: 2,
            classes: classes,
            cells: const [
              MapCell(0),
              MapCell(8),
              MapCell(3, uncertain: true),
              MapCell(6),
            ],
            showCodes: true,
            onTap: (_) {},
            cellLabel: (i) => 'cell $i',
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('cell 3'), findsOneWidget);
    handle.dispose();
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('result page lays out at 200% text ($locale)', (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      final cubit = AtlasCubit(LoadAtlas(_Atlas()));
      await t.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: wrap(
              SizedBox(
                height: 6000,
                child: ResultPage(
                  entry: camEntry(
                    'big',
                    withCam([0.0, 0, 0, 0, 0, 0.45, 0, 0.40, 0.15]),
                  ),
                  classes: classes,
                ),
              ),
              locale: locale,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await cubit.close();
    });
  }
}
