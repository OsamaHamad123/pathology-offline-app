import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathology_offline/features/classifier/domain/services/input_gate.dart';
import 'package:pathology_offline/features/classifier/presentation/pages/not_tissue_page.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/map_canvas.dart';
import 'package:pathology_offline/features/classifier/presentation/widgets/not_tissue_card.dart';
import 'package:pathology_offline/l10n/app_localizations.dart';

import '../helpers.dart';

Widget _app(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

const _reject = GateDecision(GateLevel.reject, [GateReason.notHeColours]);
const _dark = GateDecision(GateLevel.reject, [GateReason.mostlyDark]);
const _darkAndColours = GateDecision(GateLevel.reject, [
  GateReason.notHeColours,
  GateReason.mostlyDark,
]);
const _warn = GateDecision(GateLevel.warn, [
  GateReason.blurred,
  GateReason.unfamiliar,
]);

void main() {
  testWidgets('a reject names the reason, shows tips and has no override', (
    t,
  ) async {
    await t.pumpWidget(
      _app(
        Scaffold(
          body: SingleChildScrollView(
            child: NotTissueCard(decision: _reject, onClassifyAnyway: () {}),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('gate-reject')), findsOneWidget);
    expect(
      find.text("This doesn't look like an H&E tissue image"),
      findsOneWidget,
    );
    expect(find.textContaining('pink and purple of an H&E'), findsOneWidget);
    expect(find.textContaining('Fill the frame'), findsOneWidget);
    expect(find.byKey(const Key('gate-classify-anyway')), findsNothing);
    // No class name or probability anywhere.
    expect(find.textContaining('%'), findsNothing);
  });

  for (final (locale, dark, darkPill, notTissue, notTissuePill) in [
    (
      'en',
      "This image is darker than the training images, so the model can't "
          'judge it',
      'Too dark',
      "This doesn't look like an H&E tissue image",
      'Not tissue',
    ),
    (
      'ar',
      'هذه الصورة أغمق من صور التدريب، فلا يستطيع النموذج الحكم عليها',
      'داكنة جدًا',
      'لا تبدو هذه صورة نسيج بصبغة H&E',
      'ليس نسيجًا',
    ),
  ]) {
    testWidgets('only dark has its own message ($locale)', (t) async {
      Future<void> show(GateDecision d) => t.pumpWidget(
        _app(
          Scaffold(
            body: SingleChildScrollView(
              child: NotTissueCard(decision: d, onClassifyAnyway: () {}),
            ),
          ),
          locale: Locale(locale),
        ),
      );
      await show(_dark);
      await t.pumpAndSettle();
      expect(find.text(dark), findsOneWidget);
      expect(find.text(darkPill), findsOneWidget);
      expect(find.text(notTissue), findsNothing);
      expect(find.text(notTissuePill), findsNothing);
      expect(find.byKey(const Key('gate-classify-anyway')), findsNothing);

      await show(_darkAndColours);
      await t.pumpAndSettle();
      expect(find.text(notTissue), findsOneWidget);
      expect(find.text(notTissuePill), findsOneWidget);
      expect(find.text(dark), findsNothing);
      expect(find.byKey(const Key('gate-classify-anyway')), findsNothing);
    });
  }

  testWidgets('a warning offers "Classify anyway (research)"', (t) async {
    bool? popped;
    await t.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  popped = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => NotTissuePage(
                        tile: solidTile(200, 120, 180),
                        decision: _warn,
                      ),
                    ),
                  );
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('gate-warn')), findsOneWidget);
    expect(find.textContaining('blurred'), findsOneWidget);
    expect(find.textContaining('unlike the tiles'), findsOneWidget);
    final anyway = find.byKey(const Key('gate-classify-anyway'));
    await t.scrollUntilVisible(anyway, 100);
    await t.ensureVisible(anyway);
    await t.pumpAndSettle();
    await t.tap(anyway);
    await t.pumpAndSettle();
    expect(popped, isTrue);
  });

  testWidgets('Arabic, right to left, works at 200% text', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      _app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: NotTissuePage(
              tile: solidTile(30, 30, 30),
              decision: _reject,
            ),
          ),
        ),
        locale: const Locale('ar'),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('لا تبدو هذه صورة نسيج بصبغة H&E'), findsOneWidget);
    final dir = Directionality.of(t.element(find.byType(NotTissueCard)));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('the card title is a heading for screen readers', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      _app(
        const Scaffold(
          body: SingleChildScrollView(child: NotTissueCard(decision: _reject)),
        ),
      ),
    );
    expect(
      t.getSemantics(find.text("This doesn't look like an H&E tissue image")),
      isSemantics(isHeader: true),
    );
    handle.dispose();
  });

  testWidgets('area bar counts not-tissue cells apart from uncertain', (
    t,
  ) async {
    await t.pumpWidget(
      _app(
        const Scaffold(
          body: AreaBar(
            classes: classes,
            counts: {0: 2},
            uncertain: 1,
            notTissue: 3,
            total: 6,
          ),
        ),
      ),
    );
    final seg = t.widget<Expanded>(find.byKey(const Key('area-not-tissue')));
    expect(seg.flex, 3);
  });
}
