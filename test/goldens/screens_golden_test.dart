// Golden screenshots of every main screen: en + ar, light + dark, and Arabic
// at 200% text. Create or refresh them with
//   flutter test --update-goldens --tags golden
// Text rendering differs between operating systems, so these are tagged and
// CI skips them (see .github/workflows/ci.yml); run them locally.
@Tags(['golden'])
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/domain/entities/history_entry.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/image_repository.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/crop_page.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/not_tissue_page.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/result_page.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/saved_map_page.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/live_camera.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/tile_image.dart';

import '../helpers.dart' show classes;
import '../live_fakes.dart';
import 'golden_harness.dart';

Future<void> shot(WidgetTester t, String name, GoldenCase c) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('images/${name}_${c.suffix}.png'),
);

/// With GOLDEN_REVIEW=1, also writes the rest of the page, screen by screen,
/// to review/ (not committed) so a person can check below the fold.
final _review = Platform.environment['GOLDEN_REVIEW'] == '1';

/// Scrolls the page to its end so every widget is built and laid out: an
/// overflow anywhere on the page then fails the test, not only on screen.
Future<void> scrollThrough(WidgetTester t, String name, GoldenCase c) async {
  // The first vertical one: viewer pages also have a horizontal chip bar.
  final list = find
      .byWidgetPredicate(
        (w) =>
            w is Scrollable &&
            axisDirectionToAxis(w.axisDirection) == Axis.vertical,
      )
      .hitTestable();
  if (list.evaluate().isEmpty) return;
  final target = list.last;
  for (var i = 1; i <= 12; i++) {
    final pos = t.state<ScrollableState>(target).position;
    if (pos.pixels >= pos.maxScrollExtent) break;
    await t.drag(target, const Offset(0, -700));
    await settle(t, rounds: 2);
    if (_review) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('review/${name}_${c.suffix}_$i.png'),
      );
    }
  }
}

Future<void> openResult(WidgetTester t, HistoryEntry entry) async {
  navigator(t).push(
    MaterialPageRoute<void>(
      builder: (_) => ResultPage(entry: entry, classes: classes),
    ),
  );
  await settle(t);
}

Future<void> push(WidgetTester t, Widget page) async {
  navigator(t).push(MaterialPageRoute<void>(builder: (_) => page));
  await settle(t);
}

Future<void> tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

Future<void> openTab(WidgetTester t, IconData icon) async {
  await t.tap(find.byIcon(icon));
  await settle(t);
}

Future<void> openDemoMap(WidgetTester t) => waitFor(t, () async {
  // The home list is lazy, so build the card first, then centre it: at 200%
  // text it can sit under the navigation bar.
  await t.scrollUntilVisible(
    find.byKey(const Key('open-demo-map')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(
    t.element(find.byKey(const Key('open-demo-map'))),
    alignment: 0.5,
  );
  await t.pump();
  await t.tap(find.byKey(const Key('open-demo-map')));
}, () => find.byKey(const Key('map-legend')).evaluate().isNotEmpty);

void main() {
  for (final c in GoldenCase.matrix) {
    group(c.suffix, () {
      testWidgets('onboarding', (t) async {
        await pumpApp(t, c, onboardingDone: false);
        await shot(t, 'onboarding', c);
      });

      testWidgets('home', (t) async {
        await pumpApp(t, c);
        await shot(t, 'home', c);
        await scrollThrough(t, 'home', c);
      });

      testWidgets('result confident + report card', (t) async {
        await pumpApp(t, c);
        await openResult(t, confidentEntry());
        await shot(t, 'result_confident', c);
        await t.tap(find.byKey(const Key('open-report')));
        await settle(t);
        await shot(t, 'report', c);
        await scrollThrough(t, 'report', c);
        Navigator.of(t.element(find.byKey(const Key('report-card')))).pop();
        await settle(t);
        await scrollThrough(t, 'result_confident', c);
      });

      testWidgets('result sheet expanded', (t) async {
        await pumpApp(t, c);
        await openResult(t, uncertainEntry());
        await t.tap(find.byKey(const Key('toggle-all-classes')));
        await settle(t);
        await t.tap(find.byKey(const Key('toggle-all-classes')));
        await settle(t);
        await shot(t, 'result_expanded', c);
      });

      testWidgets('not tissue: reject and warning', (t) async {
        await pumpApp(t, c);
        final tile = confidentEntry().tile;
        await push(
          t,
          NotTissuePage(
            tile: tile,
            decision: const GateDecision(GateLevel.reject, [
              GateReason.notHeColours,
            ]),
          ),
        );
        await shot(t, 'not_tissue_reject', c);
        await scrollThrough(t, 'not_tissue_reject', c);
        navigator(t).pop();
        await settle(t);
        await push(
          t,
          NotTissuePage(
            tile: tile,
            decision: const GateDecision(GateLevel.warn, [
              GateReason.blurred,
              GateReason.unfamiliar,
            ]),
          ),
        );
        await shot(t, 'not_tissue_warn', c);
      });

      testWidgets('live with a fake frame', (t) async {
        final source = FakeSource();
        final extract = FakeExtract(FakeClock())..tile = confidentEntry().tile;
        await pumpApp(
          t,
          c,
          liveCamera: () => LiveCamera(
            source: source,
            preview: (_) =>
                TileImage(tile: confidentEntry().tile, size: 640, radius: 0),
            previewSize: () => const Size(480, 640),
            clockMicros: () => extract.clock.now,
          ),
          frameTileExtractor: extract,
        );
        await t.scrollUntilVisible(
          find.byKey(const Key('open-live')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tapVisible(t, find.byKey(const Key('open-live')));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(() async {
            source.push();
            await Future<void>.delayed(const Duration(milliseconds: 30));
          });
          await t.pump();
        }
        await settle(t);
        await shot(t, 'live', c);
      });

      testWidgets('crop: single tile and map', (t) async {
        await pumpApp(t, c);
        final bytes = File('assets/demo/mosaic_6x6.png').readAsBytesSync();
        final header = ByteData.sublistView(bytes, 16, 24);
        await push(
          t,
          CropPage(
            image: SourceImage(
              bytes: bytes,
              width: header.getUint32(0),
              height: header.getUint32(4),
            ),
            tileSize: 64,
          ),
        );
        await shot(t, 'crop_single', c);
        await t.tap(find.byKey(const Key('crop-mode')));
        await settle(t);
        await shot(t, 'crop_map', c);
      });

      testWidgets('saved map', (t) async {
        await pumpApp(t, c);
        await push(t, SavedMapPage(map: fakeSavedMap(), classes: classes));
        await shot(t, 'saved_map', c);
        await scrollThrough(t, 'saved_map', c);
      });

      testWidgets('result uncertain', (t) async {
        await pumpApp(t, c);
        await openResult(t, uncertainEntry());
        await shot(t, 'result_uncertain', c);
        await scrollThrough(t, 'result_uncertain', c);
      });

      testWidgets('tissue map: model, truth, compare', (t) async {
        await pumpApp(t, c, script: mapScript());
        await openDemoMap(t);
        await shot(t, 'map_model', c);
        await tapVisible(t, find.byIcon(Icons.fact_check_outlined));
        await shot(t, 'map_truth', c);
        await tapVisible(t, find.byIcon(Icons.compare_rounded));
        await shot(t, 'map_compare', c);
        await scrollThrough(t, 'map_compare', c);
      });

      testWidgets('atlas', (t) async {
        await pumpApp(t, c);
        await openTab(t, Icons.menu_book_outlined);
        await shot(t, 'atlas', c);
        await scrollThrough(t, 'atlas', c);
      });

      testWidgets('history with entries and a saved map', (t) async {
        await pumpApp(
          t,
          c,
          history: historyEntries(),
          savedMaps: [fakeSavedMap()],
        );
        await openTab(t, Icons.history_outlined);
        await shot(t, 'history', c);
        await scrollThrough(t, 'history', c);
        await t.tap(find.byKey(const Key('history-stats')));
        await settle(t);
        await shot(t, 'history_stats', c);
      });

      testWidgets('about', (t) async {
        await pumpApp(t, c);
        await openTab(t, Icons.info_outline);
        await shot(t, 'about', c);
        await scrollThrough(t, 'about', c);
      });

      for (final (key, name) in const [
        ('open-how-it-works', 'how_it_works'),
        ('open-model-card', 'model_card'),
        ('about-benchmark', 'benchmark'),
      ]) {
        testWidgets(name, (t) async {
          await pumpApp(t, c);
          await openTab(t, Icons.info_outline);
          await tapVisible(t, find.byKey(Key(key)));
          // The trace and the measured results load and run off the UI
          // thread; give them real time, then decode the images.
          for (var i = 0; i < 4; i++) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 250)),
            );
            await settle(t);
          }
          await shot(t, name, c);
          await scrollThrough(t, name, c);
        });
      }
    });
  }
}
