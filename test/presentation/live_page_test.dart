import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pathology_offline/app/di.dart';
import 'package:pathology_offline/core/result.dart';
import 'package:pathology_offline/features/classifier/domain/entities/prediction.dart';
import 'package:pathology_offline/features/classifier/domain/repositories/live_frame_source.dart';
import 'package:pathology_offline/features/classifier/domain/services/frame_tile_extractor.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/classify_tile.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/history_usecases.dart';
import 'package:pathology_offline/features/classifier/domain/usecases/image_usecases.dart';
import 'package:pathology_offline/features/classifier/presentation/cubit/classify_cubit.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/live_page.dart';
import 'package:pathology_offline/app/design/design.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/live_camera.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

import '../helpers.dart';
import '../live_fakes.dart';

class _Classify extends Mock implements ClassifyTile {}

class _Pick extends Mock implements PickImage {}

class _Extract extends Mock implements ExtractTile {}

class _Sample extends Mock implements LoadSampleTile {}

class _Save extends Mock implements SaveToHistory {}

void main() {
  group('reticleRect', () {
    test('a preview wider than the box is cropped at the sides', () {
      // 3:4 preview in a 9:20 box: scaled to the height, so 1.48x the width.
      final r = reticleRect(const Size(360, 800), const Size(480, 640), 0.6);
      expect(r.center, const Offset(180, 400));
      expect(r.width, closeTo(480 * 0.6 * 800 / 640, 1e-9));
      expect(r.width, r.height);
    });

    test('a preview taller than the box is scaled to its width', () {
      final r = reticleRect(const Size(400, 400), const Size(300, 600), 0.5);
      expect(r.width, closeTo(300 * 0.5 * 400 / 300, 1e-9));
    });
  });

  late FakeSource source;
  late FakeExtract extract;
  late _Classify classify;
  late List<Prediction> answers;
  late _Save save;

  setUpAll(() {
    registerFallbackValue(solidTile(0, 0, 0));
    registerFallbackValue(modelInfo());
    registerFallbackValue(entry('f'));
  });

  setUp(() async {
    await sl.reset();
    source = FakeSource();
    extract = FakeExtract(FakeClock());
    classify = _Classify();
    answers = [prediction(peaked(6, 0.95))];
    when(() => classify(any(), any()))
        .thenAnswer((_) async => Ok(answers.last));
    save = _Save();
    when(() => save(any())).thenAnswer((_) async => const Ok(null));
    sl.registerSingleton<FrameTileExtractor>(extract);
    sl.registerSingleton<ClassifyTile>(classify);
    // The gate has its own tests below; the rest test the panel itself.
    sl.registerSingleton<InputGate>(const InputGate.disabled());
  });

  Widget app({
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool reduceMotion = false,
  }) => BlocProvider(
    create: (_) => ClassifyCubit(
      pickImage: _Pick(),
      extractTile: _Extract(),
      loadSample: _Sample(),
      classifyTile: classify,
      saveToHistory: save,
    ),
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
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: child!,
      ),
      home: LivePage(
        model: modelInfo(threshold: 0.7),
        camera: LiveCamera(
          source: source,
          preview: (_) => const ColoredBox(color: Colors.teal),
          previewSize: () => const Size(480, 640),
        ),
      ),
    ),
  );

  Future<void> frames(WidgetTester t, int n) async {
    for (var i = 0; i < n; i++) {
      source.push();
      await t.pump();
      await t.pump();
    }
  }

  testWidgets('shows the live label, ring, stats and disclaimer', (t) async {
    await t.pumpWidget(app());
    await t.pump();
    expect(find.text('Aim at the tissue…'), findsOneWidget);
    expect(find.byKey(const Key('live-reticle')), findsOneWidget);
    expect(find.text('Research demo — not for diagnosis.'), findsOneWidget);
    final capture = find.byKey(const Key('live-capture'));
    expect(t.widget<FilledButton>(capture).onPressed, isNull);

    await frames(t, 2);
    expect(find.text('Normal mucosa'), findsOneWidget);
    expect(find.byType(ConfidenceReadout), findsOneWidget);
    expect(find.byKey(const Key('live-stats')), findsOneWidget);
    expect(t.widget<FilledButton>(capture).onPressed, isNotNull);
    // A grey-pink tile with no texture: the blur warning shows.
    expect(find.text('Blurry'), findsOneWidget);
  });

  testWidgets('a non-tissue view says so, with no class or confidence', (
    t,
  ) async {
    await sl.unregister<InputGate>();
    sl.registerSingleton<InputGate>(const InputGate());
    extract.tile = solidTile(128, 128, 128); // grey, like a keyboard
    await t.pumpWidget(app());
    await t.pump();
    await frames(t, 2);
    expect(find.byKey(const Key('live-gate')), findsOneWidget);
    expect(find.text('Not tissue'), findsOneWidget);
    expect(
      find.text("This doesn't look like an H&E tissue image"),
      findsOneWidget,
    );
    expect(find.text('Normal mucosa'), findsNothing);
    expect(find.byType(ConfidenceReadout), findsNothing);
  });

  testWidgets('a dark H&E view says too dark, not "not tissue"', (t) async {
    await sl.unregister<InputGate>();
    sl.registerSingleton<InputGate>(const InputGate());
    extract.tile = solidTile(60, 10, 60);
    await t.pumpWidget(app());
    await t.pump();
    await frames(t, 2);
    expect(
      find.descendant(
        of: find.byKey(const Key('live-gate')),
        matching: find.text('Too dark'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('darker than the training'), findsOneWidget);
    expect(find.text('Not tissue'), findsNothing);
    expect(find.text('Normal mucosa'), findsNothing);
    expect(find.byType(ConfidenceReadout), findsNothing);
  });

  testWidgets('below the threshold it says uncertain, not a class', (t) async {
    answers = [prediction(peaked(6, 0.5))];
    await t.pumpWidget(app());
    await t.pump();
    await frames(t, 1);
    expect(find.text('Uncertain — refer to a pathologist'), findsOneWidget);
    expect(find.text('Normal mucosa'), findsNothing);
  });

  testWidgets('capture freezes the frame and classifies it like a photo', (
    t,
  ) async {
    await t.pumpWidget(app());
    await t.pump();
    await frames(t, 1);
    final cubit = BlocProvider.of<ClassifyCubit>(
      t.element(find.byType(LivePage)),
    );
    await t.tap(find.byKey(const Key('live-capture')));
    await t.pump();
    await t.pump();
    expect(source.freezes, 1);
    expect(find.byKey(const Key('live-resume')), findsOneWidget);
    expect(cubit.state, isA<ClassifyDone>());
    final done = cubit.state as ClassifyDone;
    expect(done.entry.sourceLabel, 'live');
    expect(done.entry.tile, extract.tile);

    await t.tap(find.byKey(const Key('live-resume')));
    await t.pump();
    expect(source.unfreezes, 1);
    expect(find.byKey(const Key('live-capture')), findsOneWidget);
  });

  testWidgets('permission denied is explained, and retry starts again', (
    t,
  ) async {
    source.error = LiveCameraError.permissionDenied;
    await t.pumpWidget(app());
    await t.pump();
    expect(find.text('Camera access is off'), findsOneWidget);
    expect(find.byKey(const Key('live-capture')), findsNothing);
    source.error = null;
    await t.tap(find.byKey(const Key('live-retry')));
    await t.pump();
    expect(find.text('Camera access is off'), findsNothing);
    expect(find.byKey(const Key('live-capture')), findsOneWidget);
  });

  testWidgets('no camera and broken camera have their own messages', (t) async {
    source.error = LiveCameraError.noCamera;
    await t.pumpWidget(app());
    await t.pump();
    expect(find.text('No camera found'), findsOneWidget);
    expect(find.byKey(const Key('live-retry')), findsNothing);
  });

  testWidgets('pauses in the background and releases the camera on close', (
    t,
  ) async {
    await t.pumpWidget(app());
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(
      find.text('Paused while the app is in the background'),
      findsOneWidget,
    );
    expect(source.stops, 1);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(source.starts, 2);
    expect(find.byKey(const Key('live-capture')), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(source.stops, 2);
  });

  testWidgets('torch toggles; a camera without one says so', (t) async {
    await t.pumpWidget(app());
    await t.pump();
    await t.tap(find.byKey(const Key('live-torch')));
    await t.pump();
    expect(source.torchCalls, [true]);
    expect(find.byTooltip('Turn the light off'), findsOneWidget);
    source.torch = false;
    await t.tap(find.byKey(const Key('live-torch')));
    await t.pump();
    expect(find.text('This camera has no light.'), findsOneWidget);
  });

  testWidgets('reduced motion: the ring does not animate', (t) async {
    await t.pumpWidget(app(reduceMotion: true));
    await t.pump();
    await frames(t, 1);
    expect(
      t.widget<ConfidenceReadout>(find.byType(ConfidenceReadout)).animate,
      isFalse,
    );
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('fits at 200% text size ($locale)', (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(app(locale: locale, textScale: 2));
      await t.pump();
      await frames(t, 2);
      expect(t.takeException(), isNull);
      if (locale.languageCode == 'ar') {
        expect(
          Directionality.of(t.element(find.byType(LivePage))),
          TextDirection.rtl,
        );
        expect(find.text('مباشر'), findsNothing); // title lives on home
        expect(find.text('ضبابية'), findsOneWidget);
      }
    });
  }
}
